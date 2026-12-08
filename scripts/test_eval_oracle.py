#!/usr/bin/env python3
"""Host unittest for the answer key of the ten humidity scenarios (EVAL-01, D-13).

Each scenario's computed outcome is compared with its D-13 sentence, written here as the actions
and hours the sentence implies. No IRIS is needed: the IRIS comparison is tested with a fake
session. The sibling script is loaded by file path, so it runs under isolated mode.

Usage:
    python3 -I -m unittest discover -s scripts -p 'test_eval_oracle.py' -v
"""
import contextlib
import copy
import importlib.util
import io
import json
import tempfile
import unittest
from pathlib import Path


def load_module(name: str):
    path = Path(__file__).with_name(name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


eval_oracle = load_module("eval_oracle")


def quiet(function, *args, **kwargs):
    """(return value, printed text) of a call."""
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        result = function(*args, **kwargs)
    return result, out.getvalue()


class TestScenarios(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.key = eval_oracle.build()
        cls.scenarios = {s["id"]: s for s in cls.key["scenarios"]}

    def changes(self, sid):
        """(hour, action, level) of every hour with an action."""
        return [(h["hour"], h["action"], h["level"])
                for h in self.scenarios[sid]["hours"] if h["action"]]

    def final(self, sid):
        e = self.scenarios[sid]["expected"]
        return e["final_status"], e["final_level"], e["issues"]

    def rh(self, sid):
        return [h["rh"] for h in self.scenarios[sid]["hours"]]

    def test_ten_scenarios_in_d13_order(self):
        self.assertEqual([s["d13"] for s in self.key["scenarios"]], list(range(1, 11)))
        self.assertEqual(list(self.scenarios), ["S%02d" % n for n in range(1, 11)])

    def test_s01_hours_below_50_open_nothing(self):
        self.assertTrue(len(self.rh("S01")) > 1)
        self.assertTrue(all(48 < v < 50 for v in self.rh("S01")), self.rh("S01"))
        self.assertEqual(self.changes("S01"), [])
        self.assertEqual(self.final("S01"), ("none", "", 0))

    def test_s02_single_hour_at_50_opens_nothing(self):
        self.assertEqual(sum(v >= 50 for v in self.rh("S02")), 1)
        self.assertEqual(self.changes("S02"), [])
        self.assertEqual(self.final("S02"), ("none", "", 0))

    def test_s03_two_hours_at_exactly_50_open_alert(self):
        self.assertEqual(len(self.rh("S03")), 2)
        for v in self.rh("S03"):
            self.assertAlmostEqual(v, 50.0, delta=1e-9)
        self.assertEqual(self.changes("S03"), [(2, "open", "alert")])
        self.assertEqual(self.final("S03"), ("open", "alert", 1))

    def test_s04_jump_to_60_opens_critical(self):
        self.assertTrue(all(v >= 60 for v in self.rh("S04")))
        self.assertEqual(self.changes("S04"), [(2, "open", "critical")])
        self.assertEqual(self.final("S04"), ("open", "critical", 1))

    def test_s05_alert_rises_to_critical_in_the_same_issue(self):
        self.assertEqual(self.changes("S05"), [(2, "open", "alert"), (4, "raise", "critical")])
        self.assertEqual(self.final("S05"), ("open", "critical", 1))

    def test_s06_single_hour_at_60_stays_alert(self):
        self.assertEqual(sum(v >= 60 for v in self.rh("S06")), 1)
        self.assertEqual(self.changes("S06"), [(2, "open", "alert")])
        self.assertEqual(self.final("S06"), ("open", "alert", 1))

    def test_s07_critical_lowers_to_alert_at_once(self):
        self.assertTrue(50 <= self.rh("S07")[2] < 60)
        self.assertEqual(self.changes("S07"), [(2, "open", "critical"), (3, "lower", "alert")])
        self.assertEqual(self.final("S07"), ("open", "alert", 1))

    def test_s08_one_hour_below_50_stays_critical(self):
        self.assertEqual(sum(v < 50 for v in self.rh("S08")), 1)
        self.assertEqual(self.changes("S08"), [(2, "open", "critical")])
        self.assertEqual(self.scenarios["S08"]["hours"][2]["level"], "critical")
        self.assertEqual(self.final("S08"), ("open", "critical", 1))

    def test_s09_two_hours_below_50_close(self):
        self.assertTrue(all(v < 50 for v in self.rh("S09")[2:]))
        self.assertEqual(self.changes("S09"), [(2, "open", "alert"), (4, "close", "")])
        self.assertEqual(self.final("S09"), ("closed", "", 1))

    def test_s10_closed_issue_reopens(self):
        self.assertEqual(self.changes("S10"),
                         [(2, "open", "alert"), (4, "close", ""), (6, "open", "alert")])
        self.assertEqual([h["status"] for h in self.scenarios["S10"]["hours"]],
                         ["none", "open", "open", "closed", "closed", "open"])
        self.assertEqual([h["issues"] for h in self.scenarios["S10"]["hours"]], [0, 1, 1, 1, 1, 1])
        self.assertEqual(self.final("S10"), ("open", "alert", 1))


class TestInputs(unittest.TestCase):
    def rh(self, dew):
        zone = eval_oracle.load_zone()
        return eval_oracle.oracle.zone_rh(dew, zone["tempC"], zone["tdBaseC"],
                                          zone["draftFactor"])

    def test_exact_inputs_reach_the_thresholds(self):
        for dew, threshold in ((eval_oracle.AT_50, 50.0), (eval_oracle.AT_60, 60.0)):
            self.assertAlmostEqual(self.rh(dew), threshold, delta=1e-9)
            self.assertGreaterEqual(self.rh(dew), threshold, "the rule compares unrounded")

    def test_the_other_inputs_sit_on_their_side(self):
        self.assertLess(self.rh(eval_oracle.BELOW_50), 50)
        self.assertTrue(50 < self.rh(eval_oracle.BETWEEN) < 60)
        self.assertGreater(self.rh(eval_oracle.ABOVE_60), 60)

    def test_dock_constants_come_from_the_zone_file(self):
        self.assertEqual(eval_oracle.load_zone(),
                         {"id": "DOCK", "tempC": 14.0, "tdBaseC": 5.0, "draftFactor": 0.8})

    def test_other_settings_are_refused(self):
        for name, value in (("alert_threshold", 51.0), ("hours_to_close", 3), ("grace", "alert")):
            settings = dict(eval_oracle.PRODUCTION_SETTINGS, **{name: value})
            with tempfile.TemporaryDirectory() as tmp:
                path = Path(tmp) / "settings.json"
                path.write_text(json.dumps({"settings": settings}), encoding="utf-8")
                with self.assertRaises(SystemExit, msg=name):
                    eval_oracle.load_settings(path)


class KeyFile(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.good = eval_oracle.build()

    def run_on(self, function, mutate=lambda d: None, **kwargs):
        d = copy.deepcopy(self.good)
        mutate(d)
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "key.json"
            path.write_text(json.dumps(d), encoding="utf-8")
            return quiet(function, str(path), **kwargs)


class TestCheckDiscriminates(KeyFile):
    def test_good_key_matches(self):
        rc, out = self.run_on(eval_oracle.check)
        self.assertEqual((rc, out), (0, "EVAL-ORACLE-MATCH scenarios=10\n"))

    def test_changed_level_fails(self):
        rc, out = self.run_on(
            eval_oracle.check,
            lambda d: d["scenarios"][4]["hours"][3].__setitem__("level", "alert"))
        self.assertEqual(rc, 1)
        self.assertEqual(out, "EVAL-ORACLE-MISMATCH S05 hours[3].level\n")

    def test_removed_hour_fails(self):
        rc, out = self.run_on(eval_oracle.check, lambda d: d["scenarios"][9]["hours"].pop())
        self.assertEqual(rc, 1)
        self.assertEqual(out, "EVAL-ORACLE-MISMATCH S10 hours.length\n")

    def test_removed_scenario_fails(self):
        rc, out = self.run_on(eval_oracle.check, lambda d: d["scenarios"].pop(0))
        self.assertEqual(rc, 1)
        self.assertIn("EVAL-ORACLE-MISMATCH - scenarios.ids", out)

    def test_nudged_input_fails(self):
        rc, out = self.run_on(
            eval_oracle.check,
            lambda d: d["scenarios"][2]["hours"][0].__setitem__("dew_point",
                                                                eval_oracle.AT_50 - 1e-12))
        self.assertEqual(rc, 1)
        self.assertIn("EVAL-ORACLE-MISMATCH S03 hours[0].dew_point", out)


class TestIrisCheck(KeyFile):
    def fake(self, change=lambda n, rh, alert, critical: (rh, alert, critical)):
        """A session that answers every input with the oracle's own values, optionally changed."""
        inputs = eval_oracle.iris_inputs(self.good)

        def session(lines):
            self.assertEqual(len(lines), len(inputs))
            answers = []
            for n, values in enumerate(inputs.values()):
                rh = values[0]
                answers.append("@@RH %d %r %d %d" % ((n,) + change(n, rh, rh >= 50, rh >= 60)))
            return "\nSC>\n" + "\nSC>\n".join(answers) + "\n"

        return session

    def test_match(self):
        rc, out = self.run_on(eval_oracle.iris_check, session=self.fake())
        self.assertEqual(rc, 0, out)
        self.assertTrue(out.endswith("EVAL-RH-IRIS-MATCH inputs=5\n"), out)

    def test_different_value_fails(self):
        rc, out = self.run_on(eval_oracle.iris_check,
                              session=self.fake(lambda n, rh, a, c: (rh + 1e-6, a, c)))
        self.assertEqual(rc, 1)
        self.assertNotIn("EVAL-RH-IRIS-MATCH", out)

    def test_other_side_of_a_threshold_fails(self):
        def below(n, rh, alert, critical):
            if abs(rh - 50) < 1e-9:
                return 49.99999999999999, False, critical
            return rh, alert, critical

        rc, out = self.run_on(eval_oracle.iris_check, session=self.fake(below))
        self.assertEqual(rc, 1)
        self.assertIn("EVAL-RH-IRIS-MISMATCH", out)

    def test_no_answer_fails(self):
        for session in (lambda lines: None, lambda lines: "\n@@IRIS-END\n"):
            rc, out = self.run_on(eval_oracle.iris_check, session=session)
            self.assertEqual(rc, 1)
            self.assertNotIn("EVAL-RH-IRIS-MATCH", out)

    def test_only_numbers_reach_iris(self):
        for mutate in (
            lambda d: d["scenarios"][0]["hours"][0].__setitem__("dew_point", "1) halt  ;"),
            lambda d: d["zone"].__setitem__("tempC", "14 kill ^x"),
            lambda d: d["settings"].__setitem__("alert_threshold", "nan"),
        ):
            with self.assertRaises(SystemExit):
                self.run_on(eval_oracle.iris_check, mutate, session=self.fake())


if __name__ == "__main__":
    unittest.main()
