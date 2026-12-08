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
#   ipm         pinned IPM installed into SC (scripts/install_ipm.sh). It points one routine mapping of
#               the image from IRISSYS to SC and turns IPM analytics off, and says so
#   app         the app loaded from module.xml through IPM, production hosts switched off
#               (scripts/install_app.sh)
#   dataset     load the 17 SC_Data tables; a complete table is skipped, a partial one stops the run
#
# Output: "BOOTSTRAP target container=<name> web=<url>", one "BOOTSTRAP-STEP <name> ok <seconds>s" per
# step and last "BOOTSTRAP-OK steps=<list> elapsed=<seconds>s" (exit 0); "BOOTSTRAP-FAIL <step> <reason>"
# (exit 1); "BOOTSTRAP-LOCKED ..." when another run holds the container (exit 2).
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

PRODUCTION=SC.Core.BP.SCDefaultProduction
# where BasketRisk.Setup.Dataset reads the files (its DATADIR parameter)
DATASET_DIR=/tmp/basketrisk-dataset
export IRIS_NS=SC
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

# Runs a script of this directory that ends in <marker>-OK or <marker>-FAIL. Shows its own notes and
# its result line; the whole transcript only on failure.
child() {
  local script=$1 marker=$2 rc=0
  OUT=$(bash "scripts/$script" 2>&1) || rc=$?
  if [ "$rc" -ne 0 ] || ! grep -q "^$marker-OK " <<<"$OUT"; then
    printf '%s\n' "$OUT" >&2
    fail "$(grep -m 1 "^$marker-FAIL " <<<"$OUT" || echo "$script exit $rc without a result line")"
  fi
  grep -E "^(${script//./\\.}: |$marker-OK )" <<<"$OUT"
}

step_ipm() { child install_ipm.sh INSTALL-IPM; }

step_app() { child install_app.sh INSTALL-APP; }

step_dataset() {
  # a fresh copy every run: nothing left over from an earlier staging is read
  docker exec -u root "$SCO_CONTAINER" rm -rf "$DATASET_DIR" || fail "could not remove $DATASET_DIR"
  docker exec -u root "$SCO_CONTAINER" mkdir -p "$DATASET_DIR" || fail "could not create $DATASET_DIR"
  docker cp build/sco-data/. "$SCO_CONTAINER:$DATASET_DIR" || fail "docker cp of build/sco-data failed"
  docker exec -u root "$SCO_CONTAINER" chmod -R a+rX "$DATASET_DIR" || fail "could not open $DATASET_DIR to IRIS"
  iris 'do ##class(BasketRisk.Setup.Dataset).Load()' || fail "the IRIS session failed"
  grep '^@@DATASET-OK ' <<<"$OUT" \
    || fail "$(grep -m 1 '^@@DATASET-ERROR ' <<<"$OUT" || echo 'no result line from the loader')"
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
docker container inspect "$CONTAINER" >/dev/null 2>&1 || fail "no such container: $CONTAINER"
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
run_step ipm
run_step app
run_step dataset

echo "BOOTSTRAP-OK steps=$DONE elapsed=${SECONDS}s"
