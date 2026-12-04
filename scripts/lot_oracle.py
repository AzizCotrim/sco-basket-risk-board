#!/usr/bin/env python3
"""Independent oracle for the Lot API (plan 04-04, decision D-25).

It writes the answer key data/lot-expected.json BEFORE any IRIS lot code exists and shares no code
with the IRIS classes. `dump` reads five tables raw (constant SELECTs, no filter); `key` does every
join, classification and count in Python. The key is never edited to match IRIS output.

Rules (04-CONTEXT):
  D-01  with today T and window W: expired = expirationDate before T 00:00:00; expiringSoon = not
        expired and before T+W 00:00:00; a lot expiring on day W is good
  D-02  only lots with quantity above 0 count; a zero-quantity lot appears in no list
  D-03  FEFO = (expirationDate, uid)
  D-06  humidity holds only soft lots; the soft items are read from their single source, Parameter
        SOFTPRODUCTS of BasketRisk.Humidity.Exposure
  D-08  next does not skip a held lot: it returns it with zoneIssue
  D-09  zoneIssue is set only for soft items
  D-10  a soft lot with stock and no zone link answers 503; stock is never judged without its zone
  D-11  packable: good stock is taken across several lots in FEFO order
  D-12  per component: quantity per basket, good stock, maximum baskets, used and excluded lots;
        limitingComponents lists every component tied at the minimum
  D-13  every excluded lot with stock has one reason: expired, expiringSoon or humidityIssue
  D-14  each basket is computed alone against all good stock
  D-15  packableIncludingHeld also counts the lots held only by humidity, which heldLots lists
  D-16  summary is one English sentence
  D-17  next returns the lot with days to expiry, zone and zoneIssue, and the skipped lots
  D-18  a known item without a good lot answers 200 with lot null, a reason and the skipped lots
  D-19  400 without an item; 404 for an unknown item or a basket without bill of materials
  D-26  state A holds come from the humidity answer key, run today 2026-12-11 until
        2026-11-26T17:00, final entries; state B has no hold
  D-27  the 13 approved queries (CASES)
  D-35  a zone holds when its issue exists with any status other than closed, an empty one included
  D-36  usedLots are only the lots consumed by the packable baskets, none when packable is 0
  D-37  a known item is a bill of materials component with a product record
  D-38  both answers expose the humidity board; it is complete only when the replay reached its stop
        hour with no action pending (live mode: the last sample evaluated with nothing pending)
  D-39  humidityBoard {complete, lastHour} follows expiryWindowDays in every 200 body; lastHour is
        the last evaluated hour, null when nothing was ever evaluated; no error body has it
  D-40  with an incomplete board the packable summary also ends with BOARD_WARNING, after one space

The response contract (key names, order and error bodies) is fixed in
.planning/phases/04-lot-api/04-04-PLAN.md, <interfaces>, and the board field in 04-09-PLAN.md.
The board of the key is the finished state A humidity run, for state B too. Every lot link in the
dump must equal data/zone-expected.json, else the oracle stops.

Usage:
  python3 -I scripts/lot_oracle.py dump --out build/lot-dump.tsv
  python3 -I scripts/lot_oracle.py key --dump build/lot-dump.tsv \\
      --humidity-key data/humidity-expected.json --zone-key data/zone-expected.json \\
      --exposure src/BasketRisk/Humidity/Exposure.cls --today 2026-12-11 --window-days 21 \\
      (--out data/lot-expected.json | --check data/lot-expected.json)

Stdlib only.
"""
import argparse
import datetime
import hashlib
import importlib.util
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GENERATED_BY = "scripts/lot_oracle.py"

# Dump tag -> (number of fields, constant SELECT). Raw rows: no parameter and no filter.
TABLES = {
    "LOT": (4, "SELECT uid, productId, quantity, expirationDate FROM SC_Data.ProductInventory ORDER BY uid"),
    "PRODUCT": (2, "SELECT uid, name FROM SC_Data.Product ORDER BY uid"),
    "BOM": (3, "SELECT productId, itemId, quantity FROM SC_Data.BOM ORDER BY productId, itemId"),
    "LINK": (2, "SELECT lotId, zoneId FROM SC_Data.BasketRiskLotZone ORDER BY lotId"),
    "ZONE": (1, "SELECT uid FROM SC_Data.BasketRiskZone ORDER BY uid"),
}

# A terminal prompt such as "SC>" may sit in front of an output line.
DUMP_LINE = re.compile(r"^(?:[A-Za-z0-9%]+>)*(@@(?:LOT|PRODUCT|BOM|LINK|ZONE|DONE)\t.*)$")
TIMESTAMP = re.compile(r"^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}(\.\d+)?$")

# D-26: the demo board of state A is one run of the humidity answer key.
STATE_A_TODAY = "2026-12-11"
STATE_A_UNTIL = "2026-11-26T17:00"

# D-40: the author's text, appended to the packable summary while the humidity board is incomplete.
BOARD_WARNING = "(humidity board incomplete: check again before shipping)"

BAD_ITEM = (400, "badRequest", "query parameter item is required")
UNKNOWN_ITEM = (404, "notFound", "item is not a basket component with a product record")
UNKNOWN_BASKET = (404, "notFound", "basket has no bill of materials")
LINK_INCOMPLETE = (503, "linkIncomplete", "a soft lot with stock has no zone link: run scripts/setup_zones.sh")
# A longer item or basket id is unknown before any lookup.
MAX_ID_LENGTH = 128

# The queries of the key (D-27): (n, state, endpoint, argument, own today or None for --today).
CASES = [
    (1, "A", "next", "PART001", None),
    (2, "A", "next", "PART004", None),
    (3, "A", "next", "PART002", None),
    (4, "A", "next", "PART016", None),
    (5, "B", "next", "PART002", "2030-01-01"),
    (6, "any", "next", "PART001' OR '1'='1", None),
    (7, "any", "next", None, None),
    (8, "A", "packable", "PROD002", None),
    (9, "B", "packable", "PROD002", None),
    (10, "A", "packable", "PROD003", None),
    (11, "A", "packable", "PROD005", None),
    (12, "A", "packable", "PROD008", None),
    (13, "any", "packable", "PROD999", None),
]


def stop(message):
    raise SystemExit("lot_oracle: " + message)


def load_module(name):
    path = Path(__file__).with_name(name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def dump_statement(tag):
    """One ObjectScript line that prints every row of a table and then the final SQLCODE."""
    fields, select = TABLES[tag]
    row = ",$char(9),".join("r.%%GetData(%d)" % n for n in range(1, fields + 1))
    return ('set s=##class(%%SQL.Statement).%%New(1),sc=s.%%Prepare("%s"),r=s.%%Execute() '
            'while r.%%Next() { write !,"@@%s",$char(9),%s } '
            'write !,"@@DONE",$char(9),"%s",$char(9),r.%%SQLCODE,!' % (select, tag, row, tag))


def dump(out_path):
    p = subprocess.run(["bash", "scripts/iris.sh"] + [dump_statement(tag) for tag in TABLES],
                       cwd=ROOT, capture_output=True, text=True)
    if p.returncode != 0:
        sys.stderr.write(p.stdout[-4000:] + p.stderr)
        stop("scripts/iris.sh failed with exit code %d" % p.returncode)
    rows, counts, done = [], dict.fromkeys(TABLES, 0), {}
    for text in p.stdout.split("\n"):
        m = DUMP_LINE.match(text.rstrip("\r"))
        if not m:
            continue
        parts = m.group(1).split("\t")
        if parts[0] == "@@DONE":
            done[parts[1]] = parts[2]
            continue
        counts[parts[0][2:]] += 1
        rows.append(m.group(1))
    for tag in TABLES:
        if done.get(tag) != "100":
            stop("the %s query did not finish (SQLCODE %s)" % (tag, done.get(tag, "missing")))
        if not counts[tag]:
            stop("the %s query returned no row" % tag)
    target = Path(out_path)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text("\n".join(rows) + "\n", encoding="utf-8")
    print("LOT-DUMP %s out=%s" % (" ".join("%s=%d" % (t, counts[t]) for t in TABLES), out_path))
    return 0


def read_dump(path):
    """Rows of the dump by tag, each a list of fields; every tag needs rows of the right width."""
    rows = {tag: [] for tag in TABLES}
    with open(path, encoding="utf-8") as fh:
        for number, text in enumerate(fh.read().split("\n"), 1):
            if not text:
                continue
            parts = text.split("\t")
            tag = parts[0][2:] if parts[0].startswith("@@") else ""
            if tag not in TABLES:
                stop("%s line %d: unknown row %r" % (path, number, parts[0]))
            if len(parts) - 1 != TABLES[tag][0]:
                stop("%s line %d: a %s row has %d fields, expected %d"
                     % (path, number, tag, len(parts) - 1, TABLES[tag][0]))
            rows[tag].append(parts[1:])
    for tag in TABLES:
        if not rows[tag]:
            stop("%s has no %s row" % (path, tag))
    return rows


def number(text, what):
    try:
        value = float(text)
    except ValueError:
        stop("%s: %r is not a number" % (what, text))
    return int(value) if value.is_integer() else value


def unique(pairs, what):
    table = {}
    for key, value in pairs:
        if key in table:
            stop("%s %s appears twice in the dump" % (what, key))
        table[key] = value
    return table


def sql_key(text):
    """How SQL equality compares stored text: case and trailing blanks ignored, leading blanks kept."""
    return text.rstrip(" ").upper()


def make_data(rows, soft):
    """The dump rows as the lookups the rules need."""
    lots = unique(((uid, {"uid": uid, "item": item, "quantity": number(quantity, "lot %s quantity" % uid),
                          "expires": expires})
                   for uid, item, quantity, expires in rows["LOT"]), "lot")
    bom = unique((((basket, item), number(quantity, "bill of materials %s/%s quantity" % (basket, item)))
                  for basket, item, quantity in rows["BOM"]), "bill of materials row")
    for (basket, item), quantity in bom.items():
        if not isinstance(quantity, int) or quantity <= 0:
            stop("bill of materials %s/%s: quantity %r is not a positive whole number"
                 % (basket, item, quantity))
    return {
        "lots": list(lots.values()),
        "products": unique(((sql_key(uid), name) for uid, name in rows["PRODUCT"]), "product"),
        "bom": [(basket, item, quantity) for (basket, item), quantity in bom.items()],
        "links": unique(((lot, zone) for lot, zone in rows["LINK"]), "lot link of"),
        "zones": {uid for uid, in rows["ZONE"]},
        "soft": set(soft),
    }


def classify(expires, today, window):
    """(reason, days to expiry) of a lot by its expiry alone (D-01): days compares date parts."""
    if not TIMESTAMP.match(expires):
        stop("expirationDate %r is not a timestamp, the lot cannot be classified" % expires)
    days = (datetime.date.fromisoformat(expires[:10]) - datetime.date.fromisoformat(today)).days
    if days < 0:
        return "expired", days
    if days < window:
        return "expiringSoon", days
    return "good", days


def holds_from(final):
    """Zone -> issue level for every zone whose issue exists and is not closed (D-35)."""
    return {e["zone"]: e["issue_level"] for e in final if e["status"] not in ("closed", "none")}


def item_lots(item, data):
    """The lots of an item with quantity above 0 (D-02), in FEFO order (D-03)."""
    return sorted((x for x in data["lots"] if sql_key(x["item"]) == sql_key(item) and x["quantity"] > 0),
                  key=lambda x: (x["expires"], x["uid"]))


def find_id(text, stored):
    """The stored id equal to the text as SQL compares them, or None."""
    if len(text) > MAX_ID_LENGTH:
        return None
    return next((x for x in stored if sql_key(x) == sql_key(text)), None)


def resolve_item(text, data):
    """The stored id of a known item, a bill of materials component with a product record (D-37)."""
    return find_id(text, (item for _, item, _ in data["bom"] if sql_key(item) in data["products"]))


def resolve_basket(text, data):
    """The stored id of a basket, a product with at least one bill of materials row (D-19)."""
    return find_id(text, (basket for basket, _, _ in data["bom"]))


def product_name(uid, data):
    return data["products"].get(sql_key(uid)) or None


def unlinked_soft_lots(data):
    """Soft lots with stock that no link places in a known zone (D-10), whatever the query asks."""
    soft = {sql_key(x) for x in data["soft"]}
    return sorted(x["uid"] for x in data["lots"]
                  if sql_key(x["item"]) in soft and x["quantity"] > 0
                  and data["links"].get(x["uid"]) not in data["zones"])


def error(problem):
    status, code, message = problem
    return status, {"error": code, "message": message}


def board_body(board):
    """The humidityBoard field of a 200 body (D-39)."""
    return {"complete": board["complete"], "lastHour": board["lastHour"]}


def next_result(item_text, today, window, holds, board, data):
    """(status, body) of GET /lots/next for one item."""
    if item_text is None or not item_text.strip():
        return error(BAD_ITEM)
    item = resolve_item(item_text, data)
    if item is None:
        return error(UNKNOWN_ITEM)
    if unlinked_soft_lots(data):
        return error(LINK_INCOMPLETE)
    name = product_name(item, data)
    lots = item_lots(item, data)
    chosen, skipped = None, []
    for x in lots:
        reason, days = classify(x["expires"], today, window)
        zone = data["links"].get(x["uid"])
        if reason != "good":
            skipped.append({"uid": x["uid"], "quantity": x["quantity"], "expirationDate": x["expires"],
                            "daysToExpiry": days, "zone": zone, "reason": reason})
        elif chosen is None:
            held = item in data["soft"] and zone in holds
            chosen = {"uid": x["uid"], "item": item, "name": name, "quantity": x["quantity"],
                      "expirationDate": x["expires"], "daysToExpiry": days, "zone": zone,
                      "zoneIssue": {"zone": zone, "level": holds[zone]} if held else None}
    none_reason = "noGoodLot" if lots else "noStock"
    return 200, {"item": item, "name": name, "today": today, "expiryWindowDays": window,
                 "humidityBoard": board_body(board), "lot": chosen,
                 "reason": None if chosen else none_reason, "skipped": skipped}


def component_result(item, per_basket, today, window, holds, data):
    """One component of a basket before the basket count is known, with its good lots in FEFO order."""
    good, excluded = [], []
    for x in item_lots(item, data):
        reason, days = classify(x["expires"], today, window)
        zone = data["links"].get(x["uid"])
        if reason == "good" and item in data["soft"] and zone in holds:
            reason = "humidityIssue"
        if reason == "good":
            good.append((x, zone))
        else:
            excluded.append({"uid": x["uid"], "quantity": x["quantity"], "expirationDate": x["expires"],
                             "daysToExpiry": days, "zone": zone, "reason": reason,
                             "zoneIssue": {"zone": zone, "level": holds[zone]}
                             if reason == "humidityIssue" else None})
    good_stock = sum(x["quantity"] for x, _ in good)
    held_stock = sum(x["quantity"] for x in excluded if x["reason"] == "humidityIssue")
    body = {"item": item, "name": product_name(item, data), "quantityPerBasket": per_basket,
            "goodStock": good_stock, "heldStock": held_stock, "maxBaskets": int(good_stock // per_basket),
            "usedLots": [], "excludedLots": excluded}
    return body, good


def take(good, needed):
    """The good lots consumed, in FEFO order, to reach the needed quantity; the last one partly."""
    used = []
    for x, zone in good:
        if needed <= 0:
            break
        taken = min(x["quantity"], needed)
        used.append({"uid": x["uid"], "quantityTaken": taken, "expirationDate": x["expires"], "zone": zone})
        needed -= taken
    return used


def packable_result(basket_text, today, window, holds, board, data):
    """(status, body) of GET /baskets/{id}/packable for one basket."""
    basket = None if basket_text is None else resolve_basket(basket_text, data)
    if basket is None:
        return error(UNKNOWN_BASKET)
    if unlinked_soft_lots(data):
        return error(LINK_INCOMPLETE)
    wanted = sorted((item, quantity) for parent, item, quantity in data["bom"] if parent == basket)
    parts = [component_result(item, quantity, today, window, holds, data) for item, quantity in wanted]
    components = [body for body, _ in parts]
    packable = min(c["maxBaskets"] for c in components)
    with_held = min(int((c["goodStock"] + c["heldStock"]) // c["quantityPerBasket"]) for c in components)
    for body, good in parts:
        body["usedLots"] = take(good, packable * body["quantityPerBasket"])
    limiting = [c["item"] for c in components if c["maxBaskets"] == packable]
    held = [{"uid": x["uid"], "item": c["item"], "quantity": x["quantity"],
             "expirationDate": x["expirationDate"], "zone": x["zone"], "level": x["zoneIssue"]["level"]}
            for c in components for x in c["excludedLots"] if x["reason"] == "humidityIssue"]
    summary = "%s: %d packable today, limited by %s" % (basket, packable, ", ".join(limiting))
    if with_held > packable:
        zones = list(dict.fromkeys(x["zone"] for x in held))
        summary += "; %d if lots held in %s are cleared" % (with_held, "/".join(zones))
    if not board["complete"]:
        summary += " " + BOARD_WARNING
    return 200, {"basket": basket, "name": product_name(basket, data), "today": today,
                 "expiryWindowDays": window, "humidityBoard": board_body(board),
                 "packable": packable, "packableIncludingHeld": with_held,
                 "limitingComponents": limiting, "summary": summary, "components": components,
                 "heldLots": held}


def read_json(path):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def check_links(rows, zone_key_path):
    """The dumped lot to zone link must equal the zone answer key, lot by lot."""
    dumped = unique(((lot, zone) for lot, zone in rows["LINK"]), "lot link of")
    expected = {x["uid"]: x["zone"] for x in read_json(zone_key_path)["lot_zones"]["lots"]}
    for uid in sorted(set(dumped) | set(expected)):
        if dumped.get(uid) != expected.get(uid):
            stop("lot %s: the dump links it to %s, %s to %s"
                 % (uid, dumped.get(uid, "no zone"), zone_key_path, expected.get(uid, "no zone")))


def state_a_holds(humidity_key_path):
    runs = [r for r in read_json(humidity_key_path)["runs"]
            if r["today"] == STATE_A_TODAY and r["until"] == STATE_A_UNTIL]
    if len(runs) != 1:
        stop("%s: expected one run today=%s until=%s, found %d"
             % (humidity_key_path, STATE_A_TODAY, STATE_A_UNTIL, len(runs)))
    return holds_from(runs[0]["final"])


def state_board():
    """The board once the state A humidity run has finished (D-38, D-39)."""
    return {"complete": True, "lastHour": STATE_A_UNTIL}


def build(a):
    rows = read_dump(a.dump)
    check_links(rows, a.zone_key)
    soft = load_module("zone_oracle").read_soft_items(a.exposure)
    data = make_data(rows, soft)
    if unlinked_soft_lots(data):
        stop("soft lots with stock without a zone link: %s" % ", ".join(unlinked_soft_lots(data)))
    try:
        datetime.date.fromisoformat(a.today)
    except ValueError:
        stop("--today %r is not a date (yyyy-mm-dd)" % a.today)
    if a.window_days < 1:
        stop("--window-days %d is not a positive number of days" % a.window_days)
    holds = {"A": state_a_holds(a.humidity_key), "B": {}}
    # State B is "no open issue" (D-26): the same finished board with every issue closed.
    boards = {"A": state_board(), "B": state_board()}
    queries = {"next": next_result, "packable": packable_result}
    cases = []
    for n, state, endpoint, arg, own_today in CASES:
        today = own_today or a.today
        # D-27: a case of state "any" is asked over REST on the running board, which is state A.
        board_state = "B" if state == "B" else "A"
        status, body = queries[endpoint](arg, today, a.window_days, holds[board_state], boards[board_state],
                                         data)
        cases.append({"n": n, "state": state, "endpoint": endpoint, "arg": arg, "today": today,
                      "expiryWindowDays": a.window_days, "status": status, "body": body})
    return {
        "generated_by": GENERATED_BY,
        "dump": {tag: len(rows[tag]) for tag in TABLES},
        "inputs": {
            "dump_sha256": sha256(a.dump),
            "humidity_key_sha256": sha256(a.humidity_key),
            "zone_key_sha256": sha256(a.zone_key),
            "humidity_run": {"today": STATE_A_TODAY, "until": STATE_A_UNTIL},
        },
        "soft_items": soft,
        "today": a.today,
        "expiry_window_days": a.window_days,
        "states": {
            "A": {"source": "humidity answer key, run today %s until %s, final entries"
                            % (STATE_A_TODAY, STATE_A_UNTIL), "holds": holds["A"], "board": boards["A"]},
            "B": {"source": "no open humidity issue", "holds": holds["B"], "board": boards["B"]},
        },
        "cases": cases,
    }


def figure(case):
    """The headline figure of a case, for the console."""
    body = case["body"]
    if case["status"] != 200:
        return body["message"]
    if case["endpoint"] == "packable":
        return body["summary"]
    lot = body["lot"]
    if lot is None:
        return "lot null, %s, %d skipped" % (body["reason"], len(body["skipped"]))
    return "lot %s %s qty %s days %d %s%s, %d skipped" % (
        lot["uid"][:8], lot["expirationDate"][:10], lot["quantity"], lot["daysToExpiry"], lot["zone"],
        " held " + lot["zoneIssue"]["level"] if lot["zoneIssue"] else "", len(body["skipped"]))


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = p.add_subparsers(dest="command", required=True)
    d = sub.add_parser("dump", help="write the raw rows of the five tables through scripts/iris.sh")
    d.add_argument("--out", required=True, help="dump file, for example build/lot-dump.tsv")
    k = sub.add_parser("key", help="derive the answer key from a dump")
    k.add_argument("--dump", required=True, help="file written by the dump command")
    k.add_argument("--humidity-key", required=True, dest="humidity_key", help="data/humidity-expected.json")
    k.add_argument("--zone-key", required=True, dest="zone_key", help="data/zone-expected.json")
    k.add_argument("--exposure", required=True, help="Exposure.cls, the source of the soft items")
    k.add_argument("--today", required=True, metavar="YYYY-MM-DD")
    k.add_argument("--window-days", type=int, required=True, dest="window_days",
                   help="expiry window in days (D-01)")
    g = k.add_mutually_exclusive_group(required=True)
    g.add_argument("--out", help="write the answer key here")
    g.add_argument("--check", help="recompute and compare with this answer key")
    a = p.parse_args(argv)
    if a.command == "dump":
        return dump(a.out)

    key = build(a)
    print("state A holds %s" % (" ".join("%s=%s" % kv for kv in sorted(key["states"]["A"]["holds"].items()))
                                or "none"))
    for c in key["cases"]:
        print("case=%d state=%s endpoint=%s arg=%r today=%s status=%d: %s"
              % (c["n"], c["state"], c["endpoint"], c["arg"], c["today"], c["status"], figure(c)))

    if a.out:
        with open(a.out, "w", encoding="utf-8") as fh:
            json.dump(key, fh, indent=1, ensure_ascii=False)
            fh.write("\n")
        print("wrote %s" % a.out)
        return 0

    diffs = []
    load_module("humidity_oracle").compare(read_json(a.check), key, "key", diffs)
    if diffs:
        for line in diffs:
            print(line)
        return 1
    print("LOT-ORACLE-MATCH")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
