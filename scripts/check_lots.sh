#!/usr/bin/env bash
# Compare the Lot API on the running board with the lot answer key (data/lot-expected.json), three
# ways: the service classes, REST and independent SQL (EVAL-02, D-25 to D-27). Read only: it reads
# the production context, the tables and the two GET endpoints and changes nothing.
#
#   bash scripts/check_lots.sh [--key FILE] [--base URL] [--no-auth-check]
#
#   --key FILE    the answer key (default data/lot-expected.json)
#   --base URL    the base URL of the API (default http://localhost:52773/api/SC/basketrisk/v1)
#   --no-auth-check
#                 leave out the auth step only, for a base behind the open demo proxy, which answers every
#                 visitor with the read-only account; the proxy's login rules are checked by
#                 scripts/check_demo.sh
#
#   BASKETRISK_API_USER, BASKETRISK_API_PASSWORD   the REST login; they default to the documented
#                 login of the local development container. The password is never printed.
#
# Before comparing, the running production must be in state A of the key: the same today and expiry
# window, the real issue prefix BasketRisk-humidity-, the same humidity board (complete and lastHour)
# and exactly the holding zones of the key.
#
# Checks:
#   oracle   a fresh dump of the tables gives the same key (scripts/lot_oracle.py key --check)
#   service  every case through BasketRisk.Lot.Next and .Packable: the body for status 200, the error
#            kind for any other status. Each case gets the humidity board of its state. State B cases
#            use an issue prefix under which no issue exists
#   rest     every case of state A or "any": the status and the body over HTTP
#   sql      independent SQL with bound values: the next lot, the case without a good lot, packable
#            and packableIncludingHeld of every basket case, the unknown item and the unknown basket,
#            and the persisted board row of BasketRisk.Humidity.Service against the board of state A
#   holds    the holding zones of state A, read from SC_Data.Issue without BasketRisk.Lot.Stock
#   auth     both endpoints answer 401 without credentials and for a user that does not exist. No
#            wrong password is ever sent for an existing user: repeated failures disable the account
#
# Output: CHECK-LOTS-OK cases=<key cases compared> (exit 0), or CHECK-LOTS-FAIL and one line per
# mismatch, "DIFF <case number or step> <where> <expected> <actual>" (exit 1).
# Exit 2: usage error, a key that cannot be read or has no case, or one line
# "CHECK-LOTS-PRECONDITION <reason>": the board is not in state A, or docker, IRIS or the web
# gateway could not be reached.
set -uo pipefail
cd "$(dirname "$0")/.."

KEY=data/lot-expected.json
BASE=http://localhost:52773/api/SC/basketrisk/v1
AUTH_CHECK=1

usage() { echo "usage: $0 [--key FILE] [--base URL] [--no-auth-check]" >&2; exit 2; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --key)  [ "$#" -ge 2 ] || usage; KEY="$2"; shift 2 ;;
    --no-auth-check) AUTH_CHECK=0; shift ;;
    --base) [ "$#" -ge 2 ] || usage
            [[ "$2" =~ ^https?://[^[:space:]]+$ ]] || usage
            BASE="${2%/}"; shift 2 ;;
    *) usage ;;
  esac
done
[ -f "$KEY" ] || { echo "check_lots: $KEY not found" >&2; exit 2; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

export BASKETRISK_API_USER="${BASKETRISK_API_USER:-superuser}"
export BASKETRISK_API_PASSWORD="${BASKETRISK_API_PASSWORD:-SYS}"

python3 -I - "$KEY" "$BASE" "$TMP" "$AUTH_CHECK" <<'PY'
import datetime, json, os, re, subprocess, sys, urllib.parse

key_path, base, tmp = sys.argv[1:4]
AUTH_CHECK = sys.argv[4] == "1"

REAL_PREFIX = "BasketRisk-humidity-"
NO_ISSUE_PREFIX = "BasketRisk-test-lots-none-"   # state B: no issue ever exists under it
NO_SUCH_USER = "basketrisk-no-such-user"
KINDS = {400: "badRequest", 404: "notFound", 503: "linkIncomplete"}
LEVELS = {"3": "critical", "2": "alert"}          # the severity bands of the humidity issues
MARKER = re.compile(r"^(?:[A-Za-z0-9%]+>)*(@@.*)$")

diffs = []


class Stop(Exception):
    """Nothing can be compared: exit 2."""


def short(value):
    text = value if isinstance(value, str) else json.dumps(value, ensure_ascii=False, separators=(",", ":"))
    text = " ".join(text.split()) or '""'
    return text if len(text) <= 120 else text[:117] + "..."


def diff(step, where, expected, actual):
    diffs.append("DIFF %s %s %s %s" % (step, where, short(expected), short(actual)))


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


def compare_body(n, layer, expected, text):
    try:
        actual = json.loads(text)
    except ValueError:
        diff(n, layer + ".body", "JSON", text)
        return
    for path, e, a in differences(expected, actual, "body")[:5]:
        diff(n, layer + "." + path, e, a)


def clean_text(value):
    return all(ord(c) >= 32 and not 127 <= ord(c) <= 159 for c in value)


def quoted(value):
    """An ObjectScript string literal. The caller has refused control characters."""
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


def http(path, params, login):
    """(status, body text) of one GET. login is (user, password) or None."""
    args = ["curl", "-s", "--max-time", "60", "-w", "\n%{http_code}"]
    if login:
        args += ["-u", "%s:%s" % login]
    if params is not None:
        args += ["-G"]
        for p in params:
            args += ["--data-urlencode", p]
    args += [base + path]
    p = run(args, "curl")
    if p.returncode != 0:
        raise Stop("curl could not reach %s (exit %d)" % (base, p.returncode))
    body, _, status = p.stdout.rpartition("\n")
    return int(status), body


def board_words(board):
    """(complete as 0 or 1, lastHour or "") of a board of the key."""
    return "1" if board["complete"] else "0", board["lastHour"] or ""


def packable_path(basket):
    return "/baskets/%s/packable" % urllib.parse.quote(basket, safe="")


def main():
    try:
        key = json.load(open(key_path, encoding="utf-8"))
        cases = key["cases"]
        today, window = key["today"], int(key["expiry_window_days"])
        soft = key["soft_items"]
        holds = {s: key["states"][s]["holds"] for s in ("A", "B")}
        boards = {s: key["states"][s]["board"] for s in ("A", "B")}
        for s, board in boards.items():
            if not (isinstance(board, dict) and isinstance(board.get("complete"), bool)
                    and "lastHour" in board and isinstance(board["lastHour"], (str, type(None)))):
                raise ValueError("state %s has no board with complete and lastHour" % s)
        datetime.date.fromisoformat(today)
        for c in cases:
            if c["state"] not in ("A", "B", "any") or c["endpoint"] not in ("next", "packable"):
                raise ValueError("case %r has an unknown state or endpoint" % c["n"])
            c["n"], c["expiryWindowDays"], c["status"] = int(c["n"]), int(c["expiryWindowDays"]), int(c["status"])
            c["from"] = (datetime.date.fromisoformat(c["today"])
                         + datetime.timedelta(days=c["expiryWindowDays"])).isoformat() + " 00:00:00"
    except (OSError, ValueError, KeyError, TypeError) as ex:
        raise Stop("the key %s cannot be read: %s %s" % (key_path, type(ex).__name__, ex))
    if not cases:
        raise Stop("the key %s has no case" % key_path)

    # precondition: the running production is state A of the key
    lines = iris(["do ##class(BasketRisk.Lot.Stock).PrintContext()"], "context")
    context = [x for x in lines if x.startswith("@@LOT-CONTEXT")]
    wanted = "@@LOT-CONTEXT today=%s window=%d prefix=%s" % (today, window, REAL_PREFIX)
    if context != [wanted]:
        raise Stop("the production context is %s, the key needs %s" % (short(" ".join(context)), wanted))
    board_line = [x for x in lines if x.startswith("@@LOT-BOARD ")]
    complete_a, hour_a = board_words(boards["A"])
    wanted = "@@LOT-BOARD complete=%s lastHour=%s" % (complete_a, hour_a or "-")
    if board_line != [wanted]:
        raise Stop("the humidity board is not the key's state A board: it is %s, the key needs %s"
                   % (short(" ".join(board_line)), wanted))
    held = dict(x.split(" ")[1:3] for x in lines if x.startswith("@@LOT-HOLD "))
    if held != holds["A"]:
        raise Stop("the board is not in state A: holding zones %s, the key has %s"
                   % (short(held), short(holds["A"])))

    # oracle: a fresh dump gives the same key
    dump = os.path.join(tmp, "lot-dump.tsv")
    p = run([sys.executable, "-I", "scripts/lot_oracle.py", "dump", "--out", dump], "oracle dump")
    if p.returncode != 0:
        sys.stderr.write(p.stdout[-3000:] + p.stderr[-3000:])
        raise Stop("scripts/lot_oracle.py dump failed with exit code %d" % p.returncode)
    p = run([sys.executable, "-I", "scripts/lot_oracle.py", "key", "--dump", dump,
             "--humidity-key", "data/humidity-expected.json", "--zone-key", "data/zone-expected.json",
             "--exposure", "src/BasketRisk/Humidity/Exposure.cls", "--today", today,
             "--window-days", str(window), "--check", key_path], "oracle key")
    out = p.stdout.rstrip("\n").split("\n")
    if p.returncode != 0 or out[-1] != "LOT-ORACLE-MATCH":
        first = [x for x in out if x and not x.startswith(("case=", "state A holds"))]
        diff("oracle", "key", "LOT-ORACLE-MATCH", first[0] if first else p.stderr.strip()[-120:])

    sendable = []
    for c in cases:
        if c["arg"] is not None and not clean_text(c["arg"]):
            diff(c["n"], "argument", "no control character", repr(c["arg"]))
        else:
            sendable.append(c)

    # service classes, one Print line per case in one session
    commands = []
    for c in sendable:
        prefix = NO_ISSUE_PREFIX if c["state"] == "B" else REAL_PREFIX
        cls, method = ("Next", "Print") if c["endpoint"] == "next" else ("Packable", "Print")
        complete, hour = board_words(boards["B" if c["state"] == "B" else "A"])
        commands.append('write !,"@@CASE %d",! do ##class(BasketRisk.Lot.%s).%s(%s,%s,%s,%s,%s,%s)'
                        % (c["n"], cls, method, quoted(c["arg"] or ""), quoted(c["today"]),
                           quoted(str(c["expiryWindowDays"])), quoted(prefix), quoted(complete), quoted(hour)))
    answers, current = {}, None
    for line in iris(commands, "service cases"):
        if line.startswith("@@CASE "):
            current = int(line.split(" ")[1])
        elif line.startswith(("@@LOT-NEXT ", "@@LOT-PACKABLE ")) and current is not None:
            answers[current] = line
            current = None
    for c in sendable:
        tag = "@@LOT-NEXT" if c["endpoint"] == "next" else "@@LOT-PACKABLE"
        parts = answers.get(c["n"], "").split(" ", 2)
        if len(parts) != 3 or parts[0] != tag:
            diff(c["n"], "service", tag, answers.get(c["n"], "no answer"))
            continue
        kind = "ok" if c["status"] == 200 else KINDS.get(c["status"], "internal")
        if parts[1] != kind:
            diff(c["n"], "service.kind", kind, parts[1] + " " + parts[2])
        elif kind == "ok":
            compare_body(c["n"], "service", c["body"], parts[2])

    # REST, on the running board
    login = (os.environ["BASKETRISK_API_USER"], os.environ["BASKETRISK_API_PASSWORD"])
    for c in sendable:
        if c["state"] == "B":
            continue
        if c["endpoint"] == "next":
            status, body = http("/lots/next", [] if c["arg"] is None else ["item=" + c["arg"]], login)
        else:
            status, body = http(packable_path(c["arg"] or ""), None, login)
        if status != c["status"]:
            diff(c["n"], "rest.status", c["status"], "%d %s" % (status, body))
        else:
            compare_body(c["n"], "rest", c["body"], body)

    # independent SQL: every value is bound, never part of the SQL text
    def execute(sql, *values):
        return "##class(%%SQL.Statement).%%ExecDirect(,%s,%s)" % (quoted(sql), ",".join(values))

    def figure(n, name, sql, *values):
        return ('set r=%s set v=$select(r.%%Next():r.%%GetData(1),1:"-") '
                'write !,"@@SQL",$char(9),"%d",$char(9),"%s",$char(9),'
                '$select(r.%%SQLCODE<0:"sqlcode="_r.%%SQLCODE,1:v),!' % (execute(sql, *values), n, name))

    stocked = "FROM SC_Data.ProductInventory WHERE productId = ? AND quantity > ?"
    total = "SELECT SUM(p.quantity) FROM SC_Data.ProductInventory p WHERE p.productId = ? AND p.quantity > ? AND p.expirationDate >= ?"
    unheld = (total + " AND NOT (p.productId %INLIST ? AND EXISTS (SELECT 1 FROM SC_Data.BasketRiskLotZone z"
              " WHERE z.lotId = p.uid AND z.zoneId %INLIST ?))")
    commands, expected = [], []     # expected: (case, figure name, value from the key)
    packables = []
    for c in sendable:
        n, body = c["n"], c["body"]
        arg = quoted(c["arg"] or "")
        if c["endpoint"] == "next" and c["status"] == 200:
            item, after = quoted(body["item"]), quoted(c["from"])
            if body["lot"] is not None:
                commands.append(figure(n, "uid", "SELECT TOP 1 uid " + stocked +
                                       " AND expirationDate >= ? ORDER BY expirationDate, uid", item, "0", after))
                expected.append((n, "uid", body["lot"]["uid"]))
            else:
                commands.append(figure(n, "goodLots", "SELECT COUNT(*) " + stocked +
                                       " AND expirationDate >= ?", item, "0", after))
                expected.append((n, "goodLots", "0"))
                commands.append(figure(n, "stockedLots", "SELECT COUNT(*) " + stocked, item, "0"))
                expected.append((n, "stockedLots", str(len(body["skipped"]))))
        elif c["endpoint"] == "next" and c["status"] == 404:
            commands.append(figure(n, "products", "SELECT COUNT(*) FROM SC_Data.Product WHERE uid = ?", arg))
            expected.append((n, "products", "0"))
        elif c["endpoint"] == "packable" and c["status"] == 404:
            commands.append(figure(n, "bomRows", "SELECT COUNT(*) FROM SC_Data.BOM WHERE productId = ?", arg))
            expected.append((n, "bomRows", "0"))
        elif c["endpoint"] == "packable" and c["status"] == 200:
            packables.append(c)
            after = quoted(c["from"])
            zones = holds["B" if c["state"] == "B" else "A"]
            every = execute(total, "i", "0", after)
            good = execute(unheld, "i", "0", after, "$listfromstring(%s)" % quoted(",".join(soft)),
                           "$listfromstring(%s)" % quoted(",".join(sorted(zones))))
            commands.append(
                'set b=%s while b.%%Next() { set i=b.%%GetData(1),a=%s,g=%s '
                'set av=$select(a.%%Next():+a.%%GetData(1),1:"-"),gv=$select(g.%%Next():+g.%%GetData(1),1:"-") '
                'write !,"@@SQL",$char(9),"%d",$char(9),"component",$char(9),i,$char(9),b.%%GetData(2),'
                '$char(9),$select(a.%%SQLCODE<0:"-",1:av),$char(9),$select(g.%%SQLCODE<0:"-",1:gv),! } '
                'write !,"@@SQL",$char(9),"%d",$char(9),"componentsEnd",$char(9),b.%%SQLCODE,!'
                % (execute("SELECT itemId, quantity FROM SC_Data.BOM WHERE productId = ? ORDER BY itemId",
                           quoted(body["basket"])), every, good, n, n))
            expected.append((n, "componentsEnd", "100"))

    # the persisted humidity board, read without BasketRisk.Lot.Stock
    commands.append(
        'set r=%s set v=$select(r.%%Next():$select(r.%%GetData(1)="":"-",1:r.%%GetData(1))_" "_$select(r.%%GetData(2)="":"-",1:r.%%GetData(2)),1:"none") '
        'write !,"@@SQL board ",$select(r.%%SQLCODE<0:"sqlcode="_r.%%SQLCODE,1:v),!'
        % execute("SELECT Complete, LastHour FROM BasketRisk_Humidity.BoardState WHERE ConfigName = ?",
                  quoted("BasketRisk.Humidity.Service")))

    # holds of state A, read without BasketRisk.Lot.Stock
    commands.append(
        'set z=##class(%%SQL.Statement).%%ExecDirect(,"SELECT uid FROM SC_Data.BasketRiskZone WHERE uid IS NOT NULL ORDER BY uid") '
        'while z.%%Next() { set id=z.%%GetData(1),r=%s '
        'set v=$select(r.%%Next():$select(r.%%GetData(1)="":"-",1:r.%%GetData(1))_" "_$select(r.%%GetData(2)="":"-",1:r.%%GetData(2)),1:"none") '
        'write !,"@@SQL holds ",id," ",$select(r.%%SQLCODE<0:"sqlcode="_r.%%SQLCODE,1:v),! } '
        'write !,"@@SQL holds-end ",z.%%SQLCODE,!'
        % execute("SELECT status, severity FROM SC_Data.Issue WHERE uid = ?", quoted(REAL_PREFIX) + "_id"))

    figures, components, rows, zones_end, board_row = {}, {}, {}, None, []
    for line in iris(commands, "independent SQL"):
        if line.startswith("@@SQL\t"):
            parts = line.split("\t")
            if parts[2] == "component":
                components.setdefault(int(parts[1]), []).append(parts[3:7])
            else:
                figures[(int(parts[1]), parts[2])] = parts[3]
        elif line.startswith("@@SQL board "):
            board_row = line.split(" ")[2:]
        elif line.startswith("@@SQL holds "):
            parts = line.split(" ")
            rows[parts[2]] = parts[3:]
        elif line.startswith("@@SQL holds-end "):
            zones_end = line.split(" ")[2]

    for n, name, value in expected:
        if figures.get((n, name)) != value:
            diff(n, "sql." + name, value, figures.get((n, name), "no answer"))
    for c in packables:
        n, parts = c["n"], components.get(c["n"], [])
        try:
            if not parts:
                raise ValueError("no bill of materials row")
            counts = {"packableIncludingHeld": min(int(every) // int(per) for _, per, every, _ in parts),
                      "packable": min(int(good) // int(per) for _, per, _, good in parts)}
        except (ValueError, ZeroDivisionError):
            diff(n, "sql.components", "numbers", parts or "no answer")
            continue
        for name, value in counts.items():
            if value != c["body"][name]:
                diff(n, "sql." + name, c["body"][name], value)

    if len(board_row) != 2:
        diff("board", "row", "%s %s" % (complete_a, hour_a or "-"), " ".join(board_row) or "no answer")
    else:
        for name, value, found in zip(("complete", "lastHour"), (complete_a, hour_a or "-"), board_row):
            if found != value:
                diff("board", name, value, found)

    holding = {}
    for zone, found in rows.items():
        if found == ["none"] or found[0] == "closed":
            continue
        holding[zone] = LEVELS.get(found[-1], "severity=" + found[-1]) if len(found) == 2 else " ".join(found)
    if zones_end != "100":
        diff("holds", "zones", "SQLCODE 100", zones_end or "no answer")
    for zone in sorted(set(holding) | set(holds["A"])):
        if holding.get(zone) != holds["A"].get(zone):
            diff("holds", zone, holds["A"].get(zone, "none"), holding.get(zone, "none"))

    # authentication: anonymous and an unknown user
    routes = (("next", "/lots/next", ["item=PART001"]), ("packable", packable_path("PROD002"), None))
    for name, path, params in routes if AUTH_CHECK else ():
        for who, credentials in (("anonymous", None), ("unknownUser", (NO_SUCH_USER, "x"))):
            status, _ = http(path, params, credentials)
            if status != 401:
                diff("auth", "%s.%s" % (name, who), 401, status)

    if diffs:
        print("CHECK-LOTS-FAIL")
        for line in diffs:
            print(line)
        return 1
    print("CHECK-LOTS-OK cases=%d" % len(cases))
    return 0


try:
    sys.exit(main())
except Stop as ex:
    print("CHECK-LOTS-PRECONDITION %s" % " ".join(str(ex).split()))
    sys.exit(2)
except Exception as ex:
    print("CHECK-LOTS-PRECONDITION unexpected %s: %s" % (type(ex).__name__, " ".join(str(ex).split())))
    sys.exit(2)
PY
exit $?
