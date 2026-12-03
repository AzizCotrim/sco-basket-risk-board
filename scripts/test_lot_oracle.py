#!/usr/bin/env python3
"""Host unittest for the lot oracle scripts/lot_oracle.py (plan 04-04, D-25 to D-27).

Every case builds small synthetic dump rows, so no IRIS and no dataset row is needed. The rules
are tested on the oracle's pure functions; the command line is run on synthetic files in a
temporary directory. The only real file read is src/BasketRisk/Humidity/Exposure.cls, the single
source of the soft-item list (D-06).

Usage:
    python3 -I scripts/test_lot_oracle.py
"""
import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ORACLE = ROOT / "scripts" / "lot_oracle.py"
EXPOSURE = ROOT / "src" / "BasketRisk" / "Humidity" / "Exposure.cls"

TODAY = "2026-12-11"
WINDOW = 21
SOFT = ["PART001", "PART003", "PART004", "PART005", "PART006"]
ZONES = ["DOCK", "PICKING", "RECEIVING", "STORAGE"]


def load_oracle():
    spec = importlib.util.spec_from_file_location("lot_oracle", ORACLE)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def lot(uid, item, quantity, expires, zone="STORAGE"):
    """A lot with its zone link; zone None leaves the lot unlinked."""
    expires = expires if " " in expires else expires + " 10:00:00"
    rows = [("LOT", uid, item, str(quantity), expires)]
    if zone:
        rows.append(("LINK", uid, zone))
    return rows


def product(uid, name=None):
    return [("PRODUCT", uid, uid + " name" if name is None else name)]


def bom(basket, item, quantity=1):
    return [("BOM", basket, item, str(quantity))]


def zone_rows():
    return [("ZONE", z) for z in ZONES]


def flatten(groups):
    return [row for group in groups for row in group]


class PureCase(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.oracle = load_oracle()

    def data(self, *groups):
        rows = {tag: [] for tag in self.oracle.TABLES}
        for row in flatten(groups) + zone_rows():
            rows[row[0]].append(list(row[1:]))
        return self.oracle.make_data(rows, SOFT)

    def next(self, item, data, holds=None, today=TODAY, window=WINDOW):
        return self.oracle.next_result(item, today, window, holds or {}, data)


class Boundaries(PureCase):
    def test_the_second_before_today_is_expired(self):
        self.assertEqual(self.oracle.classify("2026-12-10 23:59:59", TODAY, WINDOW), ("expired", -1))

    def test_today_at_midnight_is_expiring_soon_with_day_zero(self):
        self.assertEqual(self.oracle.classify("2026-12-11 00:00:00", TODAY, WINDOW), ("expiringSoon", 0))

    def test_day_twenty_is_expiring_soon(self):
        self.assertEqual(self.oracle.classify("2026-12-31 08:00:00", TODAY, WINDOW), ("expiringSoon", 20))

    def test_day_twenty_one_at_midnight_is_good(self):
        self.assertEqual(self.oracle.classify("2027-01-01 00:00:00", TODAY, WINDOW), ("good", 21))

    def test_a_lot_without_a_timestamp_is_never_classified(self):
        with self.assertRaises(SystemExit):
            self.oracle.classify("", TODAY, WINDOW)


class Fefo(PureCase):
    def test_lots_with_the_same_expiry_are_ordered_by_uid(self):
        data = self.data(product("PART002"), bom("PROD900", "PART002"),
                         lot("u-b", "PART002", 5, "2027-02-01"),
                         lot("u-c", "PART002", 5, "2027-01-15"),
                         lot("u-a", "PART002", 5, "2027-02-01"))
        self.assertEqual([x["uid"] for x in self.oracle.item_lots("PART002", data)], ["u-c", "u-a", "u-b"])

    def test_a_zero_quantity_lot_is_in_no_list(self):
        data = self.data(product("PART002"), bom("PROD900", "PART002"),
                         lot("u-0-old", "PART002", 0, "2026-11-01"),
                         lot("u-0-good", "PART002", 0, "2027-01-02"),
                         lot("u-old", "PART002", 3, "2026-12-01"),
                         lot("u-good", "PART002", 4, "2027-03-01"))
        self.assertEqual([x["uid"] for x in self.oracle.item_lots("PART002", data)], ["u-old", "u-good"])
        status, body = self.next("PART002", data)
        self.assertEqual(status, 200)
        self.assertEqual(body["lot"]["uid"], "u-good")
        self.assertEqual([x["uid"] for x in body["skipped"]], ["u-old"])


class Next(PureCase):
    def test_the_body_has_the_contract_keys_in_order(self):
        data = self.data(product("PART004", "Gingerbread"), bom("PROD900", "PART004"),
                         lot("u-1", "PART004", 7, "2026-12-01", "DOCK"),
                         lot("u-2", "PART004", 8, "2026-12-20", "STORAGE"),
                         lot("u-3", "PART004", 9, "2027-01-01 11:05:00", "STORAGE"))
        status, body = self.next("PART004", data, {"STORAGE": "alert"})
        self.assertEqual(status, 200)
        self.assertEqual(list(body), ["item", "name", "today", "expiryWindowDays", "lot", "reason", "skipped"])
        self.assertEqual(body["lot"], {"uid": "u-3", "item": "PART004", "name": "Gingerbread", "quantity": 9,
                                       "expirationDate": "2027-01-01 11:05:00", "daysToExpiry": 21,
                                       "zone": "STORAGE", "zoneIssue": {"zone": "STORAGE", "level": "alert"}})
        self.assertEqual(list(body["lot"]), ["uid", "item", "name", "quantity", "expirationDate",
                                             "daysToExpiry", "zone", "zoneIssue"])
        self.assertIsNone(body["reason"])
        self.assertEqual(body["skipped"], [
            {"uid": "u-1", "quantity": 7, "expirationDate": "2026-12-01 10:00:00", "daysToExpiry": -10,
             "zone": "DOCK", "reason": "expired"},
            {"uid": "u-2", "quantity": 8, "expirationDate": "2026-12-20 10:00:00", "daysToExpiry": 9,
             "zone": "STORAGE", "reason": "expiringSoon"}])

    def test_a_held_first_good_lot_is_returned_and_flagged_not_skipped(self):
        data = self.data(product("PART001"), bom("PROD900", "PART001"),
                         lot("u-held", "PART001", 5, "2027-02-01", "DOCK"),
                         lot("u-free", "PART001", 5, "2027-03-01", "PICKING"))
        status, body = self.next("PART001", data, {"DOCK": "critical"})
        self.assertEqual(status, 200)
        self.assertEqual(body["lot"]["uid"], "u-held")
        self.assertEqual(body["lot"]["zoneIssue"], {"zone": "DOCK", "level": "critical"})
        self.assertEqual(body["skipped"], [])

    def test_a_non_soft_lot_in_a_holding_zone_has_no_zone_issue(self):
        data = self.data(product("PART002"), bom("PROD900", "PART002"),
                         lot("u-1", "PART002", 5, "2027-02-01", "DOCK"))
        _, body = self.next("PART002", data, {"DOCK": "critical"})
        self.assertEqual(body["lot"]["zone"], "DOCK")
        self.assertIsNone(body["lot"]["zoneIssue"])

    def test_an_item_with_only_old_lots_has_no_good_lot(self):
        data = self.data(product("PART002"), bom("PROD900", "PART002"),
                         lot("u-1", "PART002", 5, "2026-12-01"))
        status, body = self.next("PART002", data)
        self.assertEqual((status, body["lot"], body["reason"]), (200, None, "noGoodLot"))
        self.assertEqual([x["uid"] for x in body["skipped"]], ["u-1"])

    def test_an_item_with_no_stock_says_so(self):
        data = self.data(product("PART002"), bom("PROD900", "PART002"),
                         lot("u-1", "PART002", 0, "2027-02-01"))
        status, body = self.next("PART002", data)
        self.assertEqual((status, body["lot"], body["reason"], body["skipped"]), (200, None, "noStock", []))


class Holds(PureCase):
    def final(self, *entries):
        return [{"zone": z, "status": s, "issue_level": level} for z, s, level in entries]

    def test_closed_and_none_do_not_hold(self):
        got = self.oracle.holds_from(self.final(("DOCK", "closed", "alert"), ("PICKING", "none", "")))
        self.assertEqual(got, {})

    def test_any_other_status_holds_even_an_empty_one(self):
        got = self.oracle.holds_from(self.final(("DOCK", "open", "critical"),
                                                ("RECEIVING", "workflow", "alert"),
                                                ("STORAGE", "", "")))
        self.assertEqual(got, {"DOCK": "critical", "RECEIVING": "alert", "STORAGE": ""})

    def test_an_empty_level_still_flags_the_lot(self):
        data = self.data(product("PART001"), bom("PROD900", "PART001"),
                         lot("u-1", "PART001", 5, "2027-02-01", "STORAGE"))
        _, body = self.next("PART001", data, {"STORAGE": ""})
        self.assertEqual(body["lot"]["zoneIssue"], {"zone": "STORAGE", "level": ""})


class CliCase(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)

    def rows(self):
        return flatten([product("PART004"), bom("PROD900", "PART004"),
                        lot("u-old", "PART004", 7, "2026-12-01", "DOCK"),
                        lot("u-good", "PART004", 9, "2027-01-01", "STORAGE"),
                        zone_rows()])

    def inputs(self, zone_key_lots=None):
        """Writes the dump, the humidity key and the zone key; returns the common arguments."""
        dump = self.tmp / "dump.tsv"
        dump.write_text("".join("@@" + "\t".join(r) + "\n" for r in self.rows()), encoding="utf-8")
        humidity = self.tmp / "humidity.json"
        final = [{"zone": "STORAGE", "status": "open", "issue_level": "alert"},
                 {"zone": "DOCK", "status": "closed", "issue_level": "alert"}]
        humidity.write_text(json.dumps({"runs": [
            {"today": TODAY, "until": "2026-11-26T23:00", "final": []},
            {"today": TODAY, "until": "2026-11-26T17:00", "final": final}]}), encoding="utf-8")
        if zone_key_lots is None:
            zone_key_lots = [("u-old", "DOCK"), ("u-good", "STORAGE")]
        zone_key = self.tmp / "zone-key.json"
        zone_key.write_text(json.dumps({"lot_zones": {"lots": [
            {"uid": uid, "zone": zone} for uid, zone in zone_key_lots]}}), encoding="utf-8")
        return ["key", "--dump", str(dump), "--humidity-key", str(humidity), "--zone-key", str(zone_key),
                "--exposure", str(EXPOSURE), "--today", TODAY, "--window-days", "21"]

    def run_oracle(self, args):
        return subprocess.run([sys.executable, "-I", str(ORACLE), *args], cwd=ROOT,
                              capture_output=True, text=True)


class CommandLine(CliCase):
    def test_the_key_holds_case_two_with_the_state_a_hold(self):
        out = self.tmp / "key.json"
        p = self.run_oracle(self.inputs() + ["--out", str(out)])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        key = json.loads(out.read_text(encoding="utf-8"))
        self.assertEqual(key["states"]["A"]["holds"], {"STORAGE": "alert"})
        self.assertEqual(key["states"]["B"]["holds"], {})
        self.assertEqual(key["soft_items"], SOFT)
        self.assertEqual((key["today"], key["expiry_window_days"]), (TODAY, 21))
        self.assertEqual(key["dump"], {"LOT": 2, "PRODUCT": 1, "BOM": 1, "LINK": 2, "ZONE": 4})
        case = [c for c in key["cases"] if c["n"] == 2][0]
        self.assertEqual((case["state"], case["endpoint"], case["arg"], case["status"]),
                         ("A", "next", "PART004", 200))
        self.assertEqual(case["body"]["lot"]["uid"], "u-good")
        self.assertEqual(case["body"]["lot"]["zoneIssue"], {"zone": "STORAGE", "level": "alert"})

    def test_a_link_that_differs_from_the_zone_key_stops_and_names_the_lot(self):
        args = self.inputs(zone_key_lots=[("u-old", "DOCK"), ("u-good", "PICKING")])
        p = self.run_oracle(args + ["--out", str(self.tmp / "key.json")])
        self.assertNotEqual(p.returncode, 0)
        self.assertIn("u-good", p.stderr)
        self.assertFalse((self.tmp / "key.json").exists())

    def test_a_lot_of_the_zone_key_without_a_dumped_link_stops_and_names_the_lot(self):
        args = self.inputs(zone_key_lots=[("u-old", "DOCK"), ("u-good", "STORAGE"), ("u-lost", "DOCK")])
        p = self.run_oracle(args + ["--out", str(self.tmp / "key.json")])
        self.assertNotEqual(p.returncode, 0)
        self.assertIn("u-lost", p.stderr)

    def test_check_matches_an_unchanged_dump_and_reports_a_changed_window(self):
        args = self.inputs()
        out = self.tmp / "key.json"
        self.assertEqual(self.run_oracle(args + ["--out", str(out)]).returncode, 0)
        same = self.run_oracle(args + ["--check", str(out)])
        self.assertEqual(same.returncode, 0, same.stdout + same.stderr)
        self.assertIn("LOT-ORACLE-MATCH", same.stdout.splitlines())
        changed = self.run_oracle(args + ["--window-days", "20", "--check", str(out)])
        self.assertEqual(changed.returncode, 1, changed.stdout + changed.stderr)
        self.assertNotIn("LOT-ORACLE-MATCH", changed.stdout)
        self.assertIn("expiry_window_days", changed.stdout)


if __name__ == "__main__":
    unittest.main()
