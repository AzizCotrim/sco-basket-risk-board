---
phase: 04-lot-api
plan: 19
subsystem: api
tags: [objectscript, iris, interoperability, unittest, humidity-board, live-mode, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-14 live completeness rule, live seams and live cycle tests; 04-15 not-evaluated answers as failed sends and owed board saves"
provides:
  - "Service.UnevaluatedLiveHour: a live hour lost or not evaluated, followed by a later hour, restarts the answered-sample count (D-43 (9))"
  - "Service.LastSentLiveHour and ClassMethod HourAfter: a live sample that skips one or more hours restarts the count (D-44)"
  - "Service class header that states the board rules of D-41 to D-44 once (review IN-08)"
  - "Four live cycle tests in ReplayRetryTest and ServiceTest.TestHourAfter"
affects: [04-17, 04-18, lot-api]

# Actuals (#2632)
actuals:
  tokens: 5015
  tasks: 3
  commits: 5
plan_head_before: 190cdaef723afc8b1d6ccb420d7ea8bc4b72eb62
plan_head_after: ba618b75468a4ced687b561c8c12654e1208cfc8

tech-stack:
  added: []
  patterns:
    - "A passed-over live hour is detected right before the next live send, from two in-memory properties, so a failed fetch by itself touches nothing"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Test/ReplayRetryTest.cls
    - src/BasketRisk/Test/ServiceTest.cls

key-decisions:
  - "No new business rule: D-43 (9) and D-44 were applied as written; no setting, threshold, duration, poll interval or CallInterval was added or changed"
  - "Executor choice, not an author rule: the Service header states the incomplete save after a failed send or a not-evaluated answer only in its board paragraph, so each rule appears once"
  - "No host was restarted, enabled or disabled; the restart is the author's decision in 04-17"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "In live mode a lost or not-evaluated hour followed by a later hour restarts the count, so a complete board reads incomplete until ConsecutiveHours new answered samples; an answered retry of the same hour counts as before"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveLostHourRestartsTheCount"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveNotEvaluatedHourRestartsTheCount"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLivePendingAndLostSend"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveNotEvaluatedResetIsSentAgain"
        status: pass
    human_judgment: false
  - id: D2
    description: "In live mode a sample that skips one or more hours after the previous sample sent restarts the count; while fetches fail the count and the board stay as they were"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveFailedFetchHourRestartsTheCount"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveUnpolledHourRestartsTheCount"
        status: pass
      - kind: unit
        ref: "BasketRisk.Test.ServiceTest#TestHourAfter"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveFailedFetchChangesNothing"
        status: pass
    human_judgment: false
  - id: D3
    description: "The Service header states the board rules of D-41 to D-44 once, without the IN-08 contradiction"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "acceptance greps of Task 3 (old sentence 0; D-43 (5), (6), (9) and D-44 present in the class header; SETTINGS line unchanged)"
        status: pass
    human_judgment: true
    rationale: "The greps prove the citations and that the old sentence is gone; whether the prose states each rule correctly and once needs a reader"
  - id: D4
    description: "The whole tree compiles and the humidity tests that drive the Service or the Process pass"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "bash scripts/compile.sh (@@COMPILE-ERRORS=0)"
        status: pass
      - kind: integration
        ref: "bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest (All PASSED, 42 methods)"
        status: pass
    human_judgment: false

# Metrics
duration: 3min
completed: 2026-12-04
status: complete
---

# Phase 4 Plan 19: Passed-over Live Hours Restart the Count Summary

**In live mode the count of answered samples now restarts from zero when an hour is passed over, either lost or not evaluated before a later hour (D-43 (9)) or skipped because nothing was sent in it (D-44), and the Service header states the board rules once (IN-08)**

## Performance

- **Duration:** about 3 min
- **Started:** 2026-12-05T01:08:19Z
- **Completed:** 2026-12-05T01:11:07Z
- **Tasks:** 3
- **Files modified:** 3

## Accomplishments

- D-43 (9): `UnevaluatedLiveHour` keeps the latest live hour whose send failed or whose answer said a zone was not evaluated; sending a later hour restarts the count. An answered retry of the same hour keeps its count.
- D-44: `LastSentLiveHour` and the pure `HourAfter` detect a live sample that skips one or more hours; the count restarts before that sample is sent. A failed fetch, a repeated poll and a Reset sample waiting for its board save send nothing and change neither.
- Review IN-08: the class header was rewritten; the sentence saying a failed send changes nothing is gone.

## Test results

Compile of the whole tree (`bash scripts/compile.sh`), run after the last change of the Service: `@@COMPILE-ERRORS=0`. It finished at **2026-12-05T01:10:46Z**, the last compile of humidity host code (04-17 reads this time).

`bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` exited 0 with `All PASSED`, including every test of 04-10, 04-14 and 04-15. The five new methods:

```
TestLiveFailedFetchHourRestartsTheCount passed
TestLiveLostHourRestartsTheCount passed
TestLiveNotEvaluatedHourRestartsTheCount passed
TestLiveUnpolledHourRestartsTheCount passed
TestHourAfter passed
```

Failing runs before the fixes (judged by reading the output; `workflow.tdd_mode` is not set):

- Task 1: the committed tests first failed with `<PROPERTY DOES NOT EXIST>`. With only the property declared (uncommitted), both failed on the behavior assertions (count not restarted, board complete too early).
- Task 2: the committed tests first failed with `<PROPERTY DOES NOT EXIST>`, `<METHOD DOES NOT EXIST>` and, for the unpolled hour, the count assertion. With `HourAfter` and the property but no comparison (uncommitted), both live tests failed on the behavior assertions and `TestHourAfter` passed.

The tracer verify of Task 1 was run again after its fix commit and passed (4), then Task 2 started. Every acceptance grep of the three tasks printed the expected value, including the unchanged `SETTINGS` line of the Service. The diff of Task 3 has no changed line outside `///` comments.

## Task Commits

1. **Task 1: Tracer: a live hour lost or not evaluated, followed by a later hour, restarts the count** - `44e5c06` (test), `9c71753` (fix)
2. **Task 2: A live sample that skips one or more hours restarts the count** - `c18eaad` (test), `c34e36f` (fix)
3. **Task 3: Service header states the board rules once; whole compile and humidity regression** - `ba618b7` (docs)

## Files Created/Modified

- `src/BasketRisk/Humidity/Service.cls` - `UnevaluatedLiveHour`, `LastSentLiveHour`, `HourAfter`, the count restart before a live send, header and doc comments.
- `src/BasketRisk/Test/ReplayRetryTest.cls` - fifth hour in `LIVEHOURS`, `TwoAnsweredHours` helper, four live tests that pass over an hour.
- `src/BasketRisk/Test/ServiceTest.cls` - `TestHourAfter`.

## Decisions Made

None beyond the plan, apart from the header wording choice listed in the frontmatter.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## Observation for the verifier (read from the code, not run)

The board row is saved after the answer, as before this plan. In the D-44 case (no failure before the skipping sample) the row therefore keeps its previous value, possibly complete, while that sample is in flight (at most `SYNCTIMEOUT`), and turns incomplete with the answer or with the failed send. D-44 says the rule acts at the next sample sent; nothing was changed for this.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **The running hosts still run the old code until the restart of 04-17.** No host was restarted, enabled or disabled, and no setting was changed. The new classes are compiled in namespace `SC`; which compiled code the already running jobs hold was not measured.
- `04-NOTES.md` was not edited: this plan asks for no entry, and the `PRE-RESTART-JOB` lines belong to Task 2 of 04-17, after the author's reply.
- After the tests, read only: `Production.Report()` showed `@@COMPLETE 1` and `@@OTHER 0`, `Status()` showed `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0` and `CallInterval=2`, the board row of `BasketRisk.Humidity.Service` read `1 2026-11-26T17:00`, no TESTZONE state row and no probe board row were left, and the Event Log had no new row from the three BasketRisk hosts since the start of this plan.
- README, OpenAPI text, evidence and review dispositions are 04-18.

## Self-Check: PASSED

The three modified source files and this summary exist, and commits `44e5c06`, `9c71753`, `c18eaad`, `c34e36f` and `ba618b7` are ancestors of HEAD.

---
*Phase: 04-lot-api*
*Completed: 2026-12-04*
