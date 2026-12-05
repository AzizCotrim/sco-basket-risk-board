---
phase: 04-lot-api
plan: 21
subsystem: infra
tags: [objectscript, iris, unittest, humidity-service, live-mode, event-log, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-14, 04-15 and 04-19 live board rules and the live cycle test seams; 04-20 complete (same IRIS namespace and working tree)"
provides:
  - "Live mode polls at the first cycle whose clock hour differs from the last live hour answered; LivePollSeconds only spaces repeated polls of that hour (review WR-07 option A, D-45, D-46 (1) to (3))"
  - "One Event Log warning per live answered-sample count restart, naming the hour about to be sent and the hour passed over (D-45, D-46 (4))"
  - "RetryServiceProbe.Fetches and four ReplayRetryTest live tests"
affects: [04-22, 04-23, 04-24, humidity-service]

# Actuals (#2632)
actuals:
  tokens: 2927
  tasks: 2
  commits: 4
plan_head_before: 1d82492cf37fad6cab8564bf9c26afed56c834f5
plan_head_after: eef5e633c54cfc9bc4a733feb97329d157546e85

tech-stack:
  added: []
  patterns:
    - "A probe counter (Fetches) shows whether a live cycle passed the poll gate, apart from whether it sent anything"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/TestSupport/RetryServiceProbe.cls
    - src/BasketRisk/Test/ReplayRetryTest.cls

key-decisions:
  - "No new business rule: D-45 as D-46 (1) to (4) reads it was applied as written; no threshold, number or setting was added or changed, and nothing checks or states values of LivePollSeconds above 3600"
  - "No host was restarted, enabled or disabled; the running hosts get the change at the restart the author decides in 04-23"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "With LivePollSeconds 3600 a new clock hour is polled at its first cycle; the answered hour is not polled again within that time, and a repeated poll of it sends and counts nothing"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveNewHourIsPolledAtOnce"
        status: pass
    human_judgment: false
  - id: D2
    description: "A failed weather fetch and a lost send are retried at the next cycle although LivePollSeconds is 3600"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveFailureIsRetriedAtTheNextCycle"
        status: pass
    human_judgment: false
  - id: D3
    description: "Each live count restart, by D-43 (9), D-44 or both at once, writes exactly one Event Log warning; an unbroken run, a first lost hour and a retried hour write none"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveCountRestartIsLogged"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveTwoRestartReasonsLogOneLine"
        status: pass
    human_judgment: false
  - id: D4
    description: "The Service header and the LivePollSeconds doc comment state the new live poll rule and the restart line; the SETTINGS line and the default 3600 are unchanged"
    verification:
      - kind: other
        ref: "acceptance greps of 04-21-PLAN.md tasks 1 and 2 on src/BasketRisk/Humidity/Service.cls"
        status: pass
    human_judgment: false
  - id: D5
    description: "The humidity tests that drive the Service or the Process pass and the whole tree compiles"
    verification:
      - kind: integration
        ref: "bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest"
        status: pass
      - kind: other
        ref: "bash scripts/compile.sh (@@COMPILE-ERRORS=0)"
        status: pass
    human_judgment: false

duration: 3min
completed: 2026-12-05
status: complete
---

# Phase 4 Plan 21: Poll a new live hour at once and log count restarts Summary

**In live mode the humidity Service now polls at the first cycle of every new clock hour, `LivePollSeconds` only spaces repeated polls of the hour already answered, and each restart of the answered-sample count writes one Event Log warning (review WR-07 option A, gap G-04-17).**

## Performance

- **Duration:** about 3 min
- **Started:** 2026-12-05T11:03:26Z
- **Completed:** 2026-12-05T11:06:20Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments

- The early live gate of `OnProcessInput` reads the clock hour once and returns early only when that hour equals `LastLiveHour` and `LivePollSeconds` has not passed since `LastLiveCall`. The sample uses that same hour (D-46 (3)). The replay branch is unchanged.
- A failed fetch, a failed send and a not-evaluated answer leave `LastLiveHour` and `LastLiveCall` as they were, so the next cycle polls again (D-46 (1)).
- The live restart block collects a reason for each rule that acts and writes one warning before the send, with both reasons joined when both act, D-43 (9) first.
- The Service header and the `LivePollSeconds` doc comment state the new rule. The header sentence quoted by review IN-12 is gone.

## Task Commits

1. **Task 1 (tracer): a new clock hour is polled at once**
   - `391f11c` test(04-21): a new live hour is polled at once, LivePollSeconds spaces only the same hour (WR-07)
   - `5054d10` fix(04-21): poll a new live hour at once, LivePollSeconds spaces only the same hour (WR-07 option A)
2. **Task 2: one Event Log warning per live count restart**
   - `171a19f` test(04-21): a live count restart writes one Event Log line (D-45)
   - `eef5e63` feat(04-21): log one Event Log warning per live count restart (D-45)

## Test Evidence

Task 1 red (`391f11c`, Service unchanged): `TestLiveNewHourIsPolledAtOnce failed` and `TestLiveFailureIsRetriedAtTheNextCycle failed`, among the assertions `hour 2: a new clock hour is polled at once (failed)` and `hours 1 and 2: two polls (failed)`. Every other `ReplayRetryTest` method passed.

Task 1 green (`5054d10`): both methods `passed`, `BasketRisk.Test.ReplayRetryTest passed`, `All PASSED`. The tracer verify printed 4, and printed 4 again when re-run after the commit (tracer feedback gate, end-of-phase mode, automated verify only).

Task 2 red (`171a19f`): `TestLiveCountRestartIsLogged failed` and `TestLiveTwoRestartReasonsLogOneLine failed`, among the assertions `D-44: the restart is logged once (failed)` and `one restart line (failed)`.

Task 2 green (`eef5e63`):

```
TestLiveCountRestartIsLogged passed
TestLiveFailureIsRetriedAtTheNextCycle passed
TestLiveNewHourIsPolledAtOnce passed
TestLiveTwoRestartReasonsLogOneLine passed
```

The task verify printed 4. Whole-tree compile: `@@COMPILE-ERRORS=0`. `ReplayRetryTest ServiceTest MissingReadingTest PipelineTest`: 46 methods passed, `All PASSED`.

Example warning as the tests logged it (Event Log type warning):

```
BasketRisk humidity live sample count restarts at 2026-11-26T17:00: 2026-11-26T15:00 was not evaluated; no sample was sent between 2026-11-26T15:00 and 2026-11-26T17:00
```

After the tests `Setup.Production.Report()` printed `@@COMPLETE 1` and `@@OTHER 0`, and the board row of `BasketRisk.Humidity.Service` read complete at `2026-11-26T17:00`.

## Files Created/Modified

- `src/BasketRisk/Humidity/Service.cls` - live poll gate on the clock hour, restart warning, header and `LivePollSeconds` doc
- `src/BasketRisk/TestSupport/RetryServiceProbe.cls` - `Fetches` counter of weather fetches
- `src/BasketRisk/Test/ReplayRetryTest.cls` - `TestLiveNewHourIsPolledAtOnce`, `TestLiveFailureIsRetriedAtTheNextCycle`, `TestLiveCountRestartIsLogged`, `TestLiveTwoRestartReasonsLogOneLine`

## Decisions Made

None beyond the plan. D-45 and D-46 (1) to (4) were applied as written. The warning text and level are the ones listed under the plan's flagged assumptions.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## Running Hosts

No host was restarted. The running hosts still run the 04-17 Service code until the restart the author decides in 04-23: the Event Log of the running host holds `Service Class BasketRisk.Humidity.Service has been recompiled; continuing to run using code from previous version` (2026-12-05 11:02:49, logged before this plan's first compile). The containers had been started shortly before this plan, so any new start of the containers or the production before 04-23 would load the compiled classes, including this change.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 04-22 (WR-06, the owed evaluated hour carried into a newer not-complete save).
- 04-24 still owes the README text and the review dispositions (WR-07, IN-12).

## Self-Check: PASSED

- FOUND: `src/BasketRisk/Humidity/Service.cls`, `src/BasketRisk/TestSupport/RetryServiceProbe.cls`, `src/BasketRisk/Test/ReplayRetryTest.cls`
- FOUND commits: `391f11c`, `5054d10`, `171a19f`, `eef5e63`

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*
