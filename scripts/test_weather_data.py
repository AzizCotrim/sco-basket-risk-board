#!/usr/bin/env python3
"""Host unittest for the recorded replay weather and the weather-mock handler (HUM-01).

Checks shape, window, units/values, UTC, the 2025 -> 2026 rewrite, the warehouse coordinates and
that the mock answers any path with the file bytes. The sibling scripts are loaded by file path,
so it runs under isolated mode with no package import.

The warehouse coordinate test reads the downloaded dataset (scripts/fetch_dataset.sh), which is not in the
repository; without it that one test is skipped.

Usage:
    python3 -I -m unittest discover -s scripts -p 'test_weather_data.py' -v
"""
import copy
import importlib.util
import json
import threading
import unittest
import urllib.request
from http.server import ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPLAY = ROOT / "data" / "weather-replay.json"
LOCATIONS = ROOT / "build" / "download" / "dataset" / "locations.csv"


def load_module(name: str):
    path = Path(__file__).with_name(name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


record_weather = load_module("record_weather")
weather_mock = load_module("weather_mock")

HOURS = 528
SERIES = ("temperature_2m", "dew_point_2m")


def is_number(v) -> bool:
    return isinstance(v, (int, float)) and not isinstance(v, bool)


# Assertion helpers: applied to the committed file and, in TestCheckersDiscriminate, to broken copies.

def check_shape(d: dict) -> None:
    for key in ("latitude", "longitude", "utc_offset_seconds", "hourly_units", "hourly"):
        assert key in d, f"missing top-level key {key}"
    for key in ("time",) + SERIES:
        assert len(d["hourly"][key]) == HOURS, f"hourly.{key} length {len(d['hourly'][key])}"


def check_window(d: dict) -> None:
    from datetime import datetime, timedelta
    t = d["hourly"]["time"]
    assert t[0] == "2026-11-20T00:00", f"first time {t[0]}"
    assert t[-1] == "2026-12-11T23:00", f"last time {t[-1]}"
    assert not any(x.startswith("2025-") for x in t), "a time still starts with 2025-"
    stamps = [datetime.strptime(x, "%Y-%m-%dT%H:%M") for x in t]
    for a, b in zip(stamps, stamps[1:]):
        assert b - a == timedelta(hours=1), f"step {a} -> {b} is not one hour"


def check_values(d: dict) -> None:
    h = d["hourly"]
    for name in SERIES:
        for v in h[name]:
            assert is_number(v), f"{name} value {v!r} is not a number"
            assert -90 <= v <= 60, f"{name} value {v} out of range"
    for i, (t, dp) in enumerate(zip(h["temperature_2m"], h["dew_point_2m"])):
        assert dp <= t + 0.15, f"dew point {dp} above temperature {t} at index {i}"


def check_utc(d: dict) -> None:
    assert d["utc_offset_seconds"] == 0, f"utc_offset_seconds {d['utc_offset_seconds']}"


class TestRecordedReplay(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = json.loads(REPLAY.read_text(encoding="utf-8"))

    def test_shape(self):
        check_shape(self.data)

    def test_window(self):
        check_window(self.data)

    def test_values(self):
        check_values(self.data)

    def test_utc(self):
        check_utc(self.data)


class TestRecorder(unittest.TestCase):
    def test_rewrite_years(self):
        payload = {"hourly": {"time": ["2025-11-20T00:00", "2025-12-11T23:00"]}, "other": [1, 2]}
        out = record_weather.rewrite_years(payload)
        self.assertEqual(out["hourly"]["time"], ["2026-11-20T00:00", "2026-12-11T23:00"])
        self.assertEqual(out["other"], [1, 2])
        self.assertEqual(payload["hourly"]["time"][0], "2025-11-20T00:00", "input must not be mutated")
        with self.assertRaises(ValueError):
            record_weather.rewrite_years({"hourly": {"time": ["2025-11-20T00:00", "2024-11-20T01:00"]}})

    @unittest.skipUnless(LOCATIONS.is_file(), "run scripts/fetch_dataset.sh first")
    def test_warehouse_coordinates(self):
        lat, lon = record_weather.warehouse_coordinates(LOCATIONS)
        self.assertIsInstance(lat, str)
        self.assertIsInstance(lon, str)
        self.assertTrue(40 < float(lat) < 41, lat)
        self.assertTrue(-77 < float(lon) < -76, lon)


class TestMock(unittest.TestCase):
    def test_mock_any_path(self):
        body = REPLAY.read_bytes()
        server = ThreadingHTTPServer(("127.0.0.1", 0), weather_mock.make_handler(body))
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            port = server.server_address[1]
            for path in ("/v1/forecast?latitude=1", "/anything"):
                with urllib.request.urlopen(f"http://127.0.0.1:{port}{path}", timeout=10) as resp:
                    self.assertEqual(resp.status, 200)
                    self.assertEqual(resp.headers["Content-Type"], "application/json")
                    self.assertEqual(resp.read(), body)
        finally:
            server.shutdown()
            server.server_close()
            thread.join(timeout=5)


class TestCheckersDiscriminate(unittest.TestCase):
    """Each check must fail on a deliberately broken in-memory copy (nothing broken is written to disk)."""

    @classmethod
    def setUpClass(cls):
        cls.good = json.loads(REPLAY.read_text(encoding="utf-8"))

    def broken(self, mutate) -> dict:
        d = copy.deepcopy(self.good)
        mutate(d)
        return d

    def test_shape_fails_on_short_series(self):
        with self.assertRaises(AssertionError):
            check_shape(self.broken(lambda d: d["hourly"]["dew_point_2m"].pop()))

    def test_window_fails_on_shifted_first_time(self):
        with self.assertRaises(AssertionError):
            check_window(self.broken(lambda d: d["hourly"]["time"].__setitem__(0, "2026-11-19T23:00")))

    def test_window_fails_on_2025_time(self):
        with self.assertRaises(AssertionError):
            check_window(self.broken(lambda d: d["hourly"]["time"].__setitem__(5, "2025-11-20T05:00")))

    def test_values_fail_on_null_and_on_bool(self):
        with self.assertRaises(AssertionError):
            check_values(self.broken(lambda d: d["hourly"]["temperature_2m"].__setitem__(3, None)))
        with self.assertRaises(AssertionError):
            check_values(self.broken(lambda d: d["hourly"]["temperature_2m"].__setitem__(3, True)))

    def test_values_fail_on_dew_point_above_temperature(self):
        def mutate(d):
            d["hourly"]["dew_point_2m"][10] = d["hourly"]["temperature_2m"][10] + 1.0
        with self.assertRaises(AssertionError):
            check_values(self.broken(mutate))

    def test_utc_fails_on_offset(self):
        with self.assertRaises(AssertionError):
            check_utc(self.broken(lambda d: d.__setitem__("utc_offset_seconds", 3600)))


if __name__ == "__main__":
    unittest.main()
