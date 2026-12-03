---
phase: 04-lot-api
plan: 06
subsystem: api
tags: [iris, objectscript, csp-rest, lots, bom, fefo, sco-issue, unittest]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-05 Lot.Stock (Context, Holds, ItemLots, MAXIDLENGTH), API.Lots (Problem, Send) and the web application; 04-04 answer key data/lot-expected.json and the response contract"
provides:
  - "BasketRisk.Lot.Packable: ResolveBasket, Packable, Summary, Print"
  - "Route GET /baskets/:id/packable, API.Lots.Packable and PackableReply"
affects: [04-07, briefing, bootstrap, evaluation]

# Actuals (#2632)
actuals:
  tokens: 7381
  tasks: 2
  commits: 3
plan_head_before: 1ff4c2188936b3fe0b065c52adad0d9b0b485152
plan_head_after: a7b7deb4353c242c5158ea2e366ccc27d54f7cea

tech-stack:
  added: []
  patterns:
    - "Packable builds on Stock.ItemLots only: one list of lots per component with one reason each, from which good stock, held stock, used, excluded and held lots all derive"

key-files:
  created:
    - src/BasketRisk/Lot/Packable.cls
  modified:
    - src/BasketRisk/API/Lots.cls
    - src/BasketRisk/Test/LotRuleTest.cls
    - src/BasketRisk/Test/LotServiceTest.cls
    - src/BasketRisk/Test/LotApiTest.cls

key-decisions:
  - "Executor choice, not an author rule: a component id is the Product record uid when there is one (else the BOM itemId), so the soft list is compared with the stored id as in /lots/next"
  - "As flagged in the plan, not an author rule: a blank basket id is 404; a repeated (basket, item) BOM pair or a quantity that is not a positive whole number answers the generic 500"

patterns-established: []

requirements-completed: [LOT-02, LOT-03, LOT-04]

coverage:
  - id: D1
    description: "Authenticated GET /baskets/{id}/packable answers key cases 8, 10, 11, 12 and 13 in status and body on the running board; component id, leading blank, 129-character id and SQL-character id answer the 404 basket body"
    requirement: LOT-02
    verification:
      - kind: e2e
        ref: "curl loops of 04-06-PLAN.md Task 1 and Task 2 verify against data/lot-expected.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "Key cases 8 to 13 through the service, FEFO consumption sums, empty usedLots at 0, component without stock, independence between baskets, id resolution"
    requirement: LOT-02
    verification:
      - kind: integration
        ref: "LotServiceTest#TestPackableStateA, #TestPackableNoIssues, #TestPackableUsedLots, #TestPackableNoStock, #TestPackableIndependent, #TestPackableErrors"
        status: pass
    human_judgment: false
  - id: D3
    description: "Only good stock counts; closing the issues releases the held lots; a missing zone link answers 503 and an uncountable BOM row or a bad context answers 500, never a count"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "LotServiceTest#TestPackableReleaseOnClose, #TestPackableLinkIncomplete, #TestPackableBadBom; LotApiTest#TestPackableReplyMapping"
        status: pass
    human_judgment: false
  - id: D4
    description: "Rules and bound SQL only in the service class, GET only, no writing SQL in the lot or API classes"
    requirement: LOT-04
    verification:
      - kind: unit
        ref: "LotApiTest#TestUrlMapGetOnly, LotRuleTest#TestSummary; grep acceptance criteria of both tasks"
        status: pass
    human_judgment: false

# Metrics
duration: 4min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 06: Packable lot API Summary

**`GET /api/SC/basketrisk/v1/baskets/{id}/packable` answers how many baskets can be packed today from good stock, with the lots used, excluded and held per component, the limiting components and the summary sentence, equal to key cases 8 to 13.**

## Performance

- **Duration:** about 4 min
- **Started:** 2026-12-03T18:55:46Z
- **Completed:** 2026-12-03T18:59:51Z
- **Tasks:** 2
- **Files modified:** 5 (1 new, 4 changed)

## Accomplishments

- Tracer end to end: `curl` with password, `API.Lots`, `Lot.Packable`, `Lot.Stock`, `SC_Data.BOM` and the SCO issues, equal to key case 8 over REST and through `Packable.Print`.
- Over REST cases 8, 10, 11, 12 and 13 equal the key in status and body; the SQL-character basket id, `PART001`, a leading blank and a 129-character id answer the 404 basket body.
- `prod002`, `PROD002` with trailing blanks and extra `today=`, `window=` or `prefix=` parameters give the same bytes as `PROD002`. Anonymous answers 401, POST answers 405.
- Case 9 (no issue, PROD002 35) holds through the service, also after closing the three test issues of state A.

## Evidence

REST on the running board (state A), selected keys of `PROD002` and `PROD008`:

```json
{"basket": "PROD002", "packable": 0, "packableIncludingHeld": 35, "limitingComponents": ["PART001"], "summary": "PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared"}
{"basket": "PROD008", "packable": 0, "packableIncludingHeld": 95, "limitingComponents": ["PART003", "PART004"], "summary": "PROD008: 0 packable today, limited by PART003, PART004; 95 if lots held in DOCK/STORAGE are cleared"}
```

The summaries of all eight baskets over REST give packable 0, 0, 126, 0, 1270, 980, 0, 0 for PROD001 to PROD008, the CONTEXT figures for the board with its issues open.

Test summary (`bash scripts/run_tests.sh LotRuleTest LotServiceTest LotApiTest`, 322 passed lines, 0 failed):

```
BasketRisk.Test.LotApiTest passed       (5 methods)
BasketRisk.Test.LotRuleTest passed      (3 methods)
BasketRisk.Test.LotServiceTest passed   (19 methods)
All PASSED
```

After the tests: DOCK and RECEIVING open at severity 3, STORAGE open at severity 2, the PROD002 BOM rows and PART009 stock unchanged, 0 unlinked soft lots.

## Task Commits

1. **Task 1: tracer, GET /baskets/PROD002/packable end to end** - `9a478ae` (test, RED), `4bd97de` (feat, GREEN)
2. **Task 2: cases 8 to 13, release, independence and errors** - `a7b7deb` (test)

The tracer gate ran after Task 1 (end-of-phase mode, automated verify only): LotRuleTest and LotApiTest, case 8 over REST and through the service passed again, so the expansion went on without a checkpoint.

## TDD evidence

`workflow.tdd_mode` is off; the RED runs were judged manually (no evidence classifier adapter for IRIS `%UnitTest`).

- **Task 1 RED:** against an uncommitted stub of `Packable.Summary` returning "", the three assertions of `TestSummary` failed and the other methods passed. GREEN: all pass.
- **Task 2:** the new tests passed on their first run, because the Task 1 action already required every rule. To check that they are not vacuous, `Packable.cls` was broken on purpose three times, compiled and restored from `4bd97de`:
  - every good lot used instead of only the needed ones: `TestPackableStateA`, `NoIssues`, `UsedLots`, `NoStock`, `ReleaseOnClose` and `BadBom` failed
  - held lots counted as good stock: `TestPackableStateA`, `UsedLots` and `ReleaseOnClose` failed
  - link check and repeated-pair check removed: `TestPackableLinkIncomplete` and `BadBom` failed
  - after the restore the three lot test classes passed again

## Files Created/Modified

- `src/BasketRisk/Lot/Packable.cls` - the packable answer, its summary sentence and its `@@LOT-PACKABLE` line
- `src/BasketRisk/API/Lots.cls` - route `/baskets/:id/packable`, `Packable`, `PackableReply`
- `src/BasketRisk/Test/LotRuleTest.cls` - `TestSummary`
- `src/BasketRisk/Test/LotServiceTest.cls` - nine `TestPackable*` methods and their helpers
- `src/BasketRisk/Test/LotApiTest.cls` - `TestPackableReplyMapping`

## Decisions Made

No threshold, window, soft list, zone factor or KPI definition was added or changed. The two points in `key-decisions` are not author rules; the repeated BOM pair stays a question for the author if such data ever appears (the live BOM has none, checked before the code).

## Deviations from Plan

None that needed an auto-fix: no key body differed from the service and no existing signature changed.

Differences from the plan text:

- Task 1 has a RED and a GREEN commit (the TDD flow of `tdd="true"`) instead of one `feat` commit.
- Task 2 needed no change to production code, so its commit is `test(04-06)` and not the `feat(04-06)` the action names.
- Tests beyond the behavior list: `TestPackableNoStock` (component without stock) and `TestPackableBadBom` (T-04-20: quantity 0, repeated pair). Both change live rows inside a rolled-back transaction, as the link tests do.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 04-07 (`check_lots.sh`, README section "Lot API", `docs/openapi.json`) can call both endpoints. The README must say that basket counts are independent and do not add up (D-14).
- `Packable.Print(basket, today, window, prefix)` gives the service answer on one `@@LOT-PACKABLE` line for the shell check.
- No production setting was changed and no host restarted. Only the lot test classes were run, not the full IRIS suite.
- LOT-02 and LOT-04 are also declared by 04-07, so they stay open in REQUIREMENTS.md until it finishes; LOT-03 is marked complete.

## Self-Check: PASSED

- FOUND: `Packable.cls`, `Lots.cls`, `LotRuleTest.cls`, `LotServiceTest.cls`, `LotApiTest.cls`
- FOUND: commits 9a478ae, 4bd97de, a7b7deb
- Verify commands and acceptance criteria of both tasks printed the expected counts
- `data/` and `scripts/` unchanged

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
