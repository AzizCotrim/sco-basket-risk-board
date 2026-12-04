---
phase: 04-lot-api
plan: 08
subsystem: testing
tags: [objectscript, unittest, test-double, replay, pending, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-02 SampleResponse.Pending, BasketRisk.TestSupport.RetryProcessProbe and BasketRisk.Test.ReplayRetryTest (D-31)"
provides:
  - "BasketRisk.TestSupport.StepErrorProbe and BasketRisk.TestSupport.MarkErrorProbe, each replacing one seam of the retry probe"
  - "ReplayRetryTest.TestStepErrorAnswersPending and ReplayRetryTest.TestMarkAppliedErrorAnswersPending (UAT gap G-04-8)"
affects: [04-10, humidity-pipeline, evaluation]

# Actuals (#2632)
actuals:
  tokens: 1513
  tasks: 2
  commits: 2
plan_head_before: b336673b6bb55f654b5cdc8b1272cdd27af17922
plan_head_after: df31938278d7b6f555e7132cc259e5b092dd78f5

tech-stack:
  added: []
  patterns:
    - "One failing seam per probe class: a class method override cannot read an instance flag, so each failure gets its own subclass of RetryProcessProbe"

key-files:
  created:
    - src/BasketRisk/TestSupport/StepErrorProbe.cls
    - src/BasketRisk/TestSupport/MarkErrorProbe.cls
  modified:
    - src/BasketRisk/Test/ReplayRetryTest.cls

key-decisions:
  - "G-04-8 closed with test code only: Process.cls already sets Pending after a Step error and after a MarkApplied error, so it was not changed"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "A failed Step makes Process.OnRequest answer Pending 1 with an OK status, sends nothing to the Operation, logs the zone error and changes no real zone state or humidity issue"
    requirement: LOT-03
    verification:
      - kind: unit
        ref: "bash scripts/run_tests.sh ReplayRetryTest PipelineTest (TestStepErrorAnswersPending passed)"
        status: pass
    human_judgment: false
  - id: D2
    description: "A MarkApplied failure after an Ok Operation answer makes Process.OnRequest answer Pending 1 with nothing applied; the next sample for the same hour resends the action, answers Pending 0 and applies the level"
    requirement: LOT-03
    verification:
      - kind: unit
        ref: "bash scripts/run_tests.sh ReplayRetryTest PipelineTest (TestMarkAppliedErrorAnswersPending passed)"
        status: pass
    human_judgment: false

# Metrics
duration: 2min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 08: Pending answer on Step and MarkApplied failures Summary

**Two IRIS unit tests with two one-seam probe classes prove that the humidity Process answers Pending 1 when a zone's Step fails and when the applied level cannot be saved after an Ok answer of the Operation (D-31, UAT gap G-04-8).**

## Performance

- **Duration:** about 2 min
- **Started:** 2026-12-04T00:02:25Z
- **Completed:** 2026-12-04T00:04Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments

- `TestStepErrorAnswersPending` covers Process.cls line 85: OK status, Pending 1, nothing sent, one "Zone TESTZONE at 2026-11-26T17:00: " Event Log line.
- `TestMarkAppliedErrorAnswersPending` covers Process.cls line 96: one open request sent, Pending 1, level critical with an empty applied level, one "could not save the applied level" line; the plain probe then resends the same open, answers Pending 0 and applies the level.
- `src/BasketRisk/Humidity/Process.cls` has no diff against b80f702.

## Test evidence

`bash scripts/run_tests.sh ReplayRetryTest PipelineTest` exited 0. Lines from its output:

```
    BasketRisk.Test.PipelineTest passed
      TestMarkAppliedErrorAnswersPending passed
      TestStepErrorAnswersPending passed
    BasketRisk.Test.ReplayRetryTest passed
All PASSED
```

- Precondition: `BasketRisk.Setup.Production.Report()` printed `@@COMPLETE 1` before the first task.
- Tracer gate (interactive, end-of-phase, automated verify only): the Task 1 verify was run again after its commit and passed before Task 2.
- Sensitivity of Task 2: with `MarkErrorProbe` still empty (no `MarkApplied` override), the new test failed on "the answer is pending", "nothing is applied", "the failed save is logged" and the two resend assertions. It passed once the override was added. That intermediate state was not committed.
- After the runs, the `@@ZONE` and `@@ISSUE` lines of `Report()` showed the same state A board as before (`@@COMPLETE 1`, `@@OTHER 0`) and no TESTZONE row was left.

## Task Commits

1. **Task 1: StepErrorProbe and TestStepErrorAnswersPending (tracer)** - `907c2ec` (test)
2. **Task 2: MarkErrorProbe and TestMarkAppliedErrorAnswersPending** - `df31938` (test)

Task 2 is marked `tdd="true"`, but the behaviour already existed in Process.cls (the gap was a missing test), so there is one `test` commit and no `feat` commit.

## Files Created/Modified

- `src/BasketRisk/TestSupport/StepErrorProbe.cls` - retry probe whose `Step` always returns an error
- `src/BasketRisk/TestSupport/MarkErrorProbe.cls` - retry probe whose `MarkApplied` always returns an error
- `src/BasketRisk/Test/ReplayRetryTest.cls` - the two new test methods and the `StopSample` helper they share

## Decisions Made

None on business rules. The stop-hour sample both tests send is built by one class method, `StopSample`, instead of being written twice.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- UAT gap G-04-8 has both of its cases covered. Gap G-04-2 remains for plans 04-09 to 04-13.
- LOT-03 is also declared by sibling plans that have no summary yet, so `requirements.ready-ids` reports it as blocked and this plan did not mark it again.

## Self-Check: PASSED

- FOUND: src/BasketRisk/TestSupport/StepErrorProbe.cls
- FOUND: src/BasketRisk/TestSupport/MarkErrorProbe.cls
- FOUND: src/BasketRisk/Test/ReplayRetryTest.cls
- FOUND: 907c2ec
- FOUND: df31938

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
