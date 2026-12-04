---
phase: 04-lot-api
plan: 12
subsystem: api
tags: [iris, objectscript, rest, lot-api, humidity-board, unittest, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-09 answer key with humidityBoard; 04-10 BasketRisk.Humidity.BoardState; 04-11 restarted hosts with a complete persisted board (VERIFIED-BOARD-RESTART=1)"
provides:
  - "GET /lots/next and GET /baskets/{id}/packable carry humidityBoard {complete, lastHour} right after expiryWindowDays, read from the persisted board on every request"
  - "The packable summary ends with the D-40 warning when the board is incomplete"
  - "Stock.Context board outputs, Stock.ValidBoard, Stock.BoardObject and the @@LOT-BOARD line of Stock.PrintContext"
  - "Service and REST reply signatures take boardComplete and boardHour right after uidPrefix"
affects: [04-13, check_lots, README, lot-api, briefing]

# Actuals (#2632)
actuals:
  tokens: 11634
  tasks: 2
  commits: 2
plan_head_before: 75d46ddf61288ae768198b31a06e449005a45e47
plan_head_after: 73711f8e0b4edb00b023777bc131c76b59153c76

tech-stack:
  added: []
  patterns:
    - "The caller of a lot service names the board, like today, window and issue prefix; only Stock.Context reads the running production"

key-files:
  created: []
  modified:
    - src/BasketRisk/Lot/Stock.cls
    - src/BasketRisk/Lot/Next.cls
    - src/BasketRisk/Lot/Packable.cls
    - src/BasketRisk/API/Lots.cls
    - src/BasketRisk/Test/LotServiceTest.cls
    - src/BasketRisk/Test/LotApiTest.cls
    - src/BasketRisk/Test/LotRuleTest.cls

key-decisions:
  - "04-12: both lot answers carry humidityBoard read per request from BasketRisk.Humidity.BoardState and the packable summary warns when it is incomplete (D-38 to D-41); an invalid board or a failed board read is a 500; the running board answers equal key cases 1 and 8"

patterns-established:
  - "Lot tests pass the key's board of the state their issue prefix reproduces, never the board of the running production"

requirements-completed: [LOT-01, LOT-02, LOT-03, LOT-04]

coverage:
  - id: D1
    description: "Both endpoints of the running production answer humidityBoard from the persisted complete board and equal key cases 1 and 8"
    requirement: LOT-02
    verification:
      - kind: e2e
        ref: "plan 04-12 task 1 verify: REST GET /lots/next?item=PART001 and /baskets/PROD002/packable against data/lot-expected.json cases 1 and 8 (prints 4)"
        status: pass
      - kind: integration
        ref: "scripts/iris.sh 'do ##class(BasketRisk.Lot.Stock).PrintContext()' prints @@LOT-BOARD complete=1 lastHour=2026-11-26T17:00"
        status: pass
    human_judgment: false
  - id: D2
    description: "An incomplete or never evaluated board is shown in both answers and the packable summary warns, with and without a held part; lots and counts do not change"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "BasketRisk.Test.LotServiceTest#TestIncompleteBoard"
        status: pass
      - kind: integration
        ref: "BasketRisk.Test.LotServiceTest#TestNeverEvaluatedBoard"
        status: pass
      - kind: unit
        ref: "BasketRisk.Test.LotRuleTest#TestSummaryWarning"
        status: pass
    human_judgment: false
  - id: D3
    description: "An invalid board value is an internal error in both services and a fixed 500 body in both replies"
    requirement: LOT-04
    verification:
      - kind: integration
        ref: "BasketRisk.Test.LotServiceTest#TestBadBoard"
        status: pass
    human_judgment: false
  - id: D4
    description: "A failed BoardState read makes Stock.Context fail with empty outputs, so the REST layer answers 500 (D-41 (8))"
    requirement: LOT-04
    verification: []
    human_judgment: true
    rationale: "No test forces BoardState.Read to fail on the running instance; the path is verified by reading Stock.Context and API.Lots only"
  - id: D5
    description: "The full IRIS suite passes with the new signatures and the regenerated key, and the running board is still state A afterwards"
    requirement: LOT-01
    verification:
      - kind: integration
        ref: "bash scripts/run_tests.sh (16 classes, 159 test methods passed, All PASSED)"
        status: pass
    human_judgment: false

duration: 5min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 12: Humidity Board in the Lot Answers Summary

**Both lot endpoints now answer `humidityBoard {complete, lastHour}` from the persisted board of the humidity Service, and the packable sentence tells Sam to check again before shipping when the board is incomplete.**

## Performance

- **Duration:** about 5 min
- **Started:** about 2026-12-04T00:21Z (the start time was recorded at 00:23:19Z, after the Task 1 edits)
- **Completed:** 2026-12-04T00:26Z
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments

- `GET /lots/next` and `GET /baskets/{id}/packable` carry `humidityBoard` right after `expiryWindowDays` (D-38, D-39). The board changes no lot and no count.
- The packable `summary` ends with ` (humidity board incomplete: check again before shipping)` when the board is incomplete (D-40); with a complete board the sentence is unchanged.
- A board never evaluated answers `complete: false`, `lastHour: null`. An invalid board value or a failed board read is a 500, never an answer (D-41 (8)).
- The rule stays in `BasketRisk.Lot`; `BasketRisk.API.Lots` only passes the board of `Stock.Context` to the replies (LOT-04).

## Verification

REST gate (task 1, run again after the task commit and after task 2):

```
4
{"complete": true, "lastHour": "2026-11-26T17:00"} {"complete": true, "lastHour": "2026-11-26T17:00"}
PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared
```

Context of the running production (after the full suite):

```
@@LOT-CONTEXT today=2026-12-11 window=21 prefix=BasketRisk-humidity-
@@LOT-BOARD complete=1 lastHour=2026-11-26T17:00
@@LOT-HOLD DOCK critical
@@LOT-HOLD RECEIVING critical
@@LOT-HOLD STORAGE alert
```

Compile of `BasketRisk/Lot` and `BasketRisk/API`: `@@COMPILE-ERRORS=0` for both.

`bash scripts/run_tests.sh LotRuleTest LotServiceTest LotApiTest`: exit 0, the four new tests passed (count 4).

Full suite `bash scripts/run_tests.sh`: exit 0, 159 test methods passed.

```
    BasketRisk.Test.ImpactTest passed
    BasketRisk.Test.IssueTest passed
    BasketRisk.Test.LotApiTest passed
    BasketRisk.Test.LotRuleTest passed
    BasketRisk.Test.LotServiceTest passed
    BasketRisk.Test.LotZoneTest passed
    BasketRisk.Test.MissingReadingTest passed
    BasketRisk.Test.PipelineTest passed
    BasketRisk.Test.ProductionTest passed
    BasketRisk.Test.ReplayRetryTest passed
    BasketRisk.Test.RiskTest passed
    BasketRisk.Test.RuleTest passed
    BasketRisk.Test.ServiceTest passed
    BasketRisk.Test.WeatherTest passed
    BasketRisk.Test.ZoneDataTest passed
    BasketRisk.Test.ZoneTest passed
  BasketRisk/Test passed
All PASSED
```

Acceptance greps: all five of task 1 and both of task 2 printed the expected values.

Tracer gate: interactive run, `end-of-phase`, automated-only verify. The verify was run again after the task 1 commit, passed (4 and 1), and execution continued to task 2.

## Task Commits

1. **Task 1: Tracer: both endpoints answer humidityBoard and the packable summary warns** - `6eb2b74` (feat)
2. **Task 2: Lot tests cover the board state and the summary warning** - `73711f8` (test)

**Plan metadata:** the docs commit that adds this file.

## Files Created/Modified

- `src/BasketRisk/Lot/Stock.cls` - `SERVICE` parameter; `Context` returns the board; `ValidBoard`, `BoardObject`; `PrintContext` prints `@@LOT-BOARD`
- `src/BasketRisk/Lot/Next.cls` - board arguments, validation and `humidityBoard` in the answer
- `src/BasketRisk/Lot/Packable.cls` - the same, plus the warning in `Summary`
- `src/BasketRisk/API/Lots.cls` - passes the board of `Stock.Context` to `NextReply` and `PackableReply`
- `src/BasketRisk/Test/LotServiceTest.cls` - board per key state; `TestIncompleteBoard`, `TestNeverEvaluatedBoard`, `TestBadBoard`; board check in `TestContext`
- `src/BasketRisk/Test/LotApiTest.cls` - replies get the key's state A board
- `src/BasketRisk/Test/LotRuleTest.cls` - `TestSummaryWarning`; existing sentences with a complete board

## Decisions Made

None beyond D-38 to D-41. No threshold, setting or business rule was added.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- Task 2 is marked `tdd="true"`, but the tracer (task 1) had already delivered the implementation, as the plan orders it. There was therefore no RED run and the new tests passed on their first run. The commit order is `feat` then `test`.
- Between `6eb2b74` and `73711f8` the three lot test classes still used the old signatures; the plan fixes them in task 2.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 04-13: `check_lots.sh` must pass the two new `Next.Print` / `Packable.Print` arguments and compare `@@LOT-BOARD`; it was not run here because it still uses the old signatures. README rule and the WR-01 disposition are also 04-13.
- On the running production only the complete board was observed. The incomplete and never evaluated cases are proven by tests that pass the board as an argument; no host was restarted, enabled or disabled and no production setting was changed.

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*

## Self-Check: PASSED

All seven modified files and this file exist; commits 6eb2b74 and 73711f8 are on the branch.
