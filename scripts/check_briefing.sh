#!/usr/bin/env bash
# Compare the Monday briefing on the running board with the briefing answer key
# (data/briefing-expected.json): the service classes, REST and the independent oracle (D-35). Read
# only: it reads the production context, the tables and the GET routes and changes nothing.
#
#   bash scripts/check_briefing.sh [--key FILE] [--base URL] [--only LIST]
#
#   --key FILE    the answer key (default data/briefing-expected.json)
#   --base URL    the base URL of the briefing (default http://localhost:52773/basketrisk)
#   --only LIST   comma list of the checks to run (default: all of them)
#
#   BASKETRISK_API_USER, BASKETRISK_API_PASSWORD   the login; they default to the documented login
#                 of the local development container. The password is never printed.
#
# Before comparing, the running production must be in the state of the key: the same today, expiry
# window and order window, the same issue prefix, the same humidity board (complete and lastHour),
# exactly the holding zones of the key, and the supplier KPI of the key must exist.
#
# SECTIONS below lists the data paths that service and rest compare. An entry is a top-level key
# (meta), a dotted path (views.default) or a per-basket field (baskets[].packable, compared element
# by element; the basket lists must hold the same ids in the same order). A listed path that is
# absent from the live body or from the key is a difference, never a skip.
#
# Checks:
#   oracle   a fresh dump of the tables gives the same key (scripts/briefing_oracle.py key --check)
#   service  every SECTION of the body of BasketRisk.Briefing.Data.PrintLive equals the key
#   rest     every SECTION of GET data equals the key; Content-Type application/json, no-store
#
# Output: CHECK-BRIEFING-OK sections=<SECTIONS> checks=<checks run> (exit 0), or CHECK-BRIEFING-FAIL,
# one line per difference "DIFF <check> <path> <expected> <actual>" (at most 50) and a last line
# CHECK-BRIEFING-FAIL diffs=<count> (exit 1).
# Exit 2: usage error, a key that cannot be read, or one line "CHECK-BRIEFING-PRECONDITION <reason>":
# the board is not in the state of the key, or docker, IRIS or the web gateway could not be reached.
set -uo pipefail
cd "$(dirname "$0")/.."

SECTIONS=meta,board,cards,suppliers
ALL_CHECKS=oracle,service,rest

KEY=data/briefing-expected.json
BASE=http://localhost:52773/basketrisk
ONLY=$ALL_CHECKS

usage() { echo "usage: $0 [--key FILE] [--base URL] [--only $ALL_CHECKS]" >&2; exit 2; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --key)  [ "$#" -ge 2 ] || usage; KEY="$2"; shift 2 ;;
    --base) [ "$#" -ge 2 ] || usage
            [[ "$2" =~ ^https?://[^[:space:]]+$ ]] || usage
            BASE="${2%/}"; shift 2 ;;
    --only) [ "$#" -ge 2 ] || usage
            [[ "$2" =~ ^[a-z]+(,[a-z]+)*$ ]] || usage
            for name in ${2//,/ }; do
              [[ ",$ALL_CHECKS," == *",$name,"* ]] || usage
            done
            ONLY="$2"; shift 2 ;;
    *) usage ;;
  esac
done
[ -f "$KEY" ] || { echo "check_briefing: $KEY not found" >&2; exit 2; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

export BASKETRISK_API_USER="${BASKETRISK_API_USER:-superuser}"
export BASKETRISK_API_PASSWORD="${BASKETRISK_API_PASSWORD:-SYS}"

python3 -I - "$KEY" "$BASE" "$TMP" "$SECTIONS" "$ALL_CHECKS" "$ONLY" <<'PY'
import base64, http.client, json, os, re, subprocess, sys, urllib.error, urllib.request

key_path, base, tmp, section_list, all_checks, only = sys.argv[1:7]

SECTIONS = section_list.split(",")
CHECKS = [x for x in all_checks.split(",") if x in only.split(",")]
MARKER = re.compile(r"^(?:[A-Za-z0-9%]+>)*(@@.*)$")
PER_BASKET = "baskets[]."
MAX_DIFFS = 50

diffs = []


class Stop(Exception):
    """Nothing can be compared: exit 2."""


def short(value):
    text = value if isinstance(value, str) else json.dumps(value, ensure_ascii=False, separators=(",", ":"))
    text = " ".join(text.split()) or '""'
    return text if len(text) <= 120 else text[:117] + "..."


def diff(check, where, expected, actual):
    diffs.append("DIFF %s %s %s %s" % (check, where, short(expected), short(actual)))


def differences(expected, actual, path):
    """(path, expected, actual) of every difference between two parsed JSON values, types included."""
    if isinstance(expected, dict) and isinstance(actual, dict):
        out = []
        for name in list(expected) + [x for x in actual if x not in expected]:
            if name not in actual:
                out.append((path + "." + name, expected[name], "missing"))
            elif name not in expected:
                out.append((path + "." + name, "missing", actual[name]))
            else:
                out += differences(expected[name], actual[name], path + "." + name)
        return out
    if isinstance(expected, list) and isinstance(actual, list):
        if len(expected) != len(actual):
            return [(path + ".length", len(expected), len(actual))]
        return [d for i, (e, a) in enumerate(zip(expected, actual))
                for d in differences(e, a, "%s[%d]" % (path, i))]
    if type(expected) is not type(actual) or expected != actual:
        return [(path, expected, actual)]
    return []


def lookup(body, path):
    """(True, value) of a dotted path in a body, or (False, None) when any part of it is absent."""
    node = body
    for part in path.split("."):
        if not isinstance(node, dict) or part not in node:
            return False, None
        node = node[part]
    return True, node


def basket_ids(body):
    baskets = body.get("baskets") if isinstance(body, dict) else None
    if not isinstance(baskets, list) or not all(isinstance(x, dict) for x in baskets):
        return None
    return [x.get("basket") for x in baskets]


def compare_sections(check, key_data, live):
    for section in SECTIONS:
        if section.startswith(PER_BASKET):
            field = section[len(PER_BASKET):]
            wanted, found = basket_ids(key_data), basket_ids(live)
            if not wanted or wanted != found:
                diff(check, section, wanted or "baskets in the key", found if found is not None else "missing")
                continue
            for i, (e, a) in enumerate(zip(key_data["baskets"], live["baskets"])):
                where = "baskets[%d].%s" % (i, field)
                if field not in e or field not in a:
                    diff(check, where, "present" if field in e else "missing in the key",
                         "present" if field in a else "missing")
                    continue
                for path, x, y in differences(e[field], a[field], where):
                    diff(check, path, x, y)
            continue
        in_key, expected = lookup(key_data, section)
        in_live, actual = lookup(live, section)
        if not in_key or not in_live:
            diff(check, section, "present" if in_key else "missing in the key",
                 "present" if in_live else "missing")
            continue
        for path, x, y in differences(expected, actual, section):
            diff(check, path, x, y)


def clean_text(value):
    return all(ord(c) >= 32 and not 127 <= ord(c) <= 159 for c in value)


def quoted(value):
    """An ObjectScript string literal."""
    if not clean_text(value):
        raise Stop("a value with a control character cannot be sent to IRIS: %r" % value)
    return '"' + value.replace('"', '""') + '"'


def run(args, what, stdin=None):
    try:
        return subprocess.run(args, input=stdin, capture_output=True, text=True, timeout=300)
    except (OSError, subprocess.TimeoutExpired) as ex:
        raise Stop("%s could not run: %s" % (what, type(ex).__name__))


def iris(lines, what):
    """The @@ lines of one IRIS session that runs the given ObjectScript lines."""
    p = run(["bash", "scripts/iris.sh"], what, "\n".join(lines) + "\n")
    if p.returncode != 0:
        sys.stderr.write(p.stdout[-3000:] + p.stderr)
        raise Stop("%s: scripts/iris.sh failed with exit code %d" % (what, p.returncode))
    return [m.group(1) for m in (MARKER.match(x.rstrip("\r")) for x in p.stdout.split("\n")) if m]


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


# no proxy and no redirect: the login goes only to the address that was asked for
OPENER = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect)


def get(url, login):
    """(status, headers, body bytes) of one GET. login is (user, password) or None."""
    request = urllib.request.Request(url)
    if login:
        token = base64.b64encode(("%s:%s" % login).encode("utf-8")).decode("ascii")
        request.add_header("Authorization", "Basic " + token)
    try:
        try:
            with OPENER.open(request, timeout=120) as answer:
                return answer.status, answer.headers, answer.read()
        except urllib.error.HTTPError as ex:
            return ex.code, ex.headers, ex.read()
    except (OSError, ValueError, http.client.HTTPException) as ex:
        raise Stop("the web gateway could not be reached at %s (%s)" % (url, type(ex).__name__))


def user_login():
    return os.environ["BASKETRISK_API_USER"], os.environ["BASKETRISK_API_PASSWORD"]


def parse_json(check, where, text):
    try:
        return json.loads(text)
    except ValueError:
        diff(check, where, "JSON", text if isinstance(text, str) else text.decode("utf-8", "replace"))
        return None


def media_type(headers):
    return (headers.get("Content-Type") or "").split(";")[0].strip().lower()


def read_key():
    try:
        with open(key_path, encoding="utf-8") as fh:
            key = json.load(fh)
        state, data = key["state"], key["data"]
        for name in ("today", "expiryWindowDays", "orderWindowDays", "uidPrefix", "board", "holds", "kpi"):
            state[name]
        state["board"]["complete"], state["board"]["lastHour"], state["kpi"]["name"]
        if not isinstance(data, dict) or not data:
            raise ValueError("no data section")
        return key
    except (OSError, ValueError, KeyError, TypeError) as ex:
        raise Stop("the key %s cannot be read: %s %s" % (key_path, type(ex).__name__, ex))


def precondition(state):
    """Refuse to compare unless the running production is the state of the key. Returns the body
    that PrintLive printed, as text."""
    lines = iris(["do ##class(BasketRisk.Lot.Stock).PrintContext()",
                  'set sc=##class(BasketRisk.Setup.Briefing).ReadKpi(%s,.def) write !,"@@KPI ",'
                  '$select($system.Status.IsError(sc):"error",$isobject(def):"present",1:"absent"),!'
                  % quoted(state["kpi"]["name"]),
                  'write ! do ##class(BasketRisk.Briefing.Data).PrintLive()'], "context")
    context = [x for x in lines if x.startswith("@@LOT-CONTEXT")]
    wanted = "@@LOT-CONTEXT today=%s window=%d prefix=%s" % (
        state["today"], state["expiryWindowDays"], state["uidPrefix"])
    if context != [wanted]:
        raise Stop("the production context is %s, the key needs %s" % (short(" ".join(context)), wanted))
    board = state["board"]
    wanted = "@@LOT-BOARD complete=%d lastHour=%s" % (1 if board["complete"] else 0, board["lastHour"] or "-")
    found = [x for x in lines if x.startswith("@@LOT-BOARD ")]
    if found != [wanted]:
        raise Stop("the humidity board is not the board of the key: it is %s, the key needs %s"
                   % (short(" ".join(found)), wanted))
    held = dict(x.split(" ")[1:3] for x in lines if x.startswith("@@LOT-HOLD "))
    if held != state["holds"]:
        raise Stop("the holding zones are %s, the key has %s" % (short(held), short(state["holds"])))
    if "@@KPI present" not in lines:
        raise Stop("the KPI %s is not there: %s" % (state["kpi"]["name"],
                   short(" ".join(x for x in lines if x.startswith("@@KPI ")))))
    printed = [x[len("@@BRIEFING-DATA "):] for x in lines if x.startswith("@@BRIEFING-DATA ")]
    try:
        order_days = json.loads(printed[0])["meta"]["orderWindowDays"]
    except (IndexError, ValueError, KeyError, TypeError):
        raise Stop("the live order window cannot be read: %s"
                   % short(" ".join(x for x in lines if x.startswith("@@BRIEFING-DATA"))))
    if order_days != state["orderWindowDays"]:
        raise Stop("the live order window is %s days, the key needs %s" % (order_days, state["orderWindowDays"]))
    return printed[0]


def check_oracle(key):
    state = key["state"]
    dump = os.path.join(tmp, "briefing-dump.tsv")
    p = run([sys.executable, "-I", "scripts/briefing_oracle.py", "dump", "--out", dump], "oracle dump")
    if p.returncode != 0:
        sys.stderr.write(p.stdout[-3000:] + p.stderr[-3000:])
        raise Stop("scripts/briefing_oracle.py dump failed with exit code %d" % p.returncode)
    p = run([sys.executable, "-I", "scripts/briefing_oracle.py", "key", "--dump", dump,
             "--humidity-key", "data/humidity-expected.json", "--zone-key", "data/zone-expected.json",
             "--exposure", "src/BasketRisk/Humidity/Exposure.cls", "--today", state["today"],
             "--window-days", str(state["expiryWindowDays"]),
             "--order-window-days", str(state["orderWindowDays"]), "--check", key_path], "oracle key")
    out = p.stdout.rstrip("\n").split("\n")
    if p.returncode != 0 or out[-1] != "BRIEFING-ORACLE-MATCH":
        # the comparison lines follow the console summary of the oracle
        found = [x for x in out if x.startswith("DIFF") or x.startswith("key")]
        for line in found[:5] or [p.stderr.strip()[-120:] or out[-1]]:
            diff("oracle", "key", "BRIEFING-ORACLE-MATCH", line)


def check_service(key, printed):
    live = parse_json("service", "body", printed)
    if live is not None:
        compare_sections("service", key["data"], live)


def check_rest(key):
    status, headers, body = get(base + "/data", user_login())
    if status != 200:
        diff("rest", "status", 200, status)
        return
    if media_type(headers) != "application/json":
        diff("rest", "Content-Type", "application/json", headers.get("Content-Type") or "none")
    if (headers.get("Cache-Control") or "").strip().lower() != "no-store":
        diff("rest", "Cache-Control", "no-store", headers.get("Cache-Control") or "none")
    live = parse_json("rest", "body", body)
    if live is not None:
        compare_sections("rest", key["data"], live)


def main():
    key = read_key()
    printed = precondition(key["state"])
    run_check = {
        "oracle": lambda: check_oracle(key),
        "service": lambda: check_service(key, printed),
        "rest": lambda: check_rest(key),
    }
    for name in CHECKS:
        run_check[name]()
    if diffs:
        print("CHECK-BRIEFING-FAIL")
        for line in diffs[:MAX_DIFFS]:
            print(line)
        print("CHECK-BRIEFING-FAIL diffs=%d" % len(diffs))
        return 1
    print("CHECK-BRIEFING-OK sections=%s checks=%s" % (",".join(SECTIONS), ",".join(CHECKS)))
    return 0


try:
    if not CHECKS:
        raise Stop("no check selected")
    sys.exit(main())
except Stop as ex:
    print("CHECK-BRIEFING-PRECONDITION %s" % " ".join(str(ex).split()))
    sys.exit(2)
except Exception as ex:
    print("CHECK-BRIEFING-PRECONDITION unexpected %s: %s" % (type(ex).__name__, " ".join(str(ex).split())))
    sys.exit(2)
PY
exit $?
