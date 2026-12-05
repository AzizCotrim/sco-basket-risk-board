---
phase: 04-lot-api
plan: 14
subsystem: api
tags: [objectscript, iris, interoperability, unittest, humidity-board, live-mode, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-02 Pending answer; 04-10 BasketRisk.Humidity.BoardState, Service board writes and RetryServiceProbe"
provides:
  - "SampleResponse.HoursNeeded: the Process answers its ConsecutiveHours on every sample"
  - "Service.SamplesSinceReset and CompleteAfter(mode, pending, evaluated, needed): a live board is complete only after at least ConsecutiveHours answered samples since the last start, with nothing pending (D-42)"
  - "Service seams WeatherMode, LiveHour and FetchWeather; RetryServiceProbe ForcedMode, ForcedHour and FetchFails"
  - "Five live mode Service cycle tests in ReplayRetryTest and new CompleteAfter cases in ServiceTest"
affects: [04-15, 04-17, 04-18, 04-19, lot-api]

# Actuals (#2632)
actuals:
  tokens: 6879
  tasks: 2
  commits: 2
plan_head_before: 9175e355cf9ce2e3599b4e5ca58ed3d58849bbc0
plan_head_after: bfaa1097e908e512433977105b526248f2254fb3

tech-stack:
  added: []
  patterns:
    - "A setting another host needs travels on the answer (HoursNeeded) instead of being duplicated as a second setting"
    - "Live mode is tested with a real Service cycle through method seams (mode, hour, weather fetch) on the recorded weather"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/SampleResponse.cls
    - src/BasketRisk/Humidity/Process.cls
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/TestSupport/RetryServiceProbe.cls
    - src/BasketRisk/Test/ReplayRetryTest.cls
    - src/BasketRisk/Test/ServiceTest.cls

key-decisions:
  - "No new business rule: D-42 and D-43 (1), (2) and (4) were applied as written; no setting, threshold, duration or poll interval was added or changed, ConsecutiveHours is only read"
  - "The running hosts were not restarted, enabled or disabled; the restart on the new humidity code is the author's decision in 04-17"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "In live mode the first answered sample after a start saves the board incomplete although nothing is pending; the second answered sample with nothing pending saves it complete"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveFirstSampleAfterStart"
        status: pass
    human_judgment: false
  - id: D2
    description: "Live Service cycles: a refused action counts and keeps the board incomplete; a lost send, a repeated hour and a failed fetch change neither count nor last hour; a restart starts the count again"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLivePendingAndLostSend"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveRepeatedHourCountsOnce"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveFailedFetchChangesNothing"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.ReplayRetryTest#TestLiveRestartStartsTheCountAgain"
        status: pass
    human_judgment: false
  - id: D3
    description: "CompleteAfter is 1 only for live mode, nothing pending, a needed number above 0 and at least that many answered samples; replay is never complete after a sample"
    requirement: LOT-03
    verification:
      - kind: unit
        ref: "BasketRisk.Test.ServiceTest#TestCompleteAfter"
        status: pass
    human_judgment: false

# Metrics
duration: 5min
completed: 2026-12-04
status: complete
---

# Phase 4 Plan 14: Live Humidity Board Needs ConsecutiveHours Samples Summary

**A live humidity board is now saved complete only after at least ConsecutiveHours answered samples since the last start with nothing pending (D-42), proven by live mode Service cycle tests run through new mode, hour and weather fetch seams**

## Performance

- **Duration:** about 5 min
- **Started:** 2026-12-05T00:53:24Z
- **Completed:** 2026-12-05T00:57:17Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Review CR-01 (UAT gap G-04-9) is fixed in code: the first live sample after a start saves the board incomplete.
- The Process answers its `ConsecutiveHours` as `SampleResponse.HoursNeeded`; the Service counts answered samples in `SamplesSinceReset`, the Reset sample being the first one, and the resend of the stop hour not counting.
- UAT gap G-04-10 (review IN-09): the live write point is exercised by real Service cycles on the recorded weather, with the board read back from `BoardState` after each step.

## Test results

Compile of the whole tree (`bash scripts/compile.sh`): `@@COMPILE-ERRORS=0`.

`bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` exited 0 with `All PASSED`. The six methods of this plan:

```
TestLiveFailedFetchChangesNothing passed
TestLiveFirstSampleAfterStart passed
TestLivePendingAndLostSend passed
TestLiveRepeatedHourCountsOnce passed
TestLiveRestartStartsTheCountAgain passed
TestCompleteAfter passed
```

TDD note for Task 2: the new tests and `FetchFails` were run before the `FetchWeather` seam existed. Only `TestLiveFailedFetchChangesNothing` failed (4 assertions: a send happened, the count and last hour moved, no fetch error logged). The other new tests passed on that first run because Task 1 had already implemented the rule. The RED state was not committed separately; the plan prescribes one commit for the task.

The tracer verify of Task 1 was run again after its commit and passed, then Task 2 started.

Every acceptance grep of both tasks printed the expected value, including the unchanged `SETTINGS` lines of the Service and the Process.

## Task Commits

1. **Task 1: Tracer: the live board counts answered samples since the reset** - `2d05a82` (fix)
2. **Task 2: Live cycle edge tests, FetchWeather seam and CompleteAfter cases** - `bfaa109` (test)

## Files Created/Modified

- `src/BasketRisk/Humidity/SampleResponse.cls` - `HoursNeeded` on the Process answer.
- `src/BasketRisk/Humidity/Process.cls` - `OnRequest` sets `HoursNeeded` from `ConsecutiveHours`.
- `src/BasketRisk/Humidity/Service.cls` - `SamplesSinceReset`, `CompleteAfter(mode, pending, evaluated, needed)`, `SendSample` hands back `needed`, seams `WeatherMode`, `LiveHour`, `FetchWeather`, header clause for D-42.
- `src/BasketRisk/TestSupport/RetryServiceProbe.cls` - `ForcedMode`, `ForcedHour`, `FetchFails` and the three seam overrides.
- `src/BasketRisk/Test/ReplayRetryTest.cls` - `LIVEHOURS`, `LiveAt`, `LiveProbe`, `LiveCycle` and five live tests.
- `src/BasketRisk/Test/ServiceTest.cls` - `TestCompleteAfter` with the new signature and cases.

## Decisions Made

None beyond the plan: D-42 and D-43 (1), (2) and (4) applied as written.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **The running hosts still run the old Service until 04-17.** No host was restarted, enabled or disabled. The new classes are compiled in namespace `SC`; the running replay is complete, and after the full compile and the tests `Production.Report()` showed `@@COMPLETE 1`, the persisted board of `BasketRisk.Humidity.Service` read complete at 2026-11-26T17:00, and the Event Log had no row from the three BasketRisk hosts in the preceding 20 minutes.
- Not yet covered, by design: an answer with a zone that could not be evaluated still counts as a sample until 04-15 adds `NotEvaluated`; a live hour that is passed over does not restart the count until 04-19 (D-43 (9), D-44).
- The README rule and the OpenAPI description of the live board are updated in 04-18.

## Self-Check: PASSED

The six modified files exist, and commits `2d05a82` and `bfaa109` are ancestors of HEAD.

---
*Phase: 04-lot-api*
*Completed: 2026-12-04*
