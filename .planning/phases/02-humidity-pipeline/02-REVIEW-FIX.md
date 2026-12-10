---
phase: 02-humidity-pipeline
fixed_at: 2026-12-10T21:05:23Z
review_path: /home/aziz/projects/sco-basket-risk-board/.planning/phases/02-humidity-pipeline/02-REVIEW.md
iteration: 1
findings_in_scope: 3
fixed: 3
skipped: 0
status: all_fixed
---

# Phase 02: Code Review Fix Report

**Fixed at:** 2026-12-10T21:05:23Z
**Source review:** /home/aziz/projects/sco-basket-risk-board/.planning/phases/02-humidity-pipeline/02-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 3 (WR-01, WR-02, WR-03)
- Fixed: 3
- Skipped: 0

Out of scope for `fix_scope: critical_warning` and left untouched: WR-04 (a necessity finding, so excluded by
the scope rule) and IN-01 to IN-09.

**Verification ran in the main checkout** (`workflow.use_worktrees` is false), against the live container
`sco-ce-setup-sco-1`. After the last commit: `scripts/compile.sh` gave `@@COMPILE-ERRORS=0`; the full
`scripts/run_tests.sh` ended with `All PASSED`; `python3 -I scripts/test_check_humidity.py` (26 tests) and
`python3 -I scripts/test_weather_data.py` (13 tests) both ended `OK`. The production was not restarted,
enabled or applied.

## Fixed Issues

### WR-01: Process settings are not validated; ConsecutiveHours 0 makes every zone critical forever

**Files modified:** `src/BasketRisk/Humidity/Process.cls`, `src/BasketRisk/Test/PipelineTest.cls`
**Commit:** f26561e
**Status:** fixed: requires human verification (logic/validation finding)
**Applied fix:** New `Process.CheckSettings(alert, crit, hours, toClose)`, called at the top of `OnRequest`
before any zone input. It refuses non-numeric thresholds, a critical threshold below the alert one, and
`ConsecutiveHours`/`HoursToClose` that are not whole numbers of 1 or more. On refusal it logs an error and
returns the error status, so the Service keeps the hour and nothing is sent or saved. No value is replaced and
no default was added; the decided 50/60/2/2 stay the only defaults. New test `TestInvalidSettingsFailTheSample`
covers the decided values, 0, empty, negative, fractional, inverted and non-numeric inputs, and a probe sample
with `ConsecutiveHours=0` that must error, send nothing and leave the zone state untouched.

**Decision for the author:** the loudest-fail option was chosen (an invalid Portal edit fails every sample with
an Event Log error each cycle until corrected). A critical threshold exactly equal to the alert one is accepted;
say so if that should be refused too.

### WR-02: A foreign-case uid under the prefix blocks the reset, and so the whole replay, forever

**Files modified:** `src/BasketRisk/Issue/Operation.cls`, `src/BasketRisk/Test/IssueTest.cls`
**Commit:** 72c3c12
**Applied fix:** `DoReset` now skips a uid that fails the exact-case prefix re-check, counts it as `skipped`
and never as `failed`, and leaves it alone. The reset message is now `deleted N, failed M, skipped K`;
`TestResetOnlyPrefix` was updated to `deleted 2, failed 0, skipped 0`. New test `TestResetSkipsForeignCase`
creates an issue whose uid differs from the test prefix only by case and shows the reset is Ok
(`deleted 1, failed 0, skipped 1`) and the foreign issue survives; `Clean()` removes it. No other code or script
parses the old message (searched `src`, `scripts`, `web`, `docs`).

### WR-03: ZoneTest deletes a live lot-to-zone link while the production may be running

**Files modified:** `src/BasketRisk/Humidity/Exposure.cls`, `src/BasketRisk/Humidity/Process.cls`,
`src/BasketRisk/Test/ZoneTest.cls`, and three new files `src/BasketRisk/TestSupport/LinkScratch.cls`,
`src/BasketRisk/TestSupport/ExposureProbe.cls`, `src/BasketRisk/TestSupport/LinkProbeProcess.cls`
**Commit:** 5fe61bf
**Applied fix:** The tests no longer write `SC_Data.BasketRiskLotZone` at all (no delete, no transaction).
`Exposure` gets a class constant `LINKTABLE` (default `SC_Data.BasketRiskLotZone`, used in the `CheckLinks`
query as a compile-time constant, not input) and `Process` gets a `LinkCheck()` seam that `ZoneInputs` calls.
The tests copy the live links, minus the one lot, into the private table
`BasketRisk_TestSupport.LinkScratch` and read it through `ExposureProbe` and `LinkProbeProcess`.
Production behaviour is unchanged: `CheckLinks()` and `ZoneInputs` still read the live table. After the run the
live table still has 120 rows and the scratch table is empty. `ZoneTest` and `LotServiceTest` pass.

## Skipped Issues

None in scope. For the record:

### WR-04: the asOf check in CreateNew cannot fail (necessity finding)

**File:** `src/BasketRisk/Issue/Operation.cls:258-262`
**Reason:** out of scope for `critical_warning`: a necessity finding is excluded whatever its prefix, because
removing code is a decision for the human. No edit was made.
**Original issue:** `CreateNew` rejects an `asOf` not matching `4N-2N-2N`, but `Upsert` already validated it
through `Impact.Chain` before either call site.

## Notes for the author

- `src/BasketRisk/Test/MissingReadingTest.cls` (line ~134) and `src/BasketRisk/Test/LotServiceTest.cls`
  (lines ~211, 246, 302, 518) use the same pattern as the old ZoneTest: a DELETE or INSERT on the live
  `SC_Data.BasketRiskLotZone` inside a rolled-back transaction. They were outside this review's file list and
  were not changed. The new `LINKTABLE`/`LinkScratch` seam can serve `MissingReadingTest`; the `LotServiceTest`
  cases go through the Lot API classes, which would need their own seam.
- `LinkScratch` is a new persistent class, so `scripts/compile.sh` created the table
  `BasketRisk_TestSupport.LinkScratch` in namespace SC.

---

_Fixed: 2026-12-10T21:05:23Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
