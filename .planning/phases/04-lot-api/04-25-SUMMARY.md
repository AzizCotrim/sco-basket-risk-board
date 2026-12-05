---
phase: 04-lot-api
plan: 25
subsystem: infra
tags: [objectscript, iris, unittest, humidity-service, board-state, live-mode, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-14, 04-19, 04-21 and 04-22 live board rules, poll gate, owed board value and live cycle tests"
provides:
  - "In live mode a clock hour earlier than the last answered one is not fetched, sent or counted; it writes one Event Log warning per cycle and saves the board not complete (review WR-08 option A, D-47)"
  - "The live poll gate keeps only the two conditions that can differ (review WR-09)"
  - "ReplayRetryTest.TestLiveEarlierHourIsNotSent, TestLiveEarlierHourAfterACompleteBoard and TestStartDropsAnOwedBoardValue (UAT gaps G-04-22, G-04-23)"
affects: [04-26, 04-27, humidity-service]

# Actuals (#2632)
actuals:
  tokens: 3017
  tasks: 3
  commits: 5
plan_head_before: 66b992938f43d5af5601a728eaef1801721ed34f
plan_head_after: f5653332c2f1ce6c614955394f96210c4fdb8468

tech-stack:
  added: []
  patterns:
    - "A live clock hour is compared with the last answered hour by order (follows operator), not only by equality"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Test/ReplayRetryTest.cls

key-decisions:
  - "D-47 (author, review WR-08 option A and WR-09) applied as written: a live clock hour before the last answered one is not fetched, sent or counted, warns once per such cycle and saves the board not complete; no threshold, number or setting was added or changed"
  - "Planner choice, reversible, not an author rule: the clock rule sits before the poll gate, so the earlier hour is not even fetched, and it adds no count restart and no once-per-episode flag"
  - "No host was restarted, enabled or disabled; the running hosts get the change at the restart the author decides in 04-26"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "A live clock hour before the last answered one is not sent or counted, writes one warning and saves the board not complete; the answered hour is not sent twice and the next later hour is sent and counted"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveEarlierHourIsNotSent"
        status: pass
    human_judgment: false
  - id: D2
    description: "A complete live board turns not complete under a clock set back, with one warning per such cycle and no fetch, and after a Service start the earlier hour is sent as the first sample with Reset"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveEarlierHourAfterACompleteBoard"
        status: pass
    human_judgment: false
  - id: D3
    description: "A Service start drops an owed board value: nothing is owed after OnInit, the row is not complete with its stored lastHour and the old owed hour is never written"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestStartDropsAnOwedBoardValue (an uncommitted mutation without the OnInit cleanup made it fail)"
        status: pass
    human_judgment: false
  - id: D4
    description: "The live poll gate no longer checks that LastLiveCall is not empty and the Service header states the clock rule; the SETTINGS line and the LivePollSeconds default are unchanged"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveNewHourIsPolledAtOnce"
        status: pass
      - kind: other
        ref: "acceptance greps of 04-25-PLAN.md task 3 on src/BasketRisk/Humidity/Service.cls"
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

# Phase 4 Plan 25: Refuse a live clock set back and test the owed value at a start Summary

**A live clock hour earlier than the last answered one is no longer fetched, sent or counted: each such cycle writes a warning and saves the humidity board not complete (review WR-08 option A, D-47). The poll gate lost its redundant condition (WR-09), and a test with a mutation run shows that a Service start drops an owed board value (G-04-23).**

## Performance

- **Duration:** about 3 min
- **Started:** 2026-12-05T12:11:47Z
- **Completed:** 2026-12-05T12:14:54Z
- **Tasks:** 3
- **Files modified:** 2

## Last compile of 04-25 (for 04-26)

**2026-12-05T12:14:22Z** (UTC): end of the last whole-tree `bash scripts/compile.sh`, `@@COMPILE-ERRORS=0`, on the Service source committed unchanged in `f565333`. Nothing compiled humidity host code after it; the test run that followed only loads the test classes.

## Humidity regression (04-26 precondition)

`bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest`: **passed, exit code 0**, run after the last compile.

```
BasketRisk.Test.MissingReadingTest passed
BasketRisk.Test.PipelineTest passed
BasketRisk.Test.ReplayRetryTest passed
BasketRisk.Test.ServiceTest passed
BasketRisk/Test passed
All PASSED
```

51 methods passed, 0 failed (ReplayRetryTest 33, PipelineTest 9, ServiceTest 7, MissingReadingTest 2).

## Accomplishments

- One guarded early return in the live branch of `OnProcessInput`, right after the clock hour is read: an hour before `LastLiveHour` writes a warning, saves the board not complete (carrying an owed answered hour, D-46 (6)) and changes nothing else in memory.
- The poll gate keeps only the two conditions that can differ (WR-09). The class header states the clock rule.
- Three tests: the review's sequence, a complete board and a start under a clock set back, and the drop of an owed board value at a start.

## Task Commits

1. **Task 1 (tracer): a live clock hour before the last answered one is neither sent nor counted**
   - `6592fe9` test(04-25): a live clock hour before the last answered one is not sent (WR-08)
   - `e89042a` fix(04-25): do not send or count a live clock hour before the last answered one (WR-08 option A)
2. **Task 2: a Service start drops an owed board value**
   - `1d2200b` test(04-25): a Service start drops an owed board value (G-04-23)
3. **Task 3: complete board and start under a clock set back; WR-09; header**
   - `26223d5` test(04-25): a complete live board and a start under a clock set back (WR-08)
   - `f565333` refactor(04-25): reduce the live poll gate to the conditions that can differ (WR-09); header states the clock rule (D-47)

## Test Evidence

### Task 1 red (`6592fe9`, Service unchanged)

`TestLiveEarlierHourIsNotSent failed`. The target test ran and failed on the planned assertions (the earlier hour was sent and counted and the board turned complete). Among them:

```
the earlier hour is not sent (failed)
the earlier hour is not counted (failed)
the last answered hour does not move back (failed)
the clock set back: complete (failed)
one warning names both hours (failed)
the answered hour is not sent twice (failed)
```

### Task 1 green (`e89042a`)

`TestLiveEarlierHourIsNotSent passed`; all 31 `ReplayRetryTest` methods passed, `All PASSED`. The tracer verify printed 4, and printed 4 again when re-run after the commit (tracer feedback gate, end-of-phase mode, automated verify only). Acceptance greps: new test 1, clock warning call 1, non-comment `LOGWARNING` lines 2, SETTINGS line 1, LivePollSeconds default 3600 line 1.

Example warning as the tests logged it (Event Log type 3, warning):

```
BasketRisk humidity live clock hour 2026-11-26T13:00 is before the last answered hour 2026-11-26T14:00
```

### Task 2

`TestStartDropsAnOwedBoardValue passed` at its first run on the existing code, as the plan expects (`All PASSED`).

Mutation run (not committed): the `OnInit` line that clears `BoardOwed`, `OwedHour` and `OwedComplete` was deleted, compiled and tested:

```
after the start no hour is owed (failed)
after the start no complete flag is owed (failed)
after the start, the stored lastHour stays: lastHour (failed)
the old owed hour is not written: lastHour (failed)
TestStartDropsAnOwedBoardValue failed
```

The file was restored with `git checkout -- src/BasketRisk/Humidity/Service.cls`, compiled (`@@COMPILE-ERRORS=0`) and tested again: `TestStartDropsAnOwedBoardValue passed`, `All PASSED`, and `git status --short src/` showed only the test file. The verify count was 4 and the OnInit cleanup grep 1.

### Task 3

`TestLiveEarlierHourAfterACompleteBoard passed` at its first run on the Task 1 code (`All PASSED`). After the WR-09 change the verify count was 5, the whole-tree compile printed `@@COMPILE-ERRORS=0` and the regression above passed. Acceptance greps: new test 1, `LastLiveCall'=""` 0, the two-condition gate line 1, `whose clock hour differs from the last live hour` 0, `D-47` in the header 1, SETTINGS line 1, LivePollSeconds default line 1.

## Files Created/Modified

- `src/BasketRisk/Humidity/Service.cls` - the clock set back rule, the reduced poll gate, the header sentence
- `src/BasketRisk/Test/ReplayRetryTest.cls` - `TestLiveEarlierHourIsNotSent`, `TestLiveEarlierHourAfterACompleteBoard`, `TestStartDropsAnOwedBoardValue`

## Decisions Made

None beyond the plan. D-47 was applied as written; the planner choices listed under "Flagged assumptions" in the plan (rule placed before the poll gate, one warning per cycle, no count restart) were implemented as flagged.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## Running Hosts

No host or container was restarted, enabled or disabled, and no setting changed. **The running hosts still run the code loaded at the 04-23 restart until 04-26**: the humidity Service has run in job 3855 since 2026-12-05 11:15:30 UTC, and its Event Log holds `Service Class BasketRisk.Humidity.Service has been recompiled; continuing to run using code from previous version` (11:30:54 UTC, before this plan). Any new start of the containers or the production before 04-26 would load the compiled classes.

State read after the tests (2026-12-05, about 12:14 UTC): `@@COMPLETE 1`, `@@OTHER 0`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, CallInterval 2, LivePollSeconds 3600, board row of `BasketRisk.Humidity.Service` complete 1 at `2026-11-26T17:00`.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 04-26 (author checkpoint and restart); the compile time and the regression run it reads are above.
- 04-27 still owes the README and `docs/openapi.json` text (clock set back, IN-15), the evidence and the review dispositions.

## Self-Check: PASSED

- FOUND: `src/BasketRisk/Humidity/Service.cls`, `src/BasketRisk/Test/ReplayRetryTest.cls`
- FOUND commits: `6592fe9`, `e89042a`, `1d2200b`, `26223d5`, `f565333`

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*
