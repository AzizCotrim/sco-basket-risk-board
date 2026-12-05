---
phase: 04-lot-api
plan: 22
subsystem: infra
tags: [objectscript, iris, unittest, humidity-service, board-state, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-10, 04-14, 04-15 and 04-19 board rules and the SaveBoard/PayBoard owed value; 04-21 live poll rule and live cycle tests"
provides:
  - "SaveBoard carries an owed evaluated hour into a newer not-complete board value with complete 0, so a failed send after a failed save does not lose lastHour (review WR-06, D-45, D-46 (6))"
  - "ReplayRetryTest.TestOwedHourSurvivesALostLiveSend and TestOwedHourSurvivesALostReplaySend"
affects: [04-23, 04-24, humidity-service]

# Actuals (#2632)
actuals:
  tokens: 1600
  tasks: 2
  commits: 3
plan_head_before: 6c460b37adcd296c7e207e3727edc5db5da6dbb3
plan_head_after: 08ab0ea499b393acce3bb528e5dec14b0fdaeb99

tech-stack:
  added: []
  patterns:
    - "A newer not-complete board value keeps an owed evaluated hour; the newer complete flag wins"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Test/ReplayRetryTest.cls

key-decisions:
  - "No new business rule: D-45 as D-46 (6) reads it was applied as written (the review's one-line carry at the top of SaveBoard); no threshold, number or setting was added or changed"
  - "No host was restarted, enabled or disabled; the running hosts get the change at the restart the author decides in 04-23"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "In live mode an answered hour whose save failed stays owed after a lost send, with complete 0, and the next save that works writes it as lastHour"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestOwedHourSurvivesALostLiveSend"
        status: pass
    human_judgment: false
  - id: D2
    description: "In replay the owed hour survives a lost send too, is saved as not complete, and the replay turns complete only in the cycle that declares it complete at the stop hour"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestOwedHourSurvivesALostReplaySend"
        status: pass
    human_judgment: false
  - id: D3
    description: "The SaveBoard doc comment and the Service class header state the carry; the SETTINGS line is unchanged"
    verification:
      - kind: other
        ref: "acceptance greps of 04-22-PLAN.md task 2 on src/BasketRisk/Humidity/Service.cls (WR-06 count 2, header count 1, SETTINGS count 1)"
        status: pass
    human_judgment: false
  - id: D4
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

# Phase 4 Plan 22: Keep an owed evaluated hour after a lost send Summary

**`SaveBoard` now carries an owed answered hour into a newer not-complete board value with `complete` 0, so `lastHour` stays the last new sample answered once a save works again, in live mode and in replay (review WR-06, gap G-04-17).**

## Performance

- **Duration:** about 3 min
- **Started:** 2026-12-05T11:08:08Z (recorded after the context was read)
- **Completed:** 2026-12-05T11:09:34Z
- **Tasks:** 2
- **Files modified:** 2

## Last compile of 04-22 (for 04-23)

**2026-12-05T11:09:21Z** (UTC): end of the last whole-tree `bash scripts/compile.sh`, `@@COMPILE-ERRORS=0`, on the sources committed in `08ab0ea`. Nothing compiled humidity host code after it; the test run that followed only loads the test classes.

## Accomplishments

- One guarded assignment at the top of `SaveBoard`: when the new value is "not complete, keep the stored hour" and an evaluated hour is owed, that hour is saved with `complete` 0. It covers every not-complete save of the Service: a failed live send, a failed replay send, a not-evaluated answer and a failed end-of-replay resend (D-46 (6)).
- `PayBoard` and `OnInit` are unchanged. A Service start still drops the owed value (D-21, D-41 (2)).
- A live and a replay test of an answered hour that cannot be saved, followed by a lost send.
- The `SaveBoard` doc comment and the class header state the rule.

## Task Commits

1. **Task 1 (tracer): a failed live save followed by a lost send keeps the answered hour owed**
   - `7758348` test(04-22): a lost send after a failed save keeps the answered hour (WR-06)
   - `0b1791a` fix(04-22): keep an owed evaluated hour when a newer save is not complete (WR-06)
2. **Task 2: replay path, SaveBoard doc and header**
   - `08ab0ea` test(04-22): the replay keeps an owed hour after a lost send; SaveBoard doc (WR-06)

## Test Evidence

Task 1 red (`7758348`, Service unchanged): `TestOwedHourSurvivesALostLiveSend failed`, every other `ReplayRetryTest` method passed. Failed assertions:

```
hour 4: a board value is still owed (failed)
hour 4: the newer flag wins (failed)
hour 4, the row keeps its last saved value: complete (failed)
the owed value is saved before the fetch: lastHour (failed)
```

Task 1 green (`0b1791a`): all 29 `ReplayRetryTest` methods passed, `All PASSED`. The tracer verify printed 4, and printed 4 again when re-run after the commit (tracer feedback gate, end-of-phase mode, automated verify only).

Task 2: `TestOwedHourSurvivesALostReplaySend` passed at its first run on the Task 1 code, as the plan expects. To check that it can fail, the carry line was removed in a scratch copy of `src/` outside the repository, compiled and tested: both new tests failed.

```
TestOwedHourSurvivesALostLiveSend failed
cycle 2: a board value is still owed (failed)
cycle 3, the owed value is saved before the fetch: lastHour (failed)
TestOwedHourSurvivesALostReplaySend failed
```

The committed source was compiled again right after (`@@COMPILE-ERRORS=0`), before the verifications below.

Task 2 verify: the count of `TestOwedHourSurvivesALostReplaySend`, `TestOwedHourSurvivesALostLiveSend` and `TestLostStepHourIsSentAgain` passes printed 3. Whole-tree compile marker: `@@COMPILE-ERRORS=0`. `ReplayRetryTest ServiceTest MissingReadingTest PipelineTest`: 48 methods passed, 0 failed, `All PASSED`. Acceptance greps: new replay test 1, `WR-06` in `Service.cls` 2, in its header 1, unchanged SETTINGS line 1.

## Files Created/Modified

- `src/BasketRisk/Humidity/Service.cls` - the owed-hour carry in `SaveBoard`, its doc comment, one header sentence
- `src/BasketRisk/Test/ReplayRetryTest.cls` - `TestOwedHourSurvivesALostLiveSend`, `TestOwedHourSurvivesALostReplaySend`

## Decisions Made

None beyond the plan. D-45 and D-46 (6) were applied as written.

## Deviations from Plan

None - plan executed exactly as written. The mutation check of Task 2 is an extra verification; it changed no file of the repository.

## Issues Encountered

None.

## Running Hosts

No host was restarted, enabled or disabled, and no setting changed. The running hosts still run the 04-17 Service code until the restart the author decides in 04-23: the humidity Service has run in job 1059 since 2026-12-05 10:54:49 UTC (a container start at 10:54:46Z, before the 04-21 and 04-22 compiles), and its Event Log holds `Service Class BasketRisk.Humidity.Service has been recompiled; continuing to run using code from previous version` (11:02:49 UTC). Any new start of the containers or the production before 04-23 would load the compiled classes.

State read after the tests (2026-12-05, about 11:09 UTC): `@@COMPLETE 1`, `@@OTHER 0`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, CallInterval 2, board row of `BasketRisk.Humidity.Service` complete 1 at `2026-11-26T17:00`, `@@HOSTJOB BasketRisk.Humidity.Process 1058`, `@@HOSTJOB BasketRisk.Humidity.Service 1059`. These jobs are information only; 04-23 reads its own before a restart.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 04-23 (author checkpoint and restart); the 04-22 compile time it needs is above.
- 04-24 still owes the README text and the review dispositions (WR-06 among them).

## Self-Check: PASSED

- FOUND: `src/BasketRisk/Humidity/Service.cls`, `src/BasketRisk/Test/ReplayRetryTest.cls`
- FOUND commits: `7758348`, `0b1791a`, `08ab0ea`

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*
