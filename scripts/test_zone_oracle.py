#!/usr/bin/env python3
"""Host unittest for the zone and impact oracle scripts/zone_oracle.py (plan 03-04, D-28).

Every case builds a small synthetic dump, a zone table and an item table in a temporary directory
and runs the oracle's command line on them, so no IRIS and no dataset row is needed. The only real
file read is src/BasketRisk/Humidity/Exposure.cls, the single source of the soft-item list (D-06).

Usage:
    python3 -I scripts/test_zone_oracle.py
"""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ORACLE = ROOT / "scripts" / "zone_oracle.py"
EXPOSURE = ROOT / "src" / "BasketRisk" / "Humidity" / "Exposure.cls"

TODAY = "2026-12-11"

ZONES_HEADER = "zoneId,zoneName,tempC,tdBaseC,draftFactor,exposureRank,softLotSlots,overflowZone"
# Deliberately not written in exposureRank order: the oracle has to sort by it.
ZONES = [
    "STORAGE,Storage,18,6,0.25,2,5,DOCK",
    "DOCK,Dock,14,5,0.8,1,,",
]
ITEMS = {"PART001": "STORAGE", "PART003": "STORAGE", "PART002": "DOCK", "PART016": "STORAGE"}


def lot(uid, item, quantity, expires):
    return ("LOT", uid, item, str(quantity), expires + " 00:00:00")


def bom(basket, item):
    return ("BOM", basket, item)


def order(uid, customer, status, requested):
    return ("ORDER", uid, customer, status, requested)


def line(order_uid, basket):
    return ("LINE", order_uid, basket)


def day(date):
    return date + " 00:00:00"


class OracleCase(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)

    def inputs(self, rows, zones=ZONES, items=ITEMS):
        """Writes the dump, the zone table and the item table; returns the common arguments."""
        dump = self.tmp / "dump.tsv"
        dump.write_text("".join("@@" + "\t".join(r) + "\n" for r in rows), encoding="utf-8")
        zone_file = self.tmp / "zones.csv"
        zone_file.write_text("\n".join([ZONES_HEADER] + zones) + "\n", encoding="utf-8")
        item_file = self.tmp / "item-zones.csv"
        item_file.write_text("itemId,zoneId\n" + "".join("%s,%s\n" % kv for kv in sorted(items.items())),
                             encoding="utf-8")
        return ["key", "--dump", str(dump), "--zones", str(zone_file), "--item-zones", str(item_file),
                "--exposure", str(EXPOSURE), "--today", TODAY]

    def run_oracle(self, args):
        return subprocess.run([sys.executable, "-I", str(ORACLE), *args], cwd=ROOT,
                              capture_output=True, text=True)

    def key(self, rows, **kw):
        out = self.tmp / "key.json"
        p = self.run_oracle(self.inputs(rows, **kw) + ["--out", str(out)])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        return json.loads(out.read_text(encoding="utf-8"))

    @staticmethod
    def zone(key, zone_id):
        found = [z for z in key["runs"][0]["zones"] if z["zone"] == zone_id]
        if len(found) != 1:
            raise AssertionError("zone %s appears %d times in the run" % (zone_id, len(found)))
        return found[0]


def filler_rows():
    """The smallest rows that give every dump tag at least one row."""
    return [lot("x-lot", "PART016", 1, "2027-06-01"), bom("PROD900", "PART016"),
            order("x-order", "CUST900", "CLOSED", day("2026-12-01")), line("x-order", "PROD900")]


class SlotRule(OracleCase):
    def seven_lots(self):
        # uid order differs from expiry order; u-e and u-f share an expiry and are given in reverse
        return [lot("u-g", "PART001", 10, "2027-01-07"),
                lot("u-f", "PART001", 10, "2027-01-05"),
                lot("u-e", "PART001", 10, "2027-01-05"),
                lot("u-d", "PART001", 10, "2027-01-04"),
                lot("u-c", "PART001", 10, "2027-01-03"),
                lot("u-b", "PART001", 10, "2027-01-02"),
                lot("u-z", "PART001", 10, "2027-01-01")] + filler_rows()

    def test_lots_after_the_fifth_go_to_the_overflow_zone(self):
        key = self.key(self.seven_lots())
        got = {x["uid"]: (x["rank"], x["zone"], x["placement"])
               for x in key["lot_zones"]["lots"] if x["item"] == "PART001"}
        self.assertEqual(got, {"u-z": (1, "STORAGE", "normal"),
                               "u-b": (2, "STORAGE", "normal"),
                               "u-c": (3, "STORAGE", "normal"),
                               "u-d": (4, "STORAGE", "normal"),
                               "u-e": (5, "STORAGE", "normal"),
                               "u-f": (6, "DOCK", "overflow"),
                               "u-g": (7, "DOCK", "overflow")})
        self.assertEqual(key["lot_zones"]["counts"], {"STORAGE": 6, "DOCK": 2})

    def test_zones_come_in_exposure_rank_order(self):
        key = self.key(self.seven_lots())
        self.assertEqual([z["zone"] for z in key["runs"][0]["zones"]], ["DOCK", "STORAGE"])
        self.assertEqual(self.zone(key, "DOCK")["exposed"], ["u-f", "u-g"])
        self.assertEqual(self.zone(key, "DOCK")["first_lot"], "u-f")
        self.assertEqual(self.zone(key, "DOCK")["units"], 20)

    def test_the_slot_limit_applies_to_soft_items_only(self):
        rows = [lot("n-%d" % i, "PART016", 1, "2027-02-0%d" % i) for i in range(1, 8)]
        key = self.key(rows + filler_rows()[1:])
        self.assertEqual(key["lot_zones"]["counts"], {"STORAGE": 7, "DOCK": 0})
        self.assertEqual({x["placement"] for x in key["lot_zones"]["lots"]}, {"normal"})


class ExposureRule(OracleCase):
    def test_zero_quantity_takes_a_slot_but_is_not_exposed(self):
        rows = [lot("u-1", "PART001", 0, "2027-01-01")]
        rows += [lot("u-%d" % i, "PART001", 5, "2027-01-0%d" % i) for i in range(2, 7)]
        key = self.key(rows + filler_rows())
        by_uid = {x["uid"]: x for x in key["lot_zones"]["lots"]}
        self.assertEqual((by_uid["u-1"]["rank"], by_uid["u-1"]["zone"]), (1, "STORAGE"))
        self.assertEqual((by_uid["u-6"]["rank"], by_uid["u-6"]["zone"]), (6, "DOCK"))
        self.assertEqual(self.zone(key, "STORAGE")["exposed"], ["u-2", "u-3", "u-4", "u-5"])

    def test_expiry_edge(self):
        rows = [lot("u-old", "PART001", 5, "2026-12-10"), lot("u-now", "PART001", 7, TODAY)]
        storage = self.zone(self.key(rows + filler_rows()), "STORAGE")
        self.assertEqual(storage["exposed"], ["u-now"])
        self.assertEqual((storage["lots"], storage["units"]), (1, 7))

    def test_non_soft_lot_in_the_dock_is_never_exposed(self):
        rows = [lot("u-p", "PART002", 50, "2027-01-01"), bom("PROD002", "PART002"),
                order("o-1", "CUST001", "OPEN", day(TODAY)), line("o-1", "PROD002")]
        key = self.key(rows)
        self.assertEqual(key["lot_zones"]["counts"], {"STORAGE": 0, "DOCK": 1})
        dock = self.zone(key, "DOCK")
        self.assertEqual((dock["exposed"], dock["lots"], dock["units"], dock["first_lot"]), ([], 0, 0, ""))
        self.assertEqual((dock["baskets"], dock["orders"], dock["order_uids"], dock["stores"]),
                         ([], 0, [], []))


class OrderRule(OracleCase):
    def base(self):
        return [lot("u-1", "PART001", 5, "2027-01-01"), lot("u-3", "PART003", 5, "2027-01-02"),
                bom("PROD001", "PART001"), bom("PROD003", "PART003"), bom("PROD009", "PART016")]

    def test_window_edges_and_status(self):
        rows = self.base() + [
            order("o-edge", "CUST001", "OPEN", day("2026-12-18")),
            order("o-last", "CUST001", "OPEN", "2026-12-17 23:00:00"),
            order("o-late", "CUST002", "OPEN", day("2026-11-01")),
            order("o-part", "CUST003", "PARTIALSHIP", day("2026-12-12")),
            order("o-done", "CUST003", "CLOSED", day("2026-12-12")),
            order("o-none", "CUST004", "OPEN", ""),
            order("o-other", "CUST005", "OPEN", day("2026-12-12")),
        ]
        rows += [line(u, "PROD001") for u in ("o-edge", "o-last", "o-late", "o-part", "o-done", "o-none")]
        rows += [line("o-other", "PROD009")]
        key = self.key(rows)
        self.assertEqual(key["runs"][0]["window_end"], "2026-12-18 00:00:00")
        storage = self.zone(key, "STORAGE")
        self.assertEqual(storage["order_uids"], ["o-last", "o-late"])
        self.assertEqual(storage["orders"], 2)
        self.assertEqual(storage["stores"], [{"id": "CUST002", "orders": 1, "earliest": "2026-11-01"},
                                             {"id": "CUST001", "orders": 1, "earliest": "2026-12-17"}])

    def test_status_is_compared_like_sql_without_case(self):
        # The stored values are "Open" and "PartialShip"; SQL's default collation ignores case.
        rows = self.base() + [
            order("o-open", "CUST001", "Open", day("2026-12-12")),
            order("o-part", "CUST002", "PartialShip", day("2026-12-12")),
            line("o-open", "PROD001"), line("o-part", "PROD001"),
        ]
        self.assertEqual(self.zone(self.key(rows), "STORAGE")["order_uids"], ["o-open"])

    def test_an_order_with_two_affected_baskets_counts_once_in_the_total(self):
        rows = self.base() + [
            order("o-both", "CUST001", "OPEN", day("2026-12-14")),
            order("o-one", "CUST001", "OPEN", day("2026-12-12")),
            line("o-both", "PROD001"), line("o-both", "PROD003"), line("o-both", "PROD003"),
            line("o-one", "PROD003"),
        ]
        storage = self.zone(self.key(rows), "STORAGE")
        self.assertEqual(storage["baskets"], [{"id": "PROD003", "orders": 2}, {"id": "PROD001", "orders": 1}])
        self.assertEqual(storage["orders"], 2)
        self.assertEqual(storage["stores"], [{"id": "CUST001", "orders": 2, "earliest": "2026-12-12"}])

    def test_a_dependent_basket_without_an_affected_order_is_listed(self):
        rows = self.base() + [order("o-1", "CUST001", "OPEN", day(TODAY)), line("o-1", "PROD003")]
        storage = self.zone(self.key(rows), "STORAGE")
        self.assertEqual(storage["baskets"], [{"id": "PROD003", "orders": 1}, {"id": "PROD001", "orders": 0}])


class Inputs(OracleCase):
    def test_item_without_a_zone_stops_the_oracle(self):
        rows = [lot("u-1", "PART099", 5, "2027-01-01")] + filler_rows()
        p = self.run_oracle(self.inputs(rows) + ["--out", str(self.tmp / "key.json")])
        self.assertNotEqual(p.returncode, 0, p.stdout)
        self.assertIn("PART099", p.stderr)
        self.assertFalse((self.tmp / "key.json").exists())

    def test_unknown_zone_stops_the_oracle(self):
        items = dict(ITEMS, PART016="ATTIC")
        p = self.run_oracle(self.inputs(filler_rows(), items=items) + ["--out", str(self.tmp / "key.json")])
        self.assertNotEqual(p.returncode, 0, p.stdout)
        self.assertIn("ATTIC", p.stderr)

    def test_row_with_a_wrong_field_count_stops_the_oracle(self):
        rows = filler_rows() + [("LOT", "u-short", "PART016")]
        p = self.run_oracle(self.inputs(rows) + ["--out", str(self.tmp / "key.json")])
        self.assertNotEqual(p.returncode, 0, p.stdout)
        self.assertIn("LOT", p.stderr)

    def test_tag_without_a_row_stops_the_oracle(self):
        rows = [r for r in filler_rows() if r[0] != "BOM"]
        p = self.run_oracle(self.inputs(rows) + ["--out", str(self.tmp / "key.json")])
        self.assertNotEqual(p.returncode, 0, p.stdout)
        self.assertIn("BOM", p.stderr)

    def test_soft_list_comes_from_exposure(self):
        key = self.key(filler_rows())
        self.assertEqual(key["soft_items"], ["PART001", "PART003", "PART004", "PART005", "PART006"])


class Check(OracleCase):
    def written(self):
        rows = [lot("u-1", "PART001", 5, "2027-01-01"), bom("PROD001", "PART001"),
                order("o-edge", "CUST001", "OPEN", day("2026-12-18")), line("o-edge", "PROD001")]
        args = self.inputs(rows)
        out = str(self.tmp / "key.json")
        p = self.run_oracle(args + ["--out", out])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        return args, out

    def test_check_of_an_unchanged_dump_matches(self):
        args, out = self.written()
        p = self.run_oracle(args + ["--check", out])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        self.assertIn("ZONE-ORACLE-MATCH", p.stdout.splitlines())

    def test_check_with_a_changed_rule_prints_differences(self):
        args, out = self.written()
        p = self.run_oracle(args + ["--window-days", "8", "--check", out])
        self.assertEqual(p.returncode, 1, p.stdout + p.stderr)
        self.assertNotIn("ZONE-ORACLE-MATCH", p.stdout)
        self.assertIn("window_days", p.stdout)


if __name__ == "__main__":
    unittest.main()
