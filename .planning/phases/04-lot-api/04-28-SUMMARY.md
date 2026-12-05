---
phase: 04-lot-api
plan: 28
subsystem: infra
tags: [objectscript, iris, unittest, humidity-service, board-state, live-mode, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-19 count restart rules (LastSentLiveHour, D-43 (9), D-44), 04-22 owed board value and 04-25 clock set back guard with its two live tests"
provides:
  - "In live mode a clock hour earlier than the last live hour sent, answered or not, is not fetched, sent or counted; it writes one Event Log warning per cycle naming the last sent hour and saves the board not complete (review WR-10 option A, D-48, which changes D-47)"
  - "ReplayRetryTest.TestLiveEarlierHourAfterALostSend (UAT gap G-04-32); the two WR-08 tests on the new warning term"
affects: [04-29, 04-30, humidity-service]

# Actuals (#2632): chars/4 over the realized diff of the two source files
actuals:
  tokens: 1441
  tasks: 2
  commits: 3
plan_head_before: 62a1f2d385786ed0180b464b82b76e9023bb5650
plan_head_after: af17324bfaee33c4481c01455755d725d5ae5fdf

tech-stack:
  added: []
  patterns:
    - "The live clock set back guard compares the clock hour with the last hour sent, not with the last hour answered"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Test/ReplayRetryTest.cls

key-decisions:
  - "D-48 (author, review WR-10 option A) applied as written: the live clock set back guard compares with LastSentLiveHour and its warning names the last sent hour; no threshold, number or setting was added or changed"
  - "No host was restarted, enabled or disabled; the restart is the author's decision in 04-29"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "After a lost later send, a live clock set back to the hour between is neither polled, sent nor counted, writes one warning and saves the board not complete; back at the lost hour it is sent again and counted as one, and the board completes only at the next new answered hour"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveEarlierHourAfterALostSend (failed before the fix, passed after it)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Every clock hour D-47 refused is still refused, with the warning naming the last sent hour"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveEarlierHourIsNotSent"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveEarlierHourAfterACompleteBoard"
        status: pass
    human_judgment: false
  - id: D3
    description: "The Service header and the LastSentLiveHour comment state the rule; the LastLiveHour and LastHour comments (IN-17) and docs/openapi.json (IN-16) are unchanged"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "acceptance greps and openapi.json sha256 of 04-28-PLAN.md task 2"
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

# Metrics
duration: 2min
completed: 2026-12-05
status: complete
---

# Phase 04 Plan 28: Clock set back guard on the last hour sent Summary

**In live mode a clock set back no longer sends or counts an hour earlier than the last hour sent, answered or not, so after a lost later send the board cannot turn complete on samples that evaluate nothing new (WR-10 option A, D-48).**

## Performance

- **Duration:** about 2 min
- **Started:** 2026-12-05T16:18:39Z
- **Completed:** 2026-12-05T16:20:39Z
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments

- The guard in `Service.OnProcessInput` compares the clock hour with `LastSentLiveHour`; the warning reads "... is before the last sent hour ...". Its place, body and follows operator are unchanged.
- `TestLiveEarlierHourAfterALostSend` covers the review's sequence: two answered hours, the send of hour 4 lost, the clock set back to hour 3, then hour 4 again and hour 5.
- The two WR-08 tests pass with the same hours and counts on the new warning term.
- The Service header and the `LastSentLiveHour` comment state the rule.

## Task Commits

1. **Task 1 (tracer): guard on the last hour sent**
   - `736f238` (test): failing live test of the review's sequence
   - `25503cd` (fix): guard, warning text and the two WR-08 tests
2. **Task 2: header and property comment** - `af17324` (docs)

Tracer feedback gate: interactive run, `end-of-phase`, automated verify only. The verify was run again after the fix commit and counted 4, so execution continued to Task 2 without a checkpoint.

## Test Evidence

### Red (before the fix, `bash scripts/run_tests.sh ReplayRetryTest`, exit 1)

Each line ends in the log with `<<==== **FAILED**   BasketRisk/Test:BasketRisk.Test.ReplayRetryTest:TestLiveEarlierHourAfterALostSend`.

```
AssertEquals:the earlier hour is not polled (failed)
AssertEquals:the earlier hour is not sent (failed)
AssertEquals:the earlier hour is not counted (failed)
AssertEquals:the last answered hour does not change (failed)
AssertEquals:the last sent hour does not move back (failed)
AssertEquals:the lost hour is not replaced by the earlier one (failed)
AssertEquals:the clock set back: lastHour (failed)
AssertEquals:one warning names the clock hour and the last sent hour (failed)
AssertEquals:the lost hour is sent again (failed)
AssertEquals:the fourth send is hour 4 (failed)
AssertEquals:hour 4: the first new answered sample (failed)
AssertEquals:hour 4, one new sample of two: complete (failed)
AssertEquals:hour 5: five sends (failed)
AssertEquals:hour 5: two new samples are counted (failed)
AssertEquals:send 4 (failed)
AssertEquals:send 5 (failed)
AssertEquals:the clock warning is logged once (failed)
TestLiveEarlierHourAfterALostSend failed
```

`TestLiveEarlierHourAfterACompleteBoard` and `TestLiveEarlierHourIsNotSent` passed in that run, still on the old term.

### Green (after the fix, exit 0)

```
TestLiveEarlierHourAfterACompleteBoard passed
TestLiveEarlierHourAfterALostSend passed
TestLiveEarlierHourIsNotSent passed
```

The Task 1 verify count (these three plus `TestLiveLostHourRestartsTheCount`) was 4.

### Example clock warning, as the tests logged it (Event Log, type warning)

```
BasketRisk humidity live clock hour 2026-11-26T15:00 is before the last sent hour 2026-11-26T16:00
```

### Whole-tree compile

`bash scripts/compile.sh` exit 0, marker `@@COMPILE-ERRORS=0`.

**Last compile of Service code: 2026-12-05T16:19:58Z** (the whole-tree compile, with the content committed in `af17324`).

### Humidity regression: PASSED

`bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` exit code **0**, run after that compile.

```
BasketRisk.Test.MissingReadingTest passed     (2 methods)
BasketRisk.Test.PipelineTest passed           (9 methods)
BasketRisk.Test.ReplayRetryTest passed        (34 methods)
BasketRisk.Test.ServiceTest passed            (7 methods)
BasketRisk/Test passed
All PASSED
```

## Files Created/Modified

- `src/BasketRisk/Humidity/Service.cls` - guard and warning on the last hour sent, header sentence, `LastSentLiveHour` comment
- `src/BasketRisk/Test/ReplayRetryTest.cls` - `TestLiveEarlierHourAfterALostSend`, new warning term in the two WR-08 tests

## Decisions Made

None beyond the plan. D-48 was applied as written, with the planner readings listed under "Flagged assumptions" in the plan.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## Running Hosts

No host or container was restarted, enabled or disabled, and no setting changed. **The running hosts still run the code loaded at the 04-26 restart until 04-29.** The Event Log holds, for `BasketRisk.Humidity.Service` (job 1062, 2026-12-05 16:19:24 UTC): `Service Class BasketRisk.Humidity.Service has been recompiled; continuing to run using code from previous version`. Any new start of the containers or the production before 04-29 would load the compiled classes.

State read after the tests: `@@COMPLETE 1`, `@@OTHER 0`, board row of `BasketRisk.Humidity.Service` complete 1 at `2026-11-26T17:00`.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 04-29 (author checkpoint and restart); the compile time and the regression run it reads are above.
- 04-30 still owes the README "A clock set back" bullet, the evidence and the WR-10 disposition.

## Self-Check: PASSED

- FOUND: `src/BasketRisk/Humidity/Service.cls`, `src/BasketRisk/Test/ReplayRetryTest.cls`
- FOUND commits (ancestors of HEAD): `736f238`, `25503cd`, `af17324`
- Acceptance greps of Task 1 (13) and Task 2 (7) all gave the expected values

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*
