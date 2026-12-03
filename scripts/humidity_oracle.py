#!/usr/bin/env python3
"""Independent oracle for the humidity event rule (plan 02-04, decision D-25).

Reads the recorded weather file, the zone table (data/zones.csv) and the hourly zone temperatures
(data/sensor-readings.csv), estimates the relative humidity (RH) of every warehouse zone for every
hour and applies the event rule (D-10, D-11, D-08 and the author's GRACE answer recorded in
.planning/phases/02-humidity-pipeline/02-NOTES.md). It writes (--out) or re-derives and compares
(--check) the answer key data/humidity-expected.json.

Zone temperatures (Phase 3, decisions D-07, D-10, D-11). The temperature of a zone at an hour is its
reading in data/sensor-readings.csv, taken as written (the generator rounds once; nothing is
recomputed here). A missing reading stops the oracle: a replay never falls back (D-17). The key's
zone entries keep the constant tempC of data/zones.csv, the value live mode uses. The key records
the sha256 and the row count of both files.

Runs (D-25, D-27). A run is (today, until): the replay covers the recorded hours up to and
including until, which is TODAY or TODAY@UNTIL and defaults to 23:00 of today. until may not be
later than that, the same bound as BasketRisk.Humidity.Weather.ReplayStop.

--best-hours N (D-26) ranks the hours of one run by the zone issues open after that hour (most
first), then the critical ones (most first), then the hour (earliest first). It decides nothing:
the replay-until default is the author's.

Peak and critical episodes (plan 02-09, UAT gap G-02-2). Author decision of 2026-12-02 and the
confirmed assumptions A2 and A4 (02-NOTES.md, "Author decision: critical episodes stay visible" and
"Confirmed assumptions for G-02-2"): every transition and every final entry also carries the zone's
peak RH, the hour of that peak and its count of critical episodes, as of that hour (the hour
included). The level series is the rule level of the zone at every hour. The peak is the highest
unrounded RH among the hours whose rule level is critical (alert-level hours never count, even at
60% or more); on a tie the earliest hour stays; with no critical-level hour yet there is no peak
(peak_rh null, peak_hour ""). A critical episode starts at an hour whose level is critical while
the hour before was not (open at critical or raise) and ends when the level leaves critical; a
level kept critical through the close wait (GRACE=keep) is the same episode; one hour at or above
the critical threshold that does not reach the N-hour rule is not an episode. Nothing new is
tunable. All of it is derived by looking back over the level series, not with running counters.

It shares no code with the IRIS classes BasketRisk.Humidity.Risk and .Rule. The streaks are
measured by looking back over the RH series, not with running counters, so a counter bug in the
ObjectScript rule cannot hide here. The answer key is written BEFORE the IRIS code that it judges
and is never regenerated from, or edited to match, the IRIS output.

Usage:
  python3 -I scripts/humidity_oracle.py --weather data/weather-replay.json --zones data/zones.csv \\
      --readings data/sensor-readings.csv --grace keep \\
      --run 2026-12-11 --run 2026-12-11@2026-11-26T23:00 --out data/humidity-expected.json
  (the same arguments with --check data/humidity-expected.json instead of --out)
  python3 -I scripts/humidity_oracle.py --weather data/weather-replay.json --zones data/zones.csv \\
      --readings data/sensor-readings.csv --grace keep --run 2026-12-11 --best-hours 5
data/sensor-readings.csv is generated: python3 -I scripts/gen_sensor_readings.py

Stdlib only.
"""
import argparse
import csv
import datetime
import hashlib
import io
import json
import math
import re
import sys

# Magnus constants (D-09, Alduchov-Eskridge set); the pre-factor cancels in the ratio.
MAGNUS_A = 17.625
MAGNUS_B = 243.04

GENERATED_BY = "scripts/humidity_oracle.py"


def es(t):
    return math.exp(MAGNUS_A * t / (MAGNUS_B + t))


def zone_rh(td_out, t_zone, td_base, factor):
    """Estimated in-zone RH in percent, not rounded (D-09)."""
    td_zone = factor * td_out + (1.0 - factor) * td_base
    return 100.0 * es(td_zone) / es(t_zone)


def streak(series, i, test):
    """Number of consecutive samples ending at index i (inclusive) for which test(value) holds."""
    n = 0
    while i - n >= 0 and test(series[i - n]):
        n += 1
    return n


def peak_and_episodes(rh, levels, i):
    """Peak RH, its hour index and critical episode count as of index i, by look-back (G-02-2).

    Peak: highest RH among the hours j <= i whose level is critical, earliest j on a tie; None
    when there is none. Episodes: number of j <= i whose level is critical while the level at
    j - 1 is not (or j is 0).
    """
    peak_j = None
    for j in range(i + 1):
        if levels[j] == "critical" and (peak_j is None or rh[j] > rh[peak_j]):
            peak_j = j
    episodes = sum(1 for j in range(i + 1)
                   if levels[j] == "critical" and (j == 0 or levels[j - 1] != "critical"))
    return peak_j, episodes


def run_zone(rh, settings):
    """Apply the rule to one zone's RH series.

    Returns (transitions, status, level, issue_level, levels), levels being the rule level of
    every hour.
    """
    alert_th = settings["alert_threshold"]
    crit_th = settings["critical_threshold"]
    hours = settings["consecutive_hours"]
    to_close = settings["hours_to_close"]
    grace = settings["grace"]

    level = ""          # level the issue currently carries ("" = no open issue)
    status = "none"     # none = never opened, open, closed
    issue_level = ""    # last non-empty level the issue carried
    out = []
    levels = []         # rule level at every hour (G-02-2 look-back)
    for i, value in enumerate(rh):
        hc = streak(rh, i, lambda v: v >= crit_th)
        ha = streak(rh, i, lambda v: v >= alert_th)
        hb = streak(rh, i, lambda v: v < alert_th)
        if hc >= hours:
            desired = "critical"
        elif ha >= hours:
            desired = "alert"
        elif level != "" and hb >= to_close:
            desired = ""
        elif grace == "keep":
            desired = level
        elif grace == "alert":
            desired = "alert" if (level == "critical" and value < crit_th) else level
        else:
            raise SystemExit("grace '%s' has no oracle implementation" % grace)
        levels.append(desired)
        if desired == level:
            continue
        if level == "":
            action = "open"
        elif desired == "":
            action = "close"
        elif desired == "critical":
            action = "raise"
        else:
            action = "lower"
        out.append({"i": i, "action": action, "level": desired, "rh": value})
        level = desired
        if level != "":
            status = "open"
            issue_level = level
        else:
            status = "closed"
    return out, status, level, issue_level, levels


def read_csv(path, columns):
    """Rows of a CSV file that has the given columns, with the sha256 and row count of the file."""
    try:
        with open(path, "rb") as fh:
            data = fh.read()
    except OSError as e:
        raise SystemExit("cannot read %s: %s" % (path, e))
    reader = csv.DictReader(io.StringIO(data.decode("utf-8"), newline=""))
    missing = [c for c in columns if c not in (reader.fieldnames or [])]
    if missing:
        raise SystemExit("%s has no column %s" % (path, ", ".join(missing)))
    rows = list(reader)
    if not rows:
        raise SystemExit("%s has no data row" % path)
    return rows, {"path": path, "sha256": hashlib.sha256(data).hexdigest(), "rows": len(rows)}


def number(text, what):
    try:
        value = float(text)
    except (TypeError, ValueError):
        value = math.nan
    if not math.isfinite(value):
        raise SystemExit("%s: %r is not a number" % (what, text))
    return value


def load_zones(path):
    """The zones of data/zones.csv in exposureRank order, and the file's record for the key."""
    rows, info = read_csv(path, ("zoneId", "tempC", "tdBaseC", "draftFactor", "exposureRank"))
    zones = []
    for row in rows:
        zid = row["zoneId"]
        zones.append({"id": zid,
                      "t_zone": number(row["tempC"], zid + " tempC"),
                      "td_base": number(row["tdBaseC"], zid + " tdBaseC"),
                      "factor": number(row["draftFactor"], zid + " draftFactor"),
                      "rank": int(number(row["exposureRank"], zid + " exposureRank"))})
    if len({z["id"] for z in zones}) != len(zones) or len({z["rank"] for z in zones}) != len(zones):
        raise SystemExit("%s: zone ids or exposure ranks are repeated" % path)
    return sorted(zones, key=lambda z: z["rank"]), info


def load_readings(path):
    """(zoneId, hourUtc) -> zone temperature, and the file's record for the key."""
    rows, info = read_csv(path, ("zoneId", "hourUtc", "tempC"))
    readings = {}
    for row in rows:
        pair = (row["zoneId"], row["hourUtc"])
        if pair in readings:
            raise SystemExit("%s: two readings for zone %s at %s" % ((path,) + pair))
        readings[pair] = number(row["tempC"], "%s: zone %s at %s" % ((path,) + pair))
    return readings, info


def temperature(readings, zone_id, hour):
    if (zone_id, hour) not in readings:
        raise SystemExit("no sensor reading for zone %s at %s" % (zone_id, hour))
    return readings[(zone_id, hour)]


def parse_run(text):
    """TODAY or TODAY@UNTIL -> (today, until); until defaults to 23:00 of today."""
    today, sep, until = text.partition("@")
    if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", today):
        raise SystemExit("--run %r: Today is not a date (yyyy-mm-dd)" % text)
    try:
        datetime.date.fromisoformat(today)
    except ValueError:
        raise SystemExit("--run %r: Today is not a date (yyyy-mm-dd)" % text)
    last = today + "T23:00"
    if not sep:
        return today, last
    valid = re.fullmatch(r"\d{4}-\d{2}-\d{2}T([01]\d|2[0-3]):00", until) is not None
    if valid:
        try:
            datetime.date.fromisoformat(until[:10])
        except ValueError:
            valid = False
    if not valid:
        raise SystemExit("--run %r: until is not a valid hour (yyyy-mm-ddThh:00, UTC)" % text)
    if until > last:
        raise SystemExit("--run %r: until is later than the end of Today, %s" % (text, last))
    return today, until


def build(weather_path, zones_path, readings_path, settings, run_list):
    """The answer key and, per run, the (hours, level series by zone) behind it."""
    with open(weather_path, encoding="utf-8") as fh:
        w = json.load(fh)
    times = w["hourly"]["time"]
    dew = w["hourly"]["dew_point_2m"]
    if len(times) != len(dew):
        raise SystemExit("time and dew_point_2m differ in length")
    zones, zones_info = load_zones(zones_path)
    readings, readings_info = load_readings(readings_path)
    runs = []
    series = []
    for today, until in run_list:
        count = 0
        for t in times:
            if t <= until:
                count += 1
            else:
                break
        transitions = []
        final = []
        per_zone = {}
        for order, zone in enumerate(zones):
            zid = zone["id"]
            rh = [zone_rh(dew[i], temperature(readings, zid, times[i]), zone["td_base"], zone["factor"])
                  for i in range(count)]
            tr, status, level, issue_level, levels = run_zone(rh, settings)
            per_zone[zid] = levels
            for x in tr:
                pj, eps = peak_and_episodes(rh, levels, x["i"])
                transitions.append((x["i"], order, {
                    "hour": times[x["i"]],
                    "zone": zid,
                    "action": x["action"],
                    "level": x["level"],
                    "rh": x["rh"],
                    "peak_rh": None if pj is None else rh[pj],
                    "peak_hour": "" if pj is None else times[pj],
                    "critical_episodes": eps,
                }))
            pj, eps = peak_and_episodes(rh, levels, count - 1) if count else (None, 0)
            final.append({"zone": zid, "status": status, "level": level, "issue_level": issue_level,
                          "peak_rh": None if pj is None else rh[pj],
                          "peak_hour": "" if pj is None else times[pj],
                          "critical_episodes": eps})
        transitions.sort(key=lambda x: (x[0], x[1]))
        series.append((times[:count], per_zone))
        runs.append({
            "today": today,
            "until": until,
            "first_hour": times[0] if count else "",
            "last_hour": times[count - 1] if count else "",
            "hours": count,
            "transitions": [x[2] for x in transitions],
            "final": final,
        })
    return {
        "generated_by": GENERATED_BY,
        "weather_file": weather_path,
        "zones_file": zones_info,
        "sensor_readings": readings_info,
        "settings": settings,
        "zones": zones,
        "runs": runs,
    }, series


def best_hours(zone_ids, hours, levels, n):
    """The n best hours as lines. levels[zone][i] is the level of the zone's issue after the
    transitions up to hour i ("" = no open issue). Order: open issues, critical issues, hour."""
    ranked = []
    for i, hour in enumerate(hours):
        at = [levels[z][i] for z in zone_ids]
        ranked.append((-sum(1 for x in at if x), -sum(1 for x in at if x == "critical"), hour, at))
    ranked.sort(key=lambda x: x[:3])
    return ["BEST rank=%d hour=%s open=%d critical=%d levels=%s"
            % (rank, hour, -opened, -critical,
               ",".join("%s:%s" % (z, level or "-") for z, level in zip(zone_ids, at)))
            for rank, (opened, critical, hour, at) in enumerate(ranked[:n], 1)]


def compare(a, b, path, diffs):
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b)):
            if k not in a:
                diffs.append("%s.%s: missing in the file" % (path, k))
            elif k not in b:
                diffs.append("%s.%s: missing in the recomputation" % (path, k))
            else:
                compare(a[k], b[k], "%s.%s" % (path, k), diffs)
    elif isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            diffs.append("%s: length %d in the file, %d recomputed" % (path, len(a), len(b)))
        for i in range(min(len(a), len(b))):
            compare(a[i], b[i], "%s[%d]" % (path, i), diffs)
    elif isinstance(a, float) or isinstance(b, float):
        if not (isinstance(a, (int, float)) and isinstance(b, (int, float))
                and abs(a - b) <= 1e-9):
            diffs.append("%s: %r in the file, %r recomputed" % (path, a, b))
    elif a != b:
        diffs.append("%s: %r in the file, %r recomputed" % (path, a, b))


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--weather", required=True, help="recorded weather JSON (data/weather-replay.json)")
    p.add_argument("--grace", required=True, choices=["keep", "alert", "custom"],
                   help="author's GRACE answer from 02-NOTES.md (never defaulted)")
    p.add_argument("--zones", required=True, help="zone table (data/zones.csv)")
    p.add_argument("--readings", required=True, help="hourly zone temperatures (data/sensor-readings.csv)")
    p.add_argument("--run", action="append", required=True, metavar="TODAY[@UNTIL]", dest="runs",
                   help="Today setting and optional replay-until hour; repeatable")
    p.add_argument("--alert", type=float, default=50.0, help="alert threshold, RH %% (D-10)")
    p.add_argument("--critical", type=float, default=60.0, help="critical threshold, RH %% (D-10)")
    p.add_argument("--hours", type=int, default=2, help="consecutive hours to alert/critical (D-10)")
    p.add_argument("--hours-to-close", type=int, default=2, dest="hours_to_close",
                   help="consecutive hours below the alert threshold to close (D-08)")
    g = p.add_mutually_exclusive_group(required=True)
    g.add_argument("--out", help="write the answer key here")
    g.add_argument("--check", help="recompute and compare with this answer key")
    g.add_argument("--best-hours", type=int, metavar="N", dest="best",
                   help="print the N best replay-until hours of the single --run (D-26)")
    a = p.parse_args(argv)
    run_list = [parse_run(x) for x in a.runs]
    if len(set(run_list)) != len(run_list):
        p.error("the same (today, until) run is given twice")
    if a.best is not None and (a.best < 1 or len(run_list) != 1):
        p.error("--best-hours needs N of 1 or more and exactly one --run")

    settings = {
        "alert_threshold": a.alert,
        "critical_threshold": a.critical,
        "consecutive_hours": a.hours,
        "hours_to_close": a.hours_to_close,
        "grace": a.grace,
    }
    key, series = build(a.weather, a.zones, a.readings, settings, run_list)
    for r in key["runs"]:
        openz = [f["zone"] for f in r["final"] if f["status"] == "open"]
        print("run today=%s until=%s hours=%d transitions=%d open=%s episodes=%s"
              % (r["today"], r["until"], r["hours"], len(r["transitions"]), ",".join(openz) or "-",
                 ",".join("%s:%d" % (f["zone"], f["critical_episodes"]) for f in r["final"])))

    if a.best is not None:
        hours, levels = series[0]
        for line in best_hours([z["id"] for z in key["zones"]], hours, levels, a.best):
            print(line)
        return 0

    if a.out:
        with open(a.out, "w", encoding="utf-8") as fh:
            json.dump(key, fh, indent=1, ensure_ascii=False)
            fh.write("\n")
        print("wrote %s" % a.out)
        return 0

    with open(a.check, encoding="utf-8") as fh:
        on_disk = json.load(fh)
    diffs = []
    compare(on_disk, key, "key", diffs)
    if diffs:
        for d in diffs:
            print(d)
        return 1
    print("ORACLE-MATCH")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
