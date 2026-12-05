---
phase: 04-lot-api
plan: 15
subsystem: api
tags: [objectscript, iris, interoperability, unittest, humidity-board, replay, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-02 Pending answer; 04-10 BoardState and Service board writes; 04-14 live completeness rule, live seams and live cycle tests"
provides:
  - "SampleResponse.NotEvaluated: the Process says when a zone's Step failed"
  - "Service.SendSample treats a not-evaluated answer as a failed send (D-43 (5), review WR-05)"
  - "Service.SaveBoard, PayBoard, BoardOwed, OwedHour, OwedComplete: an unsaved board value is saved again at the start of every cycle (D-43 (6), review WR-04)"
  - "Probe seams ProcessClass and EvaluatedFails; four new ReplayRetryTest methods"
affects: [04-17, 04-18, 04-19, lot-api]

# Actuals (#2632)
actuals:
  tokens: 2985
  tasks: 3
  commits: 3
plan_head_before: d78fe871ba2481ab105495aedf6a46de06eff4be
plan_head_after: 70f65c27b5a62ed9583e5f3357e4de9e6b3098f7

tech-stack:
  added: []
  patterns:
    - "An answer that is not usable is turned into an error status in SendSample, so every caller reuses its failed-send path"
    - "Every board write of the Service goes through SaveBoard, which keeps the unsaved value for the next cycle"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/SampleResponse.cls
    - src/BasketRisk/Humidity/Process.cls
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/TestSupport/RetryServiceProbe.cls
    - src/BasketRisk/Test/ReplayRetryTest.cls

key-decisions:
  - "No new business rule: D-43 (5) and (6) were applied as written; no setting, threshold, duration, poll interval or CallInterval was added or changed"
  - "Executor choice, not an author rule: for a not-evaluated answer SendSample hands back needed as \"\", like any answer that cannot be used"
  - "No host was restarted, enabled or disabled; the restart is the author's decision in 04-17"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "A replay hour whose Step failed is sent again; in the review's WR-05 example the zone opens at the stop hour before the board turns complete"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLostStepHourIsSentAgain"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestStepErrorAnswersPending"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestMarkAppliedErrorAnswersPending"
        status: pass
    human_judgment: false
  - id: D2
    description: "A live sample carrying Reset with a zone not evaluated is not counted, keeps the reset pending and is sent again with Reset"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveNotEvaluatedResetIsSentAgain"
        status: pass
    human_judgment: false
  - id: D3
    description: "A completion save that fails is saved again at the next cycle although the replay is done; a live incomplete save that fails is saved at the next cycle although its fetch fails"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestFailedCompletionSaveIsRetried"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestFailedLiveSaveIsRetried"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestResetWaitsForTheBoard"
        status: pass
    human_judgment: false
  - id: D4
    description: "The whole tree compiles and the humidity tests that drive the Service or the Process pass"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "bash scripts/compile.sh (@@COMPILE-ERRORS=0)"
        status: pass
      - kind: integration
        ref: "bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest (All PASSED)"
        status: pass
    human_judgment: false

# Metrics
duration: 4min
completed: 2026-12-04
status: complete
---

# Phase 4 Plan 15: Lost Step Hours and Unsaved Board Values Summary

**A humidity sample in which a zone's Step failed is now handled as a failed send and its hour is sent again, and a board value that could not be saved is saved again at the start of every cycle until a save succeeds (review WR-05 and WR-04, D-43 (5) and (6))**

## Performance

- **Duration:** about 4 min
- **Started:** 2026-12-05T01:02:21Z
- **Completed:** 2026-12-05T01:05:56Z
- **Tasks:** 3
- **Files modified:** 5

## Accomplishments

- WR-05: `SampleResponse.NotEvaluated` is set in the Step error branch of the Process; `SendSample` turns such an answer into an error status, so the board is saved incomplete and nothing is counted or moved. An evaluated action that was not applied keeps D-31.
- WR-04: every board write of the Service goes through `SaveBoard`; `PayBoard` saves an owed value first in every cycle, before the replay-done and live-poll early returns. Only the Reset sample still waits for its save (D-41 (4)).
- Four new test methods run real Service cycles on the recorded weather.

## Test results

Compile of the whole tree (`bash scripts/compile.sh`): `@@COMPILE-ERRORS=0`.

`bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` exited 0 with `All PASSED`, including every test of 04-10 and 04-14. The four new methods:

```
TestFailedCompletionSaveIsRetried passed
TestFailedLiveSaveIsRetried passed
TestLiveNotEvaluatedResetIsSentAgain passed
TestLostStepHourIsSentAgain passed
```

Failing runs before the fixes (judged by reading the assertions; the plan prescribes one commit per task and `workflow.tdd_mode` is not set, so no separate RED commit exists):

- Task 1, with the seam, the property and the tests but no behavior: `TestLostStepHourIsSentAgain` and `TestStepErrorAnswersPending` failed on the planned assertions (cursor moved, nothing logged as a failed send, zone not opened, answer without NotEvaluated).
- Task 2, with the properties, the seam and the tests but no SaveBoard or PayBoard: `TestFailedCompletionSaveIsRetried` and `TestFailedLiveSaveIsRetried` failed (value not owed, not saved at the next cycle).
- Task 3 tests behavior built in Task 1, so it passed on its first run. To check that it can fail, the `NotEvaluated` branch of `SendSample` was disabled temporarily and compiled: `TestLiveNotEvaluatedResetIsSentAgain` and `TestLostStepHourIsSentAgain` failed. The file was restored from HEAD and the whole tree compiled again before the regression run.

The tracer verify of Task 1 was run again after its commit and passed, then Task 2 started. Every acceptance grep of the three tasks printed the expected value, including the unchanged `SETTINGS` lines of the Service and the Process.

## Task Commits

1. **Task 1: Tracer: a zone not evaluated makes the Service send the hour again** - `3f404be` (fix)
2. **Task 2: A board value that could not be saved is saved again each cycle** - `a891080` (fix)
3. **Task 3: A live sample with a zone not evaluated is sent again and not counted** - `70f65c2` (test)

## Files Created/Modified

- `src/BasketRisk/Humidity/SampleResponse.cls` - `NotEvaluated` on the Process answer.
- `src/BasketRisk/Humidity/Process.cls` - the Step error branch sets `NotEvaluated`; header sentence.
- `src/BasketRisk/Humidity/Service.cls` - not-evaluated answers as failed sends; `BoardOwed`, `OwedHour`, `OwedComplete`, `SaveBoard`, `PayBoard`.
- `src/BasketRisk/TestSupport/RetryServiceProbe.cls` - `ProcessClass` and `EvaluatedFails` seams.
- `src/BasketRisk/Test/ReplayRetryTest.cls` - four new methods and two `NotEvaluated` assertions.

## Decisions Made

None beyond the plan, apart from the executor choice on `needed` listed in the frontmatter.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## Observation for the verifier (read from the code, not run)

A newer owed value replaces the older one, as D-43 (6) says. If an owed evaluated save (hour H) is followed, before it succeeds, by a failed send, the newer not-complete value keeps the stored hour, so H is never written: the row ends incomplete with the earlier `lastHour`. This needs intermittent save failures. The completeness flag stays on the safe side; only `lastHour` can lag behind D-41 (2). Nothing was changed for it.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **The running hosts still run the old code until the restart of 04-17.** No host was restarted, enabled or disabled, and no setting was changed. The new classes are compiled in namespace `SC`; which compiled code the already running jobs hold was not measured.
- After the tests, `Production.Report()` showed `@@COMPLETE 1` with the replay stopped at 2026-11-26T17:00, the board row of `BasketRisk.Humidity.Service` read complete at that hour, no TESTZONE state row was left, and the Event Log had no row from the three BasketRisk hosts in the preceding 30 minutes.
- Still open by design: a live hour that is passed over does not restart the sample count, and the Service header still says a failed send changes nothing (IN-08); both are plan 04-19. README, OpenAPI text, evidence and review dispositions are 04-18.

## Self-Check: PASSED

The summary and the five modified source files exist, and commits `3f404be`, `a891080` and `70f65c2` are ancestors of HEAD.

---
*Phase: 04-lot-api*
*Completed: 2026-12-04*
