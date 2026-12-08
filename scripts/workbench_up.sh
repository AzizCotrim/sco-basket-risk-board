#!/usr/bin/env bash
# Optional step: start only the SCO Workbench, at a pinned commit, next to an instance that is already up.
# The app, its data load and its checks do not need it.
#
# Usage:
#   bash scripts/workbench_up.sh          # clone if absent, check the pin, build and start the Workbench
#   bash scripts/workbench_up.sh --check  # the same preparation and checks, without starting anything
#
# The clone is sco-workbench/ at the repository root (gitignored, where setup.sh puts it). A clone that
# is already there is used only when it is at the pinned commit and no tracked file in it is modified;
# this script never updates, switches or edits it. Untracked files are allowed (the Workbench writes its
# own sample data there). setup.sh is not used: it also starts a second SCO on ports 52773 and 1972.
#
# A missing sco-workbench/.env is created from its .env.example, pointing at the instance on the host
# ports BASKETRISK_WEB_PORT (default 52773) and BASKETRISK_SUPERSERVER_PORT (default 1972). An existing
# .env is left as it is and is never printed, so the two variables then have no effect.
#
# Output: the last line is "WORKBENCH-PIN-OK commit=552b3cc" (--check) or
# "WORKBENCH-UP-OK url=http://localhost:3000" (exit 0); "WORKBENCH-FAIL <reason>" (exit 1).
set -euo pipefail

REPO=https://github.com/intersystems-community/sco-workbench.git
PIN=552b3cc
PIN_SHA=552b3cc1b62d53aa243974c37907c635479b2d9f
DIR=sco-workbench
WEB_PORT="${BASKETRISK_WEB_PORT:-52773}"
SUPERSERVER_PORT="${BASKETRISK_SUPERSERVER_PORT:-1972}"

fail() { echo "WORKBENCH-FAIL $*"; exit 1; }

MODE=up
case "${1:-}" in
  "") ;;
  --check) MODE=check ;;
  *) fail "unknown argument: $1" ;;
esac
[ "$#" -le 1 ] || fail "only one argument is accepted"
[[ "$WEB_PORT" =~ ^[0-9]+$ ]] || fail "BASKETRISK_WEB_PORT is not a port number"
[[ "$SUPERSERVER_PORT" =~ ^[0-9]+$ ]] || fail "BASKETRISK_SUPERSERVER_PORT is not a port number"

cd "$(dirname "${BASH_SOURCE[0]}")/.."
for tool in git docker; do
  command -v "$tool" >/dev/null || fail "$tool is required"
done
# The Workbench is its own Compose project: variables that select another one for this app do not apply.
unset COMPOSE_PROJECT_NAME COMPOSE_FILE

if [ ! -e "$DIR" ]; then
  git clone --quiet "$REPO" "$DIR" || fail "could not clone $REPO"
  git -C "$DIR" checkout --quiet --detach "$PIN_SHA" || fail "could not check out $PIN in the new clone"
fi

# --no-optional-locks: git status must not even refresh the index of the clone
[ -e "$DIR/.git" ] || fail "clone not at $PIN or has local changes ($DIR is not a git clone)"
head=$(git -C "$DIR" rev-parse HEAD 2>/dev/null) || head=""
changed=$(git --no-optional-locks -C "$DIR" status --porcelain --untracked-files=no 2>/dev/null) || changed="unreadable"
[ "$head" = "$PIN_SHA" ] && [ -z "$changed" ] || fail "clone not at $PIN or has local changes"

cd "$DIR"
if [ ! -e .env ]; then
  [ "$(grep -Ec '^(SCO_WEB_PORT|SCO_SUPERSERVER_PORT)=' .env.example)" = 2 ] || fail ".env.example has no port lines"
  sed -e "s/^SCO_WEB_PORT=.*/SCO_WEB_PORT=$WEB_PORT/" \
    -e "s/^SCO_SUPERSERVER_PORT=.*/SCO_SUPERSERVER_PORT=$SUPERSERVER_PORT/" .env.example >.env.new &&
    mv .env.new .env || fail "could not create $DIR/.env"
fi
# output discarded: a message about a bad .env line would repeat the line, which may hold a secret
docker compose config -q >/dev/null 2>&1 ||
  fail "docker compose cannot read the Workbench configuration; run 'docker compose config -q' in $DIR"

if [ "$MODE" = check ]; then
  echo "WORKBENCH-PIN-OK commit=$PIN"
  exit 0
fi
docker compose up -d --build || fail "docker compose up did not succeed"
echo "WORKBENCH-UP-OK url=http://localhost:3000"
