---
phase: 04-lot-api
plan: 10
subsystem: api
tags: [objectscript, iris, interoperability, persistent, unittest, humidity-board, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-02 Pending answer and resend of the stop hour; 04-08 ReplayRetryTest probes; 04-09 oracle, key and OpenAPI with humidityBoard"
provides:
  - "BasketRisk.Humidity.BoardState (table BasketRisk_Humidity.BoardState: ConfigName unique, Complete, LastHour) with Read, MarkIncomplete and MarkEvaluated"
  - "BasketRisk.Humidity.Service writes the board at start, before the Reset sample, after each answered sample, on a failed send or resend, and at replay complete; methods BoardIncomplete, BoardEvaluated, CompleteAfter"
  - "RetryServiceProbe.BoardFails seam; five board tests in ReplayRetryTest and TestCompleteAfter in ServiceTest"
affects: [04-11, 04-12, 04-13, lot-api, briefing]

# Actuals (#2632)
actuals:
  tokens: 3914
  tasks: 2
  commits: 2
plan_head_before: 38e4524a4613109da5edab041a32fa6e393a60df
plan_head_after: 49beecdcb78c590bef506344fc09e45f224fada7

tech-stack:
  added: []
  patterns:
    - "State another component must trust is persisted by its single writer, one row per host config name, so test probes write only their own row"
    - "A step that destroys data (the Reset sample) waits until the 'not complete' state is saved"

key-files:
  created:
    - src/BasketRisk/Humidity/BoardState.cls
  modified:
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/TestSupport/RetryServiceProbe.cls
    - src/BasketRisk/Test/ReplayRetryTest.cls
    - src/BasketRisk/Test/ServiceTest.cls

key-decisions:
  - "No new business rule: D-38 and the author's readings D-41 (1) to (4) were applied as written; no setting, threshold or replay hour was added or changed"
  - "The running hosts were not restarted, enabled or disabled; they still run the old Service until 04-11"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "A replay board stays incomplete while samples are answered and turns complete only in the cycle that declares the replay complete with the last evaluated hour at the stop hour"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestBoardFollowsTheReplay"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestDoneWithoutTheStopHourStaysIncomplete"
        status: pass
    human_judgment: false
  - id: D2
    description: "The sample carrying Reset is sent only after the board was saved incomplete; a start of the Service and a failed send or resend mark the board incomplete and keep the last hour"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestResetWaitsForTheBoard"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestOnInitMarksIncomplete"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestFailedSendMarksIncomplete"
        status: pass
    human_judgment: false
  - id: D3
    description: "Right after an answered sample the board is complete only in live mode with nothing pending"
    requirement: LOT-03
    verification:
      - kind: unit
        ref: "BasketRisk.Test.ServiceTest#TestCompleteAfter"
        status: pass
    human_judgment: false
  - id: D4
    description: "The running production host persists the board of BasketRisk.Humidity.Service"
    requirement: LOT-03
    verification: []
    human_judgment: true
    rationale: "The running hosts still execute the old Service; the restart is the author's decision in 04-11, so no row for the real host exists yet"

# Metrics
duration: 4min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 10: Persisted humidity board state Summary

**The humidity Service now persists the board state of D-38 (complete flag and last evaluated hour) in the new table `BasketRisk_Humidity.BoardState`, and every write point is proven by a real Service cycle through the probes or by a pure test (UAT gap G-04-2, review WR-01).**

## Performance

- **Duration:** about 4 min
- **Started:** 2026-12-04T00:07:48Z
- **Completed:** 2026-12-04T00:12Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- New class `BasketRisk.Humidity.BoardState`: one row per Service config name. Without a row the board reads as not complete with an empty last hour. `MarkEvaluated` refuses an invalid hour or a flag other than 0 or 1.
- The Service saves the board incomplete in `OnInit`, before a sample carrying Reset (and does not send it if the save fails) and after a failed send or resend. It saves the hour after each answered sample, and saves complete at replay complete only when the last evaluated hour equals the `Weather.ReplayStop` hour.
- Tests use the probe config name `BasketRisk.TestSupport.Probe`; the `ReplayRetryTest` snapshot includes every other board row, so a test that touched the real row would fail.

## Verification evidence

Test lines of the six new methods (final run, after the last compile):

```
      TestBoardFollowsTheReplay passed
      TestDoneWithoutTheStopHourStaysIncomplete passed
      TestFailedSendMarksIncomplete passed
      TestOnInitMarksIncomplete passed
      TestResetWaitsForTheBoard passed
      TestCompleteAfter passed
```

- `bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest`: exit 0, `All PASSED`.
- `bash scripts/compile.sh` (whole tree): `@@COMPILE-ERRORS=0`.
- Precondition before Task 1: the production report printed `@@COMPLETE 1`. After the last test run it still did, with DOCK and RECEIVING critical and STORAGE alert at 2026-11-26T17:00.
- `BasketRisk_Humidity.BoardState` had 0 rows after the final run: the probe row is cleaned and the running host has written none.
- Tracer gate (interactive, end-of-phase, automated verify only): the Task 1 verify was run again after its commit and passed before Task 2.
- Not run, as the plan says: `LotServiceTest` and `LotApiTest` (they wait for 04-12).

### Task 2 test-first record

- RED: with only the `BoardFails` property added (no override), `TestResetWaitsForTheBoard` failed on 6 assertions (cycle 1 sent the Reset sample and the board changed). This is the intended assertion failure, judged by reading the report; IRIS %UnitTest has no machine RED classifier (decision of 03-02) and `workflow.tdd_mode` is off.
- The other four new tests passed on their first run, because Task 1 had already implemented the behavior. To check that they are not vacuous, `Service.cls` was temporarily broken (no write in `OnInit`, no write after a failed send or resend, no stop hour comparison, `CompleteAfter` ignoring the mode), compiled and tested: all five Task 2 tests failed. The file was then restored from the Task 1 commit and recompiled.
- GREEN: the `BoardIncomplete` override in the probe made all tests pass.
- The plan asks for one commit for Task 2, so there is no separate RED commit.

## Task Commits

Each task was committed atomically:

1. **Task 1: BoardState table, the Service writes the board state, real cycle test (tracer)** - `db57f78` (feat)
2. **Task 2: board state at the reset, restart, failed send and replay end** - `49beecd` (test)

## Files Created/Modified

- `src/BasketRisk/Humidity/BoardState.cls` - persisted board state: `Read`, `MarkIncomplete`, `MarkEvaluated`
- `src/BasketRisk/Humidity/Service.cls` - the five write points, `BoardIncomplete`, `BoardEvaluated`, `CompleteAfter`, header comment
- `src/BasketRisk/TestSupport/RetryServiceProbe.cls` - `BoardFails` seam
- `src/BasketRisk/Test/ReplayRetryTest.cls` - `PROBEHOST`, board row in `Clean` and `Snapshot`, `AssertBoard`, five board tests
- `src/BasketRisk/Test/ServiceTest.cls` - `TestCompleteAfter`

## Decisions Made

None on business rules. D-38 and D-41 (1) to (4) were followed as written.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing coverage] Two extra cases inside the planned tests**
- **Found during:** Task 2
- **Issue:** The listed behaviors did not exercise the failed resend write point, nor the comparison of a non-empty last hour with the stop hour, while the task asks for every write point to be proven.
- **Fix:** `TestFailedSendMarksIncomplete` also covers a lost resend at the end of the replay; `TestDoneWithoutTheStopHourStaysIncomplete` also covers a replay that stopped one hour before the stop.
- **Files modified:** `src/BasketRisk/Test/ReplayRetryTest.cls`
- **Committed in:** `49beecd`

---

**Total deviations:** 1 (test coverage only).
**Impact on plan:** No production behavior beyond the plan.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **The running hosts still run the old Service until 04-11.** The Event Log shows the warning "Service Class BasketRisk.Humidity.Service has been recompiled; continuing to run using code from previous version". No production host was restarted, enabled or disabled and no setting was changed.
- Until the restart there is no `BasketRisk.Humidity.Service` row, so `BoardState.Read` answers not complete with an empty last hour for the real host.
- 04-12 can read the board with `##class(BasketRisk.Humidity.BoardState).Read("BasketRisk.Humidity.Service",.complete,.lastHour)`.
- As decided in D-41 (4), only the save before a Reset sample blocks. Any other failed save is logged and the cycle goes on; if the save at replay complete fails, the board stays incomplete until the Service starts again.
- LOT-03 is shared with sibling plans that have no summary yet.
- UAT gap G-04-2 stays open until plans 04-11 to 04-13 are done.

## Self-Check: PASSED

- FOUND: src/BasketRisk/Humidity/BoardState.cls
- FOUND: src/BasketRisk/Humidity/Service.cls
- FOUND: src/BasketRisk/TestSupport/RetryServiceProbe.cls
- FOUND: src/BasketRisk/Test/ReplayRetryTest.cls
- FOUND: src/BasketRisk/Test/ServiceTest.cls
- FOUND: db57f78
- FOUND: 49beecd

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
