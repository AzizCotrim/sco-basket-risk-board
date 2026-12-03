#!/usr/bin/env python3
"""Generate the synthetic hourly temperature readings of the warehouse zones (ZONE-02).

A reading is a pure, noise-free function of the UTC hour (decisions D-07, D-08, D-09):

    temperature = zone base + draftFactor x amplitude_per_factor_c
                  x cos(2 pi (hourUtc - warmest_hour_utc) / 24)

rounded to 2 decimals. The zones (base temperature, draft factor, order) come from
data/zones.csv. The amplitude, the warmest hour and the hour window come from
data/sensor-model.json. This script holds none of those numbers, and it refuses to run while the
warmest hour is not decided. Rows are ordered by hour, then by exposure rank. The output
data/sensor-readings.csv is generated, never committed (D-15).

--warmest-hour overrides the model for the cycle preview and the host tests only.

Usage:
    python3 -I scripts/gen_sensor_readings.py [--zones data/zones.csv]
        [--model data/sensor-model.json] [--warmest-hour H] [--out data/sensor-readings.csv]

Stdlib only.
"""
import argparse
import csv
import json
import math
import sys
from datetime import datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ZONES_FILE = ROOT / "data" / "zones.csv"
MODEL_FILE = ROOT / "data" / "sensor-model.json"
OUT_FILE = ROOT / "data" / "sensor-readings.csv"

HOUR_FORMAT = "%Y-%m-%dT%H:%M"
HEADER = ("zoneId", "hourUtc", "tempC")


def temperature(base, factor, amplitude_per_factor, hour_of_day_utc, warmest):
    """Zone temperature in degrees C at one UTC hour of the day, rounded to 2 decimals."""
    cycle = math.cos(2 * math.pi * (hour_of_day_utc - warmest) / 24)
    return round(base + factor * amplitude_per_factor * cycle, 2)


def number(text, what):
    """Parse a finite number, or stop with an error that names the field."""
    try:
        value = float(text)
    except (TypeError, ValueError):
        sys.exit(f"error: {what} is not a number: {text!r}")
    if not math.isfinite(value):
        sys.exit(f"error: {what} is not a finite number: {text!r}")
    return value


def load_zones(path: Path) -> list:
    """Read the zones file, ordered by exposure rank. Numeric fields are parsed and checked."""
    try:
        with path.open(newline="", encoding="utf-8") as fh:
            reader = csv.DictReader(fh)
            missing = [f for f in ("zoneId", "tempC", "draftFactor", "exposureRank")
                       if f not in (reader.fieldnames or [])]
            if missing:
                sys.exit(f"error: {path} has no column {', '.join(missing)}")
            zones = []
            for row in reader:
                where = f"{path} line {reader.line_num}"
                if None in row or any(v is None for v in row.values()):
                    sys.exit(f"error: {where} has the wrong field count")
                zones.append(dict(row,
                                  tempC=number(row["tempC"], f"{where} tempC"),
                                  draftFactor=number(row["draftFactor"], f"{where} draftFactor"),
                                  exposureRank=number(row["exposureRank"], f"{where} exposureRank")))
    except OSError as e:
        sys.exit(f"error: cannot read {path}: {e}")
    if not zones:
        sys.exit(f"error: {path} has no zones")
    return sorted(zones, key=lambda z: z["exposureRank"])


def load_model(path: Path) -> dict:
    """Read the model file and check that the generator keys are there."""
    try:
        model = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        sys.exit(f"error: cannot read {path}: {e}")
    missing = [k for k in ("amplitude_per_factor_c", "warmest_hour_utc", "first_hour", "last_hour")
               if not isinstance(model, dict) or k not in model]
    if missing:
        sys.exit(f"error: {path} has no key {', '.join(missing)}")
    return model


def check_warmest(value, source) -> int:
    """The warmest hour must be decided and be a whole UTC hour of the day."""
    if value is None:
        sys.exit(f"error: the warmest hour is not decided: set warmest_hour_utc in {source} "
                 "or pass --warmest-hour")
    if type(value) is not int or not 0 <= value <= 23:
        sys.exit(f"error: the warmest hour must be a whole number from 0 to 23, got {value!r}")
    return value


def hours_between(first: str, last: str) -> list:
    """Every hour from first to last, both included, in the replay text form."""
    try:
        start = datetime.strptime(first, HOUR_FORMAT)
        end = datetime.strptime(last, HOUR_FORMAT)
    except (TypeError, ValueError) as e:
        sys.exit(f"error: first_hour and last_hour must look like 2026-11-20T00:00: {e}")
    if end < start:
        sys.exit(f"error: last_hour {last} is before first_hour {first}")
    count = int((end - start) / timedelta(hours=1)) + 1
    return [(start + timedelta(hours=i)).strftime(HOUR_FORMAT) for i in range(count)]


def readings(zones: list, model: dict, warmest: int) -> list:
    """Rows (zoneId, hourUtc, tempC as text), ordered by hour, then by exposure rank."""
    amplitude = number(model["amplitude_per_factor_c"], "amplitude_per_factor_c")
    rows = []
    for hour in hours_between(model["first_hour"], model["last_hour"]):
        for zone in zones:
            value = temperature(zone["tempC"], zone["draftFactor"], amplitude, int(hour[11:13]),
                                warmest)
            rows.append((zone["zoneId"], hour, format(value, ".2f")))
    return rows


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--zones", type=Path, default=ZONES_FILE, help="zones CSV (data/zones.csv)")
    p.add_argument("--model", type=Path, default=MODEL_FILE,
                   help="generator parameters (data/sensor-model.json)")
    p.add_argument("--warmest-hour", type=int, dest="warmest_hour",
                   help="override the model; for the preview and the tests only")
    p.add_argument("--out", type=Path, default=OUT_FILE,
                   help="output CSV (data/sensor-readings.csv)")
    a = p.parse_args(argv)

    zones = load_zones(a.zones)
    model = load_model(a.model)
    warmest = check_warmest(model["warmest_hour_utc"] if a.warmest_hour is None
                            else a.warmest_hour, a.model)
    rows = readings(zones, model, warmest)

    a.out.parent.mkdir(parents=True, exist_ok=True)
    with a.out.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.writer(fh, lineterminator="\n")
        writer.writerow(HEADER)
        writer.writerows(rows)
    print("SENSOR-READINGS rows=%d zones=%d warmest=%d out=%s"
          % (len(rows), len(zones), warmest, a.out))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
