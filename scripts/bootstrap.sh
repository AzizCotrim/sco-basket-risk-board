#!/usr/bin/env bash
# Third install command: make a fresh instance of compose.yaml ready for Basket Risk Board.
#
# Usage:
#   docker compose up -d --wait
#   bash scripts/bootstrap.sh
#
# Target: SCO_CONTAINER when set, else the running sco container of the current compose project, so the
# COMPOSE_PROJECT_NAME and port variables of "docker compose up" are the ones to repeat here. The
# target is printed first and exported to the child scripts. Safe to rerun.
#
# Steps, in order:
#   ready       container healthy, iris session answers, superserver listens on 1972
#   passwords   unexpire the default passwords the image ships with
#   production  SC.Core.BP.SCDefaultProduction is running (started when it is not)
#   dataset-fetch  pinned CrunchCo CSVs downloaded, checked and remapped (scripts/fetch_dataset.sh)
#
# Output: "BOOTSTRAP target container=<name> web=<url>", one "BOOTSTRAP-STEP <name> ok <seconds>s" per
# step and last "BOOTSTRAP-OK steps=<list> elapsed=<seconds>s" (exit 0); "BOOTSTRAP-FAIL <step> <reason>"
# (exit 1); "BOOTSTRAP-LOCKED ..." when another run holds the container (exit 2).
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

PRODUCTION=SC.Core.BP.SCDefaultProduction
WEB_PORT="${BASKETRISK_WEB_PORT:-52773}"
READY_TIMEOUT=600
STEP=target
DONE=""

fail() { echo "BOOTSTRAP-FAIL $STEP $*"; exit 1; }

# One ObjectScript session through scripts/iris.sh. The transcript stays in OUT and is shown only when
# the session fails.
iris() {
  local rc=0
  OUT=$(bash scripts/iris.sh "$@" 2>&1) || rc=$?
  if [ "$rc" -ne 0 ]; then
    printf '%s\n' "$OUT" >&2
  fi
  return "$rc"
}

step_ready() {
  local deadline=$((SECONDS + READY_TIMEOUT)) status=""
  until status=$(docker inspect -f '{{.State.Health.Status}}' "$SCO_CONTAINER" 2>/dev/null) \
        && [ "$status" = healthy ]; do
    [ "$SECONDS" -lt "$deadline" ] || fail "not healthy after ${READY_TIMEOUT}s (status: ${status:-unknown})"
    sleep 5
  done
  # healthy is not ready: a first start still needs time before a session and the superserver answer
  until OUT=$(bash scripts/iris.sh 'write !,"@@READY",!' 2>&1) && grep -q '^@@READY' <<<"$OUT"; do
    [ "$SECONDS" -lt "$deadline" ] || { printf '%s\n' "$OUT" >&2; fail "no iris session after ${READY_TIMEOUT}s"; }
    sleep 5
  done
  until docker exec "$SCO_CONTAINER" bash -c 'exec 3<>/dev/tcp/127.0.0.1/1972' 2>/dev/null; do
    [ "$SECONDS" -lt "$deadline" ] \
      || fail "the superserver does not listen on 1972; restart with docker restart -t 120 $SCO_CONTAINER"
    sleep 5
  done
}

step_passwords() {
  IRIS_NS=%SYS iris \
    'set sc=##class(Security.Users).UnExpireUserPasswords("*")' \
    'write !,$select($system.Status.IsOK(sc):"@@PASSWORDS-OK",1:"@@PASSWORDS-ERROR "_$system.Status.GetErrorText(sc)),!' \
    || fail "the IRIS session failed"
  grep -q '^@@PASSWORDS-OK' <<<"$OUT" || fail "$(grep -m 1 '^@@PASSWORDS-ERROR ' <<<"$OUT" || echo 'no result line')"
}

step_production() {
  iris \
    "set p=\"$PRODUCTION\",sc=1,r=##class(Ens.Director).IsProductionRunning(.c)" \
    'if '\''(r&&($get(c)=p)) { set sc=##class(Ens.Director).StartProduction(p) }' \
    'if $system.Status.IsError(sc) { write !,"@@PRODUCTION-ERROR ",$system.Status.GetErrorText(sc),! }' \
    'kill c set r=##class(Ens.Director).IsProductionRunning(.c)' \
    'write !,$select(r&&($get(c)=p):"@@PRODUCTION running",1:"@@PRODUCTION not-running"),!' \
    || fail "the IRIS session failed"
  grep -q '^@@PRODUCTION running' <<<"$OUT" \
    || fail "$PRODUCTION is not running. $(grep -m 1 '^@@PRODUCTION-ERROR ' <<<"$OUT" || true)"
}

step_dataset_fetch() {
  local rc=0
  OUT=$(bash scripts/fetch_dataset.sh 2>&1) || rc=$?
  if [ "$rc" -ne 0 ] || ! grep -q '^FETCH-DATASET-OK ' <<<"$OUT"; then
    printf '%s\n' "$OUT" >&2
    fail "$(grep -m 1 '^FETCH-DATASET-FAIL ' <<<"$OUT" || echo "fetch_dataset.sh exit $rc without a result line")"
  fi
  grep '^FETCH-DATASET-OK ' <<<"$OUT"
}

run_step() {
  STEP=$1
  local start=$SECONDS
  "step_${STEP//-/_}"
  echo "BOOTSTRAP-STEP $STEP ok $((SECONDS - start))s"
  DONE="${DONE:+$DONE,}$STEP"
}

command -v docker >/dev/null || fail "Docker is required"
CONTAINER="${SCO_CONTAINER:-}"
if [ -z "$CONTAINER" ]; then
  CONTAINER=$(docker compose ps --format '{{.Name}}' sco 2>/dev/null) || CONTAINER=""
  [ -n "$CONTAINER" ] || fail "no running sco container in this compose project; run docker compose up -d --wait first"
fi
[[ "$CONTAINER" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || fail "not a container name: $CONTAINER"
export SCO_CONTAINER="$CONTAINER"

# Its own lock: /tmp/basketrisk-iris.lock belongs to the child scripts.
exec 8>"/tmp/basketrisk-bootstrap-$SCO_CONTAINER.lock" || fail "could not open the lock file"
if ! flock -n 8; then
  echo "BOOTSTRAP-LOCKED another bootstrap is running for $SCO_CONTAINER"
  exit 2
fi

echo "BOOTSTRAP target container=$SCO_CONTAINER web=http://localhost:$WEB_PORT"

run_step ready
run_step passwords
run_step production
run_step dataset-fetch

echo "BOOTSTRAP-OK steps=$DONE elapsed=${SECONDS}s"
