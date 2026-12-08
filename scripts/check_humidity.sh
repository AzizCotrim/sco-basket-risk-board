#!/usr/bin/env bash
# Compare the running humidity production with the answer keys (data/humidity-expected.json for the
# rule, data/zone-expected.json for the impact on each issue).
#
#   bash scripts/check_humidity.sh --today 2026-12-11 [--until HOUR] [--wait SECONDS] [--other N]
#                                  [--report FILE]
#
#   --today D     the Today the Service is set to
#   --until H     the Service's ReplayUntil hour (YYYY-MM-DDTHH:00, UTC); without it the replay
#                 ends at 23:00 of Today. (D, H) must be a run of the answer key. A replay that
#                 stops on 2026-11-26 (the former Today 2026-11-26 run) is
#                 --today 2026-12-11 --until 2026-11-26T23:00
#   --wait S      poll Report() every 5 s until the replay has reached the last hour of the run
#                 and two consecutive reports show the same requests, or S seconds elapsed
#   --other N     the number of issues that are not ours; must still be N (they stay untouched)
#   --report FILE check a saved Report() output instead of calling IRIS (not together with --wait)
#
# Checks: (a) the requests the Operation received since the last reset equal the key's transitions,
# in order; (b) every zone's last hour, level and applied level; (c) one issue per zone with an event,
# status and severity as the key's final state; (d) no region with two issues; (e) --other;
# (f) the Service reads the replay source and its source line carries the same until (without
# --until the line may also say until=- or have no until, the Service's empty setting); (g) every request carries the key's critical_episodes,
# peak_hour and peak_rh of its transition; (h) every zone's peak, peakh and ce equal the key's final
# entry; (i) every issue's ce, peakh (the key's hour without the year, plus Z: the sentences of an
# issue name no year) and peak (within 0.05) equal, for a closed
# issue, the key's final entry and, for a still-open issue, the zone's last transition: the issue is
# written only on a level change, so an open one shows the values as of its last change (author
# decision PICO=A, .planning/phases/03-zones-and-impact/03-NOTES.md). A zone that never reached
# critical has peak=- and peakh=- and ce=0 (G-02-2);
# (j) every issue's impact against the zone key's run of the same Today (D-22, D-23): lots, units and
# orders as the zone's entry, the impacted object (lot=) its first exposed lot, or the zone id when it
# has none, issueData (jlen) at most 512 characters, description (dlen) at most 128, and more (the
# basket and store rows left out of issueData) a number of 0 or more. A missing token is a mismatch.
#
# Output: the @@SOURCE line, then CHECK-HUMIDITY-OK today=<d> until=<h> transitions=<n> issues=<n>
# impact=<issues whose impact was checked> (exit 0), or CHECK-HUMIDITY-FAIL today=<d> until=<h> and one
# DIFF line per mismatch (exit 1).
# Exit 2: usage error, (Today, until) not a run of the key, Today not a run of the zone key, or the
# report could not be read.
set -uo pipefail
cd "$(dirname "$0")/.."

KEY=data/humidity-expected.json
ZONE_KEY=data/zone-expected.json
TODAY=""
UNTIL=""
WAIT=0
OTHER=""
REPORT_FILE=""

usage() { echo "usage: $0 --today YYYY-MM-DD [--until YYYY-MM-DDTHH:00] [--wait SECONDS] [--other N] [--report FILE]" >&2; exit 2; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --today) [ "$#" -ge 2 ] || usage; TODAY="$2"; shift 2 ;;
    --until) [ "$#" -ge 2 ] || usage
             [[ "$2" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T([01][0-9]|2[0-3]):00$ ]] || usage
             UNTIL="$2"; shift 2 ;;
    --wait)  [ "$#" -ge 2 ] || usage; WAIT="$2"; shift 2 ;;
    --other) [ "$#" -ge 2 ] || usage; OTHER="$2"; shift 2 ;;
    --report) [ "$#" -ge 2 ] || usage; REPORT_FILE="$2"; shift 2 ;;
    *) usage ;;
  esac
done
[ -n "$TODAY" ] || usage
case "$WAIT" in ''|*[!0-9]*) usage ;; esac
if [ -n "$OTHER" ]; then case "$OTHER" in *[!0-9]*) usage ;; esac; fi
if [ -n "$REPORT_FILE" ] && [ "$WAIT" -gt 0 ]; then echo "check_humidity: --report cannot be combined with --wait" >&2; usage; fi
if [ -n "$REPORT_FILE" ] && [ ! -f "$REPORT_FILE" ]; then echo "check_humidity: report file $REPORT_FILE not found" >&2; exit 2; fi
[ -f "$KEY" ] || { echo "check_humidity: $KEY not found" >&2; exit 2; }
[ -f "$ZONE_KEY" ] || { echo "check_humidity: $ZONE_KEY not found" >&2; exit 2; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# Fetch the report into $1, keeping only the @@ lines (a terminal prompt may sit in front of one).
fetch() {
  local out
  out=$(bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).Report()' 2>&1) || {
    echo "check_humidity: could not read the report from IRIS" >&2
    printf '%s\n' "$out" >&2
    return 1
  }
  printf '%s\n' "$out" | sed -n 's/^\([A-Za-z0-9%]*>\)*\(@@.*\)$/\2/p' > "$1"
  grep -q '^@@REPORT-END' "$1" || { echo "check_humidity: report incomplete (no @@REPORT-END)" >&2; return 1; }
}

# python3 -I comparison. Modes: ready (exit 0 when the replay reached the last hour), check,
# run (only validate that (today, until) is a run of the key and today a run of the zone key).
compare() {
  local mode="$1" report="${2:-/dev/null}"
  python3 -I - "$mode" "$KEY" "$TODAY" "$report" "$OTHER" "$UNTIL" "$ZONE_KEY" <<'PY'
import json, sys

mode, key_path, today, report_path, other, wanted_until, zone_key_path = sys.argv[1:8]
key = json.load(open(key_path))
last_of_today = today + "T23:00"
until = wanted_until or last_of_today
runs = [r for r in key["runs"] if r["today"] == today and r["until"] == until]
if not runs:
    print("check_humidity: (today, until) %s@%s is not a run of %s (known: %s)"
          % (today, until, key_path, ", ".join("%s@%s" % (r["today"], r["until"]) for r in key["runs"])),
          file=sys.stderr)
    sys.exit(2)
run = runs[0]
zone_runs = [r for r in json.load(open(zone_key_path))["runs"] if r["today"] == today]
if not zone_runs:
    print("check_humidity: today %s is not a run of %s" % (today, zone_key_path), file=sys.stderr)
    sys.exit(2)
if mode == "run":
    sys.exit(0)


def clean(v):
    return "" if v == "-" else v


lines = open(report_path).read().splitlines()
source = ""
zones, issues, dups, reqs, req_fields, mapping = {}, [], [], [], [], {}
other_n = None
for ln in lines:
    p = ln.split(" ")
    tag = p[0]
    if tag == "@@SOURCE":
        source = ln[len("@@SOURCE "):]
    elif tag == "@@MAP":
        mapping = dict(x.split("=", 1) for x in p[1:])
    elif tag == "@@ZONE":
        zones[p[1]] = dict(x.split("=", 1) for x in p[2:])
    elif tag == "@@ISSUE":
        d = dict(x.split("=", 1) for x in p[2:])
        d["uid"] = p[1]
        issues.append(d)
    elif tag == "@@DUP":
        dups.append((p[1], p[2]))
    elif tag == "@@REQ":
        reqs.append((p[2], p[3], clean(p[4]), p[5]))
        req_fields.append(dict(x.split("=", 1) for x in p[6:] if "=" in x))
    elif tag == "@@OTHER":
        other_n = int(p[1])

if mode == "ready":
    last = run["last_hour"]
    ok = all(zones.get(z["id"], {}).get("last") == last for z in key["zones"])
    print(" ".join("%s:%s:%s:%s" % r for r in reqs) if ok else "")
    sys.exit(0 if ok else 1)

diffs = []
expected = [(t["zone"], t["action"], t["level"], t["hour"]) for t in run["transitions"]]
if reqs != expected:
    diffs.append("requests: got %d, expected %d" % (len(reqs), len(expected)))
    for i in range(max(len(reqs), len(expected))):
        g = reqs[i] if i < len(reqs) else None
        e = expected[i] if i < len(expected) else None
        if g != e:
            diffs.append("request %d: got %s expected %s" % (i + 1, g, e))
            if len([d for d in diffs if d.startswith("request ")]) >= 5:
                break

def peak_diffs(label, got, peak_rh, peak_hour, episodes, tol, of_issue=False):
    """Mismatches of the peak=, peakh= and ce= fields of one report line against the key's values."""
    out = []
    ce = got.get("ce")
    if ce is None or ce != str(episodes):
        out.append("%s: ce %s expected %d" % (label, ce, episodes))
    # an issue's sentences name the hour without the year (MM-DDTHH:00, UTC)
    want_h = (peak_hour[5:] + "Z" if of_issue else peak_hour) if peak_hour else "-"
    if got.get("peakh") != want_h:
        out.append("%s: peakh %s expected %s" % (label, got.get("peakh"), want_h))
    pk = got.get("peak")
    if peak_rh is None:
        if pk != "-":
            out.append("%s: peak %s expected - (no critical-level hour)" % (label, pk))
    else:
        try:
            ok = pk is not None and pk != "-" and abs(float(pk) - peak_rh) <= tol
        except ValueError:
            ok = False
        if not ok:
            out.append("%s: peak %s expected %.1f" % (label, pk, peak_rh))
    return out


# (g) the peak fields of every request, same index in both lists
req_diffs = []
for i in range(min(len(reqs), len(expected))):
    t = run["transitions"][i]
    req_diffs += peak_diffs("request %d (%s %s)" % (i + 1, t["zone"], t["action"]), req_fields[i],
                            t["peak_rh"], t["peak_hour"], t["critical_episodes"], 0.001)
diffs += req_diffs[:5]

wanted = {}
for f in run["final"]:
    z = f["zone"]
    zs = zones.get(z)
    if zs is None:
        diffs.append("zone %s: no @@ZONE line" % z)
    else:
        if zs.get("last") != run["last_hour"]:
            diffs.append("zone %s: last %s expected %s" % (z, zs.get("last"), run["last_hour"]))
        if clean(zs.get("level", "-")) != f["level"]:
            diffs.append("zone %s: level '%s' expected '%s'" % (z, clean(zs.get("level", "-")), f["level"]))
        if clean(zs.get("applied", "-")) != f["level"]:
            diffs.append("zone %s: applied '%s' expected '%s'" % (z, clean(zs.get("applied", "-")), f["level"]))
        diffs += peak_diffs("zone %s" % z, zs, f["peak_rh"], f["peak_hour"], f["critical_episodes"], 0.001)
    if f["status"] != "none":
        wanted[z] = f

by_region = {}
for i in issues:
    by_region.setdefault(clean(i.get("region", "-")), []).append(i)
for z, f in wanted.items():
    got = by_region.get(z, [])
    if len(got) != 1:
        diffs.append("issue %s: %d issues, expected exactly 1" % (z, len(got)))
        continue
    i = got[0]
    if i.get("status") != f["status"]:
        diffs.append("issue %s: status %s expected %s" % (z, i.get("status"), f["status"]))
    if i.get("source") != "BasketRisk-humidity":
        diffs.append("issue %s: source %s expected BasketRisk-humidity" % (z, i.get("source")))
    sev = mapping.get(f["issue_level"])
    if sev is None or i.get("severity") != sev:
        diffs.append("issue %s: severity %s expected %s (%s)" % (z, i.get("severity"), sev, f["issue_level"]))
    # an open issue was last written at the zone's last transition, a closed one by its close (PICO=A)
    held = [t for t in run["transitions"] if t["zone"] == z][-1] if f["status"] == "open" else f
    diffs += peak_diffs("issue %s" % z, i, held["peak_rh"], held["peak_hour"], held["critical_episodes"], 0.05,
                        of_issue=True)
for z in by_region:
    if z not in wanted:
        diffs.append("issue region %s: %d issues, the key has none" % (z, len(by_region[z])))
for region, n in dups:
    diffs.append("duplicate: region %s has %s issues" % (region, n))

# (j) the impact of every issue against the zone key, and the SCO field limits
impact = {z["zone"]: z for z in zone_runs[0]["zones"]}
checked = 0
for i in issues:
    z = clean(i.get("region", "-"))
    k = impact.get(z)
    if k is None:
        diffs.append("issue %s: region is not a zone of %s" % (z or i["uid"], zone_key_path))
        continue
    checked += 1
    for name, value in (("lots", str(k["lots"])), ("units", str(k["units"])), ("orders", str(k["orders"])),
                        ("lot", k["first_lot"] or z)):
        if i.get(name) != value:
            diffs.append("issue %s: %s %s expected %s" % (z, name, i.get(name, "missing"), value))
    for name, top in (("more", None), ("dlen", 128), ("jlen", 512)):
        got = i.get(name, "missing")
        if not got.isdigit() or (top is not None and int(got) > top):
            want = "a number of 0 or more" if top is None else "a number of at most %d" % top
            diffs.append("issue %s: %s %s expected %s" % (z, name, got, want))
if other != "" and other_n != int(other):
    diffs.append("other issues: %s expected %s" % (other_n, other))
if "mode=replay" not in source:
    diffs.append("source is not replay: %s" % (source or "-"))
# The Service writes until=- for an empty ReplayUntil setting, which is the end of Today.
said = next((x[len("until="):] for x in source.split(" ") if x.startswith("until=")), None)
same = said == until or (until == last_of_today and (said == "-" or (said is None and not wanted_until)))
if not same:
    diffs.append("source until: %s, expected %s" % ("none" if said is None else "until=" + said, until))

print("@@SOURCE " + (source or "-"))
if diffs:
    print("CHECK-HUMIDITY-FAIL today=%s until=%s" % (today, until))
    for d in diffs:
        print("DIFF " + d)
    sys.exit(1)
print("CHECK-HUMIDITY-OK today=%s until=%s transitions=%d issues=%d impact=%d"
      % (today, until, len(reqs), len(issues), checked))
PY
}

compare run || exit 2

REPORT="$TMP/report.txt"
if [ -n "$REPORT_FILE" ]; then
  sed -n 's/^\([A-Za-z0-9%]*>\)*\(@@.*\)$/\2/p' "$REPORT_FILE" > "$REPORT"
  grep -q '^@@REPORT-END' "$REPORT" || { echo "check_humidity: report $REPORT_FILE incomplete (no @@REPORT-END)" >&2; exit 2; }
  compare check "$REPORT"
  exit $?
fi
if [ "$WAIT" -gt 0 ]; then
  deadline=$(( $(date +%s) + WAIT ))
  prev=""
  while :; do
    if fetch "$REPORT"; then
      sig=$(compare ready "$REPORT") && [ -n "$sig" ] && [ "$sig" = "$prev" ] && break
      prev="$sig"
    fi
    [ "$(date +%s)" -lt "$deadline" ] || break
    sleep 5
  done
fi

fetch "$REPORT" || exit 2
compare check "$REPORT"
exit $?
