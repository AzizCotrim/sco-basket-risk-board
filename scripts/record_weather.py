#!/usr/bin/env python3
"""Record the replay weather once: Open-Meteo archive 2025 -> data/weather-replay.json as 2026.

The humidity pipeline replays 2026-11-20 .. 2026-12-11 hour by hour. The second half of that
window has not happened yet, so this script downloads the Open-Meteo *archive* for the same
dates one year earlier (2025-11-20 .. 2025-12-11) and rewrites every hourly time from 2025 to
2026. Nothing else in the payload changes. The result is committed, so the contest build never
needs the network or an API key.

Provenance: Open-Meteo historical weather archive, free non-commercial use, no API key
(https://open-meteo.com/en/docs/historical-weather-api). The replay is 2025 weather replayed as 2026.

All times are UTC: no time-zone parameter is sent, so the API answers with GMT and
utc_offset_seconds = 0. The warehouse coordinates come from build/download/dataset/locations.csv,
which scripts/fetch_dataset.sh downloads (the single active Warehouse row), never from a literal in
this script.

Usage:
    python3 scripts/record_weather.py --locations build/download/dataset/locations.csv --out data/weather-replay.json [--force]
"""
import argparse
import copy
import csv
import json
import sys
import urllib.parse
import urllib.request
from pathlib import Path

ARCHIVE_URL = "https://archive-api.open-meteo.com/v1/archive"
START_DATE = "2025-11-20"
END_DATE = "2025-12-11"
HOURLY = "temperature_2m,dew_point_2m"
HOURS = 528  # 22 days * 24 hours
FIRST_TIME = "2025-11-20T00:00"
LAST_TIME = "2025-12-11T23:00"


def warehouse_coordinates(csv_path: Path) -> tuple[str, str]:
    """Return (latitude, longitude) of the one active warehouse in locations.csv, as strings."""
    with csv_path.open(newline="", encoding="utf-8-sig") as f:
        rows = [r for r in csv.DictReader(f)
                if r.get("Type") == "Warehouse" and r.get("Status") == "Active"]
    if len(rows) != 1:
        sys.exit(f"error: expected exactly one active Warehouse in {csv_path}, found {len(rows)}")
    parts = [p.strip() for p in rows[0]["Coordinates"].split(",")]
    if len(parts) != 2:
        sys.exit(f"error: Coordinates cell is not '<lat>, <lon>': {rows[0]['Coordinates']!r}")
    lat, lon = parts
    try:
        lat_f, lon_f = float(lat), float(lon)
    except ValueError:
        sys.exit(f"error: Coordinates are not numeric: {rows[0]['Coordinates']!r}")
    if not (-90.0 <= lat_f <= 90.0 and -180.0 <= lon_f <= 180.0):
        sys.exit(f"error: Coordinates out of range: {rows[0]['Coordinates']!r}")
    return lat, lon


def fetch_archive(lat: str, lon: str) -> dict:
    """Download the archive hourly series (no key, no time-zone parameter)."""
    query = urllib.parse.urlencode({
        "latitude": lat,
        "longitude": lon,
        "start_date": START_DATE,
        "end_date": END_DATE,
        "hourly": HOURLY,
    }, safe=",")
    with urllib.request.urlopen(f"{ARCHIVE_URL}?{query}", timeout=60) as resp:
        return json.load(resp)


def validate(payload: dict) -> None:
    """Raise ValueError unless the payload is the complete, UTC, null-free 528-hour series."""
    if payload.get("utc_offset_seconds") != 0:
        raise ValueError(f"utc_offset_seconds is {payload.get('utc_offset_seconds')!r}, expected 0")
    hourly = payload.get("hourly") or {}
    series = {k: hourly.get(k) for k in ("time", "temperature_2m", "dew_point_2m")}
    for name, values in series.items():
        if not isinstance(values, list):
            raise ValueError(f"hourly.{name} is missing")
        if len(values) != HOURS:
            raise ValueError(f"hourly.{name} has {len(values)} values, expected {HOURS}")
        if any(v is None for v in values):
            raise ValueError(f"hourly.{name} contains null values")
    if series["time"][0] != FIRST_TIME or series["time"][-1] != LAST_TIME:
        raise ValueError(f"time window is {series['time'][0]}..{series['time'][-1]}, "
                         f"expected {FIRST_TIME}..{LAST_TIME}")


def rewrite_years(payload: dict) -> dict:
    """Return a copy with every hourly.time value moved from 2025 to 2026; nothing else changes."""
    out = copy.deepcopy(payload)
    times = out["hourly"]["time"]
    for i, t in enumerate(times):
        if not t.startswith("2025-"):
            raise ValueError(f"time value does not start with 2025-: {t!r}")
        times[i] = "2026-" + t[len("2025-"):]
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description="Record the replay weather (Open-Meteo archive 2025 -> 2026).")
    ap.add_argument("--locations", required=True, type=Path, help="build/download/dataset/locations.csv")
    ap.add_argument("--out", required=True, type=Path, help="data/weather-replay.json")
    ap.add_argument("--force", action="store_true", help="overwrite an existing --out file")
    args = ap.parse_args()

    # Refuse before any download: the committed recording is never overwritten by accident.
    if args.out.exists() and not args.force:
        print(f"error: {args.out} already exists; pass --force to overwrite", file=sys.stderr)
        sys.exit(1)

    lat, lon = warehouse_coordinates(args.locations)
    payload = fetch_archive(lat, lon)
    validate(payload)
    replay = rewrite_years(payload)

    args.out.parent.mkdir(parents=True, exist_ok=True)
    with args.out.open("w", encoding="utf-8") as f:
        json.dump(replay, f, ensure_ascii=False)
        f.write("\n")
    times = replay["hourly"]["time"]
    print(f"ok weather-replay: {len(times)} hours {times[0]}..{times[-1]} -> {args.out}")


if __name__ == "__main__":
    main()
