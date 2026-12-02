#!/usr/bin/env python3
"""Host unittest for the peak RH, peak hour and critical episode checks of scripts/check_humidity.sh (G-02-2).

A report is built from the answer key (data/humidity-expected.json) the way a correct production would
print it, saved to a temporary file and checked with `check_humidity.sh --report FILE`. A correct report
passes; each wrong peak, peak hour or episode count, and a report without the three fields, fails.

Usage:
    python3 -I scripts/test_check_humidity.py
"""
import json
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
KEY = json.loads((ROOT / "data" / "humidity-expected.json").read_text())
SEVERITY = {"alert": "2", "critical": "3"}


def dash(v) -> str:
    return "-" if v in ("", None) else str(v)


def peak3(v) -> str:
    return "-" if v is None else "%.3f" % v


def peak1(v) -> str:
    return "-" if v is None else "%.1f" % v


def build_report(today: str, fields: bool = True) -> list:
    """The report lines a correct production prints for the key's run of `today`."""
    run = next(r for r in KEY["runs"] if r["today"] == today)
    lines = [
        "@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=%s" % today,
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
        peakh = "-" if not f["peak_hour"] else f["peak_hour"] + "Z"
        tail = " peak=%s peakh=%s ce=%d" % (peak1(f["peak_rh"]), peakh, f["critical_episodes"])
        lines.append("@@ISSUE BasketRisk-humidity-%s region=%s status=%s severity=%s urgency=%s source=BasketRisk-humidity lot=x%s"
                     % (f["zone"], f["zone"], f["status"], SEVERITY[f["issue_level"]], SEVERITY[f["issue_level"]],
                        tail if fields else ""))
    for n, t in enumerate(run["transitions"], 1):
        tail = " peak=%s peakh=%s ce=%d" % (peak3(t["peak_rh"]), dash(t["peak_hour"]), t["critical_episodes"])
        lines.append("@@REQ %d %s %s %s %s%s" % (n, t["zone"], t["action"], dash(t["level"]), t["hour"],
                                                 tail if fields else ""))
    lines += ["@@OTHER 0", "@@REPORT-END"]
    return lines


def check(today: str, lines: list, extra=()):
    """Run check_humidity.sh on the report lines; returns (exit code, stdout, stderr)."""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "report.txt"
        path.write_text("\n".join(lines) + "\n")
        p = subprocess.run(["bash", "scripts/check_humidity.sh", "--today", today, "--report", str(path),
                            "--other", "0", *extra], cwd=ROOT, capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr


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


class CheckHumidityPeak(unittest.TestCase):
    def assert_fails(self, today, lines, needle):
        code, out, err = check(today, lines)
        self.assertEqual(code, 1, out + err)
        self.assertIn("CHECK-HUMIDITY-FAIL", out)
        diffs = [ln for ln in out.splitlines() if ln.startswith("DIFF") and needle in ln]
        self.assertTrue(diffs, "no DIFF line naming %r in:\n%s" % (needle, out))

    def test_correct_reports_pass(self):
        for today in ("2026-11-26", "2026-12-11"):
            code, out, err = check(today, build_report(today))
            self.assertEqual(code, 0, out + err)
            self.assertRegex(out, r"(?m)^CHECK-HUMIDITY-OK today=%s " % today)

    def test_storage_and_picking_have_no_peak(self):
        lines = build_report("2026-11-26")
        self.assertIn("@@ZONE STORAGE level=- applied=- ha=0 hc=0 hb=0 last=2026-11-26T23:00 rh=40.000 uid=- peak=- peakh=- ce=0", lines)
        self.assertIn("@@ZONE PICKING level=- applied=- ha=0 hc=0 hb=0 last=2026-11-26T23:00 rh=40.000 uid=- peak=- peakh=- ce=0", lines)
        code, out, err = check("2026-11-26", lines)
        self.assertEqual(code, 0, out + err)

    def test_issue_ce_one_higher_fails(self):
        for today in ("2026-11-26", "2026-12-11"):
            lines = edit(build_report(today), "@@ISSUE BasketRisk-humidity-DOCK ",
                         lambda ln: ln[:-1] + str(int(ln[-1]) + 1))
            self.assert_fails(today, lines, "DOCK")

    def test_request_peak_hour_moved_fails(self):
        lines = edit(build_report("2026-11-26"), "@@REQ ",
                     lambda ln: ln.replace("peakh=2026-11-21T20:00", "peakh=2026-11-21T21:00"), 2)
        self.assertTrue(any("peakh=2026-11-21T21:00" in ln for ln in lines))
        self.assert_fails("2026-11-26", lines, "DOCK")

    def test_zone_peak_half_higher_fails(self):
        def bump(ln):
            head, peak, rest = ln.partition(" peak=")
            value, _, tail = rest.partition(" ")
            return "%s peak=%.3f %s" % (head, float(value) + 0.5, tail)
        lines = edit(build_report("2026-11-26"), "@@ZONE RECEIVING ", bump)
        self.assert_fails("2026-11-26", lines, "RECEIVING")

    def test_issue_peak_where_key_has_none_fails(self):
        lines = edit(build_report("2026-11-26"), "@@ISSUE BasketRisk-humidity-STORAGE ",
                     lambda ln: ln.replace("peak=- peakh=-", "peak=50.6 peakh=2026-11-26T17:00Z"))
        self.assertTrue(any("peak=50.6" in ln for ln in lines))
        self.assert_fails("2026-11-26", lines, "STORAGE")

    def test_dash_where_key_has_peak_fails(self):
        lines = edit(build_report("2026-11-26"), "@@ZONE DOCK ",
                     lambda ln: ln.replace(" peak=81.700 peakh=2026-11-26T17:00", " peak=- peakh=-"))
        self.assertTrue(any(" peak=- peakh=- " in ln for ln in lines if ln.startswith("@@ZONE DOCK")))
        self.assert_fails("2026-11-26", lines, "DOCK")

    def test_report_without_the_three_fields_fails(self):
        code, out, err = check("2026-11-26", build_report("2026-11-26", fields=False))
        self.assertEqual(code, 1, out + err)
        self.assertIn("CHECK-HUMIDITY-FAIL", out)
        self.assertTrue(any(ln.startswith("DIFF") and "DOCK" in ln for ln in out.splitlines()), out)

    def test_report_with_wait_is_a_usage_error(self):
        code, out, err = check("2026-11-26", build_report("2026-11-26"), extra=("--wait", "5"))
        self.assertEqual(code, 2, out + err)

    def test_missing_report_file_is_a_usage_error(self):
        p = subprocess.run(["bash", "scripts/check_humidity.sh", "--today", "2026-11-26", "--report",
                            "/nonexistent/report.txt"], cwd=ROOT, capture_output=True, text=True)
        self.assertEqual(p.returncode, 2, p.stdout + p.stderr)


if __name__ == "__main__":
    unittest.main()
