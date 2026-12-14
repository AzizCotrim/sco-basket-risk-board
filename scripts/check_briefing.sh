#!/usr/bin/env bash
# Compare the Monday briefing on the running board with the briefing answer key
# (data/briefing-expected.json): the service classes, REST, the SCO KPI and independent SQL, plus the
# oracle, the sign-in, the served page, the OpenAPI body and the Power BI views (D-35, D-32). Read only:
# it reads the production context, the tables, the views and the GET routes and changes nothing.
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
#   kpi      the SCO KPI values endpoint gives the delivered and late counts of the key, in total and
#            per supplier (joined by supplier name)
#   sql      independent SQL with constant text and bound values: delivered shipments and those late by
#            more than 28800 seconds (8 hours) per supplier, overdue and promised late PO lines at the
#            today of the key, expiring and expired units at its window, and the open issues
#   auth     the three routes (index.html, data, history) answer 401 with an empty body and a Basic
#            WWW-Authenticate challenge (so a browser asks for the login) without credentials and for a
#            user that does not exist. No password is ever sent for an existing user: repeated failures
#            would disable the account
#   page     the served page equals web/index.html, is text/html, holds only printable ASCII, tab and
#            newline, no http or https address, no external script or stylesheet, the four card
#            titles, and an h2 "This week" exactly when SECTIONS lists thisWeek
#   openapi  the BriefingData schema of docs/openapi.json lists the top-level keys of the key data, all
#            required (thisWeek exactly when SECTIONS lists it), and BlockState holds every block state
#   bi       the four BasketRisk_BI views, read with constant SELECT statements in ODBC select mode,
#            equal the bi section of the key row by row: flags as booleans, names as text or null
#
# Output: CHECK-BRIEFING-OK sections=<SECTIONS> checks=<checks run> (exit 0), or CHECK-BRIEFING-FAIL,
# one line per difference "DIFF <check> <path> <expected> <actual>" (at most 50) and a last line
# CHECK-BRIEFING-FAIL diffs=<count> (exit 1).
# Exit 2: usage error, a key that cannot be read, or one line "CHECK-BRIEFING-PRECONDITION <reason>":
# the board is not in the state of the key, or docker, IRIS or the web gateway could not be reached.
set -uo pipefail
cd "$(dirname "$0")/.."

SECTIONS=meta,board,cards,suppliers,baskets[].basket,baskets[].name,baskets[].packable,baskets[].orders,baskets[].held,views.default,views.issues,baskets[].late,baskets[].expiring,baskets[].suppliers,views.onTime,views.late,views.expiring,baskets[].detail,thisWeek
ALL_CHECKS=oracle,service,rest,kpi,sql,auth,page,openapi,bi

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
import base64, datetime, http.client, json, os, re, secrets, subprocess, sys
import urllib.error, urllib.parse, urllib.request
from html.parser import HTMLParser

key_path, base, tmp, section_list, all_checks, only = sys.argv[1:7]

SECTIONS = section_list.split(",")
CHECKS = [x for x in all_checks.split(",") if x in only.split(",")]
MARKER = re.compile(r"^(?:[A-Za-z0-9%]+>)*(@@.*)$")
PER_BASKET = "baskets[]."
MAX_DIFFS = 50
CARD_TITLES = ("Supplier on-time delivery", "Late supplier POs", "Expiring stock", "Open issues")
WEEK_TITLE, WEEK_SECTION = "This week", "thisWeek"
TOLERANCE_SECONDS = 28800   # D-05: late means more than 8 hours after the committed arrival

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


def root_url():
    """The gateway address in front of the briefing application, for the SCO APIs."""
    if base.endswith("/basketrisk"):
        return base[:-len("/basketrisk")]
    return "%s://%s" % urllib.parse.urlsplit(base)[:2]


def kpi_values(name, query):
    """The values list of the SCO KPI values endpoint, or None after a DIFF."""
    url = root_url() + "/api/SC/scbi/v1/kpi/values/" + urllib.parse.quote(name, safe="") + query
    status, _, body = get(url, user_login())
    where = "values" + query
    if status != 200:
        diff("kpi", where + ".status", 200, status)
        return None
    answer = parse_json("kpi", where, body)
    values = answer.get("values") if isinstance(answer, dict) else None
    if not isinstance(values, list):
        diff("kpi", where, "a values list", answer)
        return None
    return values


def kpi_counts(entry, where):
    """(late, delivered) from the details of one KPI value, or None after a DIFF naming the field."""
    details = entry.get("details") if isinstance(entry, dict) else None
    found = []
    for field in ("rawValue", "baseValue"):
        value = details.get(field) if isinstance(details, dict) else None
        if type(value) is not int:
            diff("kpi", "%s.details.%s" % (where, field), "a count", "missing" if value is None else value)
            return None
        found.append(value)
    return tuple(found)


def check_kpi(key):
    ranking = key["bi"]["supplierRanking"]
    name = key["state"]["kpi"]["name"]
    total = kpi_values(name, "")
    if total is not None:
        if len(total) != 1:
            diff("kpi", "total.length", 1, len(total))
        else:
            found = kpi_counts(total[0], "total")
            wanted = (sum(x["lateDelivered"] for x in ranking), sum(x["delivered"] for x in ranking))
            if found is not None and found != wanted:
                diff("kpi", "total", "late %d of %d" % wanted, "late %d of %d" % found)
    expanded = kpi_values(name, "?expandDimension=supplier")
    if expanded is None:
        return
    wanted = {x["name"]: (x["lateDelivered"], x["delivered"]) for x in ranking}
    by_name = {}
    for entry in expanded:
        label = entry.get("label") if isinstance(entry, dict) else None
        if not isinstance(label, str) or label in by_name:
            diff("kpi", "supplier.label", "one row per supplier name", label if label is not None else "missing")
            continue
        by_name[label] = entry
    for supplier in sorted(set(wanted) | set(by_name)):
        if supplier not in wanted or supplier not in by_name:
            diff("kpi", "supplier[%s]" % supplier, "present" if supplier in wanted else "missing",
                 "present" if supplier in by_name else "missing")
            continue
        found = kpi_counts(by_name[supplier], "supplier[%s]" % supplier)
        if found is not None and found != wanted[supplier]:
            diff("kpi", "supplier[%s]" % supplier, "late %d of %d" % wanted[supplier], "late %d of %d" % found)


def sql_lines(name, sql, values):
    """One ObjectScript line: every row of a constant SELECT with bound values, then its SQLCODE."""
    columns = sql[:sql.index(" FROM ")].count("|") + 1
    sql = sql.replace("|", ",")
    cells = ",$char(9),".join("r.%%GetData(%d)" % n for n in range(1, columns + 1))
    arguments = ",".join([quoted(sql)] + [quoted(v) for v in values])
    return ('set r=##class(%%SQL.Statement).%%ExecDirect(,%s) '
            'while r.%%Next() { write !,"@@SQL",$char(9),"%s",$char(9),%s,! } '
            'write !,"@@SQLEND",$char(9),"%s",$char(9),r.%%SQLCODE,!'
            % (arguments, name, cells, name))


def check_sql(key):
    state, data = key["state"], key["data"]
    today = datetime.date.fromisoformat(state["today"])
    start = today.isoformat() + " 00:00:00"
    end = (today + datetime.timedelta(days=state["expiryWindowDays"])).isoformat() + " 00:00:00"
    in_transit = (" FROM SC_Data.SupplyShipment s JOIN SC_Data.SupplyShipmentLine l"
                  " ON l.supplyShipmentId = s.uid WHERE s.actualTimeOfArrival IS NULL AND ")
    overdue = "s.committedTimeOfArrival < ?"
    promised = "DATEDIFF('day', s.requestedTimeOfArrival, s.committedTimeOfArrival) > ?"
    po_figures = "SELECT COUNT(DISTINCT %EXACT(l.purchaseOrderId))|COUNT(*)|SUM(l.quantityShipped)"
    stock = "SELECT SUM(quantity)|COUNT(*) FROM SC_Data.ProductInventory WHERE quantity > ? AND "

    # | separates the selected columns, so a comma inside a function call is not counted as one
    queries = {
        "delivered": ("SELECT COUNT(*) FROM SC_Data.SupplyShipment WHERE actualTimeOfArrival IS NOT NULL", []),
        "bySupplier": ("SELECT supplierId|COUNT(*)|SUM(CASE WHEN DATEDIFF('second', committedTimeOfArrival,"
                       " actualTimeOfArrival) > ? THEN 1 ELSE 0 END) FROM SC_Data.SupplyShipment"
                       " WHERE actualTimeOfArrival IS NOT NULL GROUP BY supplierId", [str(TOLERANCE_SECONDS)]),
        "overdue": (po_figures + in_transit + overdue, [start]),
        "promisedLate": (po_figures + in_transit + promised, ["0"]),
        "lateLines": ("SELECT COUNT(*)" + in_transit + "(" + overdue + " OR " + promised + ")", [start, "0"]),
        "expiring": (stock + "expirationDate >= ? AND expirationDate < ?", ["0", start, end]),
        "expired": (stock + "expirationDate < ?", ["0", start]),
        "openIssues": ("SELECT COUNT(*) FROM SC_Data.Issue WHERE status IS NULL OR status <> ?", ["closed"]),
    }
    rows, ended = {}, {}
    for line in iris([sql_lines(name, sql, values) for name, (sql, values) in queries.items()], "independent SQL"):
        parts = line.split("\t")
        if parts[0] == "@@SQL":
            rows.setdefault(parts[1], []).append(parts[2:])
        elif parts[0] == "@@SQLEND":
            ended[parts[1]] = parts[2]
    failed = [name for name in queries if ended.get(name) != "100"]
    for name in failed:
        diff("sql", name, "SQLCODE 100", ended.get(name, "no answer"))
    if failed:
        return

    def expect(name, wanted):
        wanted = [str(x) for x in wanted]
        found = rows.get(name, [])
        if found != [wanted]:
            diff("sql", name, " ".join(wanted), " ".join(found[0]) if len(found) == 1 else found)

    cards, bi = data["cards"], key["bi"]
    late, expiring, lines = cards["late"], cards["expiring"], bi["latePoLines"]
    expect("delivered", [cards["onTime"]["delivered"]])
    expect("overdue", [late["overduePos"], sum(1 for x in lines if x["overdue"]), late["overdueUnits"]])
    expect("promisedLate", [late["promisedLatePos"], sum(1 for x in lines if x["promisedLate"]),
                            late["promisedLateUnits"]])
    expect("lateLines", [len(lines)])
    expect("expiring", [expiring["expiringUnits"], expiring["expiringLots"]])
    expect("expired", [expiring["expiredUnits"], expiring["expiredLots"]])
    expect("openIssues", [cards["issues"]["total"]])

    wanted = {x["supplier"]: (str(x["delivered"]), str(x["lateDelivered"])) for x in bi["supplierRanking"]}
    found = {x[0]: tuple(x[1:]) for x in rows.get("bySupplier", [])}
    for supplier in sorted(set(wanted) | set(found)):
        if wanted.get(supplier) != found.get(supplier):
            diff("sql", "bySupplier[%s]" % supplier,
                 "delivered %s late %s" % wanted[supplier] if supplier in wanted else "missing",
                 "delivered %s late %s" % found[supplier] if supplier in found else "missing")
    total = sum(int(late_count) for _, late_count in found.values())
    if total != cards["onTime"]["late"]:
        diff("sql", "late", cards["onTime"]["late"], total)


def check_auth():
    nobody = "basketrisk-no-such-user-" + secrets.token_hex(4)
    for path in ("/index.html", "/data", "/history"):
        for who, login in (("anonymous", None), ("unknownUser", (nobody, "x"))):
            status, headers, body = get(base + path, login)
            where = "%s.%s" % (path.lstrip("/"), who)
            if status != 401:
                diff("auth", where + ".status", 401, status)
            if body:
                diff("auth", where + ".body", "empty", "%d bytes" % len(body))
            challenge = headers.get("WWW-Authenticate") or ""
            if challenge.split()[:1] != ["Basic"]:
                diff("auth", where + ".WWW-Authenticate", "Basic", challenge or "none")


class PageParts(HTMLParser):
    """The heading texts and the external resources of the page."""

    HEADINGS = ("h1", "h2", "h3", "h4", "h5", "h6")

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.headings, self.external, self.open = [], [], None

    def handle_starttag(self, tag, attrs):
        names = dict(attrs)
        if tag in self.HEADINGS:
            self.open = [tag, ""]
        if (tag == "script" and "src" in names) or (tag == "link" and "href" in names):
            self.external.append("%s %s" % (tag, names.get("src") or names.get("href")))

    def handle_data(self, data):
        if self.open:
            self.open[1] += data

    def handle_endtag(self, tag):
        if self.open and tag == self.open[0]:
            self.headings.append((tag, " ".join(self.open[1].split())))
            self.open = None


def check_page():
    status, headers, body = get(base + "/index.html", user_login())
    if status != 200:
        diff("page", "status", 200, status)
        return
    if media_type(headers) != "text/html":
        diff("page", "Content-Type", "text/html", headers.get("Content-Type") or "none")
    with open("web/index.html", "rb") as fh:
        source = fh.read()
    if body != source:
        diff("page", "bytes", "web/index.html (%d bytes): install the page again" % len(source),
             "%d other bytes" % len(body))
    odd = sorted({b for b in body if not (b in (9, 10) or 32 <= b <= 126)})
    if odd:
        diff("page", "ascii", "printable ASCII, tab and newline", "bytes %s" % odd[:5])
    text = body.decode("ascii", "replace")
    found = re.search(r"https?://[^\s\"'<>)]*", text, re.IGNORECASE)
    if found:
        diff("page", "url", "no http or https address", found.group(0))
    parts = PageParts()
    parts.feed(text)
    parts.close()
    if parts.external:
        diff("page", "external", "no script src or link href", parts.external[0])
    titles = [title for _, title in parts.headings]
    for title in CARD_TITLES:
        if title not in titles:
            diff("page", "heading", title, "missing")
    has_week = ("h2", WEEK_TITLE) in parts.headings
    if has_week != (WEEK_SECTION in SECTIONS):
        diff("page", "h2 " + WEEK_TITLE, "present" if WEEK_SECTION in SECTIONS else "absent",
             "present" if has_week else "absent")


def block_states(node):
    """Every value of a "state" key anywhere in the key data."""
    if isinstance(node, dict):
        if isinstance(node.get("state"), str):
            yield node["state"]
        for value in node.values():
            yield from block_states(value)
    elif isinstance(node, list):
        for value in node:
            yield from block_states(value)


def check_openapi(key):
    try:
        with open("docs/openapi.json", encoding="utf-8") as fh:
            schemas = json.load(fh)["components"]["schemas"]
        properties = set(schemas["BriefingData"]["properties"])
        required = set(schemas["BriefingData"]["required"])
        enum = set(schemas["BlockState"]["enum"])
    except (OSError, ValueError, KeyError, TypeError) as ex:
        diff("openapi", "schemas", "BriefingData and BlockState", "%s %s" % (type(ex).__name__, ex))
        return
    wanted = set(key["data"]) - {WEEK_SECTION}
    if WEEK_SECTION in SECTIONS:
        wanted.add(WEEK_SECTION)
    for name, found in (("properties", properties), ("required", required)):
        if found != wanted:
            diff("openapi", "BriefingData." + name, ",".join(sorted(wanted)), ",".join(sorted(found)))
    for value in sorted(set(block_states(key["data"])) - enum):
        diff("openapi", "BlockState.enum", value, "missing")


# The Power BI views: key name, constant SELECT, one kind per selected column and the order of the rows
BI_VIEWS = (
    ("context", "SELECT businessToday, watching, warning FROM BasketRisk_BI.Context",
     (("businessToday", "text"), ("watching", "int"), ("warning", "int")), ()),
    ("supplierRanking", "SELECT supplier, name, overduePos, promisedLatePos, delivered, lateDelivered,"
     " onTimePct, status, chaseRank FROM BasketRisk_BI.SupplierRanking",
     (("supplier", "text"), ("name", "text"), ("overduePos", "int"), ("promisedLatePos", "int"),
      ("delivered", "int"), ("lateDelivered", "int"), ("onTimePct", "text"), ("status", "text"),
      ("chaseRank", "int")), ("chaseRank",)),
    ("latePoLines", "SELECT po, supplier, item, itemName, units, requested, committed, overdue, promisedLate"
     " FROM BasketRisk_BI.LatePOLine",
     (("po", "text"), ("supplier", "text"), ("item", "text"), ("itemName", "text"), ("units", "int"),
      ("requested", "text"), ("committed", "text"), ("overdue", "bool"), ("promisedLate", "bool")),
     ("po", "item")),
    ("supplierBaskets", "SELECT supplier, basket, basketName, lateUnits, latePos, nextDate"
     " FROM BasketRisk_BI.SupplierBasket",
     (("supplier", "text"), ("basket", "text"), ("basketName", "text"), ("lateUnits", "int"),
      ("latePos", "int"), ("nextDate", "text")), ("supplier", "basket")),
)


def view_line(name, sql, columns):
    """One ObjectScript line: every row of a constant SELECT in ODBC select mode as a JSON array, a NULL
    as null, then the SQLCODE. A statement that does not run ends with its error code, never with 100."""
    return ('set st=##class(%%SQL.Statement).%%New() set st.%%SelectMode=1 set sc=st.%%Prepare(%s) '
            'set code="prepare" if $system.Status.IsOK(sc) { set r=st.%%Execute() set code=r.%%SQLCODE '
            'if code\'<0 { while r.%%Next() { set a=[] for i=1:1:%d { set v=r.%%GetData(i) '
            'do a.%%Push(v,$select(v="":"null",1:"string")) } write !,"@@BIROW",$char(9),"%s",$char(9),'
            'a.%%ToJSON(),! } set code=r.%%SQLCODE } } write !,"@@BIEND",$char(9),"%s",$char(9),code,!'
            % (quoted(sql), len(columns), name, name))


def view_value(kind, value):
    """A view cell as the type the key uses. A value that does not fit stays text, so it differs."""
    if value is None or kind == "text":
        return value
    if kind == "bool":
        return {"1": True, "0": False}.get(value, value)
    return int(value) if re.fullmatch(r"-?[0-9]+", value) else value


def check_bi(key):
    rows, ended = {}, {}
    for line in iris([view_line(name, sql, columns) for name, sql, columns, _ in BI_VIEWS], "views"):
        parts = line.split("\t", 2)
        if parts[0] == "@@BIROW":
            rows.setdefault(parts[1], []).append(json.loads(parts[2]))
        elif parts[0] == "@@BIEND":
            ended[parts[1]] = parts[2]
    for name, _, columns, order in BI_VIEWS:
        where = "bi." + name
        if ended.get(name) != "100":
            diff("bi", where, "SQLCODE 100", ended.get(name, "no answer"))
            continue
        expected = key.get("bi", {}).get(name)
        if expected is None:
            diff("bi", where, "present in the key", "missing")
            continue
        found = [{field: view_value(kind, value) for (field, kind), value in zip(columns, row)}
                 for row in rows.get(name, [])]
        if order:
            found.sort(key=lambda row: tuple((row[field] is None, row[field]) for field in order))
        if isinstance(expected, dict):
            expected = [expected]
        for path, x, y in differences(expected, found, where):
            diff("bi", path, x, y)


def main():
    key = read_key()
    printed = precondition(key["state"])
    run_check = {
        "oracle": lambda: check_oracle(key),
        "service": lambda: check_service(key, printed),
        "rest": lambda: check_rest(key),
        "kpi": lambda: check_kpi(key),
        "sql": lambda: check_sql(key),
        "auth": check_auth,
        "page": check_page,
        "openapi": lambda: check_openapi(key),
        "bi": lambda: check_bi(key),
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
