#!/usr/bin/env python3
"""Independent oracle for the Monday briefing (plan 05-01, decision D-35).

It writes the answer key data/briefing-expected.json BEFORE any BasketRisk.Briefing class exists and
shares no code with the IRIS classes. `dump` reads the raw rows of the briefing tables (constant
SELECTs, no filter); `key` does every join, classification and count in Python. The key is never
edited, and never regenerated to match IRIS output: a difference is a code finding. It reuses only the
sibling oracle scripts/lot_oracle.py (lot table dump, classify, packable_result, the state A holds and
board), which is itself independent of IRIS.

Rules (05-CONTEXT):
  D-01  late supply is computed on supplier shipments still in transit (no actualTimeOfArrival)
  D-02  overdue = committed arrival day before today; promised late = committed day after the
        requested day; the day itself is neither
  D-03  the card counts distinct purchase orders, with the units of their lines below
  D-04  a shipment that is both counts in both numbers; bothPos says how many POs are in both
  D-05  on time is judged on delivered shipments: late = delivered more than 8 hours (28800 seconds)
        after the committed time
  D-06  all delivered history
  D-07  author's thresholds on the late share: watching 35, warning 40
  D-10  card headline: overall on time share plus the worst supplier (every supplier tied at the
        lowest exact share)
  D-11  expiring share = expiring units over all units in stock; expired units sit beside it, not in it
  D-12  expiring and expired lots are counted; one table per item, most expiring units first
  D-13  open issues = every issue whose status is not closed, humidity or other
  D-19  humidity issue -> baskets with a lot held in its zone, units held, most units first
  D-26  supplier table: most overdue POs, then most promised late, then supplier id
  D-32  the Power BI views carry the same rules; the bi section holds their expected rows
  D-35  this oracle: stdlib, raw dump, JSON committed before the code it judges
  D-40  units held = the Phase 4 heldStock of the basket in that zone
  D-41  late units of a basket count each line once, even when it is both overdue and promised late
  D-43  every list has a fixed order whose last key is the stored id
  D-44  Power BI next date = earliest committed day, today or later, of an in-transit shipment of the
        supplier that carries a component of the basket; "none" if there is none
  D-45  Power BI on time uses the same 8 hour tolerance and the D-07 colours
  D-48  status compares the exact late share with a strict greater-than: warning above 40, watching
        above 35
  D-50  a supplier with shipments but none delivered makes the on time card and column unavailable

Part 2 (plan 05-05): baskets, views and thisWeek.
  D-14  every basket is counted on its own against all good stock (lot_oracle.packable_result)
  D-17  late POs and units, and expiring units, of the components of a basket
  D-18  suppliers of a basket: those of any supply shipment carrying a component, worst exact share first
  D-21  store orders at risk: status OPEN, requested before today plus the order window, overdue included
  D-22  default order: fewest packable today, then most store orders at risk, then basket id
  D-24  four server sentences, in the order packable, supplier, expiring, issues; no recommended action
  D-46  (b) default order falls back to the basket id when packable or orders is unavailable;
        (c) the packable sentence names the zones to clear

The data contract (key names and order) is fixed in .planning/phases/05-monday-briefing/05-01-PLAN.md,
<interfaces>. Untrustworthy rows (an in-transit shipment without its times, a line or a purchase order,
a shipment of an unknown supplier, a humidity issue that differs from state A) stop the oracle with a
message; they are never counted as zero.

Usage:
  python3 -I scripts/briefing_oracle.py dump --out build/briefing-dump.tsv
  python3 -I scripts/briefing_oracle.py key --dump build/briefing-dump.tsv \\
      --humidity-key data/humidity-expected.json --zone-key data/zone-expected.json \\
      --exposure src/BasketRisk/Humidity/Exposure.cls --today 2026-12-11 --window-days 21 \\
      --order-window-days 7 (--out data/briefing-expected.json | --check data/briefing-expected.json)

Stdlib only.
"""
import argparse
import datetime
import hashlib
import importlib.util
import json
import os
import re
import subprocess
import sys
from decimal import Decimal, ROUND_HALF_UP
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GENERATED_BY = "scripts/briefing_oracle.py"
CONTRACT = 1

# D-07: the author's thresholds on the late share, in percent.
WATCHING = 35
WARNING = 40
KPI_NAME = "BasketRiskSupplierLate"
# D-05: a delivery is late when it arrives more than 8 hours after the committed time.
TOLERANCE_SECONDS = 28800
# The issue uid of a humidity zone is this prefix followed by the zone id (BasketRisk.Issue.Operation).
UID_PREFIX = "BasketRisk-humidity-"
# The fixed fix line of an unavailable on time block (UI-SPEC "Fix lines"), sent as it is.
FIX_KPI = ("Run scripts/setup_briefing.sh to create the supplier KPI and build the cube, "
           "then press Refresh briefing.")
# Humidity severity -> level: the oracle reads the severity, the service reads the issueData level first.
SEVERITY_LEVELS = {3: "critical", 2: "alert"}


def stop(message):
    raise SystemExit("briefing_oracle: " + message)


def load_module(name):
    path = Path(__file__).with_name(name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


lot_oracle = load_module("lot_oracle")

# Dump tag -> (number of fields, constant SELECT). Raw rows: no parameter and no filter. The lot tables
# come from the lot oracle; the rest are the tables of the briefing.
TABLES = dict(lot_oracle.TABLES)
TABLES.update({
    "SHIP": (5, "SELECT uid, supplierId, committedTimeOfArrival, requestedTimeOfArrival, actualTimeOfArrival "
                "FROM SC_Data.SupplyShipment ORDER BY uid"),
    "SHIPLINE": (4, "SELECT supplyShipmentId, productId, purchaseOrderId, quantityShipped "
                    "FROM SC_Data.SupplyShipmentLine ORDER BY supplyShipmentId, productId, purchaseOrderId, quantityShipped"),
    "SUPPLIER": (2, "SELECT uid, name FROM SC_Data.Supplier ORDER BY uid"),
    "ORDER": (4, "SELECT uid, customerId, requestedDeliveryDate, orderStatus FROM SC_Data.SalesOrder "
                 "ORDER BY uid"),
    "ORDERLINE": (2, "SELECT salesOrderId, productId FROM SC_Data.SalesOrderLine ORDER BY salesOrderId, productId"),
    "CUSTOMER": (2, "SELECT uid, name FROM SC_Data.Customer ORDER BY uid"),
    "ISSUE": (4, "SELECT uid, status, severity, description FROM SC_Data.Issue ORDER BY uid"),
})
# The issue text may hold a tab or a line break: the dump turns them into spaces, field by field.
TRANSLATED = {"ISSUE"}
# An open issue list can be empty; every other table must give rows in the live dump.
MAY_BE_EMPTY = {"ISSUE"}

# A terminal prompt such as "SC>" may sit in front of an output line.
DUMP_LINE = re.compile(r"^(?:[A-Za-z0-9%]+>)*(@@(?:" + "|".join(TABLES) + r"|DONE)\t.*)$")
TIMESTAMP = re.compile(r"^(\d{4}-\d{2}-\d{2}) (\d{2}:\d{2}:\d{2})(?:\.(\d+))?$")

WEEKDAYS = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


def dump_statement(tag):
    """One ObjectScript line that prints every row of a table and then the final SQLCODE."""
    fields, select = TABLES[tag]
    columns = []
    for n in range(1, fields + 1):
        value = "r.%GetData(" + str(n) + ")"
        if tag in TRANSLATED:
            value = '$translate(' + value + ',$char(9,10,13),"   ")'
        columns.append(value)
    return ('set s=##class(%SQL.Statement).%New(1),sc=s.%Prepare("' + select + '"),r=s.%Execute() '
            'while r.%Next() { write !,"@@' + tag + '",$char(9),' + ",$char(9),".join(columns) + ' } '
            'write !,"@@DONE",$char(9),"' + tag + '",$char(9),r.%SQLCODE,!')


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
        if not counts[tag] and tag not in MAY_BE_EMPTY:
            stop("the %s query returned no row" % tag)
    target = Path(out_path)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text("\n".join(rows) + "\n", encoding="utf-8")
    print("BRIEFING-DUMP %s out=%s" % (" ".join("%s=%d" % (t, counts[t]) for t in TABLES), out_path))
    return 0


def read_dump(path):
    """Rows of the dump by tag, each a list of fields. A table may be empty here: the rules answer
    noData for it, and only the live dump refuses an empty table."""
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
    return rows


# ---------------------------------------------------------------------------------------------------
# The model: the dump rows as the lookups the rules need, with every untrustworthy row refused.

def parse_time(text, what):
    """A timestamp 'yyyy-mm-dd hh:mm:ss[.f]' as a datetime; anything else stops (never a default)."""
    m = TIMESTAMP.match(text or "")
    if not m:
        stop("%s: %r is not a timestamp (yyyy-mm-dd hh:mm:ss)" % (what, text))
    try:
        value = datetime.datetime.strptime(m.group(1) + " " + m.group(2), "%Y-%m-%d %H:%M:%S")
    except ValueError:
        stop("%s: %r is not a real date and time" % (what, text))
    if m.group(3):
        value += datetime.timedelta(microseconds=int(m.group(3).ljust(6, "0")[:6]))
    return value


def make_model(rows, soft):
    """Shipments, lines, suppliers and the lot lookups of lot_oracle, with untrusted rows refused."""
    data = lot_oracle.make_data(rows, soft)
    suppliers = lot_oracle.unique(((uid, name) for uid, name in rows["SUPPLIER"]), "supplier")
    lines = {}
    for shipment, item, po, quantity in rows["SHIPLINE"]:
        lines.setdefault(shipment, []).append({"item": item, "po": po, "units": quantity})
    ships = {}
    for uid, supplier, committed, requested, actual in rows["SHIP"]:
        if uid in ships:
            stop("shipment %s appears twice in the dump" % uid)
        if supplier not in suppliers:
            stop("shipment %s: its supplier %r has no Supplier row" % (uid, supplier))
        in_transit = actual == ""
        parse_time(committed, "shipment %s committedTimeOfArrival" % uid)
        if in_transit:
            parse_time(requested, "shipment %s requestedTimeOfArrival" % uid)
            if not lines.get(uid):
                stop("shipment %s is in transit and has no line" % uid)
            for entry in lines[uid]:
                if not entry["po"].strip():
                    stop("shipment %s has a line without a purchaseOrderId" % uid)
                if not entry["item"].strip():
                    stop("shipment %s has a line without a productId" % uid)
        else:
            parse_time(actual, "shipment %s actualTimeOfArrival" % uid)
        ships[uid] = {"uid": uid, "supplier": supplier, "committed": committed, "requested": requested,
                      "actual": actual, "in_transit": in_transit}
    for uid, entries in lines.items():
        if uid in ships and ships[uid]["in_transit"]:
            for entry in entries:
                entry["units"] = lot_oracle.number(entry["units"], "shipment %s line quantity" % uid)
                if entry["units"] < 0:
                    stop("shipment %s: a line has a negative quantity" % uid)
    orders = lot_oracle.unique(((uid, {"uid": uid, "customer": customer, "requested": requested,
                                       "status": status})
                                for uid, customer, requested, status in rows["ORDER"]), "sales order")
    for uid, entry in orders.items():
        if lot_oracle.sql_key(entry["status"]) != "OPEN":
            continue
        # an open order that cannot be placed in time or on a store is never counted as "not at risk"
        parse_time(entry["requested"], "sales order %s requestedDeliveryDate" % uid)
        if not entry["customer"].strip():
            stop("sales order %s is open and has no customerId" % uid)
    return {"data": data, "suppliers": suppliers, "ships": ships, "lines": lines,
            "issues": rows["ISSUE"], "soft": list(soft), "orders": orders,
            "order_lines": [(order, item) for order, item in rows["ORDERLINE"]],
            "customers": lot_oracle.unique(((uid, name) for uid, name in rows["CUSTOMER"]), "customer")}


# ---------------------------------------------------------------------------------------------------
# Late supply (D-01 to D-04)

def late_flags(ship, today):
    """(overdue, promisedLate) of an in-transit shipment on calendar days (D-02)."""
    committed_day, requested_day = ship["committed"][:10], ship["requested"][:10]
    return committed_day < today, committed_day > requested_day


def late_lines(model, today):
    """Every line of an in-transit shipment that is overdue or promised late, with its flags."""
    found = []
    for ship in model["ships"].values():
        if not ship["in_transit"]:
            continue
        overdue, promised = late_flags(ship, today)
        if not (overdue or promised):
            continue
        for entry in model["lines"][ship["uid"]]:
            found.append({"ship": ship, "po": entry["po"], "item": entry["item"], "units": entry["units"],
                          "overdue": overdue, "promisedLate": promised})
    return found


def late_card(model, today):
    if not model["ships"]:
        return {"state": "noData", "fix": None}
    late = late_lines(model, today)
    overdue = [x for x in late if x["overdue"]]
    promised = [x for x in late if x["promisedLate"]]
    overdue_pos = {x["po"] for x in overdue}
    promised_pos = {x["po"] for x in promised}
    return {"state": "ok", "fix": None,
            "overduePos": len(overdue_pos), "overdueUnits": sum(x["units"] for x in overdue),
            "promisedLatePos": len(promised_pos), "promisedLateUnits": sum(x["units"] for x in promised),
            "bothPos": len(overdue_pos & promised_pos)}


# ---------------------------------------------------------------------------------------------------
# Figures: percentages and statuses on exact counts (D-48)

def percent(count, base):
    """count over base as a string with one decimal, half up; above 0 but printing 0.0 is "<0.1"."""
    if base <= 0:
        raise ValueError("percent of a zero base")
    value = (Decimal(count) * 100 / Decimal(base)).quantize(Decimal("0.1"), rounding=ROUND_HALF_UP)
    if count > 0 and value == 0:
        return "<0.1"
    return str(value)


def status_of(late, base):
    """D-48: the exact late share against the thresholds, strictly greater."""
    if late * 100 > WARNING * base:
        return "warning"
    if late * 100 > WATCHING * base:
        return "watching"
    return "below"


# ---------------------------------------------------------------------------------------------------
# On time (D-05, D-06, D-10, D-50)

def on_time_stats(model):
    """{supplier: {delivered, late}} for every supplier with at least one shipment. A delivery is late
    when it arrives more than 28800 seconds after the committed time (D-05)."""
    stats = {}
    for ship in model["ships"].values():
        entry = stats.setdefault(ship["supplier"], {"delivered": 0, "late": 0})
        if ship["in_transit"]:
            continue
        entry["delivered"] += 1
        seconds = (parse_time(ship["actual"], "actual") - parse_time(ship["committed"], "committed")
                   ).total_seconds()
        if seconds > TOLERANCE_SECONDS:
            entry["late"] += 1
    return stats


def engine_fails(stats):
    """D-50: a supplier with shipments and none delivered makes the engine raise <DIVIDE>."""
    return any(entry["delivered"] == 0 for entry in stats.values())


def on_time_figures(entry):
    delivered, late = entry["delivered"], entry["late"]
    return {"delivered": delivered, "onTime": delivered - late,
            "onTimePct": percent(delivered - late, delivered), "latePct": percent(late, delivered),
            "status": status_of(late, delivered)}


def on_time_card(model):
    stats = on_time_stats(model)
    if not stats:
        return {"state": "noData", "fix": None}
    if engine_fails(stats):
        return {"state": "unavailable", "fix": FIX_KPI}
    delivered = sum(e["delivered"] for e in stats.values())
    late = sum(e["late"] for e in stats.values())
    # every supplier tied at the lowest exact on time share, by supplier id (D-10, D-43)
    share = {sid: Fraction(e["delivered"] - e["late"], e["delivered"]) for sid, e in stats.items()}
    lowest = min(share.values())
    worst = []
    for sid in sorted(sid for sid in stats if share[sid] == lowest):
        figures = on_time_figures(stats[sid])
        worst.append({"supplier": sid, "name": model["suppliers"][sid], "onTimePct": figures["onTimePct"],
                      "latePct": percent(stats[sid]["late"], stats[sid]["delivered"]),
                      "status": figures["status"]})
    return {"state": "ok", "fix": None, "delivered": delivered, "onTime": delivered - late, "late": late,
            "onTimePct": percent(delivered - late, delivered), "latePct": percent(late, delivered),
            "watching": WATCHING, "warning": WARNING, "worst": worst}


def supplier_late_pos(model, today):
    """{supplier: (distinct overdue POs, distinct promised late POs)} of the in-transit lines."""
    overdue, promised = {}, {}
    for x in late_lines(model, today):
        sid = x["ship"]["supplier"]
        if x["overdue"]:
            overdue.setdefault(sid, set()).add(x["po"])
        if x["promisedLate"]:
            promised.setdefault(sid, set()).add(x["po"])
    return overdue, promised


def suppliers_block(model, today):
    """D-26: every Supplier row, most overdue POs, then most promised late POs, then supplier id."""
    if not model["suppliers"]:
        return {"state": "noData", "fix": None}
    stats = on_time_stats(model)
    failed = engine_fails(stats)
    overdue, promised = supplier_late_pos(model, today)
    rows = []
    for sid, name in model["suppliers"].items():
        if failed:
            on_time = {"state": "unavailable", "fix": FIX_KPI}
        elif sid not in stats:
            on_time = {"state": "noData", "fix": None}
        else:
            figures = on_time_figures(stats[sid])
            on_time = {"state": "ok", "fix": None, "delivered": figures["delivered"],
                       "onTime": figures["onTime"], "onTimePct": figures["onTimePct"],
                       "latePct": percent(stats[sid]["late"], figures["delivered"]),
                       "status": figures["status"]}
        rows.append({"supplier": sid, "name": name, "overduePos": len(overdue.get(sid, ())),
                     "promisedLatePos": len(promised.get(sid, ())), "onTime": on_time})
    rows.sort(key=lambda r: (-r["overduePos"], -r["promisedLatePos"], r["supplier"]))
    return {"state": "ok", "fix": None, "rows": rows}


# ---------------------------------------------------------------------------------------------------
# Expiring stock (D-11, D-12)

def expiring_card(model, today, window):
    data = model["data"]
    if not data["lots"]:
        return {"state": "noData", "fix": None}
    stock = expiring = expired = 0
    expiring_lots = expired_lots = 0
    items = {}
    for x in data["lots"]:
        if x["quantity"] <= 0:
            continue
        stock += x["quantity"]
        reason, _ = lot_oracle.classify(x["expires"], today, window)
        if reason == "expired":
            expired += x["quantity"]
            expired_lots += 1
        elif reason == "expiringSoon":
            expiring += x["quantity"]
            expiring_lots += 1
            entry = items.setdefault(x["item"], {"units": 0, "earliest": x["expires"][:10]})
            entry["units"] += x["quantity"]
            entry["earliest"] = min(entry["earliest"], x["expires"][:10])
    rows = [{"item": item, "name": lot_oracle.product_name(item, data), "units": entry["units"],
             "earliest": entry["earliest"]} for item, entry in items.items()]
    rows.sort(key=lambda r: (-r["units"], r["item"]))
    return {"state": "ok", "fix": None, "stockUnits": stock, "expiringUnits": expiring,
            "expiringPct": percent(expiring, stock) if stock else None, "expiringLots": expiring_lots,
            "expiredUnits": expired, "expiredPct": percent(expired, stock) if stock else None,
            "expiredLots": expired_lots, "items": rows}


# ---------------------------------------------------------------------------------------------------
# Open issues (D-13, D-19, D-40)

def severity_level(text):
    try:
        return SEVERITY_LEVELS.get(int(lot_oracle.number(text.strip(), "issue severity")), "")
    except SystemExit:
        return ""


def held_by_basket(model, today, window, holds, board):
    """{basket: {zone: units held}}: the heldLots of the Phase 4 packable answer of every basket (D-40)."""
    data = model["data"]
    held = {}
    for basket in sorted({basket for basket, _, _ in data["bom"]}):
        status, body = lot_oracle.packable_result(basket, today, window, holds, board, data)
        if status != 200:
            stop("basket %s: the packable answer is %s %s" % (basket, status, body.get("message")))
        for x in body["heldLots"]:
            zones = held.setdefault(basket, {})
            zones[x["zone"]] = zones.get(x["zone"], 0) + x["quantity"]
    return held


def issues_card(model, today, window, holds, board):
    zones = model["data"]["zones"]
    humidity, other = [], []
    for uid, status, severity, description in model["issues"]:
        if status == "closed":
            continue
        zone = uid[len(UID_PREFIX):] if uid.startswith(UID_PREFIX) else None
        if zone is not None and zone in zones:
            humidity.append({"uid": uid, "zone": zone, "status": status, "level": severity_level(severity)})
        else:
            other.append({"uid": uid, "label": description, "status": status})
    # the open humidity issues must be the state A holds of the humidity answer key
    seen = {x["zone"]: x["level"] for x in humidity}
    if len(seen) != len(humidity) or seen != holds:
        stop("the open humidity issues %s differ from the state A holds %s" % (sorted(seen.items()),
                                                                                   sorted(holds.items())))
    held = held_by_basket(model, today, window, holds, board) if humidity else {}
    rows = []
    for x in sorted(humidity, key=lambda x: x["zone"]):
        baskets = [{"basket": basket, "name": lot_oracle.product_name(basket, model["data"]),
                    "units": zones_held[x["zone"]]}
                   for basket, zones_held in held.items() if zones_held.get(x["zone"], 0) > 0]
        baskets.sort(key=lambda b: (-b["units"], b["basket"]))
        rows.append({"uid": x["uid"], "type": "humidity", "label": x["zone"], "status": x["status"],
                     "level": x["level"], "baskets": baskets})
    for x in sorted(other, key=lambda x: x["uid"]):
        rows.append({"uid": x["uid"], "type": "other", "label": x["label"], "status": x["status"],
                     "level": None, "baskets": []})
    return {"state": "ok", "fix": None, "total": len(rows), "humidity": len(humidity), "other": len(other),
            "noBaskets": [r["label"] for r in rows if not r["baskets"]], "rows": rows}


# ---------------------------------------------------------------------------------------------------
# The Power BI views (D-32, D-41, D-44, D-45)

def late_po_lines(model, today):
    """One row per PO and item of the late in-transit lines. One pair with two dates or two suppliers
    stops: the view and the page would otherwise disagree about which one to show."""
    found = {}
    for x in late_lines(model, today):
        key = (x["po"], x["item"])
        ship = x["ship"]
        entry = found.get(key)
        if entry is None:
            found[key] = {"po": x["po"], "supplier": ship["supplier"], "item": x["item"],
                          "itemName": lot_oracle.product_name(x["item"], model["data"]), "units": x["units"],
                          "requested": ship["requested"][:10], "committed": ship["committed"][:10],
                          "overdue": x["overdue"], "promisedLate": x["promisedLate"]}
            continue
        if (entry["supplier"], entry["requested"], entry["committed"]) != (
                ship["supplier"], ship["requested"][:10], ship["committed"][:10]):
            stop("PO %s item %s has late lines with different suppliers or dates" % key)
        entry["units"] += x["units"]
    return [found[key] for key in sorted(found)]


def supplier_baskets(model, today):
    """Per supplier and basket: late units, each line once (D-41), late POs and the next date (D-44)."""
    late = late_lines(model, today)
    components = {}
    for basket, item, _ in model["data"]["bom"]:
        components.setdefault(basket, set()).add(item)
    rows = []
    for sid in sorted({x["ship"]["supplier"] for x in late}):
        for basket in sorted(components):
            lines = [x for x in late if x["ship"]["supplier"] == sid and x["item"] in components[basket]]
            units = sum(x["units"] for x in lines)
            if units <= 0:
                continue
            days = sorted(ship["committed"][:10] for ship in model["ships"].values()
                          if ship["in_transit"] and ship["supplier"] == sid and ship["committed"][:10] >= today
                          and any(e["item"] in components[basket] for e in model["lines"][ship["uid"]]))
            rows.append({"supplier": sid, "basket": basket,
                         "basketName": lot_oracle.product_name(basket, model["data"]), "lateUnits": units,
                         "latePos": len({x["po"] for x in lines}), "nextDate": days[0] if days else "none"})
    return rows


def bi_section(model, today, table):
    """The expected rows of the Power BI views. On time is recomputed from the shipments (D-45), so a
    supplier without a delivery has null figures here, while the page shows it unavailable (D-50)."""
    stats = on_time_stats(model)
    ranking = []
    for rank, row in enumerate(table["rows"] if table["state"] == "ok" else [], 1):
        entry = stats.get(row["supplier"], {"delivered": 0, "late": 0})
        delivered = entry["delivered"]
        ranking.append({"supplier": row["supplier"], "name": row["name"], "overduePos": row["overduePos"],
                        "promisedLatePos": row["promisedLatePos"], "delivered": delivered,
                        "lateDelivered": entry["late"],
                        "onTimePct": percent(delivered - entry["late"], delivered) if delivered else None,
                        "status": status_of(entry["late"], delivered) if delivered else None,
                        "chaseRank": rank})
    return {"context": {"businessToday": today, "watching": WATCHING, "warning": WARNING},
            "supplierRanking": ranking, "latePoLines": late_po_lines(model, today),
            "supplierBaskets": supplier_baskets(model, today)}


# ---------------------------------------------------------------------------------------------------
# The basket board (D-14 to D-22, D-40, D-46 (b)): part 2 of the key

DEFAULT_LINE = "Ordered by: fewest packable today, then most store orders at risk."
DEFAULT_UNAVAILABLE_LINE = "Default order unavailable: sorted by basket code."


def order_window_end(today, order_window):
    """The first day outside the order window: today plus the window (Phase 3 D-19)."""
    return (datetime.date.fromisoformat(today) + datetime.timedelta(days=order_window)).isoformat()


def at_risk_orders(model, basket, end):
    """The store orders at risk of a basket, each once, by order id (D-21): status OPEN in any case, a line
    whose product is the basket, requested before the window end at 00:00:00 with no lower bound, so an
    overdue order is included and PartialShip stays out."""
    limit = end + " 00:00:00"
    lined = {order for order, item in model["order_lines"] if item == basket}
    found = []
    for uid in sorted(lined):
        entry = model["orders"].get(uid)
        if entry is None or lot_oracle.sql_key(entry["status"]) != "OPEN" or not entry["requested"] < limit:
            continue
        found.append(entry)
    return found


def ok_block(**figures):
    block = {"state": "ok", "fix": None}
    block.update(figures)
    return block


def basket_ids(model):
    return sorted({basket for basket, _, _ in model["data"]["bom"]})


def basket_packables(model, today, window, holds, board):
    """{basket: the Phase 4 packable body}. The same rule as the lot key, counted on all good stock for
    each basket on its own (D-14); an error answer stops the oracle."""
    bodies = {}
    for basket in basket_ids(model):
        status, body = lot_oracle.packable_result(basket, today, window, holds, board, model["data"])
        if status != 200:
            stop("basket %s: the packable answer is %s %s" % (basket, status, body.get("message")))
        bodies[basket] = body
    return bodies


def basket_components(model, basket):
    """The SQL-compared ids of the components of a basket."""
    return {lot_oracle.sql_key(item) for parent, item, _ in model["data"]["bom"] if parent == basket}


def not_ok(card):
    """A block that is not ok holds only its state and its fix line (D-29)."""
    return {"state": card["state"], "fix": card["fix"]}


def basket_late(late, components, card):
    """Late in-transit lines of the components of a basket; a line counts once, even when both late (D-41)."""
    if card["state"] != "ok":
        return not_ok(card)
    mine = [x for x in late if lot_oracle.sql_key(x["item"]) in components]
    overdue = {x["po"] for x in mine if x["overdue"]}
    promised = {x["po"] for x in mine if x["promisedLate"]}
    return ok_block(pos=len({x["po"] for x in mine}), units=sum(x["units"] for x in mine),
                    overduePos=len(overdue), promisedLatePos=len(promised), bothPos=len(overdue & promised))


def basket_expiring(model, components, today, window, card):
    """Expiring units (not the expired ones) of the lots of the components of a basket (D-17)."""
    if card["state"] != "ok":
        return not_ok(card)
    units = sum(x["quantity"] for x in model["data"]["lots"]
                if x["quantity"] > 0 and lot_oracle.sql_key(x["item"]) in components
                and lot_oracle.classify(x["expires"], today, window)[0] == "expiringSoon")
    return ok_block(units=units)


def supplier_shares(model, components, stats):
    """{supplier: exact on-time share or None} for every supplier of any supply shipment, delivered or in
    transit, with a line of one of the components (D-18). None: no delivered shipment."""
    found = {}
    for ship in model["ships"].values():
        if any(lot_oracle.sql_key(e["item"]) in components for e in model["lines"].get(ship["uid"], ())):
            entry = stats.get(ship["supplier"])
            found[ship["supplier"]] = (Fraction(entry["delivered"] - entry["late"], entry["delivered"])
                                       if entry and entry["delivered"] else None)
    return found


def basket_suppliers(model, components, stats):
    """The suppliers of a basket, worst first by exact on-time share, then supplier id; a supplier with no
    delivered shipment is last and has null figures (D-18, D-43)."""
    shares = supplier_shares(model, components, stats)
    rows = []
    for sid in sorted(shares, key=lambda sid: (shares[sid] is None, shares[sid] or 0, sid)):
        if shares[sid] is None:
            rows.append({"supplier": sid, "name": model["suppliers"][sid], "onTimePct": None, "latePct": None,
                         "status": None})
            continue
        entry = stats[sid]
        figures = on_time_figures(entry)
        rows.append({"supplier": sid, "name": model["suppliers"][sid], "onTimePct": figures["onTimePct"],
                     "latePct": percent(entry["late"], entry["delivered"]), "status": figures["status"]})
    return rows


def suppliers_of_basket(model, components, stats):
    if not model["ships"]:
        return {"state": "noData", "fix": None}
    if engine_fails(stats):
        # D-50: the engine fails the whole answer, so no on-time figure of a basket is readable either
        return {"state": "unavailable", "fix": FIX_KPI}
    return ok_block(list=basket_suppliers(model, components, stats))


def basket_detail(model, today, end, body, components, late, late_card_):
    """The row detail of a basket (D-25, D-42). Components and held lots are the Phase 4 answer as it is."""
    rows = [{"item": c["item"], "name": c["name"], "quantityPerBasket": c["quantityPerBasket"],
             "goodStock": c["goodStock"], "heldStock": c["heldStock"], "maxBaskets": c["maxBaskets"],
             "limiting": c["item"] in body["limitingComponents"], "usedLots": c["usedLots"]}
            for c in body["components"]]
    if late_card_["state"] != "ok":
        late_pos = not_ok(late_card_)
    else:
        mine = [x for x in late_po_lines(model, today) if lot_oracle.sql_key(x["item"]) in components]
        mine.sort(key=lambda x: (not x["overdue"], x["committed"], x["po"], x["item"]))
        late_pos = ok_block(pos=len({x["po"] for x in mine}),
                            rows=[{"po": x["po"], "supplier": x["supplier"],
                                   "supplierName": model["suppliers"][x["supplier"]], "item": x["item"],
                                   "units": x["units"], "requested": x["requested"], "committed": x["committed"],
                                   "overdue": x["overdue"], "promisedLate": x["promisedLate"]} for x in mine])
    stores = {}
    for entry in at_risk_orders(model, body["basket"], end):
        store = stores.setdefault(entry["customer"], {"store": entry["customer"],
                                                      "name": model["customers"].get(entry["customer"]) or None,
                                                      "orders": 0, "earliest": entry["requested"][:10]})
        store["orders"] += 1
        store["earliest"] = min(store["earliest"], entry["requested"][:10])
    return {"components": ok_block(rows=rows), "heldLots": ok_block(rows=[dict(x) for x in body["heldLots"]]),
            "latePos": late_pos,
            "stores": ok_block(rows=sorted(stores.values(), key=lambda x: (x["earliest"], x["store"])))}


def build_baskets(model, today, window, end, holds, board, cards):
    """One entry per distinct BOM product, by basket id (contract part 2, baskets). cards are the part 1
    cards: a basket block follows the state of the card it is built from."""
    bodies = basket_packables(model, today, window, holds, board)
    late = late_lines(model, today) if cards["late"]["state"] == "ok" else []
    stats = on_time_stats(model)
    entries = []
    for basket in basket_ids(model):
        body, components = bodies[basket], basket_components(model, basket)
        zones = list(dict.fromkeys(x["zone"] for x in body["heldLots"]))
        entries.append({
            "basket": basket, "name": body["name"],
            "packable": ok_block(packable=body["packable"], packableIncludingHeld=body["packableIncludingHeld"],
                                 zones=zones, limiting=body["limitingComponents"], summary=body["summary"]),
            "orders": ok_block(count=len(at_risk_orders(model, basket, end))),
            "late": basket_late(late, components, cards["late"]),
            "expiring": basket_expiring(model, components, today, window, cards["expiring"]),
            "suppliers": suppliers_of_basket(model, components, stats),
            "held": ok_block(units=sum(x["quantity"] for x in body["heldLots"]), zones=zones),
            "detail": basket_detail(model, today, end, body, components, late, cards["late"]),
        })
    return entries


def number_text(value):
    """A count with thousands separators, the same on every host (no locale)."""
    return "{:,}".format(value)


def plural(count, word):
    """'1 PO', '2 POs', '12,840 units'."""
    return "%s %s%s" % (number_text(count), word, "" if count == 1 else "s")


def day_text(day):
    """yyyy-mm-dd as 'Mon D, YYYY'."""
    value = datetime.date.fromisoformat(day)
    return "%s %d, %d" % (MONTHS[value.month - 1], value.day, value.year)


def default_view(baskets):
    """D-22: fewest packable today, then most store orders at risk, then basket id; without a readable
    packable or order count the order is the basket id and the line says so (D-46 (b))."""
    if not baskets:
        return {"state": "noData", "fix": None}
    if any(b["packable"]["state"] != "ok" or b["orders"]["state"] != "ok" for b in baskets):
        return ok_block(order=sorted(b["basket"] for b in baskets), line=DEFAULT_UNAVAILABLE_LINE)
    ranked = sorted(baskets, key=lambda b: (b["packable"]["packable"], -b["orders"]["count"], b["basket"]))
    return ok_block(order=[b["basket"] for b in ranked], line=DEFAULT_LINE)


def on_time_view(model, baskets):
    """D-18, D-43: the baskets by the exact on-time share of their worst supplier, lowest first; a basket
    with no supplier percentage is last; basket id last."""
    if not baskets:
        return {"state": "noData", "fix": None}
    broken = next((b["suppliers"] for b in baskets if b["suppliers"]["state"] != "ok"), None)
    if broken is not None:
        return not_ok(broken)
    stats = on_time_stats(model)
    worst = {}
    for b in baskets:
        shares = [x for x in supplier_shares(model, basket_components(model, b["basket"]), stats).values()
                  if x is not None]
        worst[b["basket"]] = min(shares) if shares else None
    ranked = sorted(baskets, key=lambda b: (worst[b["basket"]] is None, worst[b["basket"]] or 0, b["basket"]))
    return ok_block(order=[b["basket"] for b in ranked], line="Ordered by: lowest supplier on-time delivery.")


def filtered_view(baskets, block, ties, tail):
    """The baskets whose first figure of the block is above 0, largest first, then the tie figures (more
    first), then basket id; the line counts the baskets shown out of all of them."""
    if not baskets:
        return {"state": "noData", "fix": None}
    broken = next((b[block] for b in baskets if b[block]["state"] != "ok"), None)
    if broken is not None:
        return not_ok(broken)
    figures = ties[0]
    shown = sorted((b for b in baskets if b[block][figures] > 0),
                   key=lambda b: tuple(-b[block][f] for f in ties) + (b["basket"],))
    total = len(baskets)
    return ok_block(order=[b["basket"] for b in shown],
                    line="Showing %d of %d basket%s with %s" % (len(shown), total, "" if total == 1 else "s", tail))


def late_view(baskets):
    """D-17, D-41: baskets with late POs, by late units, then late POs, then basket id."""
    return filtered_view(baskets, "late", ["units", "pos"], "late supplier POs, largest first.")


def expiring_view(baskets):
    """D-17: baskets with expiring components, by expiring units."""
    return filtered_view(baskets, "expiring", ["units"], "expiring components, most units first.")


def issues_view(baskets):
    """D-19: the baskets with units held by humidity, most units first, then basket id."""
    return filtered_view(baskets, "held", ["units"], "components held by humidity, most units first.")


# ---------------------------------------------------------------------------------------------------
# This week (D-24, D-43, D-46 (c)): four sentences, no recommended action

BOARD_NOTE = lot_oracle.BOARD_WARNING


def theme_open(theme, text):
    return {"theme": theme, "state": "ok", "fix": None, "text": text}


def theme_not_ok(theme, block):
    return {"theme": theme, "state": block["state"], "fix": block["fix"]}


def packable_sentence(baskets, views, board):
    if not baskets:
        return theme_not_ok("packable", {"state": "noData", "fix": None})
    broken = next((b["packable"] for b in baskets if b["packable"]["state"] != "ok"), None)
    if broken is not None:
        return theme_not_ok("packable", broken)
    by_id = {b["basket"]: b for b in baskets}
    order = views["default"]["order"] if views["default"]["state"] == "ok" else sorted(by_id)
    cannot = [by_id[basket] for basket in order if by_id[basket]["packable"]["packable"] == 0]
    if cannot:
        parts = []
        for b in cannot:
            name = b["name"] or b["basket"]
            held = b["packable"]["packableIncludingHeld"]
            if held > 0:
                name += " (%s if lots held in %s are cleared)" % (number_text(held), "/".join(b["packable"]["zones"]))
            parts.append(name)
        text = "Cannot be packed today: %s." % ", ".join(parts)
    else:
        text = "All %s can be packed today." % plural(len(baskets), "basket")
    if not board["complete"]:
        text += " " + BOARD_NOTE
    return theme_open("packable", text)


def supplier_sentence(suppliers):
    if suppliers["state"] != "ok":
        return theme_not_ok("supplier", suppliers)
    most = max((r["overduePos"] for r in suppliers["rows"]), default=0)
    if most == 0:
        return theme_open("supplier", "No supplier PO is overdue today.")
    tied = sorted((r for r in suppliers["rows"] if r["overduePos"] == most), key=lambda r: r["supplier"])
    return theme_open("supplier", "Most overdue POs: %s, %s overdue." % (
        ", ".join(r["name"] or r["supplier"] for r in tied), number_text(most)))


def expiring_sentence(expiring, window):
    if expiring["state"] != "ok":
        return theme_not_ok("expiring", expiring)
    if not expiring["items"]:
        return theme_open("expiring", "No units in stock expire within %s." % plural(window, "day"))
    most = max(x["units"] for x in expiring["items"])
    tied = sorted((x for x in expiring["items"] if x["units"] == most), key=lambda x: x["item"])
    names = ", ".join(x["name"] or x["item"] for x in tied)
    return theme_open("expiring", "Most expiring stock: %s, %s within %s, earliest %s."
                      % (names, plural(most, "unit"), plural(window, "day"),
                         day_text(min(x["earliest"] for x in tied))))


def issues_sentence(issues, board):
    if issues["state"] != "ok":
        return theme_not_ok("issues", issues)
    if issues["total"] == 0:
        if board["complete"]:
            return theme_open("issues", "No open issues.")
        return theme_open("issues", "No open issues recorded " + BOARD_NOTE + ".")
    zones = ["%s %s" % (r["label"], r["level"] or "level unknown") for r in issues["rows"] if r["type"] == "humidity"]
    text = "Open issues: %s. Humidity: %s. Other: %s." % (number_text(issues["total"]), ", ".join(zones) or "none",
                                                          number_text(issues["other"]))
    if not board["complete"]:
        text += " " + BOARD_NOTE
    return theme_open("issues", text)


def this_week(baskets, views, cards, suppliers, board, window):
    """The four server sentences in the order packable, supplier, expiring, issues (D-24)."""
    return [packable_sentence(baskets, views, board), supplier_sentence(suppliers),
            expiring_sentence(cards["expiring"], window), issues_sentence(cards["issues"], board)]


# ---------------------------------------------------------------------------------------------------
# The key

def today_text(today):
    day = datetime.date.fromisoformat(today)
    return "%s, %s %d, %d" % (WEEKDAYS[day.weekday()], MONTHS[day.month - 1], day.day, day.year)


def build_data(model, today, window, order_window, holds, board):
    """The expected body of /data: part 1 (meta, board, cards, suppliers) and part 2 (thisWeek, views, baskets)."""
    end = order_window_end(today, order_window)
    cards = {"onTime": on_time_card(model), "late": late_card(model, today),
             "expiring": expiring_card(model, today, window),
             "issues": issues_card(model, today, window, holds, board)}
    baskets = build_baskets(model, today, window, end, holds, board, cards)
    views = {"default": default_view(baskets), "onTime": on_time_view(model, baskets), "late": late_view(baskets),
             "expiring": expiring_view(baskets), "issues": issues_view(baskets)}
    suppliers = suppliers_block(model, today)
    board_block = {"state": "ok", "fix": None, "complete": board["complete"], "lastHour": board["lastHour"]}
    return {
        "contract": CONTRACT,
        "meta": {"state": "ok", "fix": None, "today": today, "todayText": today_text(today),
                 "expiryWindowDays": window, "orderWindowDays": order_window, "orderWindowEnd": end},
        "board": board_block,
        "thisWeek": this_week(baskets, views, cards, suppliers, board, window),
        "cards": cards,
        "views": views,
        "baskets": baskets,
        "suppliers": suppliers,
    }


def read_json(path):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def soft_list_sha256(path):
    """Hash of the soft-product list alone, the only part of Exposure.cls the oracle reads.

    Hashing the whole class would make the provenance check fail on any unrelated edit of it.
    """
    items = load_module("zone_oracle").read_soft_items(path)
    return hashlib.sha256(",".join(items).encode("utf-8")).hexdigest()


def build(a):
    rows = read_dump(a.dump)
    lot_oracle.check_links(rows, a.zone_key)
    soft = load_module("zone_oracle").read_soft_items(a.exposure)
    model = make_model(rows, soft)
    try:
        datetime.date.fromisoformat(a.today)
    except ValueError:
        stop("--today %r is not a date (yyyy-mm-dd)" % a.today)
    if a.window_days < 1:
        stop("--window-days %d is not a positive number of days" % a.window_days)
    if a.order_window_days < 1:
        stop("--order-window-days %d is not a positive number of days" % a.order_window_days)
    holds = lot_oracle.state_a_holds(a.humidity_key)
    board = lot_oracle.state_board()
    if lot_oracle.unlinked_soft_lots(model["data"]):
        stop("soft lots with stock without a zone link: %s"
             % ", ".join(lot_oracle.unlinked_soft_lots(model["data"])))
    data = build_data(model, a.today, a.window_days, a.order_window_days, holds, board)
    return {
        "contract": CONTRACT,
        "generatedBy": GENERATED_BY,
        "inputs": {
            "dump_sha256": sha256(a.dump),
            "lot_oracle_sha256": sha256(Path(__file__).with_name("lot_oracle.py")),
            "humidity_key_sha256": sha256(a.humidity_key),
            "zone_key_sha256": sha256(a.zone_key),
            "exposure_sha256": soft_list_sha256(a.exposure),
        },
        "state": {
            "today": a.today, "expiryWindowDays": a.window_days, "orderWindowDays": a.order_window_days,
            "uidPrefix": UID_PREFIX, "board": board, "holds": dict(sorted(holds.items())),
            "kpi": {"name": KPI_NAME, "watching": WATCHING, "warning": WARNING},
        },
        "data": data,
        "bi": bi_section(model, a.today, data["suppliers"]),
    }


def write_key(key, path):
    """Write through a temporary file and os.replace, so a reader never sees a half-written key."""
    target = Path(path)
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_name(target.name + ".tmp")
    with open(temporary, "w", encoding="utf-8") as fh:
        json.dump(key, fh, indent=2, ensure_ascii=False)
        fh.write("\n")
    os.replace(temporary, target)


def console(key):
    cards = key["data"]["cards"]
    late, on_time, expiring, issues = cards["late"], cards["onTime"], cards["expiring"], cards["issues"]
    if late["state"] == "ok":
        print("late: overdue %d POs / %d units, promised late %d POs / %d units, both %d POs"
              % (late["overduePos"], late["overdueUnits"], late["promisedLatePos"],
                 late["promisedLateUnits"], late["bothPos"]))
    else:
        print("late: %s" % late["state"])
    if on_time["state"] == "ok":
        print("onTime: %d of %d on time (%s%%, late %s%%); worst %s"
              % (on_time["onTime"], on_time["delivered"], on_time["onTimePct"], on_time["latePct"],
                 ", ".join("%s %s%% %s" % (w["supplier"], w["onTimePct"], w["status"])
                           for w in on_time["worst"])))
    else:
        print("onTime: %s" % on_time["state"])
    if expiring["state"] == "ok":
        print("expiring: %d of %d units (%s%%) in %d lots, expired %d units (%s%%) in %d lots, %d items"
              % (expiring["expiringUnits"], expiring["stockUnits"], expiring["expiringPct"],
                 expiring["expiringLots"], expiring["expiredUnits"], expiring["expiredPct"],
                 expiring["expiredLots"], len(expiring["items"])))
    else:
        print("expiring: %s" % expiring["state"])
    print("issues: %d open (%d humidity, %d other), no baskets: %s"
          % (issues["total"], issues["humidity"], issues["other"], ", ".join(issues["noBaskets"]) or "none"))
    table = key["data"]["suppliers"]
    for row in table.get("rows", []):
        figures = row["onTime"]
        print("supplier %s %s overdue %d promisedLate %d onTime %s"
              % (row["supplier"], row["name"], row["overduePos"], row["promisedLatePos"],
                 "%s%% %s" % (figures["onTimePct"], figures["status"]) if figures["state"] == "ok"
                 else figures["state"]))
    for name, view in key["data"]["views"].items():
        print("view %s: %s" % (name, " ".join(view["order"]) if view["state"] == "ok" else view["state"]))
    for theme in key["data"]["thisWeek"]:
        print("thisWeek %s: %s" % (theme["theme"], theme["text"] if theme["state"] == "ok" else theme["state"]))
    bi = key["bi"]
    print("bi: %d ranking rows, %d late PO lines, %d supplier basket rows"
          % (len(bi["supplierRanking"]), len(bi["latePoLines"]), len(bi["supplierBaskets"])))


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = p.add_subparsers(dest="command", required=True)
    d = sub.add_parser("dump", help="write the raw rows of the briefing tables through scripts/iris.sh")
    d.add_argument("--out", required=True, help="dump file, for example build/briefing-dump.tsv")
    k = sub.add_parser("key", help="derive the answer key from a dump")
    k.add_argument("--dump", required=True, help="file written by the dump command")
    k.add_argument("--humidity-key", required=True, dest="humidity_key", help="data/humidity-expected.json")
    k.add_argument("--zone-key", required=True, dest="zone_key", help="data/zone-expected.json")
    k.add_argument("--exposure", required=True, help="Exposure.cls, the source of the soft items")
    k.add_argument("--today", required=True, metavar="YYYY-MM-DD")
    k.add_argument("--window-days", type=int, required=True, dest="window_days",
                   help="expiry window in days (Phase 4 D-01)")
    k.add_argument("--order-window-days", type=int, required=True, dest="order_window_days",
                   help="order window in days (Phase 3 D-19)")
    g = k.add_mutually_exclusive_group(required=True)
    g.add_argument("--out", help="write the answer key here")
    g.add_argument("--check", help="recompute and compare with this answer key")
    a = p.parse_args(argv)
    if a.command == "dump":
        return dump(a.out)

    key = build(a)
    console(key)
    if a.out:
        write_key(key, a.out)
        print("wrote %s" % a.out)
        return 0

    diffs = []
    lot_oracle.load_module("humidity_oracle").compare(read_json(a.check), key, "key", diffs)
    if diffs:
        for text in diffs:
            print(text)
        return 1
    print("BRIEFING-ORACLE-MATCH")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
