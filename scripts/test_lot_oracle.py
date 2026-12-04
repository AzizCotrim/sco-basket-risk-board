#!/usr/bin/env python3
"""Host unittest for the lot oracle scripts/lot_oracle.py (plan 04-04, D-25 to D-27; board 04-09,
D-38 to D-40).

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
BOARD = {"complete": True, "lastHour": "2026-11-26T17:00"}
INCOMPLETE = {"complete": False, "lastHour": "2026-11-22T08:00"}
WARNING = " (humidity board incomplete: check again before shipping)"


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

    def next(self, item, data, holds=None, today=TODAY, window=WINDOW, board=BOARD):
        return self.oracle.next_result(item, today, window, holds or {}, board, data)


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
        self.assertEqual(list(body), ["item", "name", "today", "expiryWindowDays", "humidityBoard", "lot",
                                      "reason", "skipped"])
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


class PackableCase(PureCase):
    def packable(self, basket, data, holds=None, today=TODAY, window=WINDOW, board=BOARD):
        return self.oracle.packable_result(basket, today, window, holds or {}, board, data)

    def body(self, basket, data, holds=None, board=BOARD):
        status, body = self.packable(basket, data, holds, board=board)
        self.assertEqual(status, 200, body)
        return body

    @staticmethod
    def component(body, item):
        return [c for c in body["components"] if c["item"] == item][0]


class Packable(PackableCase):
    def basket(self):
        """PROD900 needs 3 PART002 and 2 PART001; PART002 limits it to 4."""
        return self.data(product("PROD900", "Basket"), product("PART001", "Canes"), product("PART002", "Cocoa"),
                         bom("PROD900", "PART002", 3), bom("PROD900", "PART001", 2),
                         lot("c-2", "PART002", 8, "2027-03-01", "PICKING"),
                         lot("c-1", "PART002", 5, "2027-02-01", "DOCK"),
                         lot("c-3", "PART002", 1, "2027-04-01", "DOCK"),
                         lot("c-old", "PART002", 50, "2026-12-01", "DOCK"),
                         lot("a-1", "PART001", 9, "2027-02-01", "PICKING"),
                         lot("a-held", "PART001", 11, "2027-01-15", "DOCK"),
                         lot("a-soon", "PART001", 6, "2026-12-20", "DOCK"),
                         lot("a-zero", "PART001", 0, "2027-01-20", "DOCK"))

    def test_the_body_has_the_contract_keys_in_order(self):
        body = self.body("PROD900", self.basket(), {"DOCK": "critical"})
        self.assertEqual(list(body), ["basket", "name", "today", "expiryWindowDays", "humidityBoard",
                                      "packable", "packableIncludingHeld", "limitingComponents", "summary",
                                      "components", "heldLots"])
        self.assertEqual((body["basket"], body["name"], body["today"], body["expiryWindowDays"]),
                         ("PROD900", "Basket", TODAY, 21))
        self.assertEqual([c["item"] for c in body["components"]], ["PART001", "PART002"])
        for c in body["components"]:
            self.assertEqual(list(c), ["item", "name", "quantityPerBasket", "goodStock", "heldStock",
                                       "maxBaskets", "usedLots", "excludedLots"])

    def test_good_and_held_stock_maxima_and_packable(self):
        body = self.body("PROD900", self.basket(), {"DOCK": "critical"})
        canes, cocoa = self.component(body, "PART001"), self.component(body, "PART002")
        self.assertEqual((canes["quantityPerBasket"], canes["goodStock"], canes["heldStock"],
                          canes["maxBaskets"]), (2, 9, 11, 4))
        # PART002 is not soft: its lots in the holding DOCK are good
        self.assertEqual((cocoa["quantityPerBasket"], cocoa["goodStock"], cocoa["heldStock"],
                          cocoa["maxBaskets"]), (3, 14, 0, 4))
        self.assertEqual((body["packable"], body["packableIncludingHeld"]), (4, 4))

    def test_used_lots_continue_into_the_next_fefo_lot_and_add_up(self):
        body = self.body("PROD900", self.basket(), {"DOCK": "critical"})
        cocoa = self.component(body, "PART002")
        self.assertEqual(cocoa["usedLots"], [
            {"uid": "c-1", "quantityTaken": 5, "expirationDate": "2027-02-01 10:00:00", "zone": "DOCK"},
            {"uid": "c-2", "quantityTaken": 7, "expirationDate": "2027-03-01 10:00:00", "zone": "PICKING"}])
        for c in body["components"]:
            self.assertEqual(sum(x["quantityTaken"] for x in c["usedLots"]),
                             body["packable"] * c["quantityPerBasket"])

    def test_excluded_lots_carry_one_reason_each_in_fefo_order(self):
        body = self.body("PROD900", self.basket(), {"DOCK": "critical"})
        self.assertEqual(self.component(body, "PART001")["excludedLots"], [
            {"uid": "a-soon", "quantity": 6, "expirationDate": "2026-12-20 10:00:00", "daysToExpiry": 9,
             "zone": "DOCK", "reason": "expiringSoon", "zoneIssue": None},
            {"uid": "a-held", "quantity": 11, "expirationDate": "2027-01-15 10:00:00", "daysToExpiry": 35,
             "zone": "DOCK", "reason": "humidityIssue", "zoneIssue": {"zone": "DOCK", "level": "critical"}}])
        self.assertEqual([(x["uid"], x["reason"]) for x in self.component(body, "PART002")["excludedLots"]],
                         [("c-old", "expired")])
        self.assertEqual(body["heldLots"], [{"uid": "a-held", "item": "PART001", "quantity": 11,
                                             "expirationDate": "2027-01-15 10:00:00", "zone": "DOCK",
                                             "level": "critical"}])

    def test_used_lots_are_empty_everywhere_when_nothing_is_packable(self):
        data = self.data(bom("PROD900", "PART001", 2), bom("PROD900", "PART002", 1),
                         product("PART001"), product("PART002"),
                         lot("a-held", "PART001", 11, "2027-01-15", "DOCK"),
                         lot("c-1", "PART002", 5, "2027-02-01", "PICKING"))
        body = self.body("PROD900", data, {"DOCK": "alert"})
        self.assertEqual((body["packable"], body["packableIncludingHeld"]), (0, 5))
        self.assertEqual([c["usedLots"] for c in body["components"]], [[], []])

    def test_every_tied_component_limits_sorted_by_item(self):
        data = self.data(bom("PROD900", "PART007", 1), bom("PROD900", "PART002", 2),
                         bom("PROD900", "PART008", 1),
                         lot("c-1", "PART007", 3, "2027-02-01"), lot("b-1", "PART002", 7, "2027-02-01"),
                         lot("d-1", "PART008", 9, "2027-02-01"))
        body = self.body("PROD900", data)
        self.assertEqual((body["packable"], body["limitingComponents"]), (3, ["PART002", "PART007"]))

    def test_a_component_without_any_lot_limits_the_basket_to_zero(self):
        data = self.data(bom("PROD900", "PART002"), bom("PROD900", "PART007"),
                         lot("c-1", "PART002", 3, "2027-02-01"))
        body = self.body("PROD900", data)
        empty = self.component(body, "PART007")
        self.assertEqual((empty["name"], empty["goodStock"], empty["heldStock"], empty["maxBaskets"],
                          empty["usedLots"], empty["excludedLots"]), (None, 0, 0, 0, [], []))
        self.assertEqual((body["packable"], body["limitingComponents"], body["name"]), (0, ["PART007"], None))

    def test_an_expired_soft_lot_in_a_holding_zone_is_expired_and_never_held(self):
        data = self.data(bom("PROD900", "PART001"),
                         lot("a-old", "PART001", 40, "2026-12-01", "DOCK"),
                         lot("a-good", "PART001", 2, "2027-02-01", "PICKING"))
        body = self.body("PROD900", data, {"DOCK": "critical"})
        excluded = self.component(body, "PART001")["excludedLots"]
        self.assertEqual([(x["uid"], x["reason"], x["zoneIssue"]) for x in excluded],
                         [("a-old", "expired", None)])
        self.assertEqual((body["heldLots"], body["packable"], body["packableIncludingHeld"]), ([], 2, 2))


class Summary(PackableCase):
    def test_without_held_lots_there_is_no_release_part(self):
        data = self.data(bom("PROD900", "PART002"), lot("c-1", "PART002", 3, "2027-02-01"))
        self.assertEqual(self.body("PROD900", data)["summary"],
                         "PROD900: 3 packable today, limited by PART002")

    def test_held_zones_are_named_in_order_of_first_appearance(self):
        data = self.data(bom("PROD900", "PART004"), bom("PROD900", "PART003"),
                         lot("g-1", "PART003", 5, "2027-01-10", "STORAGE"),
                         lot("g-2", "PART003", 5, "2027-02-10", "DOCK"),
                         lot("g-3", "PART003", 5, "2027-03-10", "STORAGE"),
                         lot("s-1", "PART004", 20, "2027-01-05", "RECEIVING"))
        body = self.body("PROD900", data, {"DOCK": "critical", "STORAGE": "alert", "RECEIVING": "alert"})
        self.assertEqual([x["uid"] for x in body["heldLots"]], ["g-1", "g-2", "g-3", "s-1"])
        self.assertEqual(body["summary"], "PROD900: 0 packable today, limited by PART003, PART004; "
                                          "15 if lots held in STORAGE/DOCK/RECEIVING are cleared")

    def test_held_lots_that_add_no_basket_are_not_mentioned(self):
        data = self.data(bom("PROD900", "PART002"), bom("PROD900", "PART001"),
                         lot("c-1", "PART002", 1, "2027-02-01", "PICKING"),
                         lot("a-1", "PART001", 5, "2027-02-01", "PICKING"),
                         lot("a-2", "PART001", 5, "2027-02-01", "DOCK"))
        body = self.body("PROD900", data, {"DOCK": "alert"})
        self.assertEqual((body["packable"], body["packableIncludingHeld"], len(body["heldLots"])), (1, 1, 1))
        self.assertEqual(body["summary"], "PROD900: 1 packable today, limited by PART002")


class KnownIds(PackableCase):
    def sample(self):
        return self.data(product("PROD900", "Basket"), product("PART001", "Canes"), product("PART009", "Empty"),
                         product("PART010", "Loose"),
                         bom("PROD900", "PART001"), bom("PROD900", "PART009"), bom("PROD900", "PART011"),
                         lot("a-1", "PART001", 5, "2027-02-01", "DOCK"))

    def unknown_item(self, text):
        self.assertEqual(self.next(text, self.sample()),
                         (404, {"error": "notFound",
                                "message": "item is not a basket component with a product record"}))

    def unknown_basket(self, text):
        self.assertEqual(self.packable(text, self.sample()),
                         (404, {"error": "notFound", "message": "basket has no bill of materials"}))

    def test_a_component_with_a_product_and_no_lot_answers_no_stock(self):
        status, body = self.next("PART009", self.sample())
        self.assertEqual(status, 200)
        self.assertEqual(body, {"item": "PART009", "name": "Empty", "today": TODAY, "expiryWindowDays": 21,
                                "humidityBoard": BOARD, "lot": None, "reason": "noStock", "skipped": []})

    def test_ids_that_are_not_a_component_with_a_product_are_unknown(self):
        for text in ("PROD900", "PART999", " PART001", "PART010", "PART011", "PART001' OR '1'='1"):
            with self.subTest(text=text):
                self.unknown_item(text)

    def test_a_text_longer_than_128_characters_is_unknown(self):
        self.assertEqual(self.next("PART001".ljust(128), self.sample())[0], 200)
        self.unknown_item("PART001".ljust(129))
        self.unknown_basket("PROD900".ljust(129))

    def test_a_missing_or_blank_item_is_a_bad_request(self):
        for text in (None, "", "   "):
            with self.subTest(text=text):
                self.assertEqual(self.next(text, self.sample()),
                                 (400, {"error": "badRequest", "message": "query parameter item is required"}))

    def test_case_and_trailing_blanks_are_ignored_and_the_stored_id_is_echoed(self):
        for text in ("part001", "PART001  "):
            with self.subTest(text=text):
                status, body = self.next(text, self.sample(), {"DOCK": "alert"})
                self.assertEqual((status, body["item"], body["lot"]["item"]), (200, "PART001", "PART001"))
                self.assertEqual(body["lot"]["zoneIssue"], {"zone": "DOCK", "level": "alert"})
        status, body = self.packable("prod900 ", self.sample(), {"DOCK": "alert"})
        self.assertEqual((status, body["basket"], body["name"]), (200, "PROD900", "Basket"))

    def test_a_basket_needs_a_bill_of_materials(self):
        for text in ("PART001", "PROD999", " PROD900", "", "PROD900' OR '1'='1"):
            with self.subTest(text=text):
                self.unknown_basket(text)


class MissingLink(PackableCase):
    """D-10: stock of a soft item is never judged without knowing its zone."""

    ERROR = (503, {"error": "linkIncomplete",
                   "message": "a soft lot with stock has no zone link: run scripts/setup_zones.sh"})

    def sample(self, zone, quantity=5, item="PART003"):
        return self.data(product("PART002"), bom("PROD900", "PART002"),
                         lot("c-1", "PART002", 5, "2027-02-01", "DOCK"),
                         lot("x-1", item, quantity, "2027-02-01", zone))

    def test_an_unlinked_soft_lot_with_stock_fails_both_queries(self):
        for zone in (None, "NOWHERE"):
            with self.subTest(zone=zone):
                self.assertEqual(self.next("PART002", self.sample(zone)), self.ERROR)
                self.assertEqual(self.packable("PROD900", self.sample(zone)), self.ERROR)

    def test_an_unlinked_empty_or_non_soft_lot_does_not_fail(self):
        self.assertEqual(self.next("PART002", self.sample(None, quantity=0))[0], 200)
        self.assertEqual(self.next("PART002", self.sample(None, item="PART008"))[0], 200)


class Board(PackableCase):
    """D-38 to D-40: both answers show the humidity board; an incomplete one is said in the summary."""

    def sample(self):
        """PROD900 packs 3 from PART002 alone; PROD901 packs 0, or 5 once its DOCK lot is cleared."""
        return self.data(product("PART001"), product("PART002"), bom("PROD900", "PART002"),
                         bom("PROD901", "PART001"),
                         lot("c-1", "PART002", 3, "2027-02-01", "PICKING"),
                         lot("a-held", "PART001", 5, "2027-02-01", "DOCK"))

    def test_the_board_is_echoed_in_both_bodies_after_the_expiry_window(self):
        for board in (BOARD, INCOMPLETE, {"complete": False, "lastHour": None}):
            with self.subTest(board=board):
                _, found = self.next("PART002", self.sample(), board=board)
                packed = self.body("PROD900", self.sample(), board=board)
                for body in (found, packed):
                    self.assertEqual(body["humidityBoard"], board)
                    self.assertEqual(list(body["humidityBoard"]), ["complete", "lastHour"])
                    keys = list(body)
                    self.assertEqual(keys[keys.index("expiryWindowDays") + 1], "humidityBoard")

    def test_an_incomplete_board_ends_the_summary_with_the_warning(self):
        body = self.body("PROD900", self.sample(), board=INCOMPLETE)
        self.assertEqual(body["summary"], "PROD900: 3 packable today, limited by PART002" + WARNING)

    def test_the_board_warning_comes_after_the_held_part(self):
        body = self.body("PROD901", self.sample(), {"DOCK": "alert"}, board=INCOMPLETE)
        self.assertEqual(body["summary"], "PROD901: 0 packable today, limited by PART001; "
                                          "5 if lots held in DOCK are cleared" + WARNING)

    def test_a_complete_board_leaves_the_summary_unchanged(self):
        self.assertEqual(self.body("PROD900", self.sample())["summary"],
                         "PROD900: 3 packable today, limited by PART002")
        self.assertEqual(self.body("PROD901", self.sample(), {"DOCK": "alert"})["summary"],
                         "PROD901: 0 packable today, limited by PART001; 5 if lots held in DOCK are cleared")

    def test_the_board_changes_no_figure(self):
        for holds in ({}, {"DOCK": "alert"}):
            with self.subTest(holds=holds):
                complete = self.body("PROD901", self.sample(), holds)
                incomplete = self.body("PROD901", self.sample(), holds, board=INCOMPLETE)
                for key in ("humidityBoard", "summary"):
                    del complete[key], incomplete[key]
                self.assertEqual(incomplete, complete)

    def test_no_error_body_has_the_board(self):
        unlinked = self.data(product("PART002"), bom("PROD900", "PART002"),
                             lot("x-1", "PART003", 5, "2027-02-01", None))
        for status, body in (self.next(None, self.sample(), board=INCOMPLETE),
                             self.next("PART999", self.sample(), board=INCOMPLETE),
                             self.packable("PROD999", self.sample(), board=INCOMPLETE),
                             self.next("PART002", unlinked, board=INCOMPLETE),
                             self.packable("PROD900", unlinked, board=INCOMPLETE)):
            with self.subTest(status=status):
                self.assertIn(status, (400, 404, 503))
                self.assertEqual(list(body), ["error", "message"])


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

    def inputs(self, zone_key_lots=None, rows=None):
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
        if zone_key_lots is None:
            zone_key_lots = [(r[1], r[2]) for r in rows if r[0] == "LINK"]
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

    def test_the_key_holds_the_thirteen_cases_of_d27(self):
        out = self.tmp / "key.json"
        p = self.run_oracle(self.inputs() + ["--out", str(out)])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        cases = json.loads(out.read_text(encoding="utf-8"))["cases"]
        self.assertEqual([(c["n"], c["state"], c["endpoint"], c["arg"], c["today"]) for c in cases], [
            (1, "A", "next", "PART001", TODAY),
            (2, "A", "next", "PART004", TODAY),
            (3, "A", "next", "PART002", TODAY),
            (4, "A", "next", "PART016", TODAY),
            (5, "B", "next", "PART002", "2030-01-01"),
            (6, "any", "next", "PART001' OR '1'='1", TODAY),
            (7, "any", "next", None, TODAY),
            (8, "A", "packable", "PROD002", TODAY),
            (9, "B", "packable", "PROD002", TODAY),
            (10, "A", "packable", "PROD003", TODAY),
            (11, "A", "packable", "PROD005", TODAY),
            (12, "A", "packable", "PROD008", TODAY),
            (13, "any", "packable", "PROD999", TODAY)])
        self.assertEqual({c["expiryWindowDays"] for c in cases}, {21})
        self.assertEqual([c["status"] for c in cases if c["n"] in (6, 7, 13)], [404, 400, 404])

    def test_the_key_gives_both_states_the_finished_board_and_every_200_body_its_board(self):
        rows = flatten([product("PART001"), product("PART002"), product("PART004"),
                        bom("PROD002", "PART001"), bom("PROD900", "PART002"), bom("PROD900", "PART004"),
                        lot("u-old", "PART004", 7, "2026-12-01", "DOCK"),
                        lot("u-good", "PART001", 9, "2031-01-01", "STORAGE"), zone_rows()])
        out = self.tmp / "key.json"
        p = self.run_oracle(self.inputs(rows=rows) + ["--out", str(out)])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        key = json.loads(out.read_text(encoding="utf-8"))
        self.assertEqual((key["states"]["A"]["board"], key["states"]["B"]["board"]), (BOARD, BOARD))
        self.assertEqual(key["states"]["B"]["source"], "no open humidity issue")
        answered = [c for c in key["cases"] if c["status"] == 200]
        self.assertTrue({"A", "B"} <= {c["state"] for c in answered})
        for c in key["cases"]:
            with self.subTest(n=c["n"]):
                if c["status"] == 200:
                    state = "B" if c["state"] == "B" else "A"
                    self.assertEqual(c["body"]["humidityBoard"], key["states"][state]["board"])
                else:
                    self.assertNotIn("humidityBoard", c["body"])

    def test_state_b_cases_have_no_hold_and_the_others_the_state_a_holds(self):
        rows = flatten([product("PART001"), product("PART004"), bom("PROD002", "PART001"),
                        bom("PROD900", "PART004"),
                        lot("u-old", "PART004", 7, "2026-12-01", "DOCK"),
                        lot("u-good", "PART001", 9, "2031-01-01", "STORAGE"), zone_rows()])
        out = self.tmp / "key.json"
        p = self.run_oracle(self.inputs(rows=rows) + ["--out", str(out)])
        self.assertEqual(p.returncode, 0, p.stdout + p.stderr)
        cases = {c["n"]: c for c in json.loads(out.read_text(encoding="utf-8"))["cases"]}
        self.assertEqual((cases[8]["body"]["packable"], cases[8]["body"]["packableIncludingHeld"]), (0, 9))
        self.assertEqual((cases[9]["body"]["packable"], cases[9]["body"]["heldLots"]), (9, []))

    def test_an_unlinked_soft_lot_with_stock_stops_the_key(self):
        rows = self.rows() + flatten([lot("u-nowhere", "PART001", 3, "2027-02-01", None)])
        p = self.run_oracle(self.inputs(rows=rows) + ["--out", str(self.tmp / "key.json")])
        self.assertNotEqual(p.returncode, 0)
        self.assertIn("u-nowhere", p.stderr)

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
