#!/usr/bin/env bash
# Outside-in HTTP check of the interactive documentation of the Lot API (Phase 7, D-05 to D-09, D-17):
# the Swagger UI page, its assets, the generated specification, the login that guards all of it, and the
# methods it refuses. Read only: it sends GET, OPTIONS and one POST that must be refused, and changes nothing.
#
#   bash scripts/check_docs.sh [--base URL] [--render]
#
#   --base URL   base URL of the API (default http://localhost:${BASKETRISK_WEB_PORT:-52773}/api/SC/basketrisk/v1)
#   --render     also load the page in a headless browser and count the operations it shows
#                (scripts/docs_render_check.py); no browser on the machine is a SKIP, not a failure
#
#   BASKETRISK_API_USER, BASKETRISK_API_PASSWORD   the REST login; they default to the documented login of the
#                local development container. The password is never printed and never put on a command
#                line: it goes to curl on standard input (-K -).
#
# Checks, one line each, "<name> ok|FAIL <detail>":
#   reach        a signed GET of lots/next answers at all (any HTTP status)
#   page         GET docs: 200, text/html, nosniff, names swagger-ui-bundle.js, init.js and data-spec
#   page-slash   GET docs/: 200 and its links carry no docs/ prefix
#   init         GET docs/init.js: 200 application/javascript, GET is the only submit method, no validator
#   no-external  the page and init.js hold no absolute URL
#   bundle, css  the sha256 of the served asset equals the file of web/swagger-ui/ (pinned by SHA256SUMS)
#   spec         GET docs/openapi.json: 200 application/json, OpenAPI 3.0.3, exactly the two Lot paths,
#                each only get, the item query parameter, servers[0].url is the path of the base URL
#   unknown      GET docs/nope.js: 404
#   anonymous-<name>   no login at all, for the page, the spec, an asset and both API endpoints: 401, the
#                Basic challenge and an empty body
#   unknown-user a user name that does not exist: 401 with the challenge. A wrong password is never sent for
#                an existing account: repeated failures disable it
#   options-anonymous   OPTIONS docs without login: 200 or 401, empty body
#   method-post-docs    a signed POST docs: a 4xx status
#   render       (--render only) the headless render check: ok, FAIL, or "SKIP no browser" (not counted, not a failure)
#
# Output: CHECK-DOCS-OK base=<url> checks=<n> (exit 0), or CHECK-DOCS-FAIL <first failed check> (exit 1).
# Exit 2: usage error, or "CHECK-DOCS-PRECONDITION unreachable <url>" when the server does not answer.
set -uo pipefail
cd "$(dirname "$0")/.."

BASE="http://localhost:${BASKETRISK_WEB_PORT:-52773}/api/SC/basketrisk/v1"
RENDER=0

usage() { echo "usage: $0 [--base URL] [--render]" >&2; exit 2; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --base)   [ "$#" -ge 2 ] || usage
              [[ "$2" =~ ^https?://[^[:space:]]+$ ]] || usage
              BASE="${2%/}"; shift 2 ;;
    --render) RENDER=1; shift ;;
    *) usage ;;
  esac
done

USER_NAME="${BASKETRISK_API_USER:-superuser}"
USER_PASS="${BASKETRISK_API_PASSWORD:-SYS}"
NO_SUCH_USER="basketrisk-no-such-user"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# A value for a curl config file: backslash and double quote are escaped.
esc() { local s=${1//\\/\\\\}; printf '%s' "${s//\"/\\\"}"; }

# fetch TAG LOGIN URL [curl arguments]
# LOGIN is "signed", "anon" or "user:<name>:<password>". The body goes to $TMP/TAG.body, the headers to
# $TMP/TAG.hdr, the status to CODE. The login reaches curl through standard input only.
fetch() {
  local tag=$1 login=$2 url=$3 creds=""
  shift 3
  : >"$TMP/$tag.body"
  : >"$TMP/$tag.hdr"
  case "$login" in
    signed)  creds="$USER_NAME:$USER_PASS" ;;
    anon)    creds="" ;;
    user:*)  creds="${login#user:}" ;;
  esac
  if [ -n "$creds" ]; then
    CODE=$(printf 'user = "%s"\n' "$(esc "$creds")" \
      | curl -s --max-time 30 -K - -o "$TMP/$tag.body" -D "$TMP/$tag.hdr" -w '%{http_code}' "$@" "$url" 2>/dev/null) || true
  else
    CODE=$(curl -s --max-time 30 -o "$TMP/$tag.body" -D "$TMP/$tag.hdr" -w '%{http_code}' "$@" "$url" 2>/dev/null) || true
  fi
  [ -n "$CODE" ] || CODE=000
}

# header TAG NAME: the value of the first header of that name, trimmed (empty when absent)
header() {
  tr -d '\r' <"$TMP/$1.hdr" | grep -i "^$2:" | head -n 1 | sed 's/^[^:]*:[ \t]*//; s/[ \t]*$//'
}

# challenge TAG: the answer carries the Basic challenge
challenge() { grep -qiE $'^www-authenticate:[ \t]*basic([ \t\r]|$)' "$TMP/$1.hdr"; }

empty_body() { [ ! -s "$TMP/$1.body" ]; }

CHECKS=0
FIRST_FAIL=""
# verdict NAME EXIT-STATUS DETAIL
verdict() {
  CHECKS=$((CHECKS + 1))
  if [ "$2" -eq 0 ]; then
    echo "$1 ok $3"
  else
    echo "$1 FAIL $3"
    FIRST_FAIL=${FIRST_FAIL:-$1}
  fi
}

# --- reach -----------------------------------------------------------------------------------------------
fetch reach signed "$BASE/lots/next"
if [ "$CODE" = 000 ]; then
  echo "CHECK-DOCS-PRECONDITION unreachable $BASE"
  exit 2
fi
verdict reach 0 "$CODE"

# --- the page ----------------------------------------------------------------------------------------------
fetch page signed "$BASE/docs"
ok=1
[ "$CODE" = 200 ] || ok=0
case "$(header page content-type)" in text/html*) ;; *) ok=0 ;; esac
[ "$(header page x-content-type-options | tr 'A-Z' 'a-z')" = nosniff ] || ok=0
for needle in swagger-ui-bundle.js init.js data-spec; do
  grep -qF "$needle" "$TMP/page.body" || ok=0
done
verdict page $((1 - ok)) "$CODE $(header page content-type)"

fetch slash signed "$BASE/docs/"
ok=1
[ "$CODE" = 200 ] || ok=0
grep -qF 'swagger-ui-bundle.js' "$TMP/slash.body" || ok=0
if grep -qE '(href|src|data-spec)="[^"]*docs/' "$TMP/slash.body"; then ok=0; fi
verdict page-slash $((1 - ok)) "$CODE"

# --- the page script ---------------------------------------------------------------------------------------
fetch init signed "$BASE/docs/init.js"
ok=1
[ "$CODE" = 200 ] || ok=0
case "$(header init content-type)" in application/javascript*) ;; *) ok=0 ;; esac
grep -qF 'supportedSubmitMethods: ["get"]' "$TMP/init.body" || ok=0
grep -qE 'validatorUrl:[ \t]*null' "$TMP/init.body" || ok=0
verdict init $((1 - ok)) "$CODE $(header init content-type)"

# the page and the script name no other host (the pattern is a scheme followed by ://)
external=0
for tag in page init; do
  if grep -qE '[A-Za-z][A-Za-z0-9+.-]*://' "$TMP/$tag.body"; then external=1; fi
done
verdict no-external $external "page and init.js"

# --- the vendored assets, byte for byte --------------------------------------------------------------------
asset_check() {
  local name=$1 file=$2 want have
  fetch "$name" signed "$BASE/docs/$file"
  want=$(sha256sum <"web/swagger-ui/$file" | cut -d' ' -f1)
  have=$(sha256sum <"$TMP/$name.body" | cut -d' ' -f1)
  [ "$CODE" = 200 ] && [ "$want" = "$have" ]
  verdict "$name" $? "$CODE sha256=${have:0:12}"
}
asset_check bundle swagger-ui-bundle.js
asset_check css swagger-ui.css

# --- the specification -------------------------------------------------------------------------------------
fetch spec signed "$BASE/docs/openapi.json"
ok=1
[ "$CODE" = 200 ] || ok=0
case "$(header spec content-type)" in application/json*) ;; *) ok=0 ;; esac
PROBLEM=$(python3 -I - "$TMP/spec.body" "$BASE" <<'PY'
import json, sys, urllib.parse

path, base = sys.argv[1:3]
try:
    with open(path, encoding="utf-8") as handle:
        spec = json.load(handle)
except (OSError, ValueError) as error:
    print("not JSON: %s" % error)
    sys.exit(0)
problems = []
if spec.get("openapi") != "3.0.3":
    problems.append("openapi %r" % spec.get("openapi"))
paths = spec.get("paths", {})
if sorted(paths) != ["/baskets/{id}/packable", "/lots/next"]:
    problems.append("paths %s" % sorted(paths))
for name, item in sorted(paths.items()):
    if sorted(item) != ["get"]:
        problems.append("%s methods %s" % (name, sorted(item)))
parameters = paths.get("/lots/next", {}).get("get", {}).get("parameters", [])
if not any(p.get("name") == "item" and p.get("in") == "query" for p in parameters):
    problems.append("no item query parameter")
servers = spec.get("servers", [])
want = urllib.parse.urlsplit(base).path
if not servers or servers[0].get("url") != want:
    problems.append("servers[0] %r, wanted %r" % (servers[0].get("url") if servers else None, want))
print("; ".join(problems))
PY
)
[ -z "$PROBLEM" ] || ok=0
verdict spec $((1 - ok)) "$CODE${PROBLEM:+ $PROBLEM}"

fetch unknown signed "$BASE/docs/nope.js"
[ "$CODE" = 404 ]
verdict unknown $? "$CODE"

# --- the login: no login at all, and a user that does not exist --------------------------------------------
for entry in docs:docs spec:docs/openapi.json bundle:docs/swagger-ui-bundle.js lots:lots/next packable:baskets/PROD002/packable; do
  name=${entry%%:*}
  target=${entry#*:}
  fetch "anon-$name" anon "$BASE/$target"
  [ "$CODE" = 401 ] && challenge "anon-$name" && empty_body "anon-$name"
  verdict "anonymous-$name" $? "$CODE"
done

RANDOM_PASS=$(python3 -I -c 'import secrets; print(secrets.token_hex(12))')
fetch unknown-user "user:$NO_SUCH_USER:$RANDOM_PASS" "$BASE/docs"
[ "$CODE" = 401 ] && challenge unknown-user
verdict unknown-user $? "$CODE"

# --- the methods -------------------------------------------------------------------------------------------
fetch options anon "$BASE/docs" -X OPTIONS
{ [ "$CODE" = 200 ] || [ "$CODE" = 401 ]; } && empty_body options
verdict options-anonymous $? "$CODE"

fetch post signed "$BASE/docs" -X POST --data-binary ''
[[ "$CODE" =~ ^4[0-9][0-9]$ ]]
verdict method-post-docs $? "$CODE"

# --- the render check: Swagger UI in a headless browser, through a loopback pass-through ---------------------
if [ "$RENDER" -eq 1 ]; then
  RENDER_OUT=$(python3 -I scripts/docs_render_check.py --base "$BASE" 2>&1)
  RENDER_RC=$?
  if [ "$RENDER_RC" -eq 2 ] && [ "$RENDER_OUT" = "DOCS-RENDER-SKIP no browser" ]; then
    echo "render SKIP no browser"
  else
    verdict render "$RENDER_RC" "$RENDER_OUT"
  fi
fi

if [ -n "$FIRST_FAIL" ]; then
  echo "CHECK-DOCS-FAIL $FIRST_FAIL"
  exit 1
fi
echo "CHECK-DOCS-OK base=$BASE checks=$CHECKS"
