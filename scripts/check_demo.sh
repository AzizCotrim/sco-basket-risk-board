#!/usr/bin/env bash
# Check the public demo from outside (D-08, D-10, D-11): what the published login may read, what is refused
# and what is closed. It only sends requests to the given origin and changes nothing.
#
#   bash scripts/check_demo.sh --base URL [--external] [--ca-file FILE] [--wait S]
#   bash scripts/check_demo.sh --base URL --load N P [--ca-file FILE] [--wait S]
#
#   --base URL      the origin of the demo, scheme://host[:port]
#   --external      also check, for a server (https only): TCP 1972 and 52773 of the host do not accept a
#                   connection within 5 s, and http://<host>/ redirects to https
#   --ca-file FILE  trust only the root certificates in FILE (PEM), for example those of the Let's Encrypt
#                   staging environment; chain, dates and host name are still checked
#   --wait S        before any check, retry every 10 s for up to S seconds until the briefing page answers 200
#                   and the briefing data shows the rebuilt board (complete, with the lastHour of
#                   data/briefing-expected.json), so that no figure is judged on a half-built board
#   --load N P      instead of the checks, send N GET requests, P at a time and all with the published login,
#                   alternately for the briefing data and for the Lot API, and count the ones that did not
#                   end with a 2xx answer within 20 s (a measurement for the server size, DEMO-02)
#
#   SCO_CONTAINER   --load only, local runs: the SCO container of the instance that is being loaded. Its
#                   license units in use are read once a second during the load. The reading is itself one
#                   IRIS session, so it is counted in the number. Unset: the units are not read.
#
#   BASKETRISK_DEMO_USER, BASKETRISK_DEMO_PASSWORD   the published login; else read from deploy/demo.env.
#                   The password is never printed and is in no process list.
#
# An https origin is always verified: chain, dates and host name, against the system trust store or, with
# --ca-file, against the roots of FILE only.
#
# Checks, with the published login unless said otherwise:
#   root-redirect          / redirects to /basketrisk/index.html (no login)
#   page, data, lots       the briefing page, the briefing data and a Lot API request answer 200
#   docs, docs-spec, docs-bundle
#                          the interactive documentation of the Lot API, /api/SC/basketrisk/v1/docs (D-10):
#                          the page answers 200, its specification lists exactly the two Lot paths, and the
#                          Swagger UI script is byte for byte web/swagger-ui/swagger-ui-bundle.js
#   *-anonymous, *-wrong-password, data-unknown-user
#                          401 with a Basic challenge (docs-anonymous and docs-wrong-password included)
#   blocked-*              the admin and SCO paths of the instance answer 404
#   traversal-*            traversal, encoding, double slash and semicolon paths, sent as written, answer 404
#   method-*               POST, PUT, DELETE, PATCH and OPTIONS on the page, the Lot API and its
#                          documentation answer 4xx
#   query-login-*          a request with a login parameter name in the query string answers 404
#   body-login-ignored     a GET whose form body names an unknown user still gets the page
#   data-meta, data-board, data-cards
#                          these sections of the briefing data equal data/briefing-expected.json
#   external-*             only with --external
#
# The one password other than the published one is the invented one of the *-wrong-password probes. They are
# sent only after the origin answered the anonymous request as Caddy, which checks the password itself and
# never forwards it to IRIS.
#
# Output: one line "CHECK-DEMO <name> pass|fail <HTTP status, 000 when there was no answer; open, closed or
# unresolved for a port>" per check, then "CHECK-DEMO-OK base=<url> checks=<n> ca=<none|system|file>"
# (exit 0) or "CHECK-DEMO-FAIL <first failed check>" (exit 1). A wait that times out prints
# "CHECK-DEMO-FAIL wait board=<complete|not|unreadable> lastHour=<value>" (exit 1). A usage or settings
# error exits 2 before any request.
#
# Output of --load: "CHECK-DEMO-LICENSE max_units=<n> of=<units of the license key>" or
# "CHECK-DEMO-LICENSE unreadable <reason>", which changes neither the result nor the exit status, then
# "CHECK-DEMO-LOAD-OK requests=<N> errors=0" (exit 0) or "CHECK-DEMO-LOAD-FAIL requests=<N> errors=<n>"
# (exit 1).
set -uo pipefail
CALLER_DIR=$PWD
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

BRIEFING_KEY=data/briefing-expected.json
LOT_KEY=data/lot-expected.json
NOBODY=basketrisk-no-such-user

usage() {
  [ "$#" -eq 0 ] || echo "check_demo: $*" >&2
  echo "usage: $0 --base URL ([--external] | --load N P) [--ca-file FILE] [--wait S]" >&2
  exit 2
}

BASE=""
WAIT=""
EXTERNAL=""
CA_FILE=""
LOAD_N=""
LOAD_P=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --base) [ "$#" -ge 2 ] || usage; BASE=${2%/}; shift 2 ;;
    --external) EXTERNAL=1; shift ;;
    --ca-file) [ "$#" -ge 2 ] && [ -n "$2" ] || usage "--ca-file needs a file"; CA_FILE=$2; shift 2 ;;
    --load) [ "$#" -ge 3 ] && [[ "$2" =~ ^[1-9][0-9]{0,4}$ ]] && [[ "$3" =~ ^[1-9][0-9]{0,2}$ ]] \
              || usage "--load needs the number of requests and how many at a time"
            LOAD_N=$2; LOAD_P=$3; shift 3 ;;
    --wait) [ "$#" -ge 2 ] && [[ "$2" =~ ^[1-9][0-9]{0,4}$ ]] || usage "--wait needs a number of seconds"
            WAIT=$2; shift 2 ;;
    *) usage ;;
  esac
done
[[ "$BASE" =~ ^(http|https)://([A-Za-z0-9.-]+)(:[0-9]+)?$ ]] || usage "--base needs scheme://host[:port]"
SCHEME=${BASH_REMATCH[1]}
HOST=${BASH_REMATCH[2]}
[ -z "$EXTERNAL" ] || [ "$SCHEME" = https ] || usage "--external needs an https --base"
[ -z "$EXTERNAL" ] || [ -z "$LOAD_N" ] || usage "--external and --load cannot be combined"
CA=none
[ "$SCHEME" = http ] || CA=system
if [ -n "$CA_FILE" ]; then
  # a relative path is relative to where the caller stands, not to the repository
  [[ "$CA_FILE" = /* ]] || CA_FILE="$CALLER_DIR/$CA_FILE"
  [ -f "$CA_FILE" ] && grep -q -- '-----BEGIN CERTIFICATE-----' "$CA_FILE" \
    && openssl x509 -noout -in "$CA_FILE" >/dev/null 2>&1 \
    || usage "--ca-file is not a file that holds a PEM certificate"
  [ "$SCHEME" = http ] || CA=file
fi

[ -f "$BRIEFING_KEY" ] || usage "$BRIEFING_KEY not found"
LOT_ITEM=$(python3 -I -c '
import json, re, sys
for case in json.load(open(sys.argv[1], encoding="utf-8"))["cases"]:
    if case["endpoint"] == "next" and case["state"] == "A" and case["status"] == 200:
        if re.fullmatch(r"[A-Za-z0-9_-]+", case["arg"]):
            print(case["arg"])
            break
else:
    sys.exit(1)
' "$LOT_KEY" 2>/dev/null) || usage "$LOT_KEY has no lots/next case to ask for"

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
# every login goes to curl through a file, so it is in no process list
login_file() {
  printf 'Authorization: Basic %s\n' "$(printf '%s:%s' "$2" "$3" | base64 -w 0)" >"$TMP/$1"
}
login_file login "$DEMO_USER_NAME" "$DEMO_PASSWORD"
login_file unknown "$NOBODY" "$DEMO_PASSWORD"
login_file wrong "$DEMO_USER_NAME" "invented-$RANDOM$RANDOM"
LOGIN=(-H "@$TMP/login")

# -q: no curlrc; no proxy and no inherited trust settings, no redirect is followed
unset CURL_CA_BUNDLE SSL_CERT_FILE SSL_CERT_DIR
CURL=(curl -q -sS --noproxy '*' --max-time 20)
if [ -n "$CA_FILE" ]; then
  # --cacert alone still trusts the default certificate directory, so an empty one replaces it
  mkdir "$TMP/no-roots"
  CURL+=(--cacert "$CA_FILE" --capath "$TMP/no-roots")
fi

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

# the Location header of the last answer
location() { sed -n 's/^[Ll]ocation:[ \t]*//p' "$TMP/headers" | tr -d '\r' | head -n 1; }

check_root() {
  request "$BASE/"
  local target
  target=$(location)
  [[ "$CODE" =~ ^30[12378]$ ]] && { [ "$target" = /basketrisk/index.html ] || [ "$target" = "$BASE/basketrisk/index.html" ]; }
  verdict root-redirect $? "$CODE"
}

check_logins() {
  local lots="/api/SC/basketrisk/v1/lots/next?item=$LOT_ITEM"
  expect page 200 /basketrisk/index.html "${LOGIN[@]}"
  cp "$TMP/body" "$TMP/page"
  expect data 200 /basketrisk/data "${LOGIN[@]}"
  expect lots 200 "$lots" "${LOGIN[@]}"

  challenged page-anonymous /basketrisk/index.html
  local caddy=""
  grep -qiE $'^server:[ \t]*caddy[ \t\r]*$' "$TMP/headers" && caddy=1
  challenged data-anonymous /basketrisk/data
  challenged lots-anonymous "$lots"
  challenged data-unknown-user /basketrisk/data -H "@$TMP/unknown"
  local pair
  for pair in "page /basketrisk/index.html" "data /basketrisk/data" "lots $lots"; do
    if [ -n "$caddy" ]; then
      challenged "${pair%% *}-wrong-password" "${pair#* }" -H "@$TMP/wrong"
    else
      echo "check_demo: wrong password not sent, the origin did not answer as Caddy" >&2
      verdict "${pair%% *}-wrong-password" 1 000
    fi
  done
}

# The interactive documentation of the Lot API behind the proxy (D-10): it rides on the rule of the Lot API
# and needs the same published login.
check_docs() {
  local docs=/api/SC/basketrisk/v1/docs
  expect docs 200 "$docs" "${LOGIN[@]}"
  request "$BASE$docs/openapi.json" "${LOGIN[@]}"
  [ "$CODE" = 200 ] && python3 -I -c '
import json, sys
spec = json.load(open(sys.argv[1], encoding="utf-8"))
sys.exit(0 if sorted(spec["paths"]) == ["/baskets/{id}/packable", "/lots/next"] else 1)
' "$TMP/body" 2>/dev/null
  verdict docs-spec $? "$CODE"
  request "$BASE$docs/swagger-ui-bundle.js" "${LOGIN[@]}"
  [ "$CODE" = 200 ] && cmp -s "$TMP/body" web/swagger-ui/swagger-ui-bundle.js
  verdict docs-bundle $? "$CODE"
  challenged docs-anonymous "$docs"
  local caddy=""
  grep -qiE $'^server:[ \t]*caddy[ \t\r]*$' "$TMP/headers" && caddy=1
  if [ -n "$caddy" ]; then
    challenged docs-wrong-password "$docs" -H "@$TMP/wrong"
  else
    echo "check_demo: wrong password not sent, the origin did not answer as Caddy" >&2
    verdict docs-wrong-password 1 000
  fi
}

check_blocked() {
  local entry
  for entry in portal:/csp/sys/UtilHome.csp atelier:/api/atelier/ mgmnt:/api/mgmnt/ \
    monitor:/api/monitor/metrics scdata:/api/SC/scdata/v1/ scbi:/api/SC/scbi/v1/ \
    scmodel:/api/SC/scmodel/v1/ gateway-management:/csp/bin/Systems/Module.cxw; do
    expect "blocked-${entry%%:*}" 404 "${entry#*:}" "${LOGIN[@]}"
  done
  for entry in 'dot-dot:/basketrisk/../csp/sys/UtilHome.csp' \
    'encoded-dots:/basketrisk/%2e%2e/csp/sys/UtilHome.csp' \
    'encoded-slash:/basketrisk%2F..%2Fcsp/sys/UtilHome.csp' \
    'double-slash://csp/sys/UtilHome.csp' \
    'semicolon:/basketrisk/;/../csp/sys/UtilHome.csp'; do
    expect "traversal-${entry%%:*}" 404 "${entry#*:}" "${LOGIN[@]}" --path-as-is
  done
}

check_methods() {
  local method pair
  for method in POST PUT DELETE PATCH OPTIONS; do
    for pair in "page /basketrisk/index.html" "lots /api/SC/basketrisk/v1/lots/next?item=$LOT_ITEM" \
      "docs /api/SC/basketrisk/v1/docs"; do
      request "$BASE${pair#* }" "${LOGIN[@]}" -X "$method"
      [[ "$CODE" =~ ^4[0-9][0-9]$ ]]
      verdict "method-${method,,}-${pair%% *}" $? "$CODE"
    done
  done
}

# IRIS also takes a login from the query string or a form body, ahead of the one the proxy sets
check_other_logins() {
  expect query-login-iris 404 "/basketrisk/index.html?IRISUsername=$NOBODY" "${LOGIN[@]}"
  expect query-login-cache 404 "/basketrisk/index.html?CacheUsername=$NOBODY" "${LOGIN[@]}"
  expect query-login-encoded 404 "/basketrisk/index.html?%49RISUsername=$NOBODY" "${LOGIN[@]}"
  expect query-login-lots 404 "/api/SC/basketrisk/v1/lots/next?item=$LOT_ITEM&IRISUsername=$NOBODY" "${LOGIN[@]}"
  printf '%s' "$DEMO_PASSWORD" | python3 -I -c '
import sys, urllib.parse
print(urllib.parse.urlencode({"IRISUsername": sys.argv[1], "IRISPassword": sys.stdin.read()}), end="")
' "$NOBODY" >"$TMP/form"
  request "$BASE/basketrisk/index.html" "${LOGIN[@]}" -X GET --data-binary "@$TMP/form" \
    -H 'Content-Type: application/x-www-form-urlencoded'
  [ "$CODE" = 200 ] && cmp -s "$TMP/body" "$TMP/page"
  verdict body-login-ignored $? "$CODE"
}

# meta, board and cards of the live briefing data equal the committed key, types included (D-10)
check_figures() {
  request "$BASE/basketrisk/data" "${LOGIN[@]}"
  local section
  for section in meta board cards; do
    [ "$CODE" = 200 ] && python3 -I -c '
import json, sys

def same(a, b):
    if type(a) is not type(b):
        return False
    if isinstance(a, dict):
        return a.keys() == b.keys() and all(same(a[k], b[k]) for k in a)
    if isinstance(a, list):
        return len(a) == len(b) and all(map(same, a, b))
    return a == b

key = json.load(open(sys.argv[1], encoding="utf-8"))["data"]
live = json.load(open(sys.argv[2], encoding="utf-8"))
section = sys.argv[3]
sys.exit(0 if section in key and section in live and same(key[section], live[section]) else 1)
' "$BRIEFING_KEY" "$TMP/body" "$section" 2>/dev/null
    verdict "data-$section" $? "$CODE"
  done
}

# port_closed NAME PORT: a TCP connection is not accepted within 5 s; a host that does not resolve fails
port_closed() {
  local state=closed
  if ! getent ahosts "$HOST" >/dev/null 2>&1; then
    state=unresolved
  elif timeout 5 bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "$HOST" "$2" 2>/dev/null; then
    state=open
  fi
  [ "$state" = closed ]
  verdict "$1" $? "$state"
}

check_external() {
  port_closed external-superserver-closed 1972
  port_closed external-webport-closed 52773
  request "http://$HOST/"
  [[ "$CODE" =~ ^30[1278]$ ]] && [[ "$(location)" =~ ^https://"$HOST"(:443)?(/|$) ]]
  verdict external-http-redirect $? "$CODE"
  # curl ends with an answer only when chain, dates and host name were accepted
  request "$BASE/"
  [ "$CODE" != 000 ]
  verdict external-certificate $? "$CODE"
}

# One reading of the license units of the instance in $SCO_CONTAINER, appended to $TMP/license as
# "<in use> <licensed>"; when it fails, the reason is left in $TMP/license-reason.
read_license() {
  local out found
  if ! out=$(bash scripts/iris.sh \
    'write !,"@@LICENSE ",$system.License.LUConsumed()," ",$system.License.KeyLicenseUnits(),!' 2>&1); then
    echo "IRIS could not be asked in $SCO_CONTAINER" >"$TMP/license-reason"
    return
  fi
  found=$(tr -d '\r' <<<"$out" | sed -nE 's/^([A-Za-z0-9%]*>)*@@LICENSE ([0-9]+) ([0-9]+)$/\2 \3/p')
  if [ -n "$found" ]; then
    echo "$found" >>"$TMP/license"
  else
    echo "IRIS reported no numeric value" >"$TMP/license-reason"
  fi
}

run_load() {
  local i pid good errors
  for ((i = 1; i <= LOAD_N; i++)); do
    if ((i % 2)); then
      echo "$BASE/basketrisk/data"
    else
      echo "$BASE/api/SC/basketrisk/v1/lots/next?item=$LOT_ITEM"
    fi
  done >"$TMP/urls"
  : >"$TMP/license"
  xargs -n 1 -P "$LOAD_P" "${CURL[@]}" "${LOGIN[@]}" -o /dev/null -w '%{http_code} %{exitcode}\n' \
    <"$TMP/urls" >"$TMP/answers" 2>"$TMP/error" &
  pid=$!
  if [ -n "${SCO_CONTAINER:-}" ]; then
    # during the load, and once more after it: a unit stays taken for a while after its request
    while kill -0 "$pid" 2>/dev/null; do
      read_license
      sleep 1
    done
    wait "$pid"
    read_license
  else
    echo "SCO_CONTAINER is not set" >"$TMP/license-reason"
    wait "$pid"
  fi
  if [ -s "$TMP/license" ]; then
    sort -n "$TMP/license" | tail -n 1 | awk '{print "CHECK-DEMO-LICENSE max_units=" $1 " of=" $2}'
  else
    echo "CHECK-DEMO-LICENSE unreadable $(cat "$TMP/license-reason" 2>/dev/null || echo 'no reading was made')"
  fi
  # a request without an answer line counts as an error
  good=$(grep -cE '^2[0-9][0-9] 0$' "$TMP/answers")
  errors=$((LOAD_N - good))
  if [ "$errors" -eq 0 ]; then
    echo "CHECK-DEMO-LOAD-OK requests=$LOAD_N errors=0"
    exit 0
  fi
  echo "check_demo: answers (HTTP status, curl exit status), counted:" >&2
  sort "$TMP/answers" | uniq -c >&2
  echo "CHECK-DEMO-LOAD-FAIL requests=$LOAD_N errors=$errors"
  exit 1
}

[ -z "$WAIT" ] || wait_for_board
[ -z "$LOAD_N" ] || run_load

check_root
check_logins
check_docs
check_blocked
check_methods
check_other_logins
check_figures
[ -z "$EXTERNAL" ] || check_external

if [ -n "$FAILED" ]; then
  echo "CHECK-DEMO-FAIL $FAILED"
  exit 1
fi
echo "CHECK-DEMO-OK base=$BASE checks=$CHECKS ca=$CA"
