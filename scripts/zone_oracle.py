#!/usr/bin/env python3
"""Independent oracle for the lot zones and the impact chain (plan 03-04, decision D-28).

It writes the answer key data/zone-expected.json BEFORE any IRIS impact code exists and shares no
code with the IRIS classes. `dump` reads four CrunchCo tables raw (constant SELECTs, no filter);
`key` does every join, filter and count in Python. The key is never edited to match IRIS output.

Rules (03-CONTEXT):
  D-02  an item's home zone comes from data/item-zones.csv; an item without a row stops the oracle
  D-03  per soft item the lots are ranked by (expirationDate, uid); the first softLotSlots lots of
        the item's home zone (zones.csv) stay there, later ones go to its overflowZone. The limit
        applies to soft items only
  D-04  every lot gets a zone; a lot with quantity 0 still takes a rank and a slot
  D-06  the soft items are read from their single source, Parameter SOFTPRODUCTS of
        BasketRisk.Humidity.Exposure
  D-18  exposed = lot of the zone, soft item, quantity above 0, expirationDate on or after
        Today 00:00:00
  D-19  affected order = orderStatus OPEN, a line of a basket whose BOM uses an exposed item,
        requestedDeliveryDate before Today + window days at 00:00:00, no lower bound (an order
        without a requested date satisfies no date bound). A zone total counts distinct orders,
        never the sum of the per-basket counts. The status is compared without case, as SQL's
        default collation does: the stored values are "Open", "PartialShip" and so on
  D-22  stores = customerId with its distinct affected orders and earliest requested date

A zone lists every basket whose BOM uses one of its exposed items, also with 0 affected orders.

Usage:
  python3 -I scripts/zone_oracle.py dump --out build/zone-dump.tsv
  python3 -I scripts/zone_oracle.py key --dump build/zone-dump.tsv --zones data/zones.csv \\
      --item-zones data/item-zones.csv --exposure src/BasketRisk/Humidity/Exposure.cls \\
      --today 2026-12-11 [--window-days 7] (--out data/zone-expected.json |
      --check data/zone-expected.json)

Stdlib only.
"""
import argparse
import csv
import datetime
import importlib.util
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GENERATED_BY = "scripts/zone_oracle.py"

# Dump tag -> (number of fields, constant SELECT). Raw rows: no parameter and no filter.
TABLES = {
    "LOT": (4, "SELECT uid, productId, quantity, expirationDate FROM SC_Data.ProductInventory ORDER BY uid"),
    "BOM": (2, "SELECT productId, itemId FROM SC_Data.BOM ORDER BY productId, itemId"),
    "ORDER": (4, "SELECT uid, customerId, orderStatus, requestedDeliveryDate FROM SC_Data.SalesOrder ORDER BY uid"),
    "LINE": (2, "SELECT salesOrderId, productId FROM SC_Data.SalesOrderLine ORDER BY salesOrderId, productId"),
}

# A terminal prompt such as "SC>" may sit in front of an output line.
DUMP_LINE = re.compile(r"^(?:[A-Za-z0-9%]+>)*(@@(?:LOT|BOM|ORDER|LINE|DONE)\t.*)$")
TIMESTAMP = re.compile(r"^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}(\.\d+)?$")


def stop(message):
    raise SystemExit("zone_oracle: " + message)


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
    print("ZONE-DUMP %s out=%s" % (" ".join("%s=%d" % (t, counts[t]) for t in TABLES), out_path))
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


def read_soft_items(path):
    text = Path(path).read_text(encoding="utf-8")
    found = re.findall(r'^Parameter\s+SOFTPRODUCTS\s*=\s*"([^"]*)"\s*;', text, re.MULTILINE)
    if len(found) != 1:
        stop("%s: expected one Parameter SOFTPRODUCTS line, found %d" % (path, len(found)))
    items = [x.strip() for x in found[0].split(",") if x.strip()]
    if not items:
        stop("%s: Parameter SOFTPRODUCTS is empty" % path)
    return items


def read_zones(path):
    """Zones in exposureRank order: {id, rank, slots (None = no limit), overflow}."""
    zones = []
    with open(path, encoding="utf-8", newline="") as fh:
        for row in csv.DictReader(fh):
            zid, rank = row["zoneId"], row["exposureRank"]
            slots, overflow = row["softLotSlots"], row["overflowZone"]
            if not rank.isdigit():
                stop("%s: zone %s: exposureRank %r is not a number" % (path, zid, rank))
            if slots and not slots.isdigit():
                stop("%s: zone %s: softLotSlots %r is not a number" % (path, zid, slots))
            if bool(slots) != bool(overflow):
                stop("%s: zone %s: softLotSlots and overflowZone go together" % (path, zid))
            zones.append({"id": zid, "rank": int(rank), "slots": int(slots) if slots else None,
                          "overflow": overflow})
    ids = [z["id"] for z in zones]
    if not zones or len(set(ids)) != len(ids):
        stop("%s: zone ids are missing or repeated" % path)
    if len({z["rank"] for z in zones}) != len(zones):
        stop("%s: exposureRank values are repeated" % path)
    for z in zones:
        if z["overflow"] and z["overflow"] not in ids:
            stop("%s: zone %s: overflow zone %s is not a zone" % (path, z["id"], z["overflow"]))
    return sorted(zones, key=lambda z: z["rank"])


def read_item_zones(path, zone_ids):
    table = {}
    with open(path, encoding="utf-8", newline="") as fh:
        for row in csv.DictReader(fh):
            item, zone = row["itemId"], row["zoneId"]
            if item in table:
                stop("%s: item %s appears twice" % (path, item))
            if zone not in zone_ids:
                stop("%s: item %s: zone %s is not in the zone table" % (path, item, zone))
            table[item] = zone
    return table


def number(text, what):
    try:
        value = float(text)
    except ValueError:
        stop("%s: %r is not a number" % (what, text))
    return int(value) if value.is_integer() else value


def link_lots(lot_rows, zones, item_zones, soft):
    """Every lot with its rank among its item's lots, its zone and its placement (D-02 to D-04)."""
    by_zone = {z["id"]: z for z in zones}
    by_item, seen = {}, set()
    for uid, item, quantity, expires in lot_rows:
        if uid in seen:
            stop("lot %s appears twice in the dump" % uid)
        seen.add(uid)
        if item not in item_zones:
            stop("item %s (lot %s) has no row in the item zone table" % (item, uid))
        if not TIMESTAMP.match(expires):
            stop("lot %s: expirationDate %r is not a timestamp, the lot cannot be ranked" % (uid, expires))
        by_item.setdefault(item, []).append(
            {"uid": uid, "item": item, "quantity": number(quantity, "lot %s quantity" % uid),
             "expires": expires})
    lots = []
    for item in sorted(by_item):
        home = by_zone[item_zones[item]]
        for rank, lot in enumerate(sorted(by_item[item], key=lambda x: (x["expires"], x["uid"])), 1):
            over = item in soft and home["slots"] is not None and rank > home["slots"]
            lot.update(rank=rank, zone=home["overflow"] if over else home["id"],
                       placement="overflow" if over else "normal")
            lots.append(lot)
    return lots


def zone_impact(zone_id, lots, bom_rows, orders, order_lines, soft, today_start, window_end):
    """The exposed lots of one zone and the baskets, open orders and stores they reach."""
    exposed = sorted((x for x in lots
                      if x["zone"] == zone_id and x["item"] in soft and x["quantity"] > 0
                      and x["expires"] >= today_start),
                     key=lambda x: (x["expires"], x["uid"]))
    items = {x["item"] for x in exposed}
    baskets = {basket for basket, item in bom_rows if item in items}
    per_basket = {basket: set() for basket in baskets}
    for order_uid, product in order_lines:
        if product not in baskets or order_uid not in orders:
            continue
        _, status, requested = orders[order_uid]
        if status.upper() == "OPEN" and requested and requested < window_end:
            per_basket[product].add(order_uid)
    affected = set().union(*per_basket.values()) if per_basket else set()
    stores = {}
    for order_uid in affected:
        customer, _, requested = orders[order_uid]
        count, earliest = stores.get(customer, (0, requested[:10]))
        stores[customer] = (count + 1, min(earliest, requested[:10]))
    return {
        "zone": zone_id,
        "exposed": [x["uid"] for x in exposed],
        "lots": len(exposed),
        "units": sum(x["quantity"] for x in exposed),
        "first_lot": exposed[0]["uid"] if exposed else "",
        "baskets": [{"id": b, "orders": len(per_basket[b])}
                    for b in sorted(per_basket, key=lambda b: (-len(per_basket[b]), b))],
        "orders": len(affected),
        "order_uids": sorted(affected),
        "stores": [{"id": c, "orders": stores[c][0], "earliest": stores[c][1]}
                   for c in sorted(stores, key=lambda c: (stores[c][1], c))],
    }


def build(a):
    rows = read_dump(a.dump)
    soft = read_soft_items(a.exposure)
    zones = read_zones(a.zones)
    item_zones = read_item_zones(a.item_zones, {z["id"] for z in zones})
    lots = link_lots(rows["LOT"], zones, item_zones, set(soft))
    orders = {}
    for uid, customer, status, requested in rows["ORDER"]:
        if uid in orders:
            stop("order %s appears twice in the dump" % uid)
        if requested and not TIMESTAMP.match(requested):
            stop("order %s: requestedDeliveryDate %r is not a timestamp" % (uid, requested))
        orders[uid] = (customer, status, requested)
    runs = []
    for today in a.today:
        try:
            first = datetime.date.fromisoformat(today)
        except ValueError:
            stop("--today %r is not a date (yyyy-mm-dd)" % today)
        window_end = (first + datetime.timedelta(days=a.window_days)).isoformat() + " 00:00:00"
        runs.append({
            "today": today,
            "window_days": a.window_days,
            "window_end": window_end,
            "zones": [zone_impact(z["id"], lots, rows["BOM"], orders, rows["LINE"], set(soft),
                                  today + " 00:00:00", window_end) for z in zones],
        })
    return {
        "generated_by": GENERATED_BY,
        "dump": {tag: len(rows[tag]) for tag in TABLES},
        "soft_items": soft,
        "inputs": {"zones": a.zones, "item_zones": a.item_zones},
        "lot_zones": {
            "counts": {z["id"]: sum(1 for x in lots if x["zone"] == z["id"]) for z in zones},
            "lots": [{k: x[k] for k in ("uid", "item", "rank", "zone", "placement", "quantity", "expires")}
                     for x in lots],
        },
        "runs": runs,
    }


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = p.add_subparsers(dest="command", required=True)
    d = sub.add_parser("dump", help="write the raw rows of the four tables through scripts/iris.sh")
    d.add_argument("--out", required=True, help="dump file, for example build/zone-dump.tsv")
    k = sub.add_parser("key", help="derive the answer key from a dump")
    k.add_argument("--dump", required=True, help="file written by the dump command")
    k.add_argument("--zones", required=True, help="data/zones.csv")
    k.add_argument("--item-zones", required=True, dest="item_zones", help="data/item-zones.csv")
    k.add_argument("--exposure", required=True, help="Exposure.cls, the source of the soft items")
    k.add_argument("--today", action="append", required=True, metavar="YYYY-MM-DD", help="repeatable")
    k.add_argument("--window-days", type=int, default=7, dest="window_days",
                   help="order window in days (D-19)")
    g = k.add_mutually_exclusive_group(required=True)
    g.add_argument("--out", help="write the answer key here")
    g.add_argument("--check", help="recompute and compare with this answer key")
    a = p.parse_args(argv)
    if a.command == "dump":
        return dump(a.out)

    key = build(a)
    print("lot zones %s" % " ".join("%s=%d" % kv for kv in key["lot_zones"]["counts"].items()))
    for r in key["runs"]:
        print("run today=%s window_days=%d window_end=%s" % (r["today"], r["window_days"], r["window_end"]))
        for z in r["zones"]:
            print("zone=%s lots=%d units=%s baskets=%d orders=%d stores=%d"
                  % (z["zone"], z["lots"], z["units"], len(z["baskets"]), z["orders"], len(z["stores"])))

    if a.out:
        with open(a.out, "w", encoding="utf-8") as fh:
            json.dump(key, fh, indent=1, ensure_ascii=False)
            fh.write("\n")
        print("wrote %s" % a.out)
        return 0

    with open(a.check, encoding="utf-8") as fh:
        on_disk = json.load(fh)
    diffs = []
    load_module("humidity_oracle").compare(on_disk, key, "key", diffs)
    if diffs:
        for line in diffs:
            print(line)
        return 1
    print("ZONE-ORACLE-MATCH")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
