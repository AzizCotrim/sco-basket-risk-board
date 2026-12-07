#!/usr/bin/env python3
"""Tests of scripts/preview_briefing.py: the fixtures of every UI state and the local server.

Usage: python3 -I scripts/test_preview_briefing.py
"""
import http.client
import importlib.util
import json
import re
import threading
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def load_preview():
    spec = importlib.util.spec_from_file_location("preview_briefing", ROOT / "scripts" / "preview_briefing.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


preview = load_preview()
KEY_DATA = json.loads((ROOT / "data" / "briefing-expected.json").read_text(encoding="utf-8"))["data"]


def fix_line(name):
    """A fix line as the server holds it (the FIX parameters of BasketRisk.Briefing.Data)."""
    source = (ROOT / "src" / "BasketRisk" / "Briefing" / "Data.cls").read_text(encoding="utf-8")
    return re.search(r'^Parameter %s = "(.*)";$' % name, source, re.M).group(1)


OTHER = fix_line("FIXOTHER")
PRODUCTION = fix_line("FIXPRODUCTION")
UNAVAILABLE_OTHER = {"state": "unavailable", "fix": OTHER}
UNAVAILABLE_PRODUCTION = {"state": "unavailable", "fix": PRODUCTION}
NO_DATA = {"state": "noData", "fix": None}


def blocks(node, path=""):
    """(path, block) of every object that has a state; a block is not searched further."""
    if isinstance(node, dict):
        if "state" in node:
            yield path, node
            return
        for name, value in node.items():
            yield from blocks(value, path + "." + name)
    elif isinstance(node, list):
        for i, value in enumerate(node):
            yield from blocks(value, "%s[%d]" % (path, i))


def without_theme(block):
    return {name: value for name, value in block.items() if name != "theme"}


class Fixtures(unittest.TestCase):
    def test_ok_is_the_key_data(self):
        self.assertEqual(preview.fixture("ok"), KEY_DATA)

    def test_unavailable_replaces_every_block(self):
        data = preview.fixture("unavailable")
        found = dict(blocks(data))
        self.assertEqual(set(found), set(dict(blocks(KEY_DATA))))
        for path, block in found.items():
            self.assertEqual(without_theme(block), UNAVAILABLE_OTHER, path)
        self.assertEqual([x["theme"] for x in data["thisWeek"]], [x["theme"] for x in KEY_DATA["thisWeek"]])
        self.assertEqual([x["basket"] for x in data["baskets"]], [x["basket"] for x in KEY_DATA["baskets"]])

    def test_nodata_keeps_meta_and_board(self):
        data = preview.fixture("nodata")
        self.assertEqual(data["meta"], KEY_DATA["meta"])
        self.assertEqual(data["board"], KEY_DATA["board"])
        self.assertEqual(data["cards"], {name: NO_DATA for name in KEY_DATA["cards"]})
        self.assertEqual(data["suppliers"], NO_DATA)
        self.assertEqual(data["baskets"], [])
        self.assertEqual(data["views"], {name: NO_DATA for name in KEY_DATA["views"]})
        for entry in data["thisWeek"]:
            self.assertEqual(without_theme(entry), NO_DATA)

    def test_incomplete_changes_only_the_board(self):
        data = preview.fixture("incomplete")
        self.assertIs(data["board"]["complete"], False)
        data["board"]["complete"] = True
        self.assertEqual(data, KEY_DATA)

    def test_unreadable_board_hits_the_d39_blocks_only(self):
        data = preview.fixture("unreadable")
        self.assertEqual(data["board"], UNAVAILABLE_PRODUCTION)
        self.assertEqual(data["cards"]["issues"], UNAVAILABLE_PRODUCTION)
        self.assertEqual(data["views"]["issues"], UNAVAILABLE_PRODUCTION)
        self.assertEqual(data["views"]["default"]["order"], sorted(x["basket"] for x in KEY_DATA["baskets"]))
        self.assertEqual(data["views"]["default"]["line"], "Default order unavailable: sorted by basket code.")
        for basket, wanted in zip(data["baskets"], KEY_DATA["baskets"]):
            self.assertEqual(basket["packable"], UNAVAILABLE_PRODUCTION)
            self.assertEqual(basket["held"], UNAVAILABLE_PRODUCTION)
            self.assertEqual(basket["detail"]["components"], UNAVAILABLE_PRODUCTION)
            self.assertEqual(basket["detail"]["heldLots"], UNAVAILABLE_PRODUCTION)
            self.assertEqual(basket["orders"], wanted["orders"])
            self.assertEqual(basket["detail"]["stores"], wanted["detail"]["stores"])
        for entry, wanted in zip(data["thisWeek"], KEY_DATA["thisWeek"]):
            if entry["theme"] in ("packable", "issues"):
                self.assertEqual(without_theme(entry), UNAVAILABLE_PRODUCTION)
            else:
                self.assertEqual(entry, wanted)
        for name in ("onTime", "late", "expiring"):
            self.assertEqual(data["cards"][name], KEY_DATA["cards"][name])
        self.assertEqual(data["meta"], KEY_DATA["meta"])
        self.assertEqual(data["suppliers"], KEY_DATA["suppliers"])

    def test_notoday_keeps_only_the_on_time_card(self):
        data = preview.fixture("notoday")
        self.assertEqual(data["meta"], UNAVAILABLE_PRODUCTION)
        self.assertEqual(data["cards"]["onTime"], KEY_DATA["cards"]["onTime"])
        found = dict(blocks(data))
        self.assertEqual(set(found), set(dict(blocks(KEY_DATA))))
        for path, block in found.items():
            if path != ".cards.onTime":
                self.assertEqual(without_theme(block), UNAVAILABLE_PRODUCTION, path)

    def test_empty_has_no_basket_in_any_filtered_view(self):
        data = preview.fixture("empty")
        total = len(KEY_DATA["baskets"])
        for name in ("late", "expiring", "issues"):
            self.assertEqual(data["views"][name]["order"], [], name)
            self.assertTrue(data["views"][name]["line"].startswith("Showing 0 of %d baskets with " % total), name)
        for name in ("default", "onTime"):
            self.assertEqual(data["views"][name], KEY_DATA["views"][name])

    def test_a_fixture_never_changes_the_next_one(self):
        preview.fixture("unavailable", KEY_DATA)
        preview.fixture("empty", KEY_DATA)
        self.assertEqual(preview.fixture("ok", KEY_DATA), KEY_DATA)

    def test_every_state_is_listed(self):
        self.assertEqual(set(preview.STATES), {"ok", "unavailable", "nodata", "incomplete", "unreadable",
                                               "notoday", "empty", "http401", "fail"})


class Server(unittest.TestCase):
    def serve(self, state):
        server = preview.make_server(state, 0)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        return server

    def get(self, server, path):
        connection = http.client.HTTPConnection("127.0.0.1", server.server_address[1], timeout=10)
        self.addCleanup(connection.close)
        connection.request("GET", path)
        answer = connection.getresponse()
        return answer, answer.read()

    def test_binds_loopback_only(self):
        self.assertEqual(self.serve("ok").server_address[0], "127.0.0.1")

    def test_serves_the_page_and_the_fixture(self):
        server = self.serve("incomplete")
        answer, body = self.get(server, "/index.html")
        self.assertEqual(answer.status, 200)
        self.assertEqual(answer.getheader("Content-Type"), "text/html; charset=utf-8")
        self.assertEqual(body, (ROOT / "web" / "index.html").read_bytes())
        answer, body = self.get(server, "/data")
        self.assertEqual(answer.status, 200)
        self.assertEqual(answer.getheader("Content-Type"), "application/json; charset=utf-8")
        self.assertEqual(answer.getheader("Cache-Control"), "no-store")
        self.assertEqual(json.loads(body), preview.fixture("incomplete"))

    def test_any_other_path_is_not_found(self):
        server = self.serve("ok")
        for path in ("/", "/data/", "/web/index.html", "/../README.md", "/data/briefing-expected.json"):
            answer, _ = self.get(server, path)
            self.assertEqual(answer.status, 404, path)

    def test_http401_has_no_challenge(self):
        answer, body = self.get(self.serve("http401"), "/data")
        self.assertEqual((answer.status, body), (401, b""))
        self.assertIsNone(answer.getheader("WWW-Authenticate"))

    def test_fail_answers_500_with_no_body(self):
        server = self.serve("fail")
        answer, body = self.get(server, "/data")
        self.assertEqual((answer.status, body), (500, b""))
        self.assertEqual(self.get(server, "/index.html")[0].status, 200)


if __name__ == "__main__":
    unittest.main()
