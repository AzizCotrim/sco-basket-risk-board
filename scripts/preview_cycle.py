#!/usr/bin/env python3
"""F1 decision aid of plan 03-01: the humidity outcome for every candidate warmest hour.

The phase of the daily temperature cycle is the author's decision, and it decides whether the
STORAGE zone ever opens an issue. For each warmest hour from 0 to 23 this script takes the zone
temperatures from gen_sensor_readings.temperature (rounded to 2 decimals, exactly what the CSV
will hold), computes the zone RH and applies the event rule with the functions of the Phase 2
oracle (humidity_oracle.zone_rh and run_zone) over the whole recorded replay. A last line,
PREVIEW-CONST, shows the same with the constant zone temperatures of Phase 2.

Line format:
  storage_issues    open actions of the STORAGE zone
  max_rh            highest RH of each zone over the replay, two decimals
  dock_transitions  every level change of the DOCK zone (open, raise, lower, close)
  best_hour         earliest hour with the most zones open; ties go to the most critical zones
  levels            level of each zone at best_hour ("-" means no open issue)

It is a preview, not an answer key: it writes nothing. Settings come from the settings block of
data/humidity-expected.json, dew points and hours from data/weather-replay.json, zones from
data/zones.csv, amplitude from data/sensor-model.json.

Usage:
    python3 -I scripts/preview_cycle.py

Stdlib only.
"""
import importlib.util
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ANSWER_KEY = ROOT / "data" / "humidity-expected.json"
REPLAY = ROOT / "data" / "weather-replay.json"


def load_module(name: str):
    path = Path(__file__).with_name(name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


humidity_oracle = load_module("humidity_oracle")
gen_sensor_readings = load_module("gen_sensor_readings")


def outcome(zones: list, times: list, dew: list, settings: dict, temp_at) -> str:
    """The fields of one preview line; temp_at(zone, hour text) gives the zone temperature."""
    storage_issues = 0
    dock_transitions = 0
    max_rh = []
    levels = {}
    for zone in zones:
        zid = zone["zoneId"]
        td_base = gen_sensor_readings.number(zone["tdBaseC"], zid + " tdBaseC")
        rh = [humidity_oracle.zone_rh(dew[i], temp_at(zone, t), td_base, zone["draftFactor"])
              for i, t in enumerate(times)]
        transitions, _, _, _, zone_levels = humidity_oracle.run_zone(rh, settings)
        levels[zid] = zone_levels
        max_rh.append("%s:%.2f" % (zid, max(rh)))
        if zid == "STORAGE":
            storage_issues = sum(1 for x in transitions if x["action"] == "open")
        if zid == "DOCK":
            dock_transitions = len(transitions)

    def weight(i):
        at = [levels[z["zoneId"]][i] for z in zones]
        return sum(1 for x in at if x), sum(1 for x in at if x == "critical")

    best = max(range(len(times)), key=weight)  # max keeps the earliest hour on a full tie
    return "storage_issues=%d max_rh=%s dock_transitions=%d best_hour=%s levels=%s" % (
        storage_issues, ",".join(max_rh), dock_transitions, times[best],
        ",".join("%s:%s" % (z["zoneId"], levels[z["zoneId"]][best] or "-") for z in zones))


def main():
    settings = json.loads(ANSWER_KEY.read_text(encoding="utf-8"))["settings"]
    hourly = json.loads(REPLAY.read_text(encoding="utf-8"))["hourly"]
    times, dew = hourly["time"], hourly["dew_point_2m"]
    zones = gen_sensor_readings.load_zones(gen_sensor_readings.ZONES_FILE)
    model = gen_sensor_readings.load_model(gen_sensor_readings.MODEL_FILE)
    amplitude = gen_sensor_readings.number(model["amplitude_per_factor_c"],
                                           "amplitude_per_factor_c")

    for warmest in range(24):
        def cycle(zone, hour, warmest=warmest):
            return gen_sensor_readings.temperature(zone["tempC"], zone["draftFactor"], amplitude,
                                                   int(hour[11:13]), warmest)

        print("PREVIEW warmest=%d %s" % (warmest, outcome(zones, times, dew, settings, cycle)))
    print("PREVIEW-CONST %s"
          % outcome(zones, times, dew, settings, lambda zone, hour: zone["tempC"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
