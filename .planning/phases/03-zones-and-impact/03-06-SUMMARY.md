---
phase: 03-zones-and-impact
plan: 06
subsystem: api
tags: [objectscript, bound-sql, zones, sensor-readings, preflight, fail-loud, unittest, D-07, D-10, D-11, D-17]

requires:
  - phase: 03-zones-and-impact (plan 03-03)
    provides: SC_Data.BasketRiskZone and SC_Data.BasketRiskSensorReading loaded by BasketRisk.Setup.ZoneData
  - phase: 03-zones-and-impact (plan 03-04)
    provides: data/humidity-expected.json regenerated on the hourly readings
provides:
  - BasketRisk.Humidity.Zones backed by the BasketRisk objects (List, Get, TempAt), no zone number in the class
  - BasketRisk.Humidity.Process.ZoneInputs and ZoneInputsFrom, run before the reset and every step
  - ZoneTest pinned to data/zones.csv and data/sensor-readings.csv; RuleTest and the PipelineTest tracer on hourly temperatures
  - Full ObjectScript suite green again (the red window of 03-04 is closed)
affects: [03-07 issue headline and issueData, 03-08 replay restart and check_humidity on the running production, Phase 4 Lot API, Phase 5 briefing]

actuals:
  tokens: 4456        # chars/4 over the added and removed lines of the three commits (17822 chars)
  tasks: 2
  commits: 3          # measured: git rev-list --count plan_head_before..plan_head_after
plan_head_before: f8f5e62ffed9f6a7174fa5a147cecddc4a5e28e6
plan_head_after: 116a653d7e0c1ce420e69604bb6765badc7c48a6

tech-stack:
  added: []
  patterns:
    - "Every input of a sample is resolved before the first state change; a gap fails the whole hour"
    - "Tests read expected zone values from the author's data files, no zone number is typed in the lookup or its test"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/Zones.cls
    - src/BasketRisk/Humidity/Process.cls
    - src/BasketRisk/Test/RuleTest.cls
    - src/BasketRisk/Test/ZoneTest.cls
    - src/BasketRisk/Test/PipelineTest.cls

key-decisions:
  - "BasketRisk.Humidity.Zones is the only runtime source of zone inputs (BasketRiskZone and BasketRiskSensorReading); Process.ZoneInputs resolves all zones before the reset, so a gap fails the hour"
  - "Executor choice, not an author rule: only mode live uses the constant zone temperature; any other mode value, empty included, requires the sensor reading"

patterns-established:
  - "A query loop in a lookup checks SQLCODE afterwards, so a fetch error never yields a shorter zone list"

requirements-completed: [ZONE-01, ZONE-02]  # copied from the plan; REQUIREMENTS.md follows the shared-ID gate

coverage:
  - id: D1
    description: "Zones.List and Zones.Get return the zones of data/zones.csv from the BasketRiskZone object; the table in the class is gone"
    requirement: ZONE-01
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ZoneTest#TestList, #TestValues, #TestUnknown, #TestIdLength"
        status: pass
    human_judgment: false
  - id: D2
    description: "Zones.TempAt returns the sensor reading of a zone and replay hour"
    requirement: ZONE-02
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ZoneTest#TestTempAtEqualsCsv (every DOCK row), #TestZoneInputsReplay"
        status: pass
    human_judgment: false
  - id: D3
    description: "Process preflight: replay uses readings, live uses the constant, a missing reading, an unknown zone or an empty zone table is an error"
    requirement: ZONE-02
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ZoneTest#TestMissingReadingFailsLoud, #TestLiveUsesConstant, #TestNoZonesFailsLoud, #TestUnknownZoneFailsLoud"
        status: pass
      - kind: manual_procedural
        ref: "Process.OnRequest called from a terminal with hour 2026-12-12T00:00, mode replay, Reset 0: error status, Event Log error, no ZoneState with that LastHour"
        status: pass
    human_judgment: false
  - id: D4
    description: "The rule and the weather-to-issue tracer reproduce the regenerated answer key on hourly zone temperatures"
    requirement: ZONE-02
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh RuleTest#TestAnswerKeyReplay, PipelineTest#TestTracerWeatherToIssue"
        status: pass
    human_judgment: false

duration: 4min
completed: 2026-12-03
status: complete
---

# Phase 3 Plan 06: Zones and Hourly Temperatures in the Pipeline Summary

**The humidity pipeline now takes its zones and each hour's zone temperature from the BasketRisk custom objects, stops the whole hour when an input is missing in replay mode, and the full ObjectScript suite (11 classes, 101 methods) is green on the regenerated answer key.**

## Performance

- **Duration:** about 4 min from the recorded start, context reading not included
- **Started:** 2026-12-03T10:59:05Z
- **Completed:** 2026-12-03T11:03Z (code and verification)
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- `Zones.List` (by `exposureRank`), `Zones.Get` and the new `Zones.TempAt` read SCO with bound SQL. The `$case` table and the zone numbers in the doc comment are removed, with no fallback.
- `Process.OnRequest` calls `ZoneInputs` first. On an error it logs and returns it before the reset block. `Step` has the same signature and now receives the resolved temperature.
- `ZoneTest` (10 methods) compares the lookup and the preflight with `zones.csv` and `sensor-readings.csv`.
- The red window of 03-04 is closed: `RuleTest:TestAnswerKeyReplay` and `PipelineTest:TestTracerWeatherToIssue` pass. The answer key and the oracles were not edited.

## Test results

| Run | Result |
|---|---|
| `run_tests.sh ZoneTest RiskTest RuleTest PipelineTest` | All PASSED (ZoneTest 10, RiskTest 4, RuleTest 18, PipelineTest 7 = 39 methods) |
| `run_tests.sh` (full suite, after compiling all of `src/`, 0 errors) | All PASSED, 11 classes, 101 methods |
| Host tests `scripts/test_*.py` | 54 OK (check_humidity 15, sensor readings 9, weather data 13, zone oracle 17) |

After the full suite the tables hold 4 zones, 2112 readings and 120 lot links.

## Production status

Read only; Apply, UpdateProduction and Enable were never called by this plan's commands. The three readings (before the first compile, after the Task 1 compile and tests, at the end at 11:03Z) were equal:

```text
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

The compile hot-loaded the Process into the running replay. At replay hour 2026-11-23T18:00 the stored `LastRh` of all four zones equalled the RH recomputed on the host with the hourly reading (DOCK 47.215380; with the constant temperature it would be 48.831007). No `BasketRisk.*` error or warning was in the Event Log from the first compile until after the full suite.

This replay run is mixed: hours before the hot load (11:00:37Z) were computed with constant temperatures, later ones with readings. Its state and issues are not comparable with the answer key until 03-08 restarts the replay.

## Task Commits

1. **Task 1 (tracer, TDD): readings to TempAt to ZoneInputs to the rule** - `375c523` (test, RED), `536dba0` (feat, GREEN)
2. **Task 2: ZoneTest pinned to the data files, PipelineTest tracer on hourly DOCK temperature** - `116a653` (test)

**Plan metadata:** the `docs(03-06)` commit that adds this file.

Tracer feedback gate (interactive, `end-of-phase`, automated verify only): after `536dba0` the compile, `RiskTest` and `RuleTest` ran again and passed, `@@NEEDSUPDATE 0`. Tracer verified end-to-end, then Task 2.

## TDD record

IRIS `%UnitTest` output has no adapter in `tdd-red-evidence`, so RED was judged by reading the output; `workflow.tdd_mode` is not set.

- **RED Task 1** (`375c523`): `run_tests.sh RuleTest`, exit 1. `TestAnswerKeyReplay` ran and stopped on `<METHOD DOES NOT EXIST> *TempAt`, the planned missing method. This is a runtime error and not a failed assertion. The other methods of the class passed.
- **GREEN Task 1** (`536dba0`): `RiskTest` and `RuleTest` All PASSED.
- **Task 2:** before the edit `PipelineTest:TestTracerWeatherToIssue` was red on one assertion (hour of the first request); after it, green. The new `ZoneTest` methods passed on their first run because Task 1 had built the behaviour, so they are proof tests and not drivers.
- **REFACTOR:** none.

## Decisions Made

No threshold, duration, zone value or temperature rule was chosen or changed. The implementation choices are in `key-decisions`. `Zones.Get` matches the zone id as SQL does (without case), while `TempAt` requires the exact id; the Process only passes ids from `List()`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] Test for a zone that is not in the table**
- **Found during:** Task 2
- **Issue:** the plan names the missing reading and the empty table. A zone in the list without a row must also fail the hour, and no entry may be handed out for the zones before it.
- **Fix:** added `TestUnknownZoneFailsLoud`; `TestUnknown` also covers `TempAt` for an unknown zone
- **Files modified:** src/BasketRisk/Test/ZoneTest.cls
- **Committed in:** `116a653`

**2. [TDD flow] Task 1 has two commits:** the RED commit `375c523` precedes the `feat(03-06)` commit the plan names.

**3. Small test shape changes:** `RuleTest` asserts on `TempAt` only when it misses (not once per zone and hour), and its run tag now includes the until hour, because both key runs have the same today.

**4. Extra verification:** full compile and full suite, host tests, the RH comparison on the running production, and one direct `Process.OnRequest` call with an hour without readings. That call left one error entry in the Event Log (2026-12-03 11:03:13Z, empty config name, "Zone inputs for 2026-12-12T00:00: ...").

`scripts/weather_up.sh` was not run: the weather-mock container was already up.

**Total deviations:** 4 (1 added test, 1 commit shape, 1 test shape, 1 extra verification). **Impact:** no change of scope or rules.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Known Stubs

None.

## Next Phase Readiness

- 03-07: the Process and the tests are on hourly temperatures. `PipelineTest.Step` and `Feed` take an optional zone temperature; without it they use the DOCK constant.
- 03-08: restart the replay before comparing the running production with the answer key (see the mixed run above; 03-02 also requires a Service restart for `ReplayUntil`).
- `bash scripts/setup_zones.sh` must have run before the pipeline can process any hour: with empty BasketRisk tables every sample fails with an error and the replay does not advance. The clean-clone bootstrap (Phase 6) has to include it.

---
*Phase: 03-zones-and-impact*
*Completed: 2026-12-03*

## Self-Check: PASSED

The five plan files and this summary exist; commits `375c523`, `536dba0` and `116a653` are ancestors of HEAD. No file under `data/` or `scripts/` changed in this plan.
