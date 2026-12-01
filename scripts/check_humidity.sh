#!/usr/bin/env bash
# Compare the running humidity production with the answer key (data/humidity-expected.json).
#
#   bash scripts/check_humidity.sh --today 2026-12-11 [--wait SECONDS] [--other N]
#
#   --today D     the Today the Service is set to; must be a run in the answer key
#   --wait S      poll Report() every 5 s until the replay has reached the last hour of Today
#                 and two consecutive reports show the same requests, or S seconds elapsed
#   --other N     the number of issues that are not ours; must still be N (they stay untouched)
#
# Checks: (a) the requests the Operation received since the last reset equal the key's transitions,
# in order; (b) every zone's last hour, level and applied level; (c) one issue per zone with an event,
# status and severity as the key's final state; (d) no region with two issues; (e) --other;
# (f) the Service reads the replay source.
#
# Output: the @@SOURCE line, then CHECK-HUMIDITY-OK today=<d> transitions=<n> issues=<n> (exit 0),
# or CHECK-HUMIDITY-FAIL today=<d> and one DIFF line per mismatch (exit 1).
# Exit 2: usage error, unknown Today, or the report could not be read.
set -uo pipefail
cd "$(dirname "$0")/.."

KEY=data/humidity-expected.json
TODAY=""
WAIT=0
OTHER=""

usage() { echo "usage: $0 --today YYYY-MM-DD [--wait SECONDS] [--other N]" >&2; exit 2; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --today) [ "$#" -ge 2 ] || usage; TODAY="$2"; shift 2 ;;
    --wait)  [ "$#" -ge 2 ] || usage; WAIT="$2"; shift 2 ;;
    --other) [ "$#" -ge 2 ] || usage; OTHER="$2"; shift 2 ;;
    *) usage ;;
  esac
done
[ -n "$TODAY" ] || usage
case "$WAIT" in ''|*[!0-9]*) usage ;; esac
if [ -n "$OTHER" ]; then case "$OTHER" in *[!0-9]*) usage ;; esac; fi
[ -f "$KEY" ] || { echo "check_humidity: $KEY not found" >&2; exit 2; }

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

# python3 -I comparison. Modes: ready (exit 0 when the replay reached the last hour), check, today (validate).
compare() {
  local mode="$1" report="${2:-/dev/null}"
  python3 -I - "$mode" "$KEY" "$TODAY" "$report" "$OTHER" <<'PY'
import json, sys

mode, key_path, today, report_path, other = sys.argv[1:6]
key = json.load(open(key_path))
runs = [r for r in key["runs"] if r["today"] == today]
if not runs:
    print("check_humidity: Today %s is not a run of %s (known: %s)"
          % (today, key_path, ", ".join(r["today"] for r in key["runs"])), file=sys.stderr)
    sys.exit(2)
run = runs[0]
if mode == "today":
    sys.exit(0)


def clean(v):
    return "" if v == "-" else v


lines = open(report_path).read().splitlines()
source = ""
zones, issues, dups, reqs, mapping = {}, [], [], [], {}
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
for z in by_region:
    if z not in wanted:
        diffs.append("issue region %s: %d issues, the key has none" % (z, len(by_region[z])))
for region, n in dups:
    diffs.append("duplicate: region %s has %s issues" % (region, n))
if other != "" and other_n != int(other):
    diffs.append("other issues: %s expected %s" % (other_n, other))
if "mode=replay" not in source:
    diffs.append("source is not replay: %s" % (source or "-"))

print("@@SOURCE " + (source or "-"))
if diffs:
    print("CHECK-HUMIDITY-FAIL today=%s" % today)
    for d in diffs:
        print("DIFF " + d)
    sys.exit(1)
print("CHECK-HUMIDITY-OK today=%s transitions=%d issues=%d" % (today, len(reqs), len(issues)))
PY
}

compare today || exit 2

REPORT="$TMP/report.txt"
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
