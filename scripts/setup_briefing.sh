#!/usr/bin/env bash
# Set up the Monday briefing in SCO: the minimal role, the front dispatch class, the web application, the
# page file, the KPI definition, the cube build and the SQL views for Power BI (D-47, D-28, D-05, D-07,
# D-08, D-32).
#
# Usage:
#   bash scripts/compile.sh          # first: this script compiles only the front class
#   bash scripts/setup_briefing.sh
#
# Steps: copy web/ to /tmp/basketrisk-web/ and src/BasketRiskFront/ to /tmp/basketrisk-front/ in the
# container, then run BasketRisk.Setup.Briefing.Install(): create the role BasketRiskBriefingRead
# (%DB_SC:R only) when absent, map the package BasketRiskFront of namespace SC to the IRISLOCALDATA
# database when it is not mapped and only then compile the dispatch class into it, create the web
# application /basketrisk when absent (an existing role, mapping or application that differs is reported
# by its first differing field and never rewritten), copy the page file into the durable data directory, create the SCO KPI
# definition BasketRiskSupplierLate when absent (in-process through KpiApiImpl.CreateKpiDefinition, which
# works; the REST fallback of the plan was not needed) and build the SupplyShipmentCube. Then
# BasketRisk.Setup.BIViews.Install() creates or replaces the BasketRisk_BI views. Safe to rerun.
# A host lock serializes the work on the one container.
#
# Output: the IRIS lines, then
# "SETUP-BRIEFING-OK role=1 front=1 webapp=1 page=<bytes> kpi=1 cube=<facts> views=<views created>"
# (exit 0) or "SETUP-BRIEFING-FAIL <reason>" (exit 1; 2 when the lock cannot be taken).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
WEBDIR=/tmp/basketrisk-web
FRONTDIR=/tmp/basketrisk-front

fail() { echo "SETUP-BRIEFING-FAIL $*"; exit 1; }

exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "SETUP-BRIEFING-FAIL could not take /tmp/basketrisk-iris.lock within 600 s"
  exit 2
fi

docker exec -u root "$CONTAINER" mkdir -p "$WEBDIR" || fail "could not create $WEBDIR in $CONTAINER"
docker cp web/. "$CONTAINER:$WEBDIR" || fail "docker cp of web/ failed"
docker exec -u root "$CONTAINER" rm -rf "$FRONTDIR" || fail "could not remove $FRONTDIR in $CONTAINER"
docker cp src/BasketRiskFront/. "$CONTAINER:$FRONTDIR" || fail "docker cp of src/BasketRiskFront/ failed"

rc=0
out=$(bash scripts/iris.sh \
  'do ##class(BasketRisk.Setup.Briefing).Install()' \
  'do ##class(BasketRisk.Setup.BIViews).Install()') || rc=$?
printf '%s\n' "$out"

# here-strings, not pipes: under pipefail an early exit of the reader would fail the pipeline
role=$(sed -n '/^@@BRIEFING-ROLE-OK$/p' <<<"$out")
front=$(sed -n '/^@@BRIEFING-FRONT-OK /p' <<<"$out")
webapp=$(sed -n '/^@@BRIEFING-WEBAPP-OK /p' <<<"$out")
page=$(sed -n 's/^@@BRIEFING-PAGE-OK \([0-9][0-9]*\)$/\1/p' <<<"$out")
kpi=$(sed -n '/^@@BRIEFING-KPI-OK /p' <<<"$out")
cube=$(sed -n 's/^@@BRIEFING-CUBE-OK facts=\([0-9][0-9]*\)$/\1/p' <<<"$out")
views=$(sed -n 's/^@@BRIEFING-VIEWS-OK views=\([0-9][0-9]*\)$/\1/p' <<<"$out")

if [ "$rc" -eq 0 ] && [ -n "$role" ] && [ -n "$front" ] && [ -n "$webapp" ] && [ -n "$page" ] \
   && [ -n "$kpi" ] && [ -n "$cube" ] && [ "$cube" -gt 0 ] \
   && [ -n "$views" ] && [ "$views" -gt 0 ]; then
  echo "SETUP-BRIEFING-OK role=1 front=1 webapp=1 page=$page kpi=1 cube=$cube views=$views"
  exit 0
fi

error=$(grep -E -m 1 '^@@BRIEFING-[A-Z]*-ERROR |^([A-Za-z0-9%]+>)*<[A-Z][A-Z ]*>' <<<"$out" || true)
fail "${error:-no result line from IRIS (iris.sh exit $rc)}"
