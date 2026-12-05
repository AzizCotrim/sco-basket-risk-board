---
phase: 04-lot-api
plan: 16
subsystem: api
tags: [objectscript, iris, rest, unittest, humidity-board, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-10 BasketRisk.Humidity.BoardState; 04-12 humidityBoard in both lot answers, Stock.Context and Stock.ValidBoard"
provides:
  - "Stock.HoldsAndBoard: the holds, then the humidity board read again and combined with the first read (D-43 (7))"
  - "Optional boardSource on Lot.Next.Next, Lot.Packable.Packable, NextReply and PackableReply; both REST routes pass the humidity Service"
  - "Stock.PrintContext prints the board combined from both reads"
  - "TestBoardReadTwiceNext, TestBoardReadTwicePackable and TestBadSecondBoard in LotServiceTest"
affects: [04-17, 04-18, lot-api]

# Actuals (#2632)
actuals:
  tokens: 3984
  tasks: 2
  commits: 2
plan_head_before: 05adcd03eba338367580edf32dad0d94f0c2d995
plan_head_after: fcc48d6710f0044ff9d53e98c090e9e62a33d66b

tech-stack:
  added: []
  patterns:
    - "A state that another process may change during a request is read before and after the dependent read; the answer claims completeness only when both reads agree"
    - "An optional trailing boardSource argument keeps callers that give their own board unchanged"

key-files:
  created: []
  modified:
    - src/BasketRisk/Lot/Stock.cls
    - src/BasketRisk/Lot/Next.cls
    - src/BasketRisk/Lot/Packable.cls
    - src/BasketRisk/API/Lots.cls
    - src/BasketRisk/Test/LotServiceTest.cls

key-decisions:
  - "No new business rule: D-43 (7) was applied as written; no threshold, setting, KPI or answer key value was added or changed"
  - "No production host was restarted, enabled or disabled and no setting was changed; that stays the author's decision in 04-17"

patterns-established: []

requirements-completed: [LOT-03, LOT-04]

coverage:
  - id: D1
    description: "/lots/next reads the board again after the holds: complete only when both reads are complete with the same lastHour; a restart, a newer sample or a missing row give complete false with the lastHour of the second read and change nothing else"
    requirement: LOT-04
    verification:
      - kind: integration
        ref: "BasketRisk.Test.LotServiceTest#TestBoardReadTwiceNext"
        status: pass
    human_judgment: false
  - id: D2
    description: "packable reads the board again too: when the reads differ the summary ends with the D-40 warning and no lot, count or hold changes"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.LotServiceTest#TestBoardReadTwicePackable"
        status: pass
    human_judgment: false
  - id: D3
    description: "An invalid second read makes both services fail without kind or answer, and both replies are the fixed 500 body"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.LotServiceTest#TestBadSecondBoard"
        status: pass
    human_judgment: false
  - id: D4
    description: "Callers that give their own board keep it: the lot test classes pass and the 13 key cases hold through the service classes, REST and SQL on the running board"
    requirement: LOT-04
    verification:
      - kind: integration
        ref: "bash scripts/run_tests.sh LotServiceTest LotApiTest LotRuleTest"
        status: pass
      - kind: e2e
        ref: "bash scripts/check_lots.sh (CHECK-LOTS-OK cases=13)"
        status: pass
    human_judgment: false

duration: 3min
completed: 2026-12-04
status: complete
---

# Phase 4 Plan 16: Second humidity board read in the lot answers Summary

**Both lot endpoints now read the humidity board before and after the holds and answer `complete: true` only when both reads are complete with the same `lastHour` (review WR-03, D-43 (7)).**

## Performance

- **Duration:** about 3 min from the recorded start (taken after the context reading)
- **Started:** 2026-12-05T00:58:03Z
- **Completed:** 2026-12-05T01:00:34Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- `Stock.HoldsAndBoard` holds the rule in `BasketRisk.Lot`: holds first, then the board of the given source again. A failed or invalid second read returns an error and empty holds, which the REST layer answers with the fixed 500 body.
- The routes `/lots/next` and `/baskets/{id}/packable` only name the board source (`BasketRisk.Lot.Stock.SERVICE`), as `Context` already does.
- `PrintContext` prints the same combined board, so `check_lots.sh` checks against what the REST answers would show.
- Three tests cover agreement, a first read that was incomplete, a restart, a newer sample, a missing row and an invalid second read. They write their own board row (`BasketRisk.TestSupport.LotBoard`) inside transactions that are rolled back; 0 rows of it remain.

## Test results

`bash scripts/compile.sh BasketRisk/Lot` and `bash scripts/compile.sh BasketRisk/API`: `@@COMPILE-ERRORS=0`.

`bash scripts/run_tests.sh LotServiceTest LotApiTest LotRuleTest` exited 0 with `All PASSED`. The three new methods:

```
TestBadSecondBoard passed
TestBoardReadTwiceNext passed
TestBoardReadTwicePackable passed
```

`bash scripts/check_lots.sh`:

```
CHECK-LOTS-OK cases=13
```

`git diff --quiet 541eee1 -- data/lot-expected.json` exited 0: the answer key is unchanged. Every acceptance grep of both tasks printed the expected value. The tracer verify of Task 1 was run again after its commit and printed 1, then Task 2 started.

On the running API, after the last compile, both endpoints answered `humidityBoard` complete with `lastHour` 2026-11-26T17:00, and `PrintContext` printed `@@LOT-BOARD complete=1 lastHour=2026-11-26T17:00` with the holds DOCK critical, RECEIVING critical and STORAGE alert.

TDD note for Task 2: the tests were run before the behaviour existed, with only the unused `boardSource` argument added to `Packable` and `PackableReply` so that they would fail on assertions. `TestBadSecondBoard` failed on 4 packable assertions and `TestBoardReadTwicePackable` on 3 (summary of the reply, summary and board after a restart); every other method passed. The RED state was not committed separately; the plan prescribes one commit for the task.

## Task Commits

1. **Task 1: Tracer: /lots/next reads the board again after the holds** - `253d7f5` (fix)
2. **Task 2: Packable and the lot context read the board again** - `fcc48d6` (fix)

## Files Created/Modified

- `src/BasketRisk/Lot/Stock.cls` - `HoldsAndBoard`; `PrintContext` uses it.
- `src/BasketRisk/Lot/Next.cls` - optional `boardSource`; holds and board through `HoldsAndBoard`.
- `src/BasketRisk/Lot/Packable.cls` - same, so the body and the summary use the combined board.
- `src/BasketRisk/API/Lots.cls` - optional `boardSource` on `NextReply` and `PackableReply`; both routes pass the humidity Service.
- `src/BasketRisk/Test/LotServiceTest.cls` - `BOARDHOST`, three tests and their helpers `NextFrom`, `PackableFrom`, `AssertBoardOnly`.

## Decisions Made

None beyond the plan: D-43 (7) applied as written.

## Deviations from Plan

None - plan executed as written. `TestBoardReadTwiceNext` has one assertion more than the plan lists: a first read that was incomplete stays incomplete although the second read is complete (the "both reads" half of D-43 (7)).

## Issues Encountered

None.

## Limits of the proof

- The restart between the two reads is simulated: the test passes the first board as an argument and changes the test row before the call. The race itself was not reproduced on the running production.
- The 500 for a second read that fails (as opposed to one that is invalid) has no test of its own; it is the early return on the status of `BoardState.Read`.
- That the two routes pass the Service is shown by the source (acceptance grep). The REST step of `check_lots.sh` runs through the routes with an agreeing board only.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- The Lot and API classes are compiled in namespace `SC`, so the running REST API already uses the second read. They are not production hosts. The three BasketRisk hosts were not touched; their restart is the author's decision in 04-17.
- 04-15 (wave 2) and 04-19 (wave 3) are still to run. Gap G-04-9 is not closed by this plan alone: it is its WR-03 part.
- README, `docs/openapi.json`, evidence and the WR-03 review disposition are updated in 04-18.

## Self-Check: PASSED

The five modified files exist, and commits `253d7f5` and `fcc48d6` are ancestors of HEAD.

---
*Phase: 04-lot-api*
*Completed: 2026-12-04*
