#!/usr/bin/env bash
# Install the app through IPM: load module.xml of this repository into namespace SC (PKG-06).
#
# Usage:
#   bash scripts/install_ipm.sh      # first: this script needs IPM
#   bash scripts/install_app.sh
#   SCO_CONTAINER=<name> bash scripts/install_app.sh
#
# module.xml, src/, web/ and docs/openapi.json are copied to /tmp/basketrisk-module/ in the container (only
# that directory is removed first) and loaded with zpm "load". The load compiles the app classes, the Lot API
# documentation classes included, and runs BasketRisk.Setup.Install.App, whose step apidocs installs the
# Lot API documentation (front class, vendored files, specification) before the Lot API application. It runs without a transaction (a default of module.xml), so a load that
# stops half way keeps what it did; running the script again completes it. Safe to rerun. A host lock
# serializes the work on the one container.
#
# Output: the IPM lines, then "INSTALL-APP-OK module=basket-risk-board version=1.0.1" (exit 0) or
# "INSTALL-APP-FAIL <reason>" (exit 1; 2 when the lock cannot be taken).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

export SCO_CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
export IRIS_NS=SC
MODULE=basket-risk-board
VERSION=1.0.1
STAGE=/tmp/basketrisk-module

fail() { echo "INSTALL-APP-FAIL $*"; exit 1; }

command -v docker >/dev/null || fail "Docker is required"
exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "INSTALL-APP-FAIL could not take /tmp/basketrisk-iris.lock within 600 s"
  exit 2
fi

docker exec -u root "$SCO_CONTAINER" rm -rf "$STAGE" || fail "could not remove $STAGE in $SCO_CONTAINER"
docker exec -u root "$SCO_CONTAINER" mkdir -p "$STAGE" || fail "could not create $STAGE"
docker cp module.xml "$SCO_CONTAINER:$STAGE/module.xml" || fail "docker cp of module.xml failed"
docker cp src "$SCO_CONTAINER:$STAGE/src" || fail "docker cp of src/ failed"
docker cp web "$SCO_CONTAINER:$STAGE/web" || fail "docker cp of web/ failed"
docker exec -u root "$SCO_CONTAINER" mkdir -p "$STAGE/docs" || fail "could not create $STAGE/docs"
docker cp docs/openapi.json "$SCO_CONTAINER:$STAGE/docs/openapi.json" || fail "docker cp of docs/openapi.json failed"
docker exec -u root "$SCO_CONTAINER" chmod -R a+rX "$STAGE" || fail "could not open $STAGE to IRIS"

rc=0
out=$(bash scripts/iris.sh "zpm \"load $STAGE/\"") || rc=$?
printf '%s\n' "$out"
# IPM colours its output
plain=$(sed 's/\x1b\[[0-9;]*m//g' <<<"$out")
if [ "$rc" -ne 0 ] || grep -Eq 'FAILURE|ERROR[ !#]' <<<"$plain" \
   || ! grep -q "^\[SC|$MODULE\].*Activate SUCCESS" <<<"$plain"; then
  fail "zpm load: $(grep -E -m 1 'ERROR[ !#]|FAILURE' <<<"$plain" || echo "no Activate SUCCESS line (iris.sh exit $rc)")"
fi
grep -q '^@@INSTALL-APP-OK ' <<<"$plain" || fail "the setup of the package printed no @@INSTALL-APP-OK line"

list=$(bash scripts/iris.sh 'zpm "list"') || fail "zpm list failed"
grep -Eq "^$MODULE +${VERSION//./\\.}\$" <<<"$(sed 's/\x1b\[[0-9;]*m//g' <<<"$list")" \
  || fail "zpm list does not show $MODULE $VERSION"

echo "INSTALL-APP-OK module=$MODULE version=$VERSION"
