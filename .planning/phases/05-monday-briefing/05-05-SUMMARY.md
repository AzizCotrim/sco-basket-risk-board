---
phase: 05-monday-briefing
plan: 05
subsystem: testing
tags: [python, stdlib, answer-key, oracle, briefing, basket-board]

requires:
  - phase: 05-01
    provides: scripts/briefing_oracle.py part 1, scripts/test_briefing_oracle.py, data/briefing-expected.json part 1
  - phase: 04-lot-api
    provides: scripts/lot_oracle.py packable_result, state A holds and board
provides:
  - "briefing_oracle.py rules for data.baskets, data.views and data.thisWeek"
  - "data/briefing-expected.json part 2 (answer key for the board, the five views, the row detail and This week)"
  - "136 host tests (67 new) of the basket rules, view orders, ties, empty cases and sentences"
affects: [05-06, 05-07, 05-08, 05-09, 05-10, 05-11, 05-12]

actuals:
  tokens: 61850
  tasks: 2
  commits: 2
plan_head_before: de607efe7ff82464ed53efc044e996beadc75a6d
plan_head_after: 065340d32eabfc0295d96562c3fb50cb22eb8c81
commits: 2

tech-stack:
  added: []
  patterns:
    - "Basket packable figures come from lot_oracle.packable_result, never a second packable rule"
    - "A basket block follows the state of the part 1 card it is built from; a not-ok block holds only state and fix"
    - "Views and sentences are ranked on exact shares and counts, with a stored id as the last key"

key-files:
  created: []
  modified:
    - scripts/briefing_oracle.py
    - scripts/test_briefing_oracle.py
    - data/briefing-expected.json

key-decisions:
  - "D-50 reaches the baskets: when any supplier with shipments has none delivered, every basket's suppliers block and views.onTime are unavailable with the KPI fix line; the null-figure supplier row exists only in the pure basket_suppliers function"
  - "An open sales order with no readable requested day or no customer stops the oracle with its id, instead of being counted as not at risk"
  - "A basket block with no source rows (no shipments at all) is noData, never a zero"

requirements-completed: [BRF-05, BRF-01]

coverage:
  - id: D1
    description: "Eight baskets with packable, packableIncludingHeld, store orders at risk (Phase 3 rule), held units and zones"
    requirement: "BRF-05"
    verification:
      - kind: unit
        ref: "scripts/test_briefing_oracle.py#StoreOrders, BasketBlocks, LotKeyAgreement"
        status: pass
      - kind: integration
        ref: "order counts equal a live SQL GROUP BY of the Phase 3 rule (7, 10, 8, 8, 11, 9, 13, 12)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Per-basket late POs and units, expiring units and suppliers, cross-checked against the bi section"
    requirement: "BRF-05"
    verification:
      - kind: integration
        ref: "late units and POs per basket equal the sum of bi.supplierBaskets for all 8 baskets"
        status: pass
    human_judgment: false
  - id: D3
    description: "Five views with their lines and total orders; This week four sentences without a recommended action"
    requirement: "BRF-01"
    verification:
      - kind: unit
        ref: "scripts/test_briefing_oracle.py#DefaultView, IssuesView, OnTimeView, LateAndExpiringViews, ThisWeek"
        status: pass
      - kind: integration
        ref: "KEY2-WEEK one-liner and key --check on a fresh dump print KEY2-WEEK-OK and BRIEFING-ORACLE-MATCH"
        status: pass
    human_judgment: false

duration: about 35 min
completed: 2026-12-06
status: complete
---

# Phase 5 Plan 05: Answer key part 2, baskets, views and This week Summary

**The independent oracle now writes every figure that points a KPI at baskets (store orders at risk, held units, late POs, expiring units, suppliers, row detail), the five board views and the four This week sentences, and the key is committed alone before any board or sentence code exists.**

## Accomplishments

- `scripts/briefing_oracle.py` gains part 2. Per basket it reuses `lot_oracle.packable_result` (zones in first-appearance order of the held lots), counts store orders at risk by the Phase 3 rule on the raw order and line rows (OPEN in any case, requested before `today + 7` at 00:00:00, overdue included, PartialShip out, an order with two lines counted once), and sums late lines of its components once per line, expiring units of their lots, and the suppliers of any shipment carrying a component, worst exact on-time share first.
- The row detail is built as the contract says: components and held lots copied from the Phase 4 answer, late PO rows (overdue first, then committed day, PO, item), stores with their order count and earliest requested day.
- Five views with their UI-SPEC lines, each with a stored id as the last sort key; the default view falls back to basket id order with "Default order unavailable: sorted by basket code." when packable or orders is not ok.
- `thisWeek` holds the four sentences in order. A not-ok source gives only `{theme, state, fix}` for its theme.
- The key part 1 sections are unchanged: `git diff --numstat` on the key is 5377 added and 0 deleted lines, and `state`, `inputs` and `bi` are equal.

### Figures of the key (today 2026-12-11)

Default view (packable, then orders, then id): PROD007, PROD008, PROD002, PROD004, PROD001, PROD003, PROD006, PROD005.

| Basket | Packable | Incl. held | Orders at risk | Held units | Late POs / units | Expiring units |
|---|---|---|---|---|---|---|
| PROD001 | 0 | 303 (DOCK/STORAGE) | 7 | 12,373 | 34 / 11,028 | 27,883 |
| PROD002 | 0 | 35 (STORAGE/DOCK) | 10 | 70 | 26 / 7,783 | 9,939 |
| PROD003 | 126 | 126 | 8 | 0 | 30 / 9,776 | 13,109 |
| PROD004 | 0 | 70 (STORAGE/DOCK) | 8 | 853 | 24 / 6,393 | 3,496 |
| PROD005 | 1,270 | 1,270 | 11 | 0 | 21 / 6,433 | 10,499 |
| PROD006 | 980 | 980 | 9 | 0 | 32 / 10,294 | 23,022 |
| PROD007 | 0 | 35 (STORAGE/DOCK) | 13 | 9,950 | 37 / 12,258 | 31,450 |
| PROD008 | 0 | 95 (DOCK/STORAGE) | 12 | 9,703 | 32 / 10,391 | 25,324 |

Other views: late PROD007, PROD001, PROD008, PROD006, PROD003, PROD002, PROD005, PROD004; expiring PROD007, PROD001, PROD008, PROD006, PROD003, PROD005, PROD002, PROD004; issues (5 of 8) PROD001, PROD007, PROD008, PROD004, PROD002.

The on-time view lists all eight in basket id order: every basket carries PART016, which all six suppliers ship, so every basket's worst supplier is SUP-0001 at 55.6%. This is the D-18 rule applied to this dataset, not a defect.

The four sentences of the key:

1. Cannot be packed today: Winter Wonderland Grand Basket (35 if lots held in STORAGE/DOCK are cleared), Office Party Sharing Tray (95 if lots held in DOCK/STORAGE are cleared), Peppermint Lovers Basket (35 if lots held in STORAGE/DOCK are cleared), Gingerbread House Kit Basket (70 if lots held in STORAGE/DOCK are cleared), Classic Holiday Cookie Basket (303 if lots held in DOCK/STORAGE are cleared).
2. Most overdue POs: Cocoa Ridge Chocolatiers, 8 overdue.
3. Most expiring stock: Butter Sugar Cookies (12 ct), 18,894 units within 21 days, earliest Dec 14, 2026.
4. Open issues: 3. Humidity: DOCK critical, RECEIVING critical, STORAGE alert. Other: 0.

## Task Commits

1. **Task 1 (tracer): baskets with packable, orders and held, default and issues views** - no commit of its own, as the plan states ("No commit in this task"). Tracer gate: tests green, a live dump gave the eight baskets with PROD002 (0, 35) and PROD008 (0, 95) equal to the Phase 4 lot key and part 1 equal; order counts also equal a live SQL GROUP BY. Logged as verified end to end, expansion went ahead.
2. **Task 2: late, expiring, suppliers, remaining views, detail, This week** - `04d4427` `test(05-05): briefing oracle part 2, baskets, views, This week` (the two scripts only), then `065340d` `test(05-05): briefing answer key part 2` (the key only; the latest commit touching it holds no other file).

The metadata commit for this SUMMARY, STATE.md and ROADMAP.md follows separately.

## Decisions Made

- D-50 applies to the baskets: with the engine failing for any supplier, a basket's `suppliers` block and `views.onTime` are `unavailable` with the KPI fix line and hold no figure. A supplier with no delivered shipment sorts last with null figures only in `basket_suppliers` (pure function, tested), because in a built key that case is already the engine failure. Planner reading of D-18 and D-50, not an author rule.
- Planner wording choices of the plan ("Flagged assumptions") applied as written: tied names joined with ", ", earliest date of the tied items, stored Product name or the id, zones in first-appearance order. Added by me, wording only: "All {n} basket(s) can be packed today." uses the singular for 1, `unit(s)` and `day(s)` follow the same singular rule, "level unknown" for a humidity issue without a level, tied suppliers and items named by id order. Recorded for the Phase 6 polish (D-38).
- An open order without a readable requested day or without a customer stops the oracle with the order id (same stance as the part 1 untrustworthy rows). The live data has none.

## Deviations from Plan

None - plan executed exactly as written. Existing test `test_the_key_holds_every_part_one_block_in_the_contract_order` was renamed and extended to the full block order, because part 2 makes the key hold more blocks; that is the intended change of the contract, not a weakening.

## Issues Encountered

None in the oracle. Two mistakes of my own in new tests (a group argument passed as an unpacked row, and one expected value for a non-soft item that can never be held) were fixed before the code was judged.

## Known Stubs

None. No placeholder text or empty data flows to a UI in the files of this plan.

## Threat Flags

None. The oracle adds no network surface; dumps live in `build/`, which is gitignored.

## Next Phase Readiness

05-06 to 05-12 can judge their classes against `data/briefing-expected.json` part 2. Board, row and sentence classes (Board.cls, Week.cls, Detail.cls) do not exist at the key commit, so the key precedes the code it judges (D-35, T-05-20). Never regenerate it to match IRIS output.

## Self-Check: PASSED

- FOUND: scripts/briefing_oracle.py, scripts/test_briefing_oracle.py, data/briefing-expected.json
- FOUND: 04d4427 and 065340d are ancestors of HEAD
- `python3 -I scripts/test_briefing_oracle.py`: 136 tests OK (no skip)
- Fresh dump, `key --check data/briefing-expected.json`: BRIEFING-ORACLE-MATCH
- KEY2-WEEK one-liner: 1; KEY2-BASKETS check: OK; latest commit touching the key holds only that file (0 other files)
- `git ls-tree -r HEAD -- src/BasketRisk/Briefing/Board.cls Week.cls Detail.cls`: empty
