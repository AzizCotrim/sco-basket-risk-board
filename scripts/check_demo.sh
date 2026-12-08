#!/usr/bin/env bash
# Check the public demo from outside (D-08, D-11): what the published login may read, what is refused and
# what is closed. It only sends requests to the given origin and changes nothing.
#
#   bash scripts/check_demo.sh --base URL [--wait S]
#
#   --base URL   the origin of the demo, scheme://host[:port]
#   --wait S     before any check, retry every 10 s for up to S seconds until the briefing page answers 200
#                and the briefing data shows the rebuilt board (complete, with the lastHour of
#                data/briefing-expected.json), so that no figure is judged on a half-built board
#
#   BASKETRISK_DEMO_USER, BASKETRISK_DEMO_PASSWORD   the published login; else read from deploy/demo.env.
#                The password is never printed and is in no process list.
#
# An https origin is always verified: chain, dates and host name.
#
# Output: one line "CHECK-DEMO <name> pass|fail <HTTP status, 000 when there was no answer>" per check,
# then "CHECK-DEMO-OK base=<url> checks=<n> ca=<none|system>" (exit 0) or "CHECK-DEMO-FAIL <first failed
# check>" (exit 1). A wait that times out prints "CHECK-DEMO-FAIL wait board=<complete|not|unreadable>
# lastHour=<value>" (exit 1). A usage or settings error exits 2 before any request.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

BRIEFING_KEY=data/briefing-expected.json

usage() {
  [ "$#" -eq 0 ] || echo "check_demo: $*" >&2
  echo "usage: $0 --base URL [--wait S]" >&2
  exit 2
}

BASE=""
WAIT=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --base) [ "$#" -ge 2 ] || usage; BASE=${2%/}; shift 2 ;;
    --wait) [ "$#" -ge 2 ] && [[ "$2" =~ ^[1-9][0-9]{0,4}$ ]] || usage "--wait needs a number of seconds"
            WAIT=$2; shift 2 ;;
    *) usage ;;
  esac
done
[[ "$BASE" =~ ^(http|https)://[A-Za-z0-9.-]+(:[0-9]+)?$ ]] || usage "--base needs scheme://host[:port]"
SCHEME=${BASH_REMATCH[1]}
CA=none
[ "$SCHEME" = http ] || CA=system

[ -f "$BRIEFING_KEY" ] || usage "$BRIEFING_KEY not found"

# The value of one NAME=value line of deploy/demo.env, without surrounding quotes. The file is not run.
from_file() {
  local value=""
  [ -f deploy/demo.env ] && value=$(sed -n "s/^$1=//p" deploy/demo.env | head -n 1)
  value=${value%$'\r'}
  if [[ "$value" =~ ^\'(.*)\'$ ]] || [[ "$value" =~ ^\"(.*)\"$ ]]; then value=${BASH_REMATCH[1]}; fi
  printf '%s' "$value"
}
DEMO_USER_NAME=${BASKETRISK_DEMO_USER:-$(from_file BASKETRISK_DEMO_USER)}
DEMO_PASSWORD=${BASKETRISK_DEMO_PASSWORD:-$(from_file BASKETRISK_DEMO_PASSWORD)}
[ -n "$DEMO_USER_NAME" ] && [[ "$DEMO_USER_NAME" != *:* ]] && [ -n "$DEMO_PASSWORD" ] \
  || usage "the published login (environment or deploy/demo.env) is missing"

TMP=$(mktemp -d) || exit 1
trap 'rm -rf "$TMP"' EXIT
chmod 700 "$TMP"
# the login goes to curl through a file, so it is in no process list
printf 'Authorization: Basic %s\n' "$(printf '%s:%s' "$DEMO_USER_NAME" "$DEMO_PASSWORD" | base64 -w 0)" \
  >"$TMP/login"
LOGIN=(-H "@$TMP/login")

# -q: no curlrc; no proxy and no inherited trust settings, no redirect is followed
unset CURL_CA_BUNDLE SSL_CERT_FILE SSL_CERT_DIR
CURL=(curl -q -sS --noproxy '*' --max-time 20)

# One request. CODE is the HTTP status or 000; the answer is in $TMP/headers and $TMP/body.
request() {
  local url=$1
  shift
  : >"$TMP/headers"
  : >"$TMP/body"
  CODE=$("${CURL[@]}" -o "$TMP/body" -D "$TMP/headers" -w '%{http_code}' "$@" "$url" 2>"$TMP/error") || CODE=000
}

CHECKS=0
FAILED=""
# verdict NAME EXIT-STATUS-OF-THE-TEST CODE
verdict() {
  CHECKS=$((CHECKS + 1))
  if [ "$2" -eq 0 ]; then
    echo "CHECK-DEMO $1 pass $3"
  else
    echo "CHECK-DEMO $1 fail $3"
    FAILED=${FAILED:-$1}
  fi
}

basic_challenge() { grep -qiE $'^www-authenticate:[ \t]*basic([ \t\r]|$)' "$TMP/headers"; }

# expect NAME STATUS PATH [curl arguments]
expect() {
  local name=$1 wanted=$2 path=$3
  shift 3
  request "$BASE$path" "$@"
  [ "$CODE" = "$wanted" ]
  verdict "$name" $? "$CODE"
}

# refused login: 401 with a Basic challenge
challenged() {
  local name=$1 path=$2
  shift 2
  request "$BASE$path" "$@"
  [ "$CODE" = 401 ] && basic_challenge
  verdict "$name" $? "$CODE"
}

wait_for_board() {
  local deadline=$((SECONDS + WAIT)) wanted board hour
  wanted=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["data"]["board"]["lastHour"])' \
    "$BRIEFING_KEY") || usage "$BRIEFING_KEY has no data.board.lastHour"
  while :; do
    board=unreadable
    hour=unreadable
    request "$BASE/basketrisk/index.html" "${LOGIN[@]}"
    if [ "$CODE" = 200 ]; then
      request "$BASE/basketrisk/data" "${LOGIN[@]}"
      if [ "$CODE" = 200 ]; then
        read -r board hour < <(python3 -I -c '
import json, sys
try:
    found = json.load(open(sys.argv[1], encoding="utf-8"))["board"]
    print("complete" if found["complete"] is True else "not", found["lastHour"] or "-")
except Exception:
    print("unreadable unreadable")
' "$TMP/body")
      fi
    fi
    [ "$board" = complete ] && [ "$hour" = "$wanted" ] && return 0
    [ "$SECONDS" -lt "$deadline" ] || break
    sleep 10
  done
  echo "CHECK-DEMO-FAIL wait board=$board lastHour=$hour"
  exit 1
}

[ -z "$WAIT" ] || wait_for_board

expect page 200 /basketrisk/index.html "${LOGIN[@]}"
challenged page-anonymous /basketrisk/index.html
expect blocked-portal 404 /csp/sys/UtilHome.csp "${LOGIN[@]}"

if [ -n "$FAILED" ]; then
  echo "CHECK-DEMO-FAIL $FAILED"
  exit 1
fi
echo "CHECK-DEMO-OK base=$BASE checks=$CHECKS ca=$CA"
