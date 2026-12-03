---
phase: 04-lot-api
plan: 02
subsystem: humidity
tags: [iris, objectscript, interoperability, retry, unittest, review-fix]

# Dependency graph
requires:
  - phase: 02-humidity-pipeline
    provides: Humidity Service and Process, Rule.Action, ZoneState, MarkApplied, finite sync timeouts
  - phase: 03-zones-and-impact
    provides: default ReplayUntil 2026-11-26T17:00 (the hour STORAGE opens), review finding WR-01
  - phase: 04-lot-api
    provides: "04-01: ZoneInputs link preflight in the Process"
provides:
  - "BasketRisk.Humidity.SampleResponse (Pending): the Process says whether a sample left an action unapplied (D-31)"
  - "Process.Step re-emits only the unapplied action for a repeat of the last hour, built by PendingRequest from the saved state"
  - "Service.Pending and Service.SendSample: the last replay hour is resent once per cycle until applied, and only then is the replay complete"
  - "Test doubles RetryProcessProbe and RetryServiceProbe (TESTZONE only, scripted answers)"
affects: [04-03, lot-api, humidity-pipeline, demo-board]

actuals:
  tokens: 9713
  tasks: 2
  commits: 4
plan_head_before: 1c6cc4066ea9c293c2359c64356ff070d2c4b20b
plan_head_after: 2d5154c15a609def51a4ff4673f723b3488c171f

tech-stack:
  added: []
  patterns:
    - "A business process answers with a typed response flag so the service can decide whether it may stop"
    - "Process double: override ZoneInputs, ResetState and SendRequestSync, so real Step and Rule code runs against TESTZONE only"

key-files:
  created:
    - src/BasketRisk/Humidity/SampleResponse.cls
    - src/BasketRisk/TestSupport/RetryProcessProbe.cls
    - src/BasketRisk/TestSupport/RetryServiceProbe.cls
    - src/BasketRisk/Test/ReplayRetryTest.cls
  modified:
    - src/BasketRisk/Humidity/Process.cls
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Test/PipelineTest.cls
    - .planning/phases/03-zones-and-impact/03-REVIEW-DISPOSITION.md

key-decisions:
  - "Step and PendingRequest build the Issue.Request through one method, Process.NewRequest"
  - "Service treats an answer of a class other than SampleResponse as nothing pending, and any error or missing answer as pending (SendSample)"

patterns-established:
  - "The replay is complete only when the last answer was not pending"

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "The Process answers Pending 1 for a refused or unanswered action, and a repeat of the last hour re-emits only that action from the saved state without changing any saved field"
    requirement: LOT-03
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/PipelineTest.cls#TestRepeatedHourResendsUnapplied, TestPendingFlag, TestRepeatedHourIgnored"
        status: pass
    human_judgment: false
  - id: D2
    description: "With test doubles, a failed open at the stop hour is resent for that hour until applied, and only then is the replay complete; with nothing pending it completes as before"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "src/BasketRisk/Test/ReplayRetryTest.cls#TestLastHourFailureIsRetried, TestNoAnswerKeepsPending, TestLostResendKeepsPending, TestNothingPendingCompletes"
        status: pass
    human_judgment: false
  - id: D3
    description: "Before the last hour a failed action is still retried by the next hour, and the rest of the pipeline is unchanged"
    verification:
      - kind: integration
        ref: "bash scripts/run_tests.sh (13 classes, 119 methods, All PASSED)"
        status: pass
    human_judgment: false
  - id: D4
    description: "WR-01 recorded as fixed by 04-02 in 03-REVIEW-DISPOSITION.md (open: 12)"
    verification:
      - kind: other
        ref: "grep -Ec '^\\| WR-01 \\| warning \\| fixed \\|' .planning/phases/03-zones-and-impact/03-REVIEW-DISPOSITION.md prints 1"
        status: pass
    human_judgment: false

duration: 6min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 02: Retry of the Last Replay Hour Summary

**The humidity Process now reports unapplied actions with `SampleResponse.Pending`, re-emits them for a repeated hour, and the Service resends the stop hour until nothing is pending before it logs "replay complete" (WR-01, D-31)**

## Performance

- **Duration:** about 6 min
- **Started:** 2026-12-03T18:15:16Z
- **Completed:** 2026-12-03T18:21:00Z
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- `Process.OnRequest` answers `BasketRisk.Humidity.SampleResponse`; `Pending` is 1 after a zone `Step` error, a refused or unanswered Operation call, or a `MarkApplied` failure. The zone inputs and reset failures still return an error.
- `Process.Step` re-emits, for a repeat of the last hour only, the action still unapplied (`PendingRequest`), without saving anything. An earlier hour sends nothing.
- `Service` keeps `Pending`; at the end of the replay it resends index `Cursor-1` (Reset 0, cursor and last hour unchanged) and logs the unchanged completion line only once nothing is pending.
- WR-01 recorded as fixed; with WR-03 and WR-05 from 04-01 the three D-33 fixes are in the code.

## Task Commits

1. **Task 1 (tracer, TDD): unapplied action reported and re-emitted** - `0f66ea0` (test, RED), `a71c60f` (fix, GREEN)
2. **Task 2 (TDD): resend the last replay hour, record WR-01** - `da314dd` (test, RED), `2d5154c` (fix, GREEN)

**Plan metadata:** the `docs(04-02)` commit that adds this file.

## Verification Evidence

- Task 1 `PipelineTest RuleTest ZoneTest`: `BasketRisk.Test.PipelineTest passed`, `BasketRisk.Test.RuleTest passed`, `BasketRisk.Test.ZoneTest passed`, `BasketRisk/Test passed`, `All PASSED`; compile `@@COMPILE-ERRORS=0`.
- Tracer feedback gate (interactive, end-of-phase, automated verify only): compile and tests re-run passed, then expanded.
- Task 2 `ReplayRetryTest PipelineTest ServiceTest MissingReadingTest`: 20 methods passed, `BasketRisk/Test passed`, `All PASSED`; compile `@@COMPILE-ERRORS=0`.
- Full suite `bash scripts/run_tests.sh` (covers the plan verification list): 13 classes, 119 methods, `All PASSED`.
- Production report after the tests: `@@COMPLETE 1`, DOCK open severity 3, RECEIVING open severity 3, STORAGE open severity 2, `@@OTHER 0`. No TESTZONE row and no `BasketRisk-test` issue left.
- All task acceptance greps match their expected counts.

## TDD Record

IRIS `%UnitTest` output has no adapter in `tdd-red-evidence`, so RED was judged by reading the output; `workflow.tdd_mode` is false.

- **RED Task 1** (`0f66ea0`): run with a temporary, uncommitted `SampleResponse` that the Process returned without ever setting `Pending`. `TestRepeatedHourResendsUnapplied` failed on "the unapplied action is sent again" (dew 6 and 7); `TestPendingFlag` failed on the refused and unanswered calls being pending and on the second request. The other PipelineTest methods passed, the adjusted `TestRepeatedHourIgnored` among them.
- **RED Task 2** (`da314dd`): run with a temporary, uncommitted `Service.Pending` that was never set. `TestLastHourFailureIsRetried`, `TestNoAnswerKeepsPending` and `TestLostResendKeepsPending` failed on the pending flag, the resend and the early completion. `TestNothingPendingCompletes` passed at once: it is a regression proof, not a driver.
- **GREEN:** `a71c60f`, `2d5154c`. No refactor commit.

## Files Created/Modified

- `src/BasketRisk/Humidity/SampleResponse.cls` - answer of the Process to one sample, with `Pending`
- `src/BasketRisk/Humidity/Process.cls` - pending flag, same-hour re-emit, `PendingRequest`, `NewRequest`, class doc
- `src/BasketRisk/Humidity/Service.cls` - `Pending`, `SendSample`, resend at the end of the replay, class doc
- `src/BasketRisk/TestSupport/RetryProcessProbe.cls` - TESTZONE only, reset limited to TESTZONE, scripted Operation answers
- `src/BasketRisk/TestSupport/RetryServiceProbe.cls` - hands each sample to the Process probe; can lose a send
- `src/BasketRisk/Test/PipelineTest.cls` - `TestRepeatedHourIgnored` marks applied first; two new tests
- `src/BasketRisk/Test/ReplayRetryTest.cls` - end of replay: resend until applied, then complete
- `.planning/phases/03-zones-and-impact/03-REVIEW-DISPOSITION.md` - WR-01 fixed, `open: 12`

## Decisions Made

None by the author's domain: no threshold, soft list, zone factor or setting changed. Implementation choices are in `key-decisions`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing coverage of an error path] Test for a resend the Process never answers**
- **Found during:** Task 2
- **Issue:** the three planned methods do not reach the "resend failed" branch of the Service (a send timeout), which D-31 depends on.
- **Fix:** `RetryServiceProbe` accepts the scripted answer `lost` (no response) and `ReplayRetryTest.TestLostResendKeepsPending` checks the log line, the unchanged cursor, the kept `Pending` and the retry.
- **Files modified:** src/BasketRisk/TestSupport/RetryServiceProbe.cls, src/BasketRisk/Test/ReplayRetryTest.cls
- **Committed in:** `da314dd`

### Process Notes

- Each task has a `test(04-02)` RED commit before the `fix(04-02)` commit the plan names (TDD commit split, as in 04-01). Temporary stubs used for the RED runs were reverted before the test commits.
- `ReplayRetryTest` has its own `Snapshot` (every ZoneState row except TESTZONE, plus the humidity issues) instead of calling `MissingReadingTest.Snapshot()`: `run_tests.sh` loads only the named test classes.

**Total deviations:** 1 auto-fixed (Rule 2, test only).
**Impact on plan:** no scope change.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- The classes are compiled, but the running humidity hosts were not restarted and no production setting was changed. The running Service keeps its previous code until the restart in 04-03, which needs the author's approval, so the fix is proven by test doubles and not yet on the running production.
- By design (D-31, threat T-04-04), a failure that never clears keeps the replay open and resends once per CallInterval; it stays visible in the Event Log.
- 12 Phase 3 review findings stay open (WR-02 among them, deferred in 04-CONTEXT).

## Self-Check: PASSED

All eight created or modified files exist; commits `0f66ea0`, `a71c60f`, `da314dd` and `2d5154c` are ancestors of HEAD.

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
