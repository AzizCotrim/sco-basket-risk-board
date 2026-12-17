#!/usr/bin/env bash
# Check that the IPM package basket-risk-board is installed and wired (PKG-06). Read only: it reads the
# module list, the configuration and two GET routes and changes nothing.
#
#   bash scripts/check_ipm.sh [--base URL]
#
#   --base URL    the web server of the instance (default http://localhost:${BASKETRISK_WEB_PORT:-52773})
#   SCO_CONTAINER the container of the instance (default sco-ce-setup-sco-1)
#   BASKETRISK_API_USER, BASKETRISK_API_PASSWORD   the login; they default to the documented login
#                 of the local development container. No other password is sent, each application gets
#                 one signed-in request (the Lot API two: the API and its documentation page), and the
#                 password is never printed.
#
# Checks, one line each ("OK <check> <found>" or "FAIL <check> <found>"):
#   module             zpm "list" shows basket-risk-board 1.0.2
#   front-class        BasketRiskFront.Briefing is compiled
#   front-mapping      namespace SC maps the package BasketRiskFront to IRISLOCALDATA
#   lots-front-class   BasketRiskFront.Lots is compiled
#   docs-classes       BasketRisk.Docs.REST and BasketRisk.Docs.Builder are compiled
#   webapp-briefing    /basketrisk exists, enabled, password authentication only
#   webapp-api         /api/SC/basketrisk/v1 exists, enabled, password authentication only, dispatch class
#                      BasketRiskFront.Lots
#   production-items   the three hosts are in the SCO production with their own class (on or off)
#   anonymous-briefing, anonymous-api, anonymous-docs   a request without credentials answers 401
#   signed-in-briefing the page answers 200
#   signed-in-api      an unknown item reaches the API, which answers its own 404 body
#   signed-in-docs     the Lot API documentation page answers 200
#
# Output: the check lines, then "CHECK-IPM-OK module=basket-risk-board version=1.0.2 checks=<n>"
# (exit 0) or "CHECK-IPM-FAIL <failed checks>" (exit 1). Exit 2: usage error.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

export SCO_CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
MODULE=basket-risk-board
VERSION=1.0.2
BASE="http://localhost:${BASKETRISK_WEB_PORT:-52773}"
USER_NAME="${BASKETRISK_API_USER:-superuser}"
PASSWORD="${BASKETRISK_API_PASSWORD:-SYS}"

usage() { echo "usage: $0 [--base URL]" >&2; exit 2; }
while [ "$#" -gt 0 ]; do
  case "$1" in
    --base) [ "$#" -ge 2 ] || usage
            [[ "$2" =~ ^https?://[^[:space:]]+$ ]] || usage
            BASE="${2%/}"; shift 2 ;;
    *) usage ;;
  esac
done

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
CHECKS=0
FAILED=""

# result <check> <0 when it holds> <what was found>
result() {
  CHECKS=$((CHECKS + 1))
  if [ "$2" -eq 0 ]; then
    echo "OK $1 $3"
  else
    echo "FAIL $1 $3"
    FAILED="${FAILED:+$FAILED,}$1"
  fi
}

# check <name> <expected> <actual>
check() {
  if [ "$3" = "$2" ]; then result "$1" 0 "$3"; else result "$1" 1 "${3:-nothing} (expected $2)"; fi
}

# The text after "@@<tag> " in the transcript of a session, or "".
found() { sed -n "s/^@@$1 //p" <<<"$2"; }

sc=$(IRIS_NS=SC bash scripts/iris.sh \
  'zpm "list"' \
  'write !,"@@FRONT compiled=",##class(%Dictionary.CompiledClass).%ExistsId("BasketRiskFront.Briefing"),!' \
  'write !,"@@LOTSFRONT compiled=",##class(%Dictionary.CompiledClass).%ExistsId("BasketRiskFront.Lots"),!' \
  'write !,"@@DOCS compiled=",##class(%Dictionary.CompiledClass).%ExistsId("BasketRisk.Docs.REST")&&##class(%Dictionary.CompiledClass).%ExistsId("BasketRisk.Docs.Builder"),!' \
  'set p=##class(Ens.Config.Production).%OpenId("SC.Core.BP.SCDefaultProduction"),items="" for n="BasketRisk.Issue.Operation","BasketRisk.Humidity.Process","BasketRisk.Humidity.Service" { set i=$select($isobject(p):p.FindItemByConfigName(n),1:"") set:$isobject(i) items=items_$select(i.ClassName=n:" "_n,1:" other-class:"_n) }' \
  'write !,"@@ITEMS",items,!' 2>&1) || printf '%s\n' "$sc" >&2
sys=$(IRIS_NS=%SYS bash scripts/iris.sh \
  'kill m set s=##class(Config.MapPackages).Get("SC","BasketRiskFront",.m) write !,"@@MAPPING ",$get(m("Database")),!' \
  'for t="BRIEFING:/basketrisk","API:/api/SC/basketrisk/v1" { kill a set s=##class(Security.Applications).Get($piece(t,":",2),.a) write !,"@@",$piece(t,":",1)," namespace=",$get(a("NameSpace"))," enabled=",$get(a("Enabled"))," authentication=",$get(a("AutheEnabled"))," class=",$get(a("DispatchClass")),! }' 2>&1) \
  || printf '%s\n' "$sys" >&2

# IPM colours its output
listed=$(sed 's/\x1b\[[0-9;]*m//g' <<<"$sc" | sed -n "s/^$MODULE  *\([0-9][^ ]*\)$/\1/p")
check module "$VERSION" "$listed"
check front-class compiled=1 "$(found FRONT "$sc")"
check lots-front-class compiled=1 "$(found LOTSFRONT "$sc")"
check docs-classes compiled=1 "$(found DOCS "$sc")"
check front-mapping IRISLOCALDATA "$(found MAPPING "$sys")"
check webapp-briefing "namespace=SC enabled=1 authentication=32 class=BasketRiskFront.Briefing" "$(found BRIEFING "$sys")"
check webapp-api "namespace=SC enabled=1 authentication=32 class=BasketRiskFront.Lots" "$(found API "$sys")"
check production-items "BasketRisk.Issue.Operation BasketRisk.Humidity.Process BasketRisk.Humidity.Service" \
  "$(sed -n 's/^@@ITEMS *//p' <<<"$sc")"

PAGE="$BASE/basketrisk/index.html"
API="$BASE/api/SC/basketrisk/v1/lots/next?item=BASKETRISK-NO-SUCH-ITEM"
DOCS="$BASE/api/SC/basketrisk/v1/docs"

status() { curl -s --max-time 30 -o "$TMP/body" -w '%{http_code}' "$@" || true; }
# the login goes to curl on stdin, so it is not on any command line
signed_in() {
  local login="$USER_NAME:$PASSWORD"
  login=${login//\\/\\\\}
  printf 'user = "%s"\n' "${login//\"/\\\"}" | status -K - "$1"
}

check anonymous-briefing 401 "$(status "$PAGE")"
check anonymous-api 401 "$(status "$API")"
check anonymous-docs 401 "$(status "$DOCS")"
check signed-in-briefing 200 "$(signed_in "$PAGE")"
code=$(signed_in "$API")
if [ "$code" = 404 ] && grep -q '"error" *: *"notFound"' "$TMP/body"; then
  result signed-in-api 0 "404 notFound"
else
  result signed-in-api 1 "${code:-nothing} (expected the 404 notFound body of the API)"
fi

check signed-in-docs 200 "$(signed_in "$DOCS")"

if [ -n "$FAILED" ]; then
  echo "CHECK-IPM-FAIL $FAILED"
  exit 1
fi
echo "CHECK-IPM-OK module=$MODULE version=$VERSION checks=$CHECKS"
