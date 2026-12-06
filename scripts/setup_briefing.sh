#!/usr/bin/env bash
# Set up the Monday briefing in SCO: the minimal role, the web application and the page file (D-47, D-28).
#
# Usage:
#   bash scripts/compile.sh          # first: this script never compiles
#   bash scripts/setup_briefing.sh
#
# Steps: copy web/ to /tmp/basketrisk-web/ in the container, then run
# BasketRisk.Setup.Briefing.Install(): create the role BasketRiskBriefingRead (%DB_SC:R only) and the web
# application /basketrisk when absent (an existing one that differs is reported by its first differing
# field and never rewritten), and copy the page file into the durable data directory. Safe to rerun.
# A host lock serializes the work on the one container.
#
# Output: the IRIS lines, then "SETUP-BRIEFING-OK role=1 webapp=1 page=<bytes>" (exit 0) or
# "SETUP-BRIEFING-FAIL <reason>" (exit 1; 2 when the lock cannot be taken).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
WEBDIR=/tmp/basketrisk-web

fail() { echo "SETUP-BRIEFING-FAIL $*"; exit 1; }

exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "SETUP-BRIEFING-FAIL could not take /tmp/basketrisk-iris.lock within 600 s"
  exit 2
fi

docker exec -u root "$CONTAINER" mkdir -p "$WEBDIR" || fail "could not create $WEBDIR in $CONTAINER"
docker cp web/. "$CONTAINER:$WEBDIR" || fail "docker cp of web/ failed"

rc=0
out=$(bash scripts/iris.sh \
  'do ##class(BasketRisk.Setup.Briefing).Install()') || rc=$?
printf '%s\n' "$out"

# here-strings, not pipes: under pipefail an early exit of the reader would fail the pipeline
role=$(sed -n '/^@@BRIEFING-ROLE-OK$/p' <<<"$out")
webapp=$(sed -n '/^@@BRIEFING-WEBAPP-OK /p' <<<"$out")
page=$(sed -n 's/^@@BRIEFING-PAGE-OK \([0-9][0-9]*\)$/\1/p' <<<"$out")

if [ "$rc" -eq 0 ] && [ -n "$role" ] && [ -n "$webapp" ] && [ -n "$page" ]; then
  echo "SETUP-BRIEFING-OK role=1 webapp=1 page=$page"
  exit 0
fi

error=$(grep -E -m 1 '^@@BRIEFING-[A-Z]*-ERROR |^([A-Za-z0-9%]+>)*<[A-Z][A-Z ]*>' <<<"$out" || true)
fail "${error:-no result line from IRIS (iris.sh exit $rc)}"
