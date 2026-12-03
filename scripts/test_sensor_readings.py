#!/usr/bin/env python3
"""Host unittest for the synthetic sensor reading generator (ZONE-02, D-07, D-08, D-09).

Checks determinism, the row count, the hour alignment with the replay weather, the daily cycle
around the zone temperature, the two-decimal rounding, that the zones are read from the zones file
and that the generator refuses to run without a warmest hour. Most tests pass the cycle phase
explicitly; one checks that the model file records a warmest hour and that a run with no override
uses it, without pinning its value. The sibling script is loaded by file path, so it runs under
isolated mode with no package import.

Usage:
    python3 -I -m unittest discover -s scripts -p 'test_sensor_readings.py' -v
"""
import csv
import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GENERATOR = ROOT / "scripts" / "gen_sensor_readings.py"
ZONES = ROOT / "data" / "zones.csv"
MODEL = ROOT / "data" / "sensor-model.json"
REPLAY = ROOT / "data" / "weather-replay.json"

HOURS = 528
ROWS = 2112
HEADER = ["zoneId", "hourUtc", "tempC"]
WARMEST_HOURS = (4, 20)


def load_module(name: str):
    path = Path(__file__).with_name(name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


gen_sensor_readings = load_module("gen_sensor_readings")


def read_zones(path: Path = ZONES) -> list:
    with path.open(newline="", encoding="utf-8") as fh:
        return sorted(csv.DictReader(fh), key=lambda z: int(z["exposureRank"]))


def read_rows(path: Path) -> list:
    with path.open(newline="", encoding="utf-8") as fh:
        return list(csv.reader(fh))


class TemperatureTest(unittest.TestCase):
    def test_cycle_peaks_at_the_warmest_hour(self):
        temperature = gen_sensor_readings.temperature
        self.assertEqual(temperature(16.0, 0.5, 2.5, 4, 4), 17.25)
        self.assertEqual(temperature(14.0, 0.8, 2.5, 16, 4), 12.0)
        self.assertEqual(temperature(14.0, 0.8, 2.5, 10, 4), 14.0)
        self.assertEqual(temperature(14.0, 0.8, 2.5, 5, 4), 15.93)


class GeneratorTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)

    def model_file(self, **changes) -> Path:
        """A copy of the committed model with no warmest hour, plus the given changes."""
        model = json.loads(MODEL.read_text(encoding="utf-8"))
        model["warmest_hour_utc"] = None
        model.update(changes)
        path = self.tmp / "model.json"
        path.write_text(json.dumps(model), encoding="utf-8")
        return path

    def run_generator(self, *args) -> subprocess.CompletedProcess:
        return subprocess.run([sys.executable, "-I", str(GENERATOR), *map(str, args)],
                              capture_output=True, text=True, timeout=60)

    def generate(self, warmest: int, name: str = "readings.csv", zones: Path = ZONES) -> Path:
        out = self.tmp / name
        done = self.run_generator("--zones", zones, "--model", self.model_file(),
                                  "--warmest-hour", warmest, "--out", out)
        self.assertEqual(done.returncode, 0, done.stderr)
        return out

    def test_same_model_gives_byte_identical_files(self):
        first = self.generate(4, "first.csv")
        second = self.generate(4, "second.csv")
        self.assertEqual(first.read_bytes(), second.read_bytes())

    def test_rows_cover_every_replay_hour_for_every_zone(self):
        rows = read_rows(self.generate(4))
        self.assertEqual(rows[0], HEADER)
        data = rows[1:]
        self.assertEqual(len(data), ROWS)
        times = json.loads(REPLAY.read_text(encoding="utf-8"))["hourly"]["time"]
        self.assertEqual(len(times), HOURS)
        ids = [z["zoneId"] for z in read_zones()]
        self.assertEqual([(r[0], r[1]) for r in data], [(i, t) for t in times for i in ids])

    def test_daily_cycle_is_centred_on_the_zone_temperature(self):
        amplitude = json.loads(MODEL.read_text(encoding="utf-8"))["amplitude_per_factor_c"]
        for warmest in WARMEST_HOURS:
            data = read_rows(self.generate(warmest, "w%d.csv" % warmest))[1:]
            for row in data:
                self.assertRegex(row[2], r"^-?\d+\.\d{2}$")
            for zone in read_zones():
                base = float(zone["tempC"])
                peak = base + float(zone["draftFactor"]) * amplitude
                days = {}
                for zid, hour, temp in data:
                    if zid == zone["zoneId"]:
                        days.setdefault(hour[:10], {})[int(hour[11:13])] = float(temp)
                self.assertEqual(len(days), HOURS // 24)
                for day, temps in days.items():
                    with self.subTest(warmest=warmest, zone=zone["zoneId"], day=day):
                        self.assertEqual(len(temps), 24)
                        self.assertLessEqual(abs(sum(temps.values()) / 24 - base), 0.01)
                        self.assertEqual(temps[warmest], max(temps.values()))
                        self.assertLessEqual(abs(temps[warmest] - peak), 0.01)

    def test_recorded_warmest_hour_drives_a_run_without_override(self):
        warmest = json.loads(MODEL.read_text(encoding="utf-8"))["warmest_hour_utc"]
        self.assertIs(type(warmest), int)
        self.assertIn(warmest, range(24))
        out = self.tmp / "recorded.csv"
        done = self.run_generator("--out", out)
        self.assertEqual(done.returncode, 0, done.stderr)
        data = read_rows(out)[1:]
        self.assertEqual(len(data), ROWS)
        days = {}
        for zid, hour, temp in data:
            days.setdefault((zid, hour[:10]), {})[int(hour[11:13])] = float(temp)
        self.assertEqual(len(days), len(read_zones()) * HOURS // 24)
        for key, temps in days.items():
            with self.subTest(zone=key[0], day=key[1]):
                self.assertEqual(temps[warmest], max(temps.values()))

    def test_refuses_to_run_without_a_warmest_hour(self):
        out = self.tmp / "none.csv"
        done = self.run_generator("--model", self.model_file(), "--out", out)
        self.assertNotEqual(done.returncode, 0)
        self.assertIn("warmest hour", done.stderr)
        self.assertFalse(out.exists())

    def test_refuses_a_warmest_hour_outside_the_day(self):
        for hour in (-1, 24):
            with self.subTest(hour=hour):
                out = self.tmp / "bad.csv"
                done = self.run_generator("--model", self.model_file(), "--warmest-hour", hour,
                                          "--out", out)
                self.assertNotEqual(done.returncode, 0)
                self.assertIn("warmest hour", done.stderr)
                self.assertFalse(out.exists())

    def test_zones_are_read_from_the_zones_file(self):
        zones = self.tmp / "zones.csv"
        zones.write_text(ZONES.read_text(encoding="utf-8") + "EXTRA,Extra,30,4,0.4,5,,\n",
                         encoding="utf-8")
        data = read_rows(self.generate(4, zones=zones))[1:]
        extra = [float(r[2]) for r in data if r[0] == "EXTRA"]
        self.assertEqual(len(extra), HOURS)
        self.assertEqual(max(extra), 31.0)
        self.assertEqual(len(data), ROWS + HOURS)

    def test_refuses_a_broken_zones_row(self):
        header = ZONES.read_text(encoding="utf-8").splitlines()[0]
        for row in ("DOCK,Dock,14,5,0.8,1,", "DOCK,Dock,14,5,0.8,1,,,", "DOCK,Dock,warm,5,0.8,1,,"):
            with self.subTest(row=row):
                zones = self.tmp / "broken.csv"
                zones.write_text(header + "\n" + row + "\n", encoding="utf-8")
                out = self.tmp / "broken-out.csv"
                done = self.run_generator("--zones", zones, "--model", self.model_file(),
                                          "--warmest-hour", 4, "--out", out)
                self.assertNotEqual(done.returncode, 0)
                self.assertIn("error:", done.stderr)
                self.assertFalse(out.exists())


if __name__ == "__main__":
    unittest.main()
