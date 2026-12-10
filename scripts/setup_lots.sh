#!/usr/bin/env bash
# Set up the Lot API in SCO: the documentation component, the front dispatch class, the vendored Swagger UI
# files, the hand-written specification and the web application, upgrading an application that still has the
# former dispatch class BasketRisk.API.Lots (D-09, D-15).
#
# Usage:
#   bash scripts/compile.sh        # first: this script compiles only the front class
#   bash scripts/setup_lots.sh
#
# Steps: stage /tmp/basketrisk-lots/ in the container, fresh on every run (front/ from src/BasketRiskFront/,
# docs-src/ from src/BasketRisk/Docs/, web/swagger-ui/ from web/swagger-ui/, spec/openapi.json from
# docs/openapi.json), then run BasketRisk.Setup.WebApp.InstallDocs() (check the documentation classes, map the
# front package to IRISLOCALDATA when it is not mapped and only then compile BasketRiskFront.Lots into it, copy
# the six files into the durable data directory) and BasketRisk.Setup.WebApp.Install() (create the web
# application when absent; rewrite only the DispatchClass of an application whose stored value is exactly
# BasketRisk.API.Lots and whose other properties match, announced by "@@WEBAPP-UPGRADED"; any other
# difference is an error and nothing is rewritten). Safe to rerun: a second run changes nothing and reports
# upgraded=0. Between compile.sh and the end of this script the Lot API of an old instance answers 404 or 500.
# A host lock serializes the work on the one container.
#
# Output: the IRIS lines, then
# "SETUP-LOTS-OK docs=<SC|IRISLOCALDATA> front=1 files=<n> webapp=1 upgraded=<0|1>"
# (exit 0) or "SETUP-LOTS-FAIL <reason>" (exit 1; 2 when the lock cannot be taken).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
STAGE=/tmp/basketrisk-lots

fail() { echo "SETUP-LOTS-FAIL $*"; exit 1; }

exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "SETUP-LOTS-FAIL could not take /tmp/basketrisk-iris.lock within 600 s"
  exit 2
fi

docker exec -u root "$CONTAINER" rm -rf "$STAGE" || fail "could not remove $STAGE in $CONTAINER"
docker exec -u root "$CONTAINER" mkdir -p "$STAGE/spec" "$STAGE/web" || fail "could not create $STAGE in $CONTAINER"
docker cp src/BasketRiskFront/. "$CONTAINER:$STAGE/front" || fail "docker cp of src/BasketRiskFront/ failed"
docker cp src/BasketRisk/Docs/. "$CONTAINER:$STAGE/docs-src" || fail "docker cp of src/BasketRisk/Docs/ failed"
docker cp web/swagger-ui/. "$CONTAINER:$STAGE/web/swagger-ui" || fail "docker cp of web/swagger-ui/ failed"
docker cp docs/openapi.json "$CONTAINER:$STAGE/spec/openapi.json" || fail "docker cp of docs/openapi.json failed"
docker exec -u root "$CONTAINER" chmod -R a+rX "$STAGE" || fail "could not open the permissions of $STAGE"

rc=0
out=$(bash scripts/iris.sh \
  'do ##class(BasketRisk.Setup.WebApp).InstallDocs("/tmp/basketrisk-lots/")' \
  'do ##class(BasketRisk.Setup.WebApp).Install()') || rc=$?
printf '%s\n' "$out"

# here-strings, not pipes: under pipefail an early exit of the reader would fail the pipeline
docs=$(sed -n 's/^@@LOTAPI-DOCS-OK storage=\([A-Z]*\) files=\([0-9][0-9]*\)$/\1 \2/p' <<<"$out")
webapp=$(sed -n '/^@@WEBAPP-OK /p' <<<"$out")
upgraded=0
if grep -q '^@@WEBAPP-UPGRADED ' <<<"$out"; then upgraded=1; fi

if [ "$rc" -eq 0 ] && [ -n "$docs" ] && [ -n "$webapp" ]; then
  echo "SETUP-LOTS-OK docs=${docs% *} front=1 files=${docs#* } webapp=1 upgraded=$upgraded"
  exit 0
fi

error=$(grep -E -m 1 '^@@(LOTAPI-DOCS|WEBAPP)-ERROR |^([A-Za-z0-9%]+>)*<[A-Z][A-Z ]*>' <<<"$out" || true)
fail "${error:-no result line from IRIS (iris.sh exit $rc)}"
