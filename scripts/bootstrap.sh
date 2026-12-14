#!/usr/bin/env bash
# Third install command: turn a fresh instance of compose.yaml into a complete Basket Risk Board.
#
# Usage:
#   docker compose up -d --wait
#   bash scripts/bootstrap.sh [--no-http-checks]
#
#   --no-http-checks   leave out the checks step, which calls the API and the briefing over HTTP with the
#                      default login. scripts/demo_up.sh uses it: demo mode publishes no web port and
#                      replaces that login, and runs its own checks.
#
# Target: SCO_CONTAINER when set, else the running sco container of the current compose project, so the
# COMPOSE_PROJECT_NAME and port variables of "docker compose up" are the ones to repeat here. The
# target is printed first and exported to the child scripts.
#
# Rerunning is the way to recover from a failed or interrupted run: complete tables are skipped, filled
# zone tables and a replay that is on are kept, and a partly loaded table stops the run with its name and
# the reset command. No row is deleted or loaded twice. One run per container at a time.
#
# Steps, in order:
#   ready       container healthy, iris session answers, superserver listens on 1972
#   passwords   unexpire the default passwords the image ships with
#   production  SC.Core.BP.SCDefaultProduction is running (started when it is not)
#   dataset-fetch  pinned CrunchCo CSVs downloaded, checked and remapped (scripts/fetch_dataset.sh)
#   ipm         pinned IPM installed into SC (scripts/install_ipm.sh). It points one routine mapping of
#               the image from IRISSYS to SC and turns IPM analytics off, and says so
#   app         the app loaded from module.xml through IPM, production hosts switched off
#               (scripts/install_app.sh). The module also installs the Lot API documentation under /docs
#               (step apidocs) and upgrades an application of the former dispatch class, which is
#               announced here by a @@WEBAPP-UPGRADED line
#   dataset     load the 17 SC_Data tables; a complete table is skipped, a partial one stops the run
#   weather     the weather source answers hourly data from inside the SCO container (replay from
#               weather-mock, or the URL of the container's BASKETRISK_WEATHER_URL)
#   zone-data   sensor readings generated (data/sensor-readings.csv, not versioned), then zones,
#               readings, lot links, the shipment cube and the Power BI views
#   replay      CallInterval 2 on the humidity Service, then the three hosts are switched on. A Service
#               that is already on is left alone. The interval is not restored
#   board       wait up to 900 s for the replay of Today 2026-12-11 up to 2026-11-26T17:00 and compare
#               it with the committed key (scripts/check_humidity.sh)
#   checks      the Lot API and the briefing against their keys (check_lots.sh, check_briefing.sh), then
#               the Lot API documentation (check_docs.sh)
# The board and checks steps compare with the recorded replay, so a live weather install stops at board.
#
# Output: "BOOTSTRAP target container=<name> web=<url>", one "BOOTSTRAP-STEP <name> ok <seconds>s" per
# step and last "BOOTSTRAP-OK steps=<list> elapsed=<seconds>s" (exit 0); "BOOTSTRAP-FAIL <step> <reason>"
# and one "BOOTSTRAP-HINT ..." line (exit 1); "BOOTSTRAP-LOCKED ..." when another run holds the container
# (exit 2); "BOOTSTRAP-FAIL interrupted <step>" on SIGINT or SIGTERM (exit 130). Ctrl-C stops at once; a
# signal sent to this process alone is handled when the command it is waiting for ends. Work already
# handed to IRIS goes on inside the container after an interruption.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

PRODUCTION=SC.Core.BP.SCDefaultProduction
# where BasketRisk.Setup.Dataset reads the files (its DATADIR parameter)
DATASET_DIR=/tmp/basketrisk-dataset
export IRIS_NS=SC
WEB_PORT="${BASKETRISK_WEB_PORT:-52773}"
READY_TIMEOUT=600
# where BasketRisk.Setup.ZoneData reads the files (its DATADIR parameter)
ZONE_DIR=/tmp/basketrisk-data
SERVICE=BasketRisk.Humidity.Service
BOARD_TODAY=2026-12-11
BOARD_UNTIL=2026-11-26T17:00
BOARD_WAIT=900
WEATHER_MODE=replay
STEP=target
DONE=""
HTTP_CHECKS=1

# The Compose project of the target container, "" when it has none. It is read from the container and not
# from this shell: demo_up.sh exports its project only inside its own process, and a reset command
# that names no project takes the one of compose.yaml, which is the installed instance.
instance_project() {
  docker inspect -f '{{index .Config.Labels "com.docker.compose.project"}}' "$SCO_CONTAINER" 2>/dev/null || true
}

# What removes the data of the instance that failed. The demo also needs its second file for the proxy.
reset_command() {
  local project
  project=$(instance_project)
  case "$project" in
    "") echo "removing the data of $SCO_CONTAINER (it has no Compose project)" ;;
    basket-risk-demo) echo "docker compose -p $project -f compose.yaml -f compose.demo.yaml down -v" ;;
    *) echo "docker compose -p $project down -v" ;;
  esac
}

rerun_command() {
  if [ "$(instance_project)" = basket-risk-demo ]; then
    echo "bash scripts/demo_up.sh with the same option"
  else
    echo "bash scripts/bootstrap.sh"
  fi
}

fail() {
  echo "BOOTSTRAP-FAIL $STEP $*"
  [ "$STEP" = target ] \
    || echo "BOOTSTRAP-HINT rerun $(rerun_command); if a table is partly loaded, reset with $(reset_command)"
  exit 1
}

# The lock goes away with the shell, so there is nothing to release here.
interrupted() {
  echo "BOOTSTRAP-FAIL interrupted $STEP"
  exit 130
}
trap interrupted INT TERM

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

# Runs a script of this directory that ends in <marker>-OK or <marker>-FAIL. Shows its own notes, its
# result line and the @@<marker>-OK line from IRIS; the whole transcript only on failure.
child() {
  local script=$1 marker=$2 rc=0
  OUT=$(bash "scripts/$script" 2>&1) || rc=$?
  if [ "$rc" -ne 0 ] || ! grep -q "^$marker-OK " <<<"$OUT"; then
    printf '%s\n' "$OUT" >&2
    fail "$(grep -m 1 "^$marker-FAIL " <<<"$OUT" || echo "$script exit $rc without a result line")"
  fi
  grep -E "^(${script//./\\.}: |@@$marker-OK |$marker-OK )" <<<"$OUT"
}

step_ipm() { child install_ipm.sh INSTALL-IPM; }

# One IPM load installs everything, the documentation under /docs included (step apidocs of
# BasketRisk.Setup.Install). A Lot API application of the former dispatch class is upgraded by it, and the
# bootstrap says so (D-15), so a redeploy over old volumes shows the upgrade.
step_app() {
  child install_app.sh INSTALL-APP
  grep '^@@WEBAPP-UPGRADED ' <<<"$OUT" || true
}

step_dataset() {
  # the load of an interrupted run still reads these files: wait for its lock before replacing them
  iris 'lock +^BasketRisk.DatasetLoad:600 write !,$select($test:"@@DATASET-FREE",1:"@@DATASET-BUSY"),!' \
    || fail "the IRIS session failed"
  grep -q '^@@DATASET-FREE' <<<"$OUT" || fail "an earlier load is still running after 600 s"
  # a fresh copy every run: nothing left over from an earlier staging is read
  docker exec -u root "$SCO_CONTAINER" rm -rf "$DATASET_DIR" || fail "could not remove $DATASET_DIR"
  docker exec -u root "$SCO_CONTAINER" mkdir -p "$DATASET_DIR" || fail "could not create $DATASET_DIR"
  docker cp build/sco-data/. "$SCO_CONTAINER:$DATASET_DIR" || fail "docker cp of build/sco-data failed"
  docker exec -u root "$SCO_CONTAINER" chmod -R a+rX "$DATASET_DIR" || fail "could not open $DATASET_DIR to IRIS"
  iris 'do ##class(BasketRisk.Setup.Dataset).Load()' || fail "the IRIS session failed"
  grep '^@@DATASET-OK ' <<<"$OUT" \
    || fail "$(grep -m 1 '^@@DATASET-ERROR ' <<<"$OUT" || echo 'no result line from the loader')"
}

step_weather() {
  local url target body="" hours deadline=$((SECONDS + 30))
  # the container's own variable is what the Service reads, not the one of this shell
  url=$(docker exec "$SCO_CONTAINER" printenv BASKETRISK_WEATHER_URL 2>/dev/null) || url=""
  if [ -z "$url" ]; then
    WEATHER_MODE=replay
    target=http://weather-mock:8080/v1/forecast
  else
    WEATHER_MODE=live
    target="${url%/}/v1/forecast?latitude=0&longitude=0&hourly=temperature_2m,dew_point_2m&past_days=1&forecast_days=1"
  fi
  until body=$(docker exec "$SCO_CONTAINER" curl -sf -m 20 "$target" 2>/dev/null) && [ -n "$body" ]; do
    [ "$SECONDS" -lt "$deadline" ] || fail "$SCO_CONTAINER cannot read the $WEATHER_MODE weather source"
    sleep 5
  done
  hours=$(python3 -I -c 'import json, sys
n = len(json.load(sys.stdin)["hourly"]["time"])
sys.exit(1) if n < 1 else print(n)' <<<"$body" 2>/dev/null) \
    || fail "the $WEATHER_MODE weather source did not answer hourly data"
  echo "BOOTSTRAP-WEATHER mode=$WEATHER_MODE hours=$hours"
}

# The zone tables are loaded only while they are empty: a rerun keeps their rows, also under a running
# replay. The cube and the views can be built again at any time.
step_zone_data() {
  local counts
  python3 -I scripts/gen_sensor_readings.py || fail "the sensor readings could not be generated"
  docker exec -u root "$SCO_CONTAINER" rm -rf "$ZONE_DIR" || fail "could not remove $ZONE_DIR"
  docker exec -u root "$SCO_CONTAINER" mkdir -p "$ZONE_DIR" || fail "could not create $ZONE_DIR"
  docker cp data/. "$SCO_CONTAINER:$ZONE_DIR" || fail "docker cp of data/ failed"
  docker exec -u root "$SCO_CONTAINER" chmod -R a+rX "$ZONE_DIR" || fail "could not open $ZONE_DIR to IRIS"
  iris \
    'set sc=##class(BasketRisk.Setup.ZoneData).Counts(.z,.r,.l)' \
    'write !,"@@ZONECOUNTS ",$select($system.Status.IsOK(sc):z_" "_r_" "_l,1:"error"),!' \
    || fail "the IRIS session failed"
  counts=$(sed -n 's/^@@ZONECOUNTS //p' <<<"$OUT")
  if [ "$counts" = "0 0 0" ]; then
    iris 'do ##class(BasketRisk.Setup.Install).AfterData()' || fail "the IRIS session failed"
    grep '^@@INSTALL-DATA-OK ' <<<"$OUT" \
      || fail "$(grep -m 1 '^@@INSTALL-DATA-ERROR ' <<<"$OUT" || echo 'no result line from the data setup')"
  elif [[ "$counts" =~ ^[1-9][0-9]*\ [1-9][0-9]*\ [1-9][0-9]*$ ]]; then
    iris \
      'set f=0,sc=##class(BasketRisk.Setup.Briefing).BuildCube(.f)' \
      'write !,$select($system.Status.IsOK(sc)&&(f>0):"@@CUBE-OK facts="_f,1:"@@CUBE-ERROR facts="_f_" "_$system.Status.GetErrorText(sc)),!' \
      'do ##class(BasketRisk.Setup.BIViews).Install()' \
      || fail "the IRIS session failed"
    grep -q '^@@CUBE-OK ' <<<"$OUT" || fail "$(grep -m 1 '^@@CUBE-ERROR ' <<<"$OUT" || echo 'no cube result line')"
    grep -q '^@@BRIEFING-VIEWS-OK ' <<<"$OUT" \
      || fail "$(grep -m 1 '^@@BRIEFING-VIEWS-ERROR ' <<<"$OUT" || echo 'no views result line')"
    echo "BOOTSTRAP-STEP zone-data kept (zones, readings, lot links: $counts)"
  else
    fail "unexpected zone, reading and lot link counts: ${counts:-none}; reset with $(reset_command)"
  fi
}

# 1 or 0, the Enabled flag of a host in the Status() lines held by OUT; empty when the host is absent
enabled() { sed -n "s/^@@ITEM $1 class=[^ ]* enabled=\([01]\) .*/\1/p" <<<"$OUT"; }

# Changing a setting of a running Service restarts the replay, so nothing is changed once it is on.
step_replay() {
  local name on flags="" lines=()
  iris 'do ##class(BasketRisk.Setup.Production).Status()' || fail "the IRIS session failed"
  for name in BasketRisk.Issue.Operation BasketRisk.Humidity.Process "$SERVICE"; do
    on=$(enabled "$name")
    [ -n "$on" ] || fail "$name is not in the production"
    flags+=$on
    [ "$on" = 1 ] || lines+=("if \$system.Status.IsOK(sc) { set sc=##class(Ens.Director).EnableConfigItem(\"$name\",1,0) }")
  done
  if [ "${flags:2}" = 1 ]; then
    echo "BOOTSTRAP-STEP replay kept"
    return
  fi
  # all three off: one call of the setup class. Some already on (an interrupted run): only the others
  if [ "$flags" = 000 ]; then
    lines=('if $system.Status.IsOK(sc) { set sc=##class(BasketRisk.Setup.Production).Enable(1) }')
  else
    lines+=('if $system.Status.IsOK(sc) { set sc=##class(BasketRisk.Setup.Production).Apply() }')
  fi
  iris \
    "set sc=##class(BasketRisk.Setup.Production).SetSettings(\"$SERVICE\",\$listbuild(\$listbuild(\"Adapter\",\"CallInterval\",\"2\")))" \
    "${lines[@]}" \
    'write !,$select($system.Status.IsOK(sc):"@@REPLAY-OK",1:"@@REPLAY-ERROR "_$system.Status.GetErrorText(sc)),!' \
    || fail "the IRIS session failed"
  grep -q '^@@REPLAY-OK' <<<"$OUT" || fail "$(grep -m 1 '^@@REPLAY-ERROR ' <<<"$OUT" || echo 'no result line')"
  echo "BOOTSTRAP-STEP replay started"
}

# Runs a check script; shows its OK line, or its whole output and fails.
check() {
  local script=$1 marker=$2 rc=0
  shift 2
  OUT=$(bash "scripts/$script" "$@" 2>&1) || rc=$?
  if [ "$rc" -ne 0 ] || ! grep -q "^$marker-OK " <<<"$OUT"; then
    printf '%s\n' "$OUT" >&2
    fail "$script exit $rc: $(grep -m 1 -E "^($marker-|DIFF )" <<<"$OUT" || echo 'no result line')"
  fi
  grep "^$marker-OK " <<<"$OUT"
}

step_board() {
  [ "$WEATHER_MODE" = replay ] || fail "live weather has no answer key: the app is installed and the hosts are on, \
but the board and the checks compare with the replay. For the demo board, unset BASKETRISK_WEATHER_URL, \
run docker compose up -d --wait and this script again"
  echo "bootstrap: waiting up to ${BOARD_WAIT}s for the replay to reach $BOARD_UNTIL (several minutes)"
  check check_humidity.sh CHECK-HUMIDITY --today "$BOARD_TODAY" --until "$BOARD_UNTIL" --wait "$BOARD_WAIT"
}

step_checks() {
  check check_lots.sh CHECK-LOTS --base "http://localhost:$WEB_PORT/api/SC/basketrisk/v1"
  check check_briefing.sh CHECK-BRIEFING --base "http://localhost:$WEB_PORT/basketrisk"
  check check_docs.sh CHECK-DOCS --base "http://localhost:$WEB_PORT/api/SC/basketrisk/v1"
}

run_step() {
  STEP=$1
  local start=$SECONDS
  "step_${STEP//-/_}"
  echo "BOOTSTRAP-STEP $STEP ok $((SECONDS - start))s"
  DONE="${DONE:+$DONE,}$STEP"
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --no-http-checks) HTTP_CHECKS=0; shift ;;
    *) echo "usage: $0 [--no-http-checks]" >&2; exit 2 ;;
  esac
done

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

WEB_URL="http://localhost:$WEB_PORT"
[ "$HTTP_CHECKS" = 1 ] || WEB_URL=-
echo "BOOTSTRAP target container=$SCO_CONTAINER web=$WEB_URL"

run_step ready
run_step passwords
run_step production
run_step dataset-fetch
run_step ipm
run_step app
run_step dataset
run_step weather
run_step zone-data
run_step replay
run_step board
if [ "$HTTP_CHECKS" = 1 ]; then
  run_step checks
else
  echo "BOOTSTRAP-STEP checks skipped"
  DONE="$DONE,checks-skipped"
fi

echo "BOOTSTRAP-OK steps=$DONE elapsed=${SECONDS}s"
