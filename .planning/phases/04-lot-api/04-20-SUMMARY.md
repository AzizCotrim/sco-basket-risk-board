---
phase: 04-lot-api
plan: 20
subsystem: api
tags: [objectscript, iris, unittest, lot-api, zone-link, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-05 and 04-06 lot endpoints with Stock.ItemLots; 04-07 check_lots.sh and the 13 key cases"
provides:
  - "Stock.ItemLots refuses a lot that appears in more than one joined zone link row (review WR-02, D-45, D-46 (5))"
  - "LotServiceTest.TestDuplicateZoneLink and TestSecondZoneLink with rolled-back second link rows; helpers FirstLotOf and LinkRows"
affects: [04-23, 04-24, lot-api]

# Actuals (#2632)
actuals:
  tokens: 2636
  tasks: 2
  commits: 3
plan_head_before: 5cbc6faf94c9e1bdfe4efa0c5f3b8d867040a315
plan_head_after: 72fe783f714eb83422e9978a7a8500dd9d2840cf

tech-stack:
  added: []
  patterns:
    - "A join that can multiply rows is guarded in the row loop: a key seen twice is an untrustworthy input and fails the request"

key-files:
  created: []
  modified:
    - src/BasketRisk/Lot/Stock.cls
    - src/BasketRisk/Test/LotServiceTest.cls

key-decisions:
  - "No new business rule: D-45 as D-46 (5) reads it was applied as written; the humidity pipeline, thresholds, settings, the lot answer key, the oracle and check_lots.sh were not changed"
  - "No host was restarted, enabled or disabled; the REST API runs the new Stock class as soon as it is compiled"

patterns-established: []

requirements-completed: [LOT-01, LOT-02, LOT-03]

coverage:
  - id: D1
    description: "A lot with a second zone link row in the same zone makes next of its item and packable of a basket that uses it answer 500 with the internal body; after the rollback both answer 200"
    requirement: LOT-01
    verification:
      - kind: integration
        ref: "BasketRisk.Test.LotServiceTest#TestDuplicateZoneLink"
        status: pass
    human_judgment: false
  - id: D2
    description: "A soft lot linked to two different zones is refused by both endpoints, so the same units never count as good and as held"
    requirement: LOT-02
    verification:
      - kind: integration
        ref: "BasketRisk.Test.LotServiceTest#TestSecondZoneLink"
        status: pass
    human_judgment: false
  - id: D3
    description: "With one link row per lot nothing changes: a missing link still answers 503, the lot tests pass and the 13 key cases hold three ways on the running board"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "bash scripts/run_tests.sh LotServiceTest LotApiTest"
        status: pass
      - kind: e2e
        ref: "bash scripts/check_lots.sh (CHECK-LOTS-OK cases=13)"
        status: pass
    human_judgment: false

duration: 5min
completed: 2026-12-05
status: complete
---

# Phase 4 Plan 20: Refuse a duplicate lot zone link Summary

**Stock.ItemLots now fails on a lot with more than one zone link row, so `/lots/next` and `/baskets/{id}/packable` answer 500 instead of counting its stock twice, or as good and held at once (review WR-02, gap G-04-17).**

## Performance

- **Duration:** about 5 min
- **Started:** 2026-12-05T10:57:09Z
- **Completed:** 2026-12-05T11:02:00Z
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments

- `ItemLots` keeps the lot uids it has seen and returns `lot <uid> has more than one zone link: run scripts/setup_zones.sh` on the second joined row. Every lot with stock is checked, soft or not (D-46 (5)). No new error kind, so both endpoints answer `500` with `{"error":"internal","message":"internal error"}`.
- Two rolled-back tests: a second row in the same zone (PART016 lot) and a row to another zone (PART001 soft lot), each through `Next`, `NextReply`, `Packable` and `PackableReply`.
- On the clean running data nothing changes: `CHECK-LOTS-OK cases=13`.

## Task Commits

1. **Task 1 (tracer): second link row in the same zone**
   - `ff8fce7` test(04-20): a second zone link row of a lot is refused (WR-02)
   - `922a85f` fix(04-20): refuse a lot with more than one zone link (WR-02)
2. **Task 2: soft lot linked to a second, different zone**
   - `72fe783` test(04-20): a soft lot linked to two zones is refused (WR-02)

## Test Evidence

Red (test committed in `ff8fce7`, Stock unchanged): `TestDuplicateZoneLink failed`, with 10 failed assertions, among them:

```
AssertStatusNotOK:next fails with a second link row (failed)
AssertEquals:next: the HTTP status (failed)
AssertStatusNotOK:packable fails with a second link row (failed)
AssertEquals:packable: the HTTP status (failed)
```

Every other `LotServiceTest` method passed in that run.

Green (after `922a85f`): `TestDuplicateZoneLink passed`, `BasketRisk.Test.LotServiceTest passed`, `All PASSED`. The tracer verify printed 3, and printed 3 again when re-run after the commit (tracer feedback gate, end-of-phase mode, automated verify only).

Task 2: `TestSecondZoneLink` passed on its first run, on the Task 1 code (the check does not depend on the zone), so it has no red run of its own. `LotServiceTest` and `LotApiTest`: 32 methods passed, `All PASSED`; the plan's verify count printed 4.

`bash scripts/check_lots.sh`:

```
CHECK-LOTS-OK cases=13
```

Other checks:

- `git diff --quiet 68e94d1 -- data/lot-expected.json scripts/lot_oracle.py scripts/check_lots.sh` exits 0.
- After the tests `SC_Data.BasketRiskLotZone` has 120 rows, 120 distinct `lotId` and no row with a `BasketRisk-test` uid.
- Today's application error log in `SC` holds entries with the text `lot <uid> has more than one zone link: run scripts/setup_zones.sh`, written by the test replies (read from `^ERRORS`).

## Files Created/Modified

- `src/BasketRisk/Lot/Stock.cls` - the duplicate link check in the `ItemLots` row loop and its doc comment
- `src/BasketRisk/Test/LotServiceTest.cls` - `TestDuplicateZoneLink`, `TestSecondZoneLink`, `FirstLotOf`, `LinkRows`

## Decisions Made

None beyond the plan. D-45 and D-46 (5) were applied as written.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

The containers had started about 2 minutes before this plan began, and the humidity replay was still running (board `complete=0`). The lot tests must not run while the replay advances, so the test file was written first and no test ran until the board read `complete=1 lastHour=2026-11-26T17:00`. No setting or host was touched.

## Known Limitation

As the author decided in D-46 (5), the humidity pipeline is not changed: `Exposure.ExposedLots` still returns one element per joined link row and `Impact.Chain` sums the units over them, so a duplicate link row of a soft lot inflates its zone's humidity issue, and a lot linked to two zones appears in both issues, while the Lot API answers 500. 04-24 states this in the README and 04-NOTES.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- The REST API runs the new `Stock` class at once; no host restart is needed for this change.
- Ready for 04-21.

## Self-Check: PASSED

- FOUND: `src/BasketRisk/Lot/Stock.cls`, `src/BasketRisk/Test/LotServiceTest.cls`
- FOUND commits: `ff8fce7`, `922a85f`, `72fe783`

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*
