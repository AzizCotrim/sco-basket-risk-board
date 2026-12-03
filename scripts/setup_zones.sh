#!/usr/bin/env bash
# Create the BasketRisk zone data model in SCO and load the zone data (D-14, D-16, D-17b).
#
# Usage:
#   bash scripts/compile.sh          # first: this script never compiles
#   bash scripts/setup_zones.sh
#
# Steps: generate data/sensor-readings.csv, copy data/ to /tmp/basketrisk-data/ in the container,
# create the missing custom objects and attributes (BasketRisk.Setup.DataModel), reload the zone
# data and rebuild the lot to zone links (BasketRisk.Setup.ZoneData, which calls
# BasketRisk.Setup.LotZone). Safe to rerun: nothing is created twice and only the three
# BasketRisk tables are reloaded. Creating an object is one-way: the SCO data model has no delete.
# A host lock serializes the work on the one container.
#
# Output: the IRIS lines, then "SETUP-ZONES-OK zones=<n> readings=<n> lotzones=<n>" (exit 0) or
# "SETUP-ZONES-FAIL <reason>" (exit 1; 2 when the lock cannot be taken).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
DATADIR=/tmp/basketrisk-data

fail() { echo "SETUP-ZONES-FAIL $*"; exit 1; }

exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "SETUP-ZONES-FAIL could not take /tmp/basketrisk-iris.lock within 600 s"
  exit 2
fi

python3 -I scripts/gen_sensor_readings.py || fail "the sensor readings could not be generated"

docker exec -u root "$CONTAINER" mkdir -p "$DATADIR" || fail "could not create $DATADIR in $CONTAINER"
docker cp data/. "$CONTAINER:$DATADIR" || fail "docker cp of data/ failed"

rc=0
out=$(bash scripts/iris.sh \
  'do ##class(BasketRisk.Setup.DataModel).Install()' \
  'do ##class(BasketRisk.Setup.ZoneData).Install()') || rc=$?
printf '%s\n' "$out"

# here-strings, not pipes: under pipefail an early exit of the reader would fail the pipeline
model=$(sed -n '/^@@DATAMODEL-OK /p' <<<"$out")
links=$(sed -n '/^@@LOTZONE-OK /p' <<<"$out")
data=$(sed -n 's/^@@ZONEDATA-OK \(zones=[0-9]* readings=[0-9]* lotzones=[0-9]*\)$/\1/p' <<<"$out")

if [ "$rc" -eq 0 ] && [ -n "$model" ] && [ -n "$links" ] && [ -n "$data" ]; then
  echo "SETUP-ZONES-OK $data"
  exit 0
fi

error=$(grep -E -m 1 '^@@(DATAMODEL|LOTZONE|ZONEDATA)-ERROR |^([A-Za-z0-9%]+>)*<[A-Z][A-Z ]*>' <<<"$out" || true)
fail "${error:-no result line from IRIS (iris.sh exit $rc)}"
