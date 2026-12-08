#!/usr/bin/env python3
"""Answer key of the ten humidity evaluation scenarios (EVAL-01; decisions D-13, D-14, D-24).

The scenarios are the author's D-13 list in 06-CONTEXT.md. Their inputs are synthetic hourly
outdoor dew points sent to one zone with the constants of the DOCK row of data/zones.csv. The
expected results come from the Phase 2 oracle (scripts/humidity_oracle.py, loaded by file path):
the RH formula and the event rule are used as they are, nothing of them is repeated here. The
thresholds, durations and grace answer are those of data/humidity-expected.json and must be the
production ones; this script refuses to run otherwise.

The key is written BEFORE the runner that it judges and is never regenerated from, or edited to
match, what IRIS produced.

Every scenario starts with no issue. For each hour the key holds the input name, the dew point, the
zone RH, the rule level and action of that hour, and the state expected after it: issue status
(none, open, closed) and number of issues (0, or 1 once an issue exists, because a zone keeps one
issue that is raised, lowered, closed and reopened). An "open" action after a "close" is a reopen
of that same issue.

Modes:
  --out FILE         write the key (can be combined with --table)
  --table FILE       write a Markdown table of every scenario and hour
  --check FILE       re-derive the key and compare it with FILE
  --iris-check FILE  compare the RH of every input in FILE with BasketRisk.Humidity.Risk.Rh on IRIS
                     (one scripts/iris.sh call to a pure classmethod; SCO_CONTAINER picks the
                     instance, nothing is written there)

Usage:
  python3 -I scripts/eval_oracle.py --out build/eval/humidity-scenarios.draft.json \\
      --table build/eval/scenarios-draft.md
  python3 -I scripts/eval_oracle.py --check data/humidity-scenarios.json
  python3 -I scripts/eval_oracle.py --iris-check data/humidity-scenarios.json

Stdlib only.
"""
import argparse
import importlib.util
import json
import math
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ZONES = ROOT / "data" / "zones.csv"
HUMIDITY_KEY = ROOT / "data" / "humidity-expected.json"
IRIS_SH = ROOT / "scripts" / "iris.sh"

GENERATED_BY = "scripts/eval_oracle.py"
ZONE_ID = "DOCK"
PRODUCTION_SETTINGS = {
    "alert_threshold": 50.0,
    "critical_threshold": 60.0,
    "consecutive_hours": 2,
    "hours_to_close": 2,
    "grace": "keep",
}
TOLERANCE = 1e-9

# Outdoor dew points in degrees Celsius (D-24: the author approves these values at the 06-03
# checkpoint). With the DOCK constants they give the RH named by each constant; AT_50 and AT_60 are
# the dew points that reach the thresholds themselves.
BELOW_50 = 3.0                # RH 48.83
AT_50 = 3.419842062572079     # RH 50
BETWEEN = 6.0                 # RH 57.74
AT_60 = 6.694246219560152     # RH 60
ABOVE_60 = 7.0                # RH 61.02

INPUTS = {"BELOW_50": BELOW_50, "AT_50": AT_50, "BETWEEN": BETWEEN, "AT_60": AT_60,
          "ABOVE_60": ABOVE_60}

# (id, D-13 number, D-13 sentence, hourly series of input names)
SCENARIOS = (
    ("S01", 1, "Several hours just below 50% -> no issue",
     ("BELOW_50", "BELOW_50", "BELOW_50", "BELOW_50")),
    ("S02", 2, "A single hour at 50% or more -> no issue",
     ("BELOW_50", "AT_50", "BELOW_50", "BELOW_50")),
    ("S03", 3, "2 hours at exactly 50% -> opens as alert",
     ("AT_50", "AT_50")),
    ("S04", 4, "Jump straight to 60% or more for 2 hours -> opens directly as critical",
     ("ABOVE_60", "ABOVE_60")),
    ("S05", 5, "In alert, 2 hours at 60% or more -> the same issue rises to critical",
     ("BETWEEN", "BETWEEN", "AT_60", "AT_60")),
    ("S06", 6, "In alert, a single hour at 60% or more -> stays alert",
     ("BETWEEN", "BETWEEN", "ABOVE_60", "BETWEEN")),
    ("S07", 7, "In critical, drop to between 50% and 60% -> lowers to alert at once",
     ("ABOVE_60", "ABOVE_60", "BETWEEN")),
    ("S08", 8, "In critical, 1 hour below 50% -> stays critical",
     ("ABOVE_60", "ABOVE_60", "BELOW_50", "ABOVE_60")),
    ("S09", 9, "2 hours below 50% -> closes",
     ("BETWEEN", "BETWEEN", "BELOW_50", "BELOW_50")),
    ("S10", 10, "After closing, 2 hours high again -> the same issue reopens",
     ("BETWEEN", "BETWEEN", "BELOW_50", "BELOW_50", "BETWEEN", "BETWEEN")),
)


def load_module(name):
    path = Path(__file__).with_name(name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


oracle = load_module("humidity_oracle")


def load_settings(path=HUMIDITY_KEY):
    """The settings of the Phase 2 answer key, refused unless they are the production ones."""
    with open(path, encoding="utf-8") as fh:
        settings = json.load(fh)["settings"]
    if settings != PRODUCTION_SETTINGS:
        raise SystemExit("%s: settings %r are not the production ones %r"
                         % (path, settings, PRODUCTION_SETTINGS))
    return settings


def load_zone(path=ZONES):
    """The constants of the DOCK row, named as in data/zones.csv."""
    zones, _ = oracle.load_zones(str(path))
    for zone in zones:
        if zone["id"] == ZONE_ID:
            return {"id": ZONE_ID, "tempC": zone["t_zone"], "tdBaseC": zone["td_base"],
                    "draftFactor": zone["factor"]}
    raise SystemExit("%s has no zone %s" % (path, ZONE_ID))


def build_scenario(scenario, zone, settings):
    sid, number, sentence, names = scenario
    rh = [oracle.zone_rh(INPUTS[n], zone["tempC"], zone["tdBaseC"], zone["draftFactor"])
          for n in names]
    transitions, status, level, _, levels = oracle.run_zone(rh, settings)
    actions = {t["i"]: t["action"] for t in transitions}
    hours = []
    seen = "none"
    for i, name in enumerate(names):
        if levels[i]:
            seen = "open"
        elif seen == "open":
            seen = "closed"
        hours.append({"hour": i + 1, "input": name, "dew_point": INPUTS[name], "rh": rh[i],
                      "level": levels[i], "action": actions.get(i, ""), "status": seen,
                      "issues": 0 if seen == "none" else 1})
    return {
        "id": sid,
        "d13": number,
        "sentence": sentence,
        "hours": hours,
        "expected": {
            "final_status": status,
            "final_level": level,
            "issues": 0 if status == "none" else 1,
            "actions": [t["action"] for t in transitions],
        },
    }


def build():
    settings = load_settings()
    zone = load_zone()
    return {
        "generated_by": GENERATED_BY,
        "settings": settings,
        "zone": zone,
        "inputs": dict(INPUTS),
        "scenarios": [build_scenario(s, zone, settings) for s in SCENARIOS],
    }


def differences(stored, derived, field=""):
    """Fields that differ. RH may differ by TOLERANCE (math library); every other value, the
    input dew points included, must be equal."""
    if isinstance(stored, dict) and isinstance(derived, dict):
        out = []
        for k in sorted(set(stored) | set(derived)):
            name = "%s.%s" % (field, k) if field else k
            if k not in stored or k not in derived:
                out.append(name)
            else:
                out += differences(stored[k], derived[k], name)
        return out
    if isinstance(stored, list) and isinstance(derived, list):
        if len(stored) != len(derived):
            return [field + ".length"]
        out = []
        for i, (a, b) in enumerate(zip(stored, derived)):
            out += differences(a, b, "%s[%d]" % (field, i))
        return out
    if field.rsplit(".", 1)[-1] == "rh" and isinstance(stored, float):
        return [] if abs(stored - derived) <= TOLERANCE else [field]
    return [] if stored == derived else [field]


def check(path):
    with open(path, encoding="utf-8") as fh:
        stored = json.load(fh)
    derived = build()
    found = []
    for field in sorted(set(stored) | set(derived)):
        if field != "scenarios":
            found += [("-", f) for f in differences(stored.get(field), derived.get(field), field)]
    have = {s.get("id"): s for s in stored.get("scenarios", [])}
    want = {s["id"]: s for s in derived["scenarios"]}
    if [s.get("id") for s in stored.get("scenarios", [])] != list(want):
        found.append(("-", "scenarios.ids"))
    for sid, scenario in want.items():
        if sid in have:
            found += [(sid, f) for f in differences(have[sid], scenario)]
    if found:
        for sid, field in found:
            print("EVAL-ORACLE-MISMATCH %s %s" % (sid, field))
        return 1
    print("EVAL-ORACLE-MATCH scenarios=%d" % len(want))
    return 0


def literal(value):
    """A finite number written with repr: the only text from the key that reaches IRIS."""
    if isinstance(value, bool) or not isinstance(value, (int, float, str)):
        raise SystemExit("%r is not a number" % (value,))
    return repr(oracle.number(value, "key value"))


def iris_inputs(key):
    """dew point -> the RH values the key holds for it, in order of first appearance."""
    inputs = {}
    for scenario in key["scenarios"]:
        for hour in scenario["hours"]:
            dew = float(literal(hour["dew_point"]))
            inputs.setdefault(dew, []).append(float(literal(hour["rh"])))
    return inputs


def iris_lines(key):
    """One ObjectScript line per distinct input: the RH and its side of both thresholds, compared
    in IRIS. Argument order of Risk.Rh: tdOut, tZone, factor, tdBase."""
    zone = key["zone"]
    settings = key["settings"]
    fixed = ",".join(literal(zone[k]) for k in ("tempC", "draftFactor", "tdBaseC"))
    alert = literal(settings["alert_threshold"])
    critical = literal(settings["critical_threshold"])
    return ['set r=##class(BasketRisk.Humidity.Risk).Rh(%s,%s) '
            'write !,"@@RH %d ",r," ",r>=%s," ",r>=%s,!'
            % (literal(dew), fixed, n, alert, critical)
            for n, dew in enumerate(iris_inputs(key))]


def iris_session(lines):
    done = subprocess.run(["bash", str(IRIS_SH)] + lines, capture_output=True, text=True,
                          timeout=120)
    if done.returncode != 0:
        sys.stderr.write(done.stdout + done.stderr)
        return None
    return done.stdout


def iris_check(path, session=iris_session):
    """Each IRIS RH must be within TOLERANCE of the key's and on the same side of both thresholds
    (the rule compares the unrounded value, so closeness alone is not enough at 50 and 60)."""
    with open(path, encoding="utf-8") as fh:
        key = json.load(fh)
    inputs = iris_inputs(key)
    output = session(iris_lines(key))
    if output is None:
        print("EVAL-RH-IRIS-MISMATCH IRIS did not answer")
        return 1
    answers = {int(n): (rh, alert, critical) for n, rh, alert, critical
               in re.findall(r"@@RH (\d+) (\S+) ([01]) ([01])", output)}
    bad = []
    for n, (dew, expected) in enumerate(inputs.items()):
        if n not in answers:
            bad.append("dew_point=%r no answer" % dew)
            continue
        rh, alert, critical = answers[n]
        value = float(rh)
        for want in expected:
            if not (math.isfinite(value) and abs(value - want) < TOLERANCE
                    and int(alert) == (want >= key["settings"]["alert_threshold"])
                    and int(critical) == (want >= key["settings"]["critical_threshold"])):
                bad.append("dew_point=%r key=%r iris=%s at_alert=%s at_critical=%s"
                           % (dew, want, rh, alert, critical))
                break
        print("rh dew_point=%r key=%r iris=%s" % (dew, expected[0], rh))
    if bad or not inputs:
        for line in bad:
            print("EVAL-RH-IRIS-MISMATCH %s" % line)
        return 1
    print("EVAL-RH-IRIS-MATCH inputs=%d" % len(inputs))
    return 0


def table(key):
    zone = key["zone"]
    s = key["settings"]
    lines = [
        "# Humidity scenarios: inputs and expected results",
        "",
        "Zone %s: tempC %g, tdBaseC %g, draftFactor %g. Alert %g, critical %g, %d hours to open "
        "or raise, %d hours to close, grace %s."
        % (zone["id"], zone["tempC"], zone["tdBaseC"], zone["draftFactor"], s["alert_threshold"],
           s["critical_threshold"], s["consecutive_hours"], s["hours_to_close"], s["grace"]),
        "",
        "| Input | Outdoor dew point (C) | Zone RH (%) |",
        "|-------|-----------------------|-------------|",
    ]
    for name, dew in sorted(key["inputs"].items(), key=lambda x: x[1]):
        rh = oracle.zone_rh(dew, zone["tempC"], zone["tdBaseC"], zone["draftFactor"])
        lines.append("| %s | %r | %.10g |" % (name, dew, rh))
    for scenario in key["scenarios"]:
        e = scenario["expected"]
        lines += [
            "",
            "## %s: %s" % (scenario["id"], scenario["sentence"]),
            "",
            "| Hour | Input | Dew point (C) | RH (%) | Level | Action | Issue status | Issues |",
            "|------|-------|---------------|--------|-------|--------|--------------|--------|",
        ]
        for h in scenario["hours"]:
            lines.append("| %d | %s | %r | %.2f | %s | %s | %s | %d |"
                         % (h["hour"], h["input"], h["dew_point"], h["rh"], h["level"] or "-",
                            h["action"] or "-", h["status"], h["issues"]))
        lines += ["", "Expected: status %s, level %s, issues %d, actions %s."
                  % (e["final_status"], e["final_level"] or "-", e["issues"],
                     ", ".join(e["actions"]) or "none")]
    return "\n".join(lines) + "\n"


def write(path, text):
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    print("wrote %s" % path)


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--out", help="write the answer key here")
    p.add_argument("--table", help="write the Markdown table here")
    p.add_argument("--check", help="re-derive and compare with this answer key")
    p.add_argument("--iris-check", dest="iris", help="compare this key's RH values with IRIS")
    a = p.parse_args(argv)
    writing = bool(a.out or a.table)
    if sum((writing, bool(a.check), bool(a.iris))) != 1:
        p.error("give --out and/or --table, or --check, or --iris-check")
    if a.check:
        return check(a.check)
    if a.iris:
        return iris_check(a.iris)
    key = build()
    if a.out:
        write(a.out, json.dumps(key, indent=2, sort_keys=True, ensure_ascii=False) + "\n")
    if a.table:
        write(a.table, table(key))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
