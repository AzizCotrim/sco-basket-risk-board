#!/usr/bin/env python3
"""Host unittest for the briefing oracle scripts/briefing_oracle.py (plan 05-01, D-35).

Every case builds small synthetic dump rows, so no IRIS and no dataset row is needed. The rules are
tested on the oracle's pure functions; the command line is run on synthetic files in a temporary
directory. The only real file read is src/BasketRisk/Humidity/Exposure.cls, the single source of the
soft-item list (Phase 4 D-06).

Usage:
    python3 -I scripts/test_briefing_oracle.py
"""
import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ORACLE = ROOT / "scripts" / "briefing_oracle.py"
EXPOSURE = ROOT / "src" / "BasketRisk" / "Humidity" / "Exposure.cls"

TODAY = "2026-12-11"
WINDOW = 21
ORDER_WINDOW = 7
SOFT = ["PART001", "PART003", "PART004", "PART005", "PART006"]
ZONES = ["DOCK", "PICKING", "RECEIVING", "STORAGE"]
BOARD = {"complete": True, "lastHour": "2026-11-26T17:00"}
PREFIX = "BasketRisk-humidity-"


def load_oracle():
    spec = importlib.util.spec_from_file_location("briefing_oracle", ORACLE)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def ship(uid, supplier, committed, requested, actual=""):
    """A supply shipment row; times may be written as a day, which means 10:00:00."""
    def stamp(text):
        return text + " 10:00:00" if text and " " not in text else text
    return [("SHIP", uid, supplier, stamp(committed), stamp(requested), stamp(actual))]


def line(shipment, item, po, quantity=1):
    return [("SHIPLINE", shipment, item, po, str(quantity))]


def supplier(uid, name=None):
    return [("SUPPLIER", uid, uid + " name" if name is None else name)]


def product(uid, name=None):
    return [("PRODUCT", uid, uid + " name" if name is None else name)]


def bom(basket, item, quantity=1):
    return [("BOM", basket, item, str(quantity))]


def lot(uid, item, quantity, expires, zone="STORAGE"):
    expires = expires if " " in expires else expires + " 10:00:00"
    rows = [("LOT", uid, item, str(quantity), expires)]
    if zone:
        rows.append(("LINK", uid, zone))
    return rows


def issue(uid, status="open", severity="3", description="an issue"):
    return [("ISSUE", uid, status, severity, description)]


def zone_rows():
    return [("ZONE", z) for z in ZONES]


def flatten(groups):
    return [row for group in groups for row in group]


class PureCase(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.oracle = load_oracle()

    def model(self, *groups):
        rows = {tag: [] for tag in self.oracle.TABLES}
        for row in flatten(groups) + zone_rows():
            rows[row[0]].append(list(row[1:]))
        return self.oracle.make_model(rows, SOFT)


class LateRule(PureCase):
    def card(self, committed, requested, actual="", today=TODAY):
        model = self.model(supplier("SUP-1"), ship("S1", "SUP-1", committed, requested, actual),
                           line("S1", "PART001", "PO-1", 10))
        return self.oracle.late_card(model, today)

    def test_committed_today_with_the_same_requested_day_is_neither(self):
        card = self.card("2026-12-11 10:00:00", "2026-12-11 00:00:00")
        self.assertEqual((card["overduePos"], card["promisedLatePos"], card["bothPos"]), (0, 0, 0))

    def test_committed_the_day_before_today_is_overdue(self):
        card = self.card("2026-12-10 23:00:00", "2026-12-10 23:00:00")
        self.assertEqual((card["overduePos"], card["overdueUnits"], card["promisedLatePos"]), (1, 10, 0))

    def test_committed_the_day_after_the_requested_day_is_promised_late(self):
        card = self.card("2026-12-12 00:00:00", "2026-12-11 08:00:00")
        self.assertEqual((card["overduePos"], card["promisedLatePos"], card["promisedLateUnits"]), (0, 1, 10))

    def test_a_later_time_on_the_requested_day_is_not_promised_late(self):
        card = self.card("2026-12-12 23:59:59", "2026-12-12 00:00:00")
        self.assertEqual(card["promisedLatePos"], 0)

    def test_a_delivered_shipment_is_neither(self):
        card = self.card("2026-12-01 10:00:00", "2026-11-20 10:00:00", actual="2026-12-02 09:00:00")
        self.assertEqual((card["overduePos"], card["promisedLatePos"]), (0, 0))

    def test_the_card_has_the_contract_keys_in_order(self):
        card = self.card("2026-12-10 10:00:00", "2026-12-10 10:00:00")
        self.assertEqual(list(card), ["state", "fix", "overduePos", "overdueUnits", "promisedLatePos",
                                      "promisedLateUnits", "bothPos"])
        self.assertEqual((card["state"], card["fix"]), ("ok", None))


class LateCard(PureCase):
    def test_two_shipments_one_late_both_ways_and_one_only_overdue(self):
        model = self.model(supplier("SUP-1"),
                           ship("S1", "SUP-1", "2026-12-05", "2026-12-01"), line("S1", "PART001", "PO-1", 100),
                           line("S1", "PART002", "PO-1", 50),
                           ship("S2", "SUP-1", "2026-12-06", "2026-12-06"), line("S2", "PART001", "PO-2", 7))
        card = self.oracle.late_card(model, TODAY)
        self.assertEqual((card["overduePos"], card["overdueUnits"]), (2, 157))
        self.assertEqual((card["promisedLatePos"], card["promisedLateUnits"]), (1, 150))
        self.assertEqual(card["bothPos"], 1)

    def test_a_po_on_two_lines_is_counted_once(self):
        model = self.model(supplier("SUP-1"),
                           ship("S1", "SUP-1", "2026-12-05", "2026-12-05"),
                           line("S1", "PART001", "PO-1", 3), line("S1", "PART002", "PO-1", 4))
        card = self.oracle.late_card(model, TODAY)
        self.assertEqual((card["overduePos"], card["overdueUnits"]), (1, 7))

    def test_no_shipment_at_all_is_no_data(self):
        card = self.oracle.late_card(self.model(supplier("SUP-1")), TODAY)
        self.assertEqual(card, {"state": "noData", "fix": None})


class Untrusted(PureCase):
    def stops(self, *groups):
        with self.assertRaises(SystemExit) as caught:
            self.oracle.late_card(self.model(*groups), TODAY)
        return str(caught.exception)

    def test_an_in_transit_shipment_without_a_committed_time_stops_and_names_it(self):
        message = self.stops(supplier("SUP-1"), ship("S-NO-COMMIT", "SUP-1", "", "2026-12-01"),
                             line("S-NO-COMMIT", "PART001", "PO-1"))
        self.assertIn("S-NO-COMMIT", message)

    def test_an_in_transit_shipment_without_a_requested_time_stops_and_names_it(self):
        message = self.stops(supplier("SUP-1"), ship("S-NO-REQ", "SUP-1", "2026-12-01", ""),
                             line("S-NO-REQ", "PART001", "PO-1"))
        self.assertIn("S-NO-REQ", message)

    def test_an_in_transit_shipment_without_a_line_stops_and_names_it(self):
        message = self.stops(supplier("SUP-1"), ship("S-NO-LINE", "SUP-1", "2026-12-01", "2026-12-01"))
        self.assertIn("S-NO-LINE", message)

    def test_a_line_without_a_purchase_order_stops_and_names_the_shipment(self):
        message = self.stops(supplier("SUP-1"), ship("S-NO-PO", "SUP-1", "2026-12-01", "2026-12-01"),
                             line("S-NO-PO", "PART001", ""))
        self.assertIn("S-NO-PO", message)

    def test_a_shipment_of_an_unknown_supplier_stops_and_names_it(self):
        message = self.stops(supplier("SUP-1"), ship("S1", "SUP-GHOST", "2026-12-01", "2026-12-01"),
                             line("S1", "PART001", "PO-1"))
        self.assertIn("SUP-GHOST", message)

    def test_a_timestamp_that_is_not_a_timestamp_stops(self):
        message = self.stops(supplier("SUP-1"), ship("S-BAD", "SUP-1", "next week", "2026-12-01"),
                             line("S-BAD", "PART001", "PO-1"))
        self.assertIn("S-BAD", message)


KPI_FIX = "Run scripts/setup_briefing.sh to create the supplier KPI and build the cube, then press Refresh briefing."


class Pct(PureCase):
    def test_halves_round_up_and_a_tiny_share_is_never_zero(self):
        cases = [((1, 8), "12.5"), ((1, 16), "6.3"), ((1, 3000), "<0.1"), ((0, 5), "0.0"),
                 ((994, 1667), "59.6"), ((673, 1667), "40.4"), ((5, 5), "100.0"), ((1, 1600), "0.1"),
                 ((1, 1000), "0.1"), ((1, 2000), "0.1"), ((1, 2001), "<0.1")]
        for (count, base), expected in cases:
            with self.subTest(count=count, base=base):
                self.assertEqual(self.oracle.percent(count, base), expected)

    def test_a_zero_base_is_an_error_never_a_zero(self):
        with self.assertRaises(ValueError):
            self.oracle.percent(0, 0)


class Status(PureCase):
    def test_the_boundaries_of_d48_are_strict(self):
        cases = [((35, 100), "below"), ((40, 100), "watching"), ((401, 1000), "warning"),
                 ((107, 269), "watching"), ((91, 276), "below"), ((350, 1000), "below"),
                 ((351, 1000), "watching"), ((400, 1000), "watching"), ((0, 10), "below"),
                 ((10, 10), "warning")]
        for (late, base), expected in cases:
            with self.subTest(late=late, base=base):
                self.assertEqual(self.oracle.status_of(late, base), expected)


class LateTolerance(PureCase):
    def stats(self, committed, actual):
        model = self.model(supplier("SUP-1"), ship("S1", "SUP-1", committed, committed, actual),
                           line("S1", "PART001", "PO-1"))
        return self.oracle.on_time_stats(model)["SUP-1"]

    def test_eight_hours_after_the_committed_time_is_not_late(self):
        self.assertEqual(self.stats("2026-12-01 10:00:00", "2026-12-01 18:00:00"), {"delivered": 1, "late": 0})

    def test_one_second_more_is_late(self):
        self.assertEqual(self.stats("2026-12-01 10:00:00", "2026-12-01 18:00:01"), {"delivered": 1, "late": 1})

    def test_early_is_on_time(self):
        self.assertEqual(self.stats("2026-12-05 10:00:00", "2026-12-01 09:00:00"), {"delivered": 1, "late": 0})

    def test_the_tolerance_crosses_midnight(self):
        self.assertEqual(self.stats("2026-12-01 20:00:00", "2026-12-02 04:00:00"), {"delivered": 1, "late": 0})
        self.assertEqual(self.stats("2026-12-01 20:00:00", "2026-12-02 04:00:01"), {"delivered": 1, "late": 1})

    def test_an_in_transit_shipment_is_not_delivered(self):
        model = self.model(supplier("SUP-1"), ship("S1", "SUP-1", "2026-12-01", "2026-12-01"),
                           line("S1", "PART001", "PO-1"))
        self.assertEqual(self.oracle.on_time_stats(model)["SUP-1"], {"delivered": 0, "late": 0})


class OnTime(PureCase):
    def delivered(self, supplier_id, count, late, prefix=None):
        """count delivered shipments of a supplier, late of them 9 hours after the committed time."""
        prefix = prefix or supplier_id
        groups = []
        for n in range(count):
            actual = "2026-12-01 19:00:00" if n < late else "2026-12-01 10:00:00"
            groups.append(ship("%s-%d" % (prefix, n), supplier_id, "2026-12-01 10:00:00", "2026-12-01", actual))
        return groups

    def test_worst_lists_every_supplier_tied_at_the_lowest_share_by_supplier_id(self):
        model = self.model(supplier("SUP-B", "Bravo"), supplier("SUP-A", "Alpha"), supplier("SUP-C", "Charlie"),
                           *self.delivered("SUP-B", 4, 2), *self.delivered("SUP-A", 2, 1),
                           *self.delivered("SUP-C", 10, 1))
        card = self.oracle.on_time_card(model)
        self.assertEqual(card["state"], "ok")
        self.assertEqual([(w["supplier"], w["name"], w["onTimePct"], w["latePct"], w["status"])
                          for w in card["worst"]],
                         [("SUP-A", "Alpha", "50.0", "50.0", "warning"),
                          ("SUP-B", "Bravo", "50.0", "50.0", "warning")])
        self.assertEqual((card["delivered"], card["onTime"], card["late"]), (16, 12, 4))
        self.assertEqual((card["onTimePct"], card["latePct"]), ("75.0", "25.0"))
        self.assertEqual((card["watching"], card["warning"]), (35, 40))

    def test_worst_compares_exact_shares_not_rounded_ones(self):
        # 2 late of 3 is 66.666..% late, 667 late of 1000 is 66.7%: the exact share decides
        model = self.model(supplier("SUP-A"), supplier("SUP-B"),
                           *self.delivered("SUP-A", 3, 2), *self.delivered("SUP-B", 1000, 667))
        card = self.oracle.on_time_card(model)
        self.assertEqual([w["supplier"] for w in card["worst"]], ["SUP-B"])

    def test_the_card_has_the_contract_keys_in_order(self):
        model = self.model(supplier("SUP-A", "Alpha"), *self.delivered("SUP-A", 2, 1))
        card = self.oracle.on_time_card(model)
        self.assertEqual(list(card), ["state", "fix", "delivered", "onTime", "late", "onTimePct", "latePct",
                                      "watching", "warning", "worst"])
        self.assertEqual(list(card["worst"][0]), ["supplier", "name", "onTimePct", "latePct", "status"])

    def test_a_supplier_with_shipments_and_none_delivered_makes_the_card_and_every_row_unavailable(self):
        model = self.model(supplier("SUP-A"), supplier("SUP-B"), supplier("SUP-C"),
                           *self.delivered("SUP-A", 2, 1),
                           ship("S-open", "SUP-B", "2026-12-20", "2026-12-20"), line("S-open", "PART001", "PO-1"))
        self.assertEqual(self.oracle.on_time_card(model), {"state": "unavailable", "fix": KPI_FIX})
        table = self.oracle.suppliers_block(model, TODAY)
        self.assertEqual(table["state"], "ok")
        for row in table["rows"]:
            with self.subTest(supplier=row["supplier"]):
                self.assertEqual(row["onTime"], {"state": "unavailable", "fix": KPI_FIX})

    def test_a_supplier_without_any_shipment_has_no_data(self):
        model = self.model(supplier("SUP-A"), supplier("SUP-B"), *self.delivered("SUP-A", 2, 1))
        rows = {r["supplier"]: r for r in self.oracle.suppliers_block(model, TODAY)["rows"]}
        self.assertEqual(rows["SUP-B"]["onTime"], {"state": "noData", "fix": None})
        self.assertEqual(rows["SUP-A"]["onTime"]["state"], "ok")

    def test_no_shipment_at_all_is_no_data_for_the_card(self):
        model = self.model(supplier("SUP-A"))
        self.assertEqual(self.oracle.on_time_card(model), {"state": "noData", "fix": None})

    def test_a_supplier_row_has_the_contract_keys_in_order(self):
        model = self.model(supplier("SUP-A", "Alpha"), *self.delivered("SUP-A", 4, 1))
        row = self.oracle.suppliers_block(model, TODAY)["rows"][0]
        self.assertEqual(list(row), ["supplier", "name", "overduePos", "promisedLatePos", "onTime"])
        self.assertEqual(list(row["onTime"]), ["state", "fix", "delivered", "onTime", "onTimePct", "latePct",
                                               "status"])
        self.assertEqual((row["onTime"]["delivered"], row["onTime"]["onTime"], row["onTime"]["onTimePct"],
                          row["onTime"]["latePct"], row["onTime"]["status"]), (4, 3, "75.0", "25.0", "below"))


class SupplierTable(PureCase):
    def test_rows_are_ordered_by_overdue_then_promised_late_then_supplier_id(self):
        model = self.model(
            supplier("SUP-1"), supplier("SUP-2"), supplier("SUP-3"), supplier("SUP-4"), supplier("SUP-5"),
            # SUP-4: 2 overdue; SUP-2 and SUP-3 tie on 1 overdue, SUP-3 has a promised late PO too
            ship("A1", "SUP-4", "2026-12-01", "2026-12-01"), line("A1", "PART001", "PO-A1"),
            ship("A2", "SUP-4", "2026-12-02", "2026-12-02"), line("A2", "PART001", "PO-A2"),
            ship("B1", "SUP-2", "2026-12-03", "2026-12-03"), line("B1", "PART001", "PO-B1"),
            ship("C1", "SUP-3", "2026-12-03", "2026-12-03"), line("C1", "PART001", "PO-C1"),
            ship("C2", "SUP-3", "2026-12-20", "2026-12-15"), line("C2", "PART001", "PO-C2"))
        rows = self.oracle.suppliers_block(model, TODAY)["rows"]
        self.assertEqual([(r["supplier"], r["overduePos"], r["promisedLatePos"]) for r in rows],
                         [("SUP-4", 2, 0), ("SUP-3", 1, 1), ("SUP-2", 1, 0), ("SUP-1", 0, 0), ("SUP-5", 0, 0)])

    def test_every_supplier_row_is_listed_even_with_no_late_po(self):
        model = self.model(supplier("SUP-1", "One"), supplier("SUP-2", "Two"))
        table = self.oracle.suppliers_block(model, TODAY)
        self.assertEqual(table["state"], "ok")
        self.assertEqual([(r["supplier"], r["name"]) for r in table["rows"]],
                         [("SUP-1", "One"), ("SUP-2", "Two")])

    def test_without_a_supplier_row_the_table_is_no_data(self):
        self.assertEqual(self.oracle.suppliers_block(self.model(), TODAY), {"state": "noData", "fix": None})


class Expiring(PureCase):
    def card(self, *groups):
        return self.oracle.expiring_card(self.model(*groups), TODAY, WINDOW)

    def test_a_lot_expiring_on_day_21_at_midnight_is_not_expiring(self):
        card = self.card(product("PART002", "Part Two"),
                         lot("u1", "PART002", 10, "2027-01-01 00:00:00"),
                         lot("u2", "PART002", 4, "2026-12-31 23:59:59"))
        self.assertEqual((card["stockUnits"], card["expiringUnits"], card["expiringLots"]), (14, 4, 1))

    def test_expired_units_are_beside_expiring_and_never_inside_it(self):
        card = self.card(lot("old", "PART002", 5, "2026-12-10 23:59:59"), lot("soon", "PART002", 3, "2026-12-11"),
                         lot("good", "PART002", 12, "2027-03-01"))
        self.assertEqual((card["stockUnits"], card["expiringUnits"], card["expiredUnits"]), (20, 3, 5))
        self.assertEqual((card["expiringLots"], card["expiredLots"]), (1, 1))
        self.assertEqual((card["expiringPct"], card["expiredPct"]), ("15.0", "25.0"))

    def test_a_lot_of_quantity_zero_counts_nowhere(self):
        card = self.card(lot("old0", "PART002", 0, "2026-12-01"), lot("soon0", "PART002", 0, "2026-12-12"),
                         lot("good", "PART002", 8, "2027-03-01"))
        self.assertEqual((card["stockUnits"], card["expiringLots"], card["expiredLots"]), (8, 0, 0))
        self.assertEqual(card["items"], [])

    def test_no_units_in_stock_gives_null_shares_and_no_error(self):
        card = self.card(lot("zero", "PART002", 0, "2026-12-12"))
        self.assertEqual((card["state"], card["stockUnits"], card["expiringPct"], card["expiredPct"]),
                         ("ok", 0, None, None))

    def test_no_lot_row_at_all_is_no_data(self):
        self.assertEqual(self.card(product("PART002")), {"state": "noData", "fix": None})

    def test_items_tie_on_units_and_are_ordered_by_item_id_with_the_earliest_day(self):
        card = self.card(product("PART009", "Nine"), product("PART002", "Two"),
                         lot("a", "PART009", 7, "2026-12-20"), lot("b", "PART002", 4, "2026-12-25"),
                         lot("c", "PART002", 3, "2026-12-15 23:00:00"), lot("d", "PART007", 9, "2026-12-30"))
        self.assertEqual(card["items"], [
            {"item": "PART007", "name": None, "units": 9, "earliest": "2026-12-30"},
            {"item": "PART002", "name": "Two", "units": 7, "earliest": "2026-12-15"},
            {"item": "PART009", "name": "Nine", "units": 7, "earliest": "2026-12-20"}])

    def test_the_card_has_the_contract_keys_in_order(self):
        card = self.card(lot("a", "PART002", 4, "2026-12-25"))
        self.assertEqual(list(card), ["state", "fix", "stockUnits", "expiringUnits", "expiringPct",
                                      "expiringLots", "expiredUnits", "expiredPct", "expiredLots", "items"])


class Issues(PureCase):
    def base(self):
        """PROD1 uses PART001 and PART003 (soft) and PART002; PROD2 uses PART001. Lots in DOCK are held."""
        return [product("PROD1", "Basket One"), product("PART001"), product("PART002"), product("PART003"),
                bom("PROD2", "PART001"), bom("PROD1", "PART001"), bom("PROD1", "PART003"),
                bom("PROD1", "PART002"),
                lot("l1", "PART001", 30, "2027-06-01", "DOCK"), lot("l2", "PART002", 50, "2027-06-01", "STORAGE"),
                lot("l3", "PART003", 10, "2027-06-01", "DOCK")]

    def card(self, issues, holds, *extra):
        model = self.model(*self.base(), *extra, *issues)
        return self.oracle.issues_card(model, TODAY, WINDOW, holds, BOARD)

    def test_baskets_are_ordered_by_units_held_then_basket_id_with_names(self):
        card = self.card([issue(PREFIX + "DOCK", "open", "3")], {"DOCK": "critical"})
        row = card["rows"][0]
        self.assertEqual(row["baskets"], [{"basket": "PROD1", "name": "Basket One", "units": 40},
                                          {"basket": "PROD2", "name": None, "units": 30}])
        self.assertEqual((card["total"], card["humidity"], card["other"], card["noBaskets"]), (1, 1, 0, []))

    def test_equal_units_are_ordered_by_basket_id(self):
        extra = [bom("PROD0", "PART001")]
        card = self.card([issue(PREFIX + "DOCK", "open", "3")], {"DOCK": "critical"}, *extra)
        self.assertEqual([(b["basket"], b["units"]) for b in card["rows"][0]["baskets"]],
                         [("PROD1", 40), ("PROD0", 30), ("PROD2", 30)])

    def test_a_humidity_issue_whose_zone_has_no_held_lot_is_in_no_baskets(self):
        card = self.card([issue(PREFIX + "DOCK", "open", "3"), issue(PREFIX + "RECEIVING", "open", "3")],
                         {"DOCK": "critical", "RECEIVING": "critical"})
        self.assertEqual(card["noBaskets"], ["RECEIVING"])
        self.assertEqual([r["label"] for r in card["rows"]], ["DOCK", "RECEIVING"])
        self.assertEqual(card["rows"][1]["baskets"], [])

    def test_a_zone_whose_soft_lots_are_all_expiring_has_no_baskets_d40(self):
        card = self.card([issue(PREFIX + "PICKING", "open", "2")], {"PICKING": "alert"},
                         lot("p1", "PART001", 9, "2026-12-15", "PICKING"))
        self.assertEqual(card["rows"][0]["baskets"], [])
        self.assertEqual(card["noBaskets"], ["PICKING"])

    def test_status_empty_open_and_in_progress_are_open_and_closed_is_not(self):
        issues = [issue(PREFIX + "DOCK", "", "3"), issue("SCO-1", "open", "1", "Late truck"),
                  issue("SCO-2", "In Progress", "1", "Dock jam"), issue("SCO-3", "closed", "1", "Done"),
                  issue(PREFIX + "STORAGE", "closed", "2")]
        card = self.card(issues, {"DOCK": "critical"})
        self.assertEqual((card["total"], card["humidity"], card["other"]), (3, 1, 2))
        self.assertEqual([(r["uid"], r["status"]) for r in card["rows"]],
                         [(PREFIX + "DOCK", ""), ("SCO-1", "open"), ("SCO-2", "In Progress")])

    def test_other_issues_use_the_description_as_label_and_have_null_level(self):
        card = self.card([issue("SCO-9", "open", "3", "Late truck")], {})
        self.assertEqual(card["rows"], [{"uid": "SCO-9", "type": "other", "label": "Late truck",
                                         "status": "open", "level": None, "baskets": []}])
        self.assertEqual(card["noBaskets"], ["Late truck"])

    def test_the_prefix_with_an_unknown_zone_is_an_other_issue(self):
        card = self.card([issue(PREFIX + "UNKNOWNZONE", "open", "3", "Weird zone")], {})
        self.assertEqual((card["humidity"], card["other"]), (0, 1))
        self.assertEqual((card["rows"][0]["type"], card["rows"][0]["label"], card["rows"][0]["level"]),
                         ("other", "Weird zone", None))

    def test_the_prefix_alone_or_with_a_suffix_is_not_a_humidity_issue(self):
        card = self.card([issue(PREFIX, "open", "3", "Bare"), issue(PREFIX + "DOCK-2", "open", "3", "Suffix")], {})
        self.assertEqual((card["humidity"], card["other"]), (0, 2))

    def test_humidity_rows_come_first_by_label_then_other_rows_by_uid(self):
        issues = [issue("B-other", "open", "1", "b"), issue(PREFIX + "STORAGE", "open", "2"),
                  issue("A-other", "open", "1", "a"), issue(PREFIX + "DOCK", "open", "3")]
        card = self.card(issues, {"DOCK": "critical", "STORAGE": "alert"})
        self.assertEqual([r["uid"] for r in card["rows"]],
                         [PREFIX + "DOCK", PREFIX + "STORAGE", "A-other", "B-other"])
        self.assertEqual([r["level"] for r in card["rows"]], ["critical", "alert", None, None])

    def test_a_humidity_issue_that_differs_from_state_a_stops_with_a_message(self):
        model = self.model(*self.base(), issue(PREFIX + "DOCK", "open", "3"))
        for holds in ({}, {"DOCK": "alert"}, {"DOCK": "critical", "STORAGE": "alert"}):
            with self.subTest(holds=holds):
                with self.assertRaises(SystemExit) as caught:
                    self.oracle.issues_card(model, TODAY, WINDOW, holds, BOARD)
                self.assertIn("state A", str(caught.exception))

    def test_the_card_and_row_have_the_contract_keys_in_order(self):
        card = self.card([issue(PREFIX + "DOCK", "open", "3")], {"DOCK": "critical"})
        self.assertEqual(list(card), ["state", "fix", "total", "humidity", "other", "noBaskets", "rows"])
        self.assertEqual(list(card["rows"][0]), ["uid", "type", "label", "status", "level", "baskets"])
        self.assertEqual(list(card["rows"][0]["baskets"][0]), ["basket", "name", "units"])

    def test_no_open_issue_is_an_ok_card_with_zero(self):
        card = self.card([], {})
        self.assertEqual((card["state"], card["total"], card["rows"], card["noBaskets"]), ("ok", 0, [], []))


class BiRows(PureCase):
    def base(self):
        return [supplier("SUP-1", "One"), supplier("SUP-2", "Two"),
                product("PROD1", "Basket One"), product("PART001", "Item One"),
                bom("PROD1", "PART001"), bom("PROD1", "PART002"), bom("PROD2", "PART002"),
                bom("PROD3", "PART001")]

    def bi(self, *groups, today=TODAY):
        model = self.model(*self.base(), *groups)
        return self.oracle.bi_section(model, today, self.oracle.suppliers_block(model, today))

    def test_a_line_that_is_overdue_and_promised_late_counts_its_units_once(self):
        bi = self.bi(ship("S1", "SUP-1", "2026-12-05", "2026-12-01"), line("S1", "PART001", "PO-1", 100))
        self.assertEqual([(r["supplier"], r["basket"], r["lateUnits"], r["latePos"]) for r in bi["supplierBaskets"]],
                         [("SUP-1", "PROD1", 100, 1), ("SUP-1", "PROD3", 100, 1)])
        self.assertEqual(bi["latePoLines"], [{"po": "PO-1", "supplier": "SUP-1", "item": "PART001",
                                              "itemName": "Item One", "units": 100, "requested": "2026-12-01",
                                              "committed": "2026-12-05", "overdue": True,
                                              "promisedLate": True}])

    def test_next_date_is_the_earliest_committed_day_today_or_later_of_that_supplier(self):
        bi = self.bi(ship("S1", "SUP-1", "2026-12-05", "2026-12-05"), line("S1", "PART001", "PO-1", 10),
                     ship("S2", "SUP-1", "2026-12-20", "2026-12-20"), line("S2", "PART002", "PO-2", 5),
                     ship("S3", "SUP-1", "2026-12-11", "2026-12-11"), line("S3", "PART002", "PO-3", 5),
                     ship("S4", "SUP-2", "2026-12-12", "2026-12-12"), line("S4", "PART001", "PO-4", 5))
        rows = {(r["supplier"], r["basket"]): r for r in bi["supplierBaskets"]}
        # PROD1 of SUP-1: its late PART001 line; the next carrying shipment is S3, committed today
        self.assertEqual(rows[("SUP-1", "PROD1")]["nextDate"], "2026-12-11")
        # a shipment of another supplier never counts
        self.assertNotIn(("SUP-2", "PROD1"), rows)

    def test_next_date_is_none_when_no_in_transit_shipment_is_today_or_later(self):
        bi = self.bi(ship("S1", "SUP-1", "2026-12-05", "2026-12-05"), line("S1", "PART001", "PO-1", 10))
        self.assertEqual({r["nextDate"] for r in bi["supplierBaskets"]}, {"none"})

    def test_a_delivered_shipment_never_sets_the_next_date(self):
        bi = self.bi(ship("S1", "SUP-1", "2026-12-05", "2026-12-05"), line("S1", "PART001", "PO-1", 10),
                     ship("S2", "SUP-1", "2026-12-20", "2026-12-20", "2026-12-20"), line("S2", "PART001", "PO-2", 5))
        self.assertEqual({r["nextDate"] for r in bi["supplierBaskets"]}, {"none"})

    def test_a_basket_without_late_units_has_no_row_and_names_come_from_the_product_table(self):
        bi = self.bi(ship("S1", "SUP-1", "2026-12-20", "2026-12-20"), line("S1", "PART001", "PO-1", 10))
        self.assertEqual(bi["supplierBaskets"], [])
        bi = self.bi(ship("S1", "SUP-1", "2026-12-05", "2026-12-05"), line("S1", "PART002", "PO-1", 10))
        self.assertEqual([(r["basket"], r["basketName"]) for r in bi["supplierBaskets"]],
                         [("PROD1", "Basket One"), ("PROD2", None)])
        self.assertEqual(bi["latePoLines"][0]["itemName"], None)

    def test_rows_are_ordered_by_supplier_then_basket_and_lines_by_po_then_item(self):
        bi = self.bi(ship("S1", "SUP-2", "2026-12-05", "2026-12-05"), line("S1", "PART001", "PO-9", 1),
                     ship("S2", "SUP-1", "2026-12-05", "2026-12-05"), line("S2", "PART002", "PO-8", 1),
                     line("S2", "PART001", "PO-8", 1))
        self.assertEqual([(r["supplier"], r["basket"]) for r in bi["supplierBaskets"]],
                         [("SUP-1", "PROD1"), ("SUP-1", "PROD2"), ("SUP-1", "PROD3"), ("SUP-2", "PROD1"),
                          ("SUP-2", "PROD3")])
        self.assertEqual([(r["po"], r["item"]) for r in bi["latePoLines"]],
                         [("PO-8", "PART001"), ("PO-8", "PART002"), ("PO-9", "PART001")])

    def test_two_lines_of_one_po_and_item_are_summed(self):
        bi = self.bi(ship("S1", "SUP-1", "2026-12-05", "2026-12-05"), line("S1", "PART001", "PO-1", 10),
                     line("S1", "PART001", "PO-1", 5))
        self.assertEqual(bi["latePoLines"][0]["units"], 15)

    def test_a_po_and_item_with_two_dates_or_two_suppliers_stops(self):
        for second in (ship("S2", "SUP-1", "2026-12-06", "2026-12-06"), ship("S2", "SUP-2", "2026-12-05", "2026-12-05")):
            with self.subTest(second=second):
                with self.assertRaises(SystemExit) as caught:
                    self.bi(ship("S1", "SUP-1", "2026-12-05", "2026-12-05"), line("S1", "PART001", "PO-1", 1),
                            second, line("S2", "PART001", "PO-1", 1))
                self.assertIn("PO-1", str(caught.exception))

    def test_ranking_follows_the_supplier_table_with_chase_rank_and_null_for_no_delivery(self):
        bi = self.bi(ship("S1", "SUP-2", "2026-12-05", "2026-12-05"), line("S1", "PART001", "PO-1", 1),
                     ship("D1", "SUP-1", "2026-12-01 10:00:00", "2026-12-01", "2026-12-01 19:00:00"),
                     ship("D2", "SUP-1", "2026-12-01 10:00:00", "2026-12-01", "2026-12-01 10:00:00"))
        ranking = bi["supplierRanking"]
        self.assertEqual(list(ranking[0]), ["supplier", "name", "overduePos", "promisedLatePos", "delivered",
                                            "lateDelivered", "onTimePct", "status", "chaseRank"])
        self.assertEqual([(r["supplier"], r["chaseRank"]) for r in ranking], [("SUP-2", 1), ("SUP-1", 2)])
        self.assertEqual((ranking[0]["delivered"], ranking[0]["onTimePct"], ranking[0]["status"]),
                         (0, None, None))
        self.assertEqual((ranking[1]["delivered"], ranking[1]["lateDelivered"], ranking[1]["onTimePct"],
                          ranking[1]["status"]), (2, 1, "50.0", "warning"))

    def test_the_context_holds_today_and_the_thresholds(self):
        bi = self.bi()
        self.assertEqual(bi["context"], {"businessToday": TODAY, "watching": 35, "warning": 40})
        self.assertEqual(list(bi), ["context", "supplierRanking", "latePoLines", "supplierBaskets"])


class CliCase(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)

    def rows(self):
        return flatten([supplier("SUP-1", "North Pole"), product("PART001"), product("PROD900", "Basket"),
                        bom("PROD900", "PART001"),
                        lot("u-good", "PART001", 9, "2027-01-01", "STORAGE"),
                        ship("S1", "SUP-1", "2026-12-05", "2026-12-01"), line("S1", "PART001", "PO-1", 100),
                        ship("S2", "SUP-1", "2026-12-06", "2026-12-06"), line("S2", "PART001", "PO-2", 7),
                        ship("S3", "SUP-1", "2026-11-01", "2026-11-01", "2026-11-02"),
                        line("S3", "PART001", "PO-3", 5),
                        [("ORDER", "SO-1", "CUST-1", "2026-12-12 00:00:00", "Open")],
                        [("ORDERLINE", "SO-1", "PROD900")], [("CUSTOMER", "CUST-1", "Store One")],
                        issue(PREFIX + "STORAGE", "open", "2"), zone_rows()])

    def inputs(self, rows=None):
        """Writes the dump, the humidity key and the zone key; returns the common arguments."""
        rows = self.rows() if rows is None else rows
        dump = self.tmp / "dump.tsv"
        dump.write_text("".join("@@" + "\t".join(r) + "\n" for r in rows), encoding="utf-8")
        humidity = self.tmp / "humidity.json"
        final = [{"zone": "STORAGE", "status": "open", "issue_level": "alert"},
                 {"zone": "DOCK", "status": "closed", "issue_level": "alert"}]
        humidity.write_text(json.dumps({"runs": [
            {"today": TODAY, "until": "2026-11-26T23:00", "final": []},
            {"today": TODAY, "until": "2026-11-26T17:00", "final": final}]}), encoding="utf-8")
        zone_key = self.tmp / "zone-key.json"
        zone_key.write_text(json.dumps({"lot_zones": {"lots": [
            {"uid": r[1], "zone": r[2]} for r in rows if r[0] == "LINK"]}}), encoding="utf-8")
        return ["key", "--dump", str(dump), "--humidity-key", str(humidity), "--zone-key", str(zone_key),
                "--exposure", str(EXPOSURE), "--today", TODAY, "--window-days", str(WINDOW),
                "--order-window-days", str(ORDER_WINDOW)]

    def run_oracle(self, args):
        return subprocess.run([sys.executable, "-I", str(ORACLE), *args], cwd=ROOT,
                              capture_output=True, text=True)


class CommandLine(CliCase):
    def test_the_key_has_the_contract_layout_and_the_late_card(self):
        out = self.tmp / "key.json"
        p = self.run_oracle(self.inputs() + ["--out", str(out)])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        key = json.loads(out.read_text(encoding="utf-8"))
        self.assertEqual(key["contract"], 1)
        self.assertEqual(key["generatedBy"], "scripts/briefing_oracle.py")
        self.assertEqual(key["state"]["today"], TODAY)
        self.assertEqual(key["state"]["board"], BOARD)
        self.assertEqual(key["data"]["meta"]["todayText"], "Fri, Dec 11, 2026")
        self.assertEqual(key["data"]["meta"]["orderWindowEnd"], "2026-12-18")
        self.assertEqual(key["data"]["board"], {"state": "ok", "fix": None, "complete": True,
                                                "lastHour": "2026-11-26T17:00"})
        late = key["data"]["cards"]["late"]
        self.assertEqual((late["overduePos"], late["overdueUnits"], late["promisedLatePos"],
                          late["promisedLateUnits"], late["bothPos"]), (2, 107, 1, 100, 1))

    def test_check_prints_the_match_line_on_the_same_input(self):
        out = self.tmp / "key.json"
        args = self.inputs()
        self.assertEqual(self.run_oracle(args + ["--out", str(out)]).returncode, 0)
        p = self.run_oracle(args + ["--check", str(out)])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        self.assertIn("BRIEFING-ORACLE-MATCH", p.stdout.splitlines())

    def test_check_reports_a_difference_and_exits_one(self):
        out = self.tmp / "key.json"
        args = self.inputs()
        self.assertEqual(self.run_oracle(args + ["--out", str(out)]).returncode, 0)
        key = json.loads(out.read_text(encoding="utf-8"))
        key["data"]["cards"]["late"]["overduePos"] += 1
        out.write_text(json.dumps(key), encoding="utf-8")
        p = self.run_oracle(args + ["--check", str(out)])
        self.assertEqual(p.returncode, 1)
        self.assertNotIn("BRIEFING-ORACLE-MATCH", p.stdout)
        self.assertIn("overduePos", p.stdout)

    def test_an_untrusted_shipment_stops_the_key_and_writes_nothing(self):
        rows = self.rows() + flatten([ship("S-NO-COMMIT", "SUP-1", "", "2026-12-01"),
                                      line("S-NO-COMMIT", "PART001", "PO-9")])
        out = self.tmp / "key.json"
        p = self.run_oracle(self.inputs(rows=rows) + ["--out", str(out)])
        self.assertNotEqual(p.returncode, 0)
        self.assertIn("S-NO-COMMIT", p.stderr)
        self.assertFalse(out.exists())

    def test_the_key_holds_every_part_one_block_in_the_contract_order(self):
        out = self.tmp / "key.json"
        p = self.run_oracle(self.inputs() + ["--out", str(out)])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        key = json.loads(out.read_text(encoding="utf-8"))
        self.assertEqual(list(key), ["contract", "generatedBy", "inputs", "state", "data", "bi"])
        self.assertEqual(sorted(key["data"]), ["board", "cards", "contract", "meta", "suppliers"])
        self.assertEqual(list(key["data"]["cards"]), ["onTime", "late", "expiring", "issues"])
        self.assertEqual(sorted(key["bi"]), ["context", "latePoLines", "supplierBaskets", "supplierRanking"])
        self.assertEqual(sorted(key["inputs"]), ["dump_sha256", "exposure_sha256", "humidity_key_sha256",
                                                 "lot_oracle_sha256", "zone_key_sha256"])
        self.assertEqual(key["state"], {
            "today": TODAY, "expiryWindowDays": WINDOW, "orderWindowDays": ORDER_WINDOW, "uidPrefix": PREFIX,
            "board": BOARD, "holds": {"STORAGE": "alert"},
            "kpi": {"name": "BasketRiskSupplierLate", "watching": 35, "warning": 40}})
        cards = key["data"]["cards"]
        self.assertEqual((cards["onTime"]["delivered"], cards["onTime"]["onTimePct"]), (1, "0.0"))
        self.assertEqual((cards["expiring"]["stockUnits"], cards["expiring"]["expiringUnits"]), (9, 0))
        self.assertEqual((cards["issues"]["total"], cards["issues"]["noBaskets"]), (1, []))
        self.assertEqual(cards["issues"]["rows"][0]["baskets"],
                         [{"basket": "PROD900", "name": "Basket", "units": 9}])
        self.assertEqual(key["bi"]["latePoLines"][0]["itemName"], "PART001 name")
        self.assertEqual(key["bi"]["supplierBaskets"][0]["basketName"], "Basket")

    def test_a_humidity_issue_that_is_not_in_the_state_a_holds_stops_the_key(self):
        rows = self.rows() + issue(PREFIX + "DOCK", "open", "3")
        out = self.tmp / "key.json"
        p = self.run_oracle(self.inputs(rows=rows) + ["--out", str(out)])
        self.assertNotEqual(p.returncode, 0)
        self.assertIn("state A", p.stderr)
        self.assertFalse(out.exists())

    def test_a_bad_order_window_stops(self):
        args = self.inputs()
        args[args.index("--order-window-days") + 1] = "0"
        p = self.run_oracle(args + ["--out", str(self.tmp / "key.json")])
        self.assertNotEqual(p.returncode, 0)


if __name__ == "__main__":
    unittest.main()
