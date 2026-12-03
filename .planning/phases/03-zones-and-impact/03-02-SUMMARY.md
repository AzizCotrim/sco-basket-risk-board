---
phase: 03-zones-and-impact
plan: 02
subsystem: humidity-pipeline
tags: [objectscript, ensemble, replay-clock, host-setting, D-25, D-26]

requires:
  - phase: 02-humidity-pipeline
    provides: Weather.ReplayIndex Today cut, Humidity.Service replay loop, scripts/compile.sh, run_tests.sh, iris.sh
provides:
  - Weather.ValidHour(text) and Weather.ReplayStop(today, until, .stop)
  - Weather.ReplayIndex with an optional fifth argument until (empty keeps the Phase 2 cut)
  - Service host setting ReplayUntil (empty default), validated and logged in OnInit, passed to the replay cut
  - WeatherTest TestValidHour, TestReplayStop, TestReplayUntil; ServiceTest TestReplayUntilIsASetting
affects: [03-04 answer-key runs per (Today, until), 03-08 approved ReplayUntil default and production restart]

actuals:
  tokens: 2600        # chars/4 over the realized diff (10515 added and removed chars, tests included)
  tasks: 2
  commits: 3
plan_head_before: c5b539274a8dd77ad5718ea8fddea3c759d6aa75
plan_head_after: 334aefe135b35b79b07bab721e33e381f6a82858

tech-stack:
  added: []
  patterns:
    - "Replay hours are compared as text (YYYY-MM-DDTHH:00) with the ] operator against one stop computed by Weather.ReplayStop"
    - "A setting whose default belongs to the author is pinned by contract (valid or empty), never by value"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/Weather.cls
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Test/WeatherTest.cls
    - src/BasketRisk/Test/ServiceTest.cls

key-decisions:
  - "ReplayUntil stays empty in code; the default hour is the author's decision in 03-08 (D-26)"
  - "ReplayUntil may not be later than 23:00 of Today (planner choice written in the plan, reversible)"
  - "ReplayStop errors name the setting ReplayUntil and the value; the invalid-Today error names both the until value and Today"

patterns-established:
  - "ReplayStop is the only place that decides where the replay clock stops; ReplayIndex and Service.OnInit both call it"

requirements-completed: [ISS-03]

coverage:
  - id: D1
    description: "Replay-until clock: ValidHour, ReplayStop and the ReplayIndex cut on the recorded weather file; empty until keeps the Phase 2 cut"
    requirement: ISS-03
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/WeatherTest.cls#TestValidHour, #TestReplayStop, #TestReplayUntil (bash scripts/run_tests.sh WeatherTest ServiceTest: All PASSED)"
        status: pass
    human_judgment: false
  - id: D2
    description: "ReplayUntil is a Basic String host setting whose compiled default is empty or a valid stop for Today 2026-12-11"
    requirement: ISS-03
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/ServiceTest.cls#TestReplayUntilIsASetting"
        status: pass
    human_judgment: false
  - id: D3
    description: "The running Service logs today= and until= at start, logs an error for a refused ReplayUntil and passes the setting to the replay cut"
    requirement: ISS-03
    verification:
      - kind: other
        ref: "grep on src/BasketRisk/Humidity/Service.cls (' until=' 1 line, '..ReplayUntil' 4 uses) and compile with @@COMPILE-ERRORS=0"
        status: pass
    human_judgment: true
    rationale: "OnInit and OnProcessInput were not exercised at runtime: the running host keeps the previous code until a restart, which only 03-08 does"

duration: 5min
completed: 2026-12-03
status: complete
---

# Phase 3 Plan 02: Replay-until Clock Summary

**The Humidity Service has a `ReplayUntil` host setting (empty by default) that stops the simulated weather clock at a chosen UTC hour, while `Today` keeps deciding the business dates.**

## Performance

- **Duration:** about 5 min
- **Started:** 2026-12-03T10:16:56Z
- **Completed:** 2026-12-03T10:21:13Z (code and verification)
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments

- `Weather.ValidHour` and `Weather.ReplayStop` validate the hour (shape, real date, hour 00-23, not later than 23:00 of Today); every error leaves the stop empty.
- `Weather.ReplayIndex` takes an optional `until`; existing four-argument callers and tests are unchanged and keep the Phase 2 cut.
- `BasketRisk.Humidity.Service` has the `ReplayUntil` setting, appends ` until=<value|->` to the start log line, logs `BasketRisk setting ReplayUntil: ...` for a refused value and passes it to the replay cut. `asOf=..Today` is unchanged.

## Task Commits

1. **Task 1 (tracer, TDD) RED** - `96ca8b3` (test: failing tests and method skeletons)
2. **Task 1 (tracer, TDD) GREEN** - `f122639` (feat: ReplayUntil stops the weather replay)
3. **Task 2: ServiceTest pins the setting contract** - `334aefe` (test)

Tracer feedback gate (interactive, `end-of-phase`, automated verify only): the Task 1 verify was run again after `f122639` (`@@COMPILE-ERRORS=0`, `All PASSED`, `@@NEEDSUPDATE 0`). Tracer verified end-to-end, then Task 2.

## Test results

Final run `bash scripts/run_tests.sh WeatherTest ServiceTest`: `All PASSED`, 20 test methods (WeatherTest 15, ServiceTest 5), 105 assertions passed, 0 failed.

Red run of Task 1 (`bash scripts/run_tests.sh WeatherTest` against the skeletons, compile errors 0): `TestValidHour` 3 failed assertions, `TestReplayStop` 11, `TestReplayUntil` 6; the 12 older methods passed.

Task 2 pins behavior that Task 1 already built, so its test passed on the first run. To show it is not vacuous, the compiled default was changed to `"2026-12-12T00:00"` (not committed), compiled and `ServiceTest` run: `TestReplayUntilIsASetting failed` with `ReplayUntil '2026-12-12T00:00' is later than the end of Today, 2026-12-11T23:00`. The file was restored with `git checkout -- src/BasketRisk/Humidity/Service.cls`, recompiled (`@@COMPILE-ERRORS=0`) and the final run above followed.

## Health gate and Status readings (2026-12-03 UTC)

| Reading | Time | Container | Lines of `Production.Status()` |
|---|---|---|---|
| Before the first compile | 10:16:56 | `healthy` | `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0` |
| Before the Service compile (weather-mock up) | 10:18:58 | `healthy` | `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0` |
| After the Weather, Service and WeatherTest compile and tests | 10:19:22 | `healthy` | `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0` |
| After all tasks | 10:20:59 | `healthy` | `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0` |

No host was restarted, disabled or reconfigured; no `Apply`, `UpdateProduction` or `Enable` call was made. `sco-ce-setup-sco-1` was not recreated (started at 10:12:33Z, before this plan).

Event Log after the compile: one entry besides traces, a Warning at 10:19:08: `Service Class BasketRisk.Humidity.Service has been recompiled; continuing to run using code from previous version`. Between 10:17:52 and 10:20:38 the Service sent 8 samples to the Process, all with message status Completed.

## Files Created/Modified

- `src/BasketRisk/Humidity/Weather.cls` - `ValidHour`, `ReplayStop`, `ReplayIndex` with `until`
- `src/BasketRisk/Humidity/Service.cls` - `ReplayUntil` property and setting, OnInit validation and log text, replay cut argument, class comment
- `src/BasketRisk/Test/WeatherTest.cls` - `TestValidHour`, `TestReplayStop`, `TestReplayUntil`
- `src/BasketRisk/Test/ServiceTest.cls` - `TestReplayUntilIsASetting`

## Decisions Made

- None beyond the plan. No default hour was chosen (D-26).

## Deviations from Plan

**1. [TDD evidence] The machine RED check rejects IRIS %UnitTest output**
- **Found during:** Task 1 RED
- **Issue:** `gsd-tools check tdd-red-evidence` returned `INVALID_RED`, reason `invalid_record`, `Unsupported report format` (it reads TAP, JUnit XML, swift-testing, unittest and go test). Its message says GREEN is blocked. A search of the compiled `%` classes found no JUnit reporter for %UnitTest.
- **What was done:** GREEN went ahead on a manual reading of the %UnitTest output (the three target tests ran and failed on their planned assertions), as `workflow.tdd_mode` is `false` and Phase 2 recorded ObjectScript red runs the same way. The machine verdict was not changed or worked around. The raw record is in `.gsd/tdd-evidence/03-02/` (ignored by git).
- **Impact:** the RED of this plan has no machine proof.

**2. [TDD flow] Task 1 has two commits, with method skeletons in the RED commit**
- The plan names one `feat` commit for Task 1. The TDD cycle produced `test` then `feat`. The `test` commit holds skeletons of `ValidHour`, `ReplayStop` and the `until` argument so the new tests fail on assertions and not on missing methods (same pattern as 03-01).

**3. [Environment] weather-mock was started**
- `sco-ce-setup-weather-mock-1` was exited, so `bash scripts/weather_up.sh` was run with `BASKETRISK_WEATHER_URL` unset, as the plan says (`WEATHER-UP-OK mode=replay hours=528`). The same compose call also started the `webgateway` container. Both are still running. The Service, which had been logging `Unable to open TCP/IP socket to server weather-mock:8080`, resumed the replay in the running production.

**Total deviations:** 3 (1 TDD evidence gap, 1 commit shape, 1 environment). No Rule 1-4 fix was needed.

## TDD Gate Compliance

- RED commit `96ca8b3`, GREEN commit `f122639`. No REFACTOR commit.
- RED evidence: `INVALID_RED (invalid_record)` from the classifier (see deviation 1); semantic assessment: target tests executed and failed on the planned assertions, compile errors 0, no setup or load fault.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Known Stubs

None. `ReplayUntil` is empty on purpose until the author approves an hour in 03-08 (D-26).

## Next Phase Readiness

- 03-04 can build runs per (Today, until) with the same hour text and the same inclusive cut.
- 03-08: the running Service still executes the previous class version (Event Log warning above). The plan text expected a hot load; that holds for `Weather.cls`, not for the running host. A host restart is needed for `ReplayUntil` to act, and the start log line and the refused-value error should be checked then.
- With a refused `ReplayUntil` (as with an invalid `Today` today), the first cycle that reads the weather also logs `BasketRisk replay complete at ` with an empty hour, after the OnInit error. The plan asked for no other change in `OnProcessInput`.
- `ISS-03` is shared with other Phase 3 plans, so it is marked in REQUIREMENTS.md only when the last of them finishes.

---
*Phase: 03-zones-and-impact*
*Completed: 2026-12-03*

## Self-Check: PASSED

The four source files and this summary exist; commits `96ca8b3`, `f122639` and `334aefe` are ancestors of HEAD.
