#!/usr/bin/env python3
"""Independent oracle for the humidity event rule (plan 02-04, decision D-25).

Reads the recorded weather file, estimates the relative humidity (RH) of every warehouse zone for
every hour and applies the event rule (D-10, D-11, D-08 and the author's GRACE answer recorded in
.planning/phases/02-humidity-pipeline/02-NOTES.md). It writes (--out) or re-derives and compares
(--check) the answer key data/humidity-expected.json.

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
ObjectScript rule cannot hide here. The answer key is written BEFORE the IRIS rule exists and is
never regenerated from, or edited to match, the IRIS output.

Usage:
  python3 -I scripts/humidity_oracle.py --weather data/weather-replay.json --grace keep \\
      --today 2026-11-26 --today 2026-12-11 --out data/humidity-expected.json
  python3 -I scripts/humidity_oracle.py --weather data/weather-replay.json --grace keep \\
      --today 2026-11-26 --today 2026-12-11 --check data/humidity-expected.json

Stdlib only.
"""
import argparse
import json
import math
import sys

# Zone inputs, a private copy of decision D-14 (PROVISIONAL, author approved; same order as
# BasketRisk.Humidity.Zones.List). Fields: id, zone temperature (C), Td_base (C), draft factor.
ZONES = [
    ("DOCK", 14.0, 5.0, 0.8),
    ("RECEIVING", 16.0, 6.0, 0.5),
    ("STORAGE", 18.0, 6.0, 0.25),
    ("PICKING", 20.0, 7.0, 0.1),
]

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


def build(weather_path, settings, todays):
    with open(weather_path, encoding="utf-8") as fh:
        w = json.load(fh)
    times = w["hourly"]["time"]
    dew = w["hourly"]["dew_point_2m"]
    if len(times) != len(dew):
        raise SystemExit("time and dew_point_2m differ in length")
    runs = []
    for today in todays:
        last_stamp = today + "T23:00"
        count = 0
        for t in times:
            if t <= last_stamp:
                count += 1
            else:
                break
        transitions = []
        final = []
        per_zone = []
        for zid, t_zone, td_base, factor in ZONES:
            rh = [zone_rh(dew[i], t_zone, td_base, factor) for i in range(count)]
            tr, status, level, issue_level, levels = run_zone(rh, settings)
            for x in tr:
                pj, eps = peak_and_episodes(rh, levels, x["i"])
                transitions.append((x["i"], [z[0] for z in ZONES].index(zid), {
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
            per_zone.append((zid, status, level))
        transitions.sort(key=lambda x: (x[0], x[1]))
        runs.append({
            "today": today,
            "first_hour": times[0] if count else "",
            "last_hour": times[count - 1] if count else "",
            "hours": count,
            "transitions": [x[2] for x in transitions],
            "final": final,
        })
    return {
        "generated_by": GENERATED_BY,
        "weather_file": weather_path,
        "settings": settings,
        "zones": [{"id": z[0], "t_zone": z[1], "td_base": z[2], "factor": z[3]} for z in ZONES],
        "runs": runs,
    }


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
    p.add_argument("--today", action="append", required=True, metavar="YYYY-MM-DD",
                   help="Today setting; repeatable")
    p.add_argument("--alert", type=float, default=50.0, help="alert threshold, RH %% (D-10)")
    p.add_argument("--critical", type=float, default=60.0, help="critical threshold, RH %% (D-10)")
    p.add_argument("--hours", type=int, default=2, help="consecutive hours to alert/critical (D-10)")
    p.add_argument("--hours-to-close", type=int, default=2, dest="hours_to_close",
                   help="consecutive hours below the alert threshold to close (D-08)")
    g = p.add_mutually_exclusive_group(required=True)
    g.add_argument("--out", help="write the answer key here")
    g.add_argument("--check", help="recompute and compare with this answer key")
    a = p.parse_args(argv)

    settings = {
        "alert_threshold": a.alert,
        "critical_threshold": a.critical,
        "consecutive_hours": a.hours,
        "hours_to_close": a.hours_to_close,
        "grace": a.grace,
    }
    key = build(a.weather, settings, a.today)
    for r in key["runs"]:
        openz = [f["zone"] for f in r["final"] if f["status"] == "open"]
        print("run today=%s hours=%d transitions=%d open=%s episodes=%s"
              % (r["today"], r["hours"], len(r["transitions"]), ",".join(openz) or "-",
                 ",".join("%s:%d" % (f["zone"], f["critical_episodes"]) for f in r["final"])))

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
