#!/usr/bin/env python3
"""Host unittest for scripts/check_humidity.sh: the peak RH, peak hour and critical episode checks
(G-02-2), the selection of a run by Today and replay-until hour (D-27) and the impact of every issue
against the zone key (D-22, D-23). A still-open issue carries the peak and episode count of the zone's
last level change (author decision PICO=A, 03-NOTES.md). The sentences of an issue name the peak hour
without the year, so an @@ISSUE line says peakh=MM-DDTHH:00Z.

A report is built from the answer keys (data/humidity-expected.json, data/zone-expected.json) the way a
correct production would print it, saved to a temporary file and checked with
`check_humidity.sh --report FILE`. A correct report of every run of the key passes; each wrong peak, peak
hour or episode count, a report without the three fields, a Service source line with another until, a
wrong lot count, unit count, order count or impacted lot, and a text over its field limit, fail.

Usage:
    python3 -I scripts/test_check_humidity.py
"""
import datetime
import json
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
KEY = json.loads((ROOT / "data" / "humidity-expected.json").read_text())
ZONE_KEY = json.loads((ROOT / "data" / "zone-expected.json").read_text())
SEVERITY = {"alert": "2", "critical": "3"}

TODAY = "2026-12-11"
FULL = "2026-12-11T23:00"
SHORT = "2026-11-26T23:00"
RUNS = [(r["today"], r["until"]) for r in KEY["runs"]]


def issue_hour(hour: str) -> str:
    """The peakh token of an @@ISSUE line for a key hour: the sentences have no year."""
    return hour[5:] + "Z"


def dash(v) -> str:
    return "-" if v in ("", None) else str(v)


def peak3(v) -> str:
    return "-" if v is None else "%.3f" % v


def peak1(v) -> str:
    return "-" if v is None else "%.1f" % v


def key_run(today: str, until: str) -> dict:
    return next(r for r in KEY["runs"] if r["today"] == today and r["until"] == until)


def last_of(today: str) -> str:
    return today + "T23:00"


def zone_impact(today: str, zone: str) -> dict:
    """The zone key's entry of a zone at this Today."""
    run = next(r for r in ZONE_KEY["runs"] if r["today"] == today)
    return next(z for z in run["zones"] if z["zone"] == zone)


def impacted_lot(today: str, zone: str) -> str:
    """The impacted object of the zone's issue: the first exposed lot, or the zone itself without one."""
    return zone_impact(today, zone)["first_lot"] or zone


def held_by_issue(today: str, until: str, zone: str) -> dict:
    """The key entry whose peak fields a correct issue of the zone carries. The issue is written only on a
    level change (Phase 2 A3), so an open issue holds those of the zone's last transition; a closed one
    was written by its close and holds the final entry's."""
    run = key_run(today, until)
    final = next(f for f in run["final"] if f["zone"] == zone)
    if final["status"] != "open":
        return final
    return [t for t in run["transitions"] if t["zone"] == zone][-1]


def build_report(today: str, until: str, fields: bool = True) -> list:
    """The report lines a correct production prints for the key's run of (today, until).

    The Service's ReplayUntil setting is empty for a replay to the end of Today, so the source line
    says until=- there and names the hour otherwise.
    """
    run = key_run(today, until)
    lines = [
        "@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=%s until=%s"
        % (today, "-" if until == last_of(today) else until),
        "@@COMPLETE 1",
        "@@MAP alert=2 critical=3",
    ]
    for f in sorted(run["final"], key=lambda x: x["zone"]):
        tail = " peak=%s peakh=%s ce=%d" % (peak3(f["peak_rh"]), dash(f["peak_hour"]), f["critical_episodes"])
        lines.append("@@ZONE %s level=%s applied=%s ha=0 hc=0 hb=0 last=%s rh=40.000 uid=-%s"
                     % (f["zone"], dash(f["level"]), dash(f["level"]), run["last_hour"], tail if fields else ""))
    for f in sorted(run["final"], key=lambda x: x["zone"]):
        if f["status"] == "none":
            continue
        held = held_by_issue(today, until, f["zone"])
        peakh = "-" if not held["peak_hour"] else issue_hour(held["peak_hour"])
        tail = " peak=%s peakh=%s ce=%d" % (peak1(held["peak_rh"]), peakh, held["critical_episodes"])
        z = zone_impact(today, f["zone"])
        impact = " lots=%d units=%d orders=%d more=0 dlen=47 jlen=480" % (z["lots"], z["units"], z["orders"])
        lines.append("@@ISSUE BasketRisk-humidity-%s region=%s status=%s severity=%s urgency=%s source=BasketRisk-humidity lot=%s%s%s"
                     % (f["zone"], f["zone"], f["status"], SEVERITY[f["issue_level"]], SEVERITY[f["issue_level"]],
                        impacted_lot(today, f["zone"]), tail if fields else "", impact))
    for n, t in enumerate(run["transitions"], 1):
        tail = " peak=%s peakh=%s ce=%d" % (peak3(t["peak_rh"]), dash(t["peak_hour"]), t["critical_episodes"])
        lines.append("@@REQ %d %s %s %s %s%s" % (n, t["zone"], t["action"], dash(t["level"]), t["hour"],
                                                 tail if fields else ""))
    lines += ["@@OTHER 0", "@@REPORT-END"]
    return lines


def run_script(args: list):
    """Run check_humidity.sh with these arguments; returns (exit code, stdout, stderr)."""
    p = subprocess.run(["bash", "scripts/check_humidity.sh", *args], cwd=ROOT, capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr


def check(today: str, lines: list, until: str = "", extra=()):
    """Check the report lines; --until is passed only when until is given."""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "report.txt"
        path.write_text("\n".join(lines) + "\n")
        args = ["--today", today, "--report", str(path), "--other", "0", *extra]
        if until:
            args += ["--until", until]
        return run_script(args)


def option(today: str, until: str) -> str:
    """The --until argument of a run: none for the default run, which ends with Today."""
    return "" if until == last_of(today) else until


def edit(lines: list, prefix: str, fn, nth: int = 0) -> list:
    """A copy of the report where the nth line starting with `prefix` is replaced by fn(line)."""
    out, seen = [], 0
    for ln in lines:
        if ln.startswith(prefix):
            if seen == nth:
                ln = fn(ln)
            seen += 1
        out.append(ln)
    return out


def source_until(lines: list, token: str) -> list:
    """The report with the until token of the source line replaced ("" removes it)."""
    return edit(lines, "@@SOURCE ", lambda ln: ln.partition(" until=")[0] + token)


def token(line: str, name: str) -> str:
    """The value of the name= token of a report line."""
    return re.search(r" %s=(\S+)" % name, line).group(1)


def put(line: str, name: str, value) -> str:
    """The line with the value of its name= token replaced; value None removes the token."""
    changed, n = re.subn(r" %s=\S+" % name, "" if value is None else " %s=%s" % (name, value), line)
    assert n == 1, (name, line)
    return changed


def add_to(line: str, name: str, step: int) -> str:
    return put(line, name, int(token(line, name)) + step)


def hour_later(hour: str) -> str:
    moved = datetime.datetime.strptime(hour, "%Y-%m-%dT%H:%M") + datetime.timedelta(hours=1)
    return moved.strftime("%Y-%m-%dT%H:%M")


class CheckHumidity(unittest.TestCase):
    def assert_passes(self, today, lines, until=""):
        code, out, err = check(today, lines, until)
        self.assertEqual(code, 0, out + err)
        self.assertRegex(out, r"(?m)^CHECK-HUMIDITY-OK today=%s until=%s " % (today, until or last_of(today)))

    def assert_fails(self, today, lines, needle, until=""):
        code, out, err = check(today, lines, until)
        self.assertEqual(code, 1, out + err)
        self.assertIn("CHECK-HUMIDITY-FAIL", out)
        diffs = [ln for ln in out.splitlines() if ln.startswith("DIFF") and needle in ln]
        self.assertTrue(diffs, "no DIFF line naming %r in:\n%s" % (needle, out))


class CheckHumidityPeak(CheckHumidity):
    def test_correct_reports_pass(self):
        self.assertIn((TODAY, FULL), RUNS)
        self.assertIn((TODAY, SHORT), RUNS)
        for today, until in RUNS:
            with self.subTest(today=today, until=until):
                self.assert_passes(today, build_report(today, until), option(today, until))

    def test_storage_and_picking_have_no_peak(self):
        for today, until in RUNS:
            with self.subTest(today=today, until=until):
                lines = build_report(today, until)
                for zone in ("STORAGE", "PICKING"):
                    row = next(ln for ln in lines if ln.startswith("@@ZONE %s " % zone))
                    self.assertTrue(row.endswith(" peak=- peakh=- ce=0"), row)
                self.assert_passes(today, lines, option(today, until))

    def test_issue_ce_one_higher_fails(self):
        for today, until in RUNS:
            with self.subTest(today=today, until=until):
                lines = edit(build_report(today, until), "@@ISSUE BasketRisk-humidity-DOCK ",
                             lambda ln: add_to(ln, "ce", 1))
                self.assert_fails(today, lines, "DOCK", option(today, until))

    def test_request_peak_hour_moved_fails(self):
        for today, until in RUNS:
            with self.subTest(today=today, until=until):
                transitions = key_run(today, until)["transitions"]
                nth = next(i for i, t in enumerate(transitions) if t["peak_hour"])
                hour, zone = transitions[nth]["peak_hour"], transitions[nth]["zone"]
                lines = edit(build_report(today, until), "@@REQ ",
                             lambda ln: ln.replace("peakh=" + hour, "peakh=" + hour_later(hour)), nth)
                self.assertTrue(any("peakh=" + hour_later(hour) in ln for ln in lines))
                self.assert_fails(today, lines, zone, option(today, until))

    def test_zone_peak_half_higher_fails(self):
        def bump(ln):
            head, peak, rest = ln.partition(" peak=")
            value, _, tail = rest.partition(" ")
            return "%s peak=%.3f %s" % (head, float(value) + 0.5, tail)
        for today, until in RUNS:
            with self.subTest(today=today, until=until):
                lines = edit(build_report(today, until), "@@ZONE RECEIVING ", bump)
                self.assert_fails(today, lines, "RECEIVING", option(today, until))

    def test_issue_peak_where_key_has_none_fails(self):
        for today, until in RUNS:
            with self.subTest(today=today, until=until):
                lines = edit(build_report(today, until), "@@ISSUE BasketRisk-humidity-STORAGE ",
                             lambda ln: ln.replace("peak=- peakh=-", "peak=50.6 peakh=11-26T17:00Z"))
                self.assertTrue(any("peak=50.6" in ln for ln in lines))
                self.assert_fails(today, lines, "STORAGE", option(today, until))

    def test_dash_where_key_has_peak_fails(self):
        for today, until in RUNS:
            with self.subTest(today=today, until=until):
                dock = next(f for f in key_run(today, until)["final"] if f["zone"] == "DOCK")
                shown = " peak=%s peakh=%s" % (peak3(dock["peak_rh"]), dock["peak_hour"])
                lines = edit(build_report(today, until), "@@ZONE DOCK ",
                             lambda ln: ln.replace(shown, " peak=- peakh=-"))
                self.assertTrue(any(" peak=- peakh=- " in ln for ln in lines if ln.startswith("@@ZONE DOCK")))
                self.assert_fails(today, lines, "DOCK", option(today, until))

    def test_open_issue_with_a_later_zone_peak_fails(self):
        # an open issue shows the peak as of its last level change, so the zone's later, higher peak on
        # that issue is a mismatch, while the same zone's @@ZONE line carries it (correct reports pass)
        seen = []
        for today, until in RUNS:
            for f in key_run(today, until)["final"]:
                if f["status"] != "open":
                    continue
                if held_by_issue(today, until, f["zone"])["peak_rh"] == f["peak_rh"]:
                    continue
                seen.append((until, f["zone"]))
                with self.subTest(today=today, until=until, zone=f["zone"]):
                    report = build_report(today, until)
                    lines = edit(report, "@@ISSUE BasketRisk-humidity-%s " % f["zone"],
                                 lambda ln: put(put(ln, "peak", peak1(f["peak_rh"])), "peakh", issue_hour(f["peak_hour"])))
                    self.assertNotEqual(lines, report)
                    self.assert_fails(today, lines, "issue %s: peak " % f["zone"], option(today, until))
        self.assertIn(("2026-11-26T17:00", "DOCK"), seen)
        self.assertIn(("2026-11-26T17:00", "RECEIVING"), seen)

    def test_report_without_the_three_fields_fails(self):
        for today, until in RUNS:
            with self.subTest(today=today, until=until):
                lines = build_report(today, until, fields=False)
                self.assert_fails(today, lines, "DOCK", option(today, until))

    def test_report_with_wait_is_a_usage_error(self):
        code, out, err = check(TODAY, build_report(TODAY, FULL), extra=("--wait", "5"))
        self.assertEqual(code, 2, out + err)

    def test_missing_report_file_is_a_usage_error(self):
        code, out, err = run_script(["--today", TODAY, "--report", "/nonexistent/report.txt"])
        self.assertEqual(code, 2, out + err)


class CheckHumidityUntil(CheckHumidity):
    def test_until_selects_run(self):
        short = key_run(TODAY, SHORT)
        full = key_run(TODAY, FULL)
        self.assertNotEqual(len(short["transitions"]), len(full["transitions"]))
        code, out, err = check(TODAY, build_report(TODAY, SHORT), SHORT)
        self.assertEqual(code, 0, out + err)
        self.assertIn("CHECK-HUMIDITY-OK today=%s until=%s transitions=%d "
                      % (TODAY, SHORT, len(short["transitions"])), out)
        code, out, err = check(TODAY, build_report(TODAY, FULL))
        self.assertEqual(code, 0, out + err)
        self.assertIn("CHECK-HUMIDITY-OK today=%s until=%s transitions=%d "
                      % (TODAY, FULL, len(full["transitions"])), out)
        # the default run named explicitly, with the Service's empty setting
        self.assert_passes(TODAY, build_report(TODAY, FULL), FULL)
        # a report of the shorter replay is not the default run
        self.assert_fails(TODAY, build_report(TODAY, SHORT), "requests")

    def test_unknown_until_exits_2(self):
        code, out, err = check(TODAY, build_report(TODAY, SHORT), "2026-11-27T05:00")
        self.assertEqual(code, 2, out + err)
        for today, until in RUNS:
            self.assertIn("%s@%s" % (today, until), err)

    def test_malformed_until_is_a_usage_error(self):
        for bad in ("2026-11-26", "2026-11-26T23:30", "2026-11-26T24:00", "-"):
            with self.subTest(until=bad):
                code, out, err = check(TODAY, build_report(TODAY, SHORT), bad)
                self.assertEqual(code, 2, out + err)
                self.assertIn("usage:", err)

    def test_source_until_mismatch_fails(self):
        report = build_report(TODAY, SHORT)
        for token, shown in ((" until=2026-11-26T22:00", "2026-11-26T22:00"),
                             (" until=-", "until=-"), ("", "none")):
            with self.subTest(token=token):
                lines = source_until(report, token)
                self.assert_fails(TODAY, lines, shown, SHORT)
                self.assert_fails(TODAY, lines, SHORT, SHORT)
        # naming the default run does not excuse a source line without an until
        self.assert_fails(TODAY, source_until(build_report(TODAY, FULL), ""), "none", FULL)
        # without --until a source line that stops earlier is another replay
        self.assert_fails(TODAY, source_until(build_report(TODAY, FULL), " until=" + SHORT), SHORT)

    def test_no_until_accepts_dash(self):
        report = build_report(TODAY, FULL)
        self.assertIn(" until=-", report[0])
        for token in (" until=-", "", " until=" + FULL):
            with self.subTest(token=token):
                self.assert_passes(TODAY, source_until(report, token))


class CheckHumidityImpact(CheckHumidity):
    def assert_issue_fails(self, zone, field, change):
        """Every run: changing the zone's @@ISSUE line fails with a DIFF naming the zone and the field."""
        seen = 0
        for today, until in RUNS:
            if next(f for f in key_run(today, until)["final"] if f["zone"] == zone)["status"] == "none":
                continue
            seen += 1
            with self.subTest(today=today, until=until, zone=zone, field=field):
                report = build_report(today, until)
                lines = edit(report, "@@ISSUE BasketRisk-humidity-%s " % zone, change)
                self.assertNotEqual(lines, report)
                self.assert_fails(today, lines, "issue %s: %s " % (zone, field), option(today, until))
        self.assertTrue(seen, "no run of the key has an issue for %s" % zone)

    def test_ok_line_counts_impact(self):
        for today, until in RUNS:
            with self.subTest(today=today, until=until):
                issues = sum(1 for f in key_run(today, until)["final"] if f["status"] != "none")
                code, out, err = check(today, build_report(today, until), option(today, until))
                self.assertEqual(code, 0, out + err)
                self.assertRegex(out, r"(?m)^CHECK-HUMIDITY-OK .* issues=%d impact=%d$" % (issues, issues))

    def test_impact_lots_mismatch_fails(self):
        for step in (1, -1):
            self.assert_issue_fails("DOCK", "lots", lambda ln: add_to(ln, "lots", step))

    def test_impact_units_mismatch_fails(self):
        self.assert_issue_fails("DOCK", "units", lambda ln: add_to(ln, "units", 1))

    def test_impact_orders_mismatch_fails(self):
        self.assert_issue_fails("DOCK", "orders", lambda ln: add_to(ln, "orders", -1))

    def test_impact_lot_mismatch_fails(self):
        # a zone with exposed lots points at the key's first lot, here another exposed lot of the zone
        other = zone_impact(TODAY, "DOCK")["exposed"][1]
        self.assert_issue_fails("DOCK", "lot", lambda ln: put(ln, "lot", other))
        # a zone without exposed lots points at the zone itself
        self.assertEqual(zone_impact(TODAY, "RECEIVING")["lots"], 0)
        self.assert_issue_fails("RECEIVING", "lot", lambda ln: put(ln, "lot", zone_impact(TODAY, "DOCK")["first_lot"]))

    def test_jlen_over_512_fails(self):
        self.assert_issue_fails("DOCK", "jlen", lambda ln: put(ln, "jlen", 513))

    def test_dlen_over_128_fails(self):
        self.assert_issue_fails("DOCK", "dlen", lambda ln: put(ln, "dlen", 129))

    def test_limits_and_left_out_rows_pass(self):
        # the limits themselves are allowed, and a fitted issueData may leave rows out (more)
        lines = edit(build_report(TODAY, FULL), "@@ISSUE BasketRisk-humidity-DOCK ",
                     lambda ln: put(put(put(ln, "jlen", 512), "dlen", 128), "more", 2))
        self.assert_passes(TODAY, lines)

    def test_missing_or_dashed_impact_token_fails(self):
        for field in ("lots", "units", "orders", "more", "dlen", "jlen"):
            for value in (None, "-"):
                self.assert_issue_fails("DOCK", field, lambda ln: put(ln, field, value))

    def test_negative_more_fails(self):
        self.assert_issue_fails("DOCK", "more", lambda ln: put(ln, "more", -1))


if __name__ == "__main__":
    unittest.main()
