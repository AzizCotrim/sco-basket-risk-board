#!/usr/bin/env bash
# Check the public demo from outside (D-08, D-10, D-11): what a visitor without a login may read, what is
# refused and what is closed. It only sends requests to the given origin and changes nothing.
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
#   --load N P      instead of the checks, send N GET requests, P at a time and all without a login,
#                   alternately for the briefing data and for the Lot API, and count the ones that did not
#                   end with a 2xx answer within 20 s (a measurement for the server size, DEMO-02)
#
#   SCO_CONTAINER   --load only, local runs: the SCO container of the instance that is being loaded. Its
#                   license units in use are read once a second during the load. The reading is itself one
#                   IRIS session, so it is counted in the number. Unset: the units are not read.
#
# An https origin is always verified: chain, dates and host name, against the system trust store or, with
# --ca-file, against the roots of FILE only.
#
# Checks, all without a login unless said otherwise:
#   root-redirect          / redirects to /basketrisk/index.html
#   page, data, lots       the briefing page, the briefing data and a Lot API request answer 200
#   docs, docs-spec, docs-bundle
#                          the interactive documentation of the Lot API, /api/SC/basketrisk/v1/docs (D-10):
#                          the page answers 200, its specification lists exactly the two Lot paths, and the
#                          Swagger UI script is byte for byte web/swagger-ui/swagger-ui-bundle.js
#   header-replaced-*      the page, the briefing data, a Lot API request and the documentation answer 200
#                          to the login of a user that does not exist, so the proxy replaced the header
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
# The only login ever sent is that of a user that does not exist, with an invented password: in the
# header-replaced-* probes and in the body of body-login-ignored. IRIS would answer 401 to that user, and no
# existing account can collect failed logins.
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

TMP=$(mktemp -d) || exit 1
trap 'rm -rf "$TMP"' EXIT
chmod 700 "$TMP"
# a login nobody has; it goes to curl through a file, so it is in no process list
INVENTED="invented-$RANDOM$RANDOM"
printf 'Authorization: Basic %s\n' "$(printf '%s:%s' "$NOBODY" "$INVENTED" | base64 -w 0)" >"$TMP/unknown"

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

# expect NAME STATUS PATH [curl arguments]
expect() {
  local name=$1 wanted=$2 path=$3
  shift 3
  request "$BASE$path" "$@"
  [ "$CODE" = "$wanted" ]
  verdict "$name" $? "$CODE"
}

wait_for_board() {
  local deadline=$((SECONDS + WAIT)) wanted board hour
  wanted=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["data"]["board"]["lastHour"])' \
    "$BRIEFING_KEY") || usage "$BRIEFING_KEY has no data.board.lastHour"
  while :; do
    board=unreadable
    hour=unreadable
    request "$BASE/basketrisk/index.html"
    if [ "$CODE" = 200 ]; then
      request "$BASE/basketrisk/data"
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

# The login a visitor sends never reaches IRIS: the proxy replaces it, so even a user that does not exist
# is answered.
replaced_header() {
  expect "header-replaced-$1" 200 "$2" -H "@$TMP/unknown"
}

check_reads() {
  local lots="/api/SC/basketrisk/v1/lots/next?item=$LOT_ITEM"
  expect page 200 /basketrisk/index.html
  cp "$TMP/body" "$TMP/page"
  expect data 200 /basketrisk/data
  expect lots 200 "$lots"
  request "$BASE/basketrisk/index.html" -H "@$TMP/unknown"
  [ "$CODE" = 200 ] && cmp -s "$TMP/body" "$TMP/page"
  verdict header-replaced-page $? "$CODE"
  replaced_header data /basketrisk/data
  replaced_header lots "$lots"
}

# The interactive documentation of the Lot API behind the proxy (D-10): it rides on the rule of the Lot API
# and is as open as the Lot API.
check_docs() {
  local docs=/api/SC/basketrisk/v1/docs
  expect docs 200 "$docs"
  request "$BASE$docs/openapi.json"
  [ "$CODE" = 200 ] && python3 -I -c '
import json, sys
spec = json.load(open(sys.argv[1], encoding="utf-8"))
sys.exit(0 if sorted(spec["paths"]) == ["/baskets/{id}/packable", "/lots/next"] else 1)
' "$TMP/body" 2>/dev/null
  verdict docs-spec $? "$CODE"
  request "$BASE$docs/swagger-ui-bundle.js"
  [ "$CODE" = 200 ] && cmp -s "$TMP/body" web/swagger-ui/swagger-ui-bundle.js
  verdict docs-bundle $? "$CODE"
  replaced_header docs "$docs"
}

check_blocked() {
  local entry
  for entry in portal:/csp/sys/UtilHome.csp atelier:/api/atelier/ mgmnt:/api/mgmnt/ \
    monitor:/api/monitor/metrics scdata:/api/SC/scdata/v1/ scbi:/api/SC/scbi/v1/ \
    scmodel:/api/SC/scmodel/v1/ gateway-management:/csp/bin/Systems/Module.cxw; do
    expect "blocked-${entry%%:*}" 404 "${entry#*:}"
  done
  for entry in 'dot-dot:/basketrisk/../csp/sys/UtilHome.csp' \
    'encoded-dots:/basketrisk/%2e%2e/csp/sys/UtilHome.csp' \
    'encoded-slash:/basketrisk%2F..%2Fcsp/sys/UtilHome.csp' \
    'double-slash://csp/sys/UtilHome.csp' \
    'semicolon:/basketrisk/;/../csp/sys/UtilHome.csp'; do
    expect "traversal-${entry%%:*}" 404 "${entry#*:}" --path-as-is
  done
}

check_methods() {
  local method pair
  for method in POST PUT DELETE PATCH OPTIONS; do
    for pair in "page /basketrisk/index.html" "lots /api/SC/basketrisk/v1/lots/next?item=$LOT_ITEM" \
      "docs /api/SC/basketrisk/v1/docs"; do
      request "$BASE${pair#* }" -X "$method"
      [[ "$CODE" =~ ^4[0-9][0-9]$ ]]
      verdict "method-${method,,}-${pair%% *}" $? "$CODE"
    done
  done
}

# IRIS also takes a login from the query string or a form body, ahead of the one the proxy sets
check_other_logins() {
  expect query-login-iris 404 "/basketrisk/index.html?IRISUsername=$NOBODY"
  expect query-login-cache 404 "/basketrisk/index.html?CacheUsername=$NOBODY"
  expect query-login-encoded 404 "/basketrisk/index.html?%49RISUsername=$NOBODY"
  expect query-login-lots 404 "/api/SC/basketrisk/v1/lots/next?item=$LOT_ITEM&IRISUsername=$NOBODY"
  printf '%s' "$INVENTED" | python3 -I -c '
import sys, urllib.parse
print(urllib.parse.urlencode({"IRISUsername": sys.argv[1], "IRISPassword": sys.stdin.read()}), end="")
' "$NOBODY" >"$TMP/form"
  request "$BASE/basketrisk/index.html" -X GET --data-binary "@$TMP/form" \
    -H 'Content-Type: application/x-www-form-urlencoded'
  [ "$CODE" = 200 ] && cmp -s "$TMP/body" "$TMP/page"
  verdict body-login-ignored $? "$CODE"
}

# meta, board and cards of the live briefing data equal the committed key, types included (D-10)
check_figures() {
  request "$BASE/basketrisk/data"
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
  xargs -n 1 -P "$LOAD_P" "${CURL[@]}" -o /dev/null -w '%{http_code} %{exitcode}\n' \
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
check_reads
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
