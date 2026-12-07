---
phase: 05-monday-briefing
plan: 09
subsystem: ui
tags: [briefing, basket-board, objectscript, late-pos, expiring-stock, supplier-on-time, vanilla-js, d-37]

requires:
  - phase: 05-monday-briefing
    provides: "answer key (05-01, 05-05), Supply and OnTime results (05-04), Expiry items (05-06), Basket Risk Board and open issues view (05-08)"
provides:
  - "data.baskets[].late, expiring and suppliers and data.views.onTime, late and expiring in GET /basketrisk/data"
  - "Late POs, Expiring and Supplier on time columns on the board; cards 1 to 3 filter or order it"
  - "The author's D-37 decision (continue), read by the preconditions of 05-10, 05-11 and 05-12"
affects: [05-10, 05-11, 05-12, 05-13, phase-6-packaging]

actuals:
  tokens: 12200
  tasks: 3
  commits: 6

plan_head_before: 3a330f0de465216975c7e51e90cc4266b8bd6fb2
plan_head_after: afde93c4f5c371b6377186b5be4199408ab43f8e
commits: 6

tech-stack:
  added: []
  patterns:
    - "One Supply, Expiry and OnTime result of the answer feeds both its card and the board columns"
    - "A column whose source is not ok is a block with the source's state and its fix line, and its view follows it"
    - "Supplier order uses exact late and delivered counts (OnTime.Worse), never the rounded text"

key-files:
  created: []
  modified:
    - src/BasketRisk/Briefing/Board.cls
    - src/BasketRisk/Briefing/Data.cls
    - src/BasketRisk/Test/BriefingBoardTest.cls
    - web/index.html
    - scripts/check_briefing.sh
    - README.md

key-decisions:
  - "Author, D-37 point: continue (build 05-10 to 05-13, no cut)"
  - "Executor choice, not an author rule: ids are matched ignoring case and trailing blanks (Board.Key)"
  - "Executor choice, not an author rule: a BOM row without basket or item, or a shipment without supplier, makes the columns that depend on it unavailable"

patterns-established:
  - "05-10 adds the row detail on top of the same per-basket blocks and the same one result per source"

requirements-completed: [BRF-05]

coverage:
  - id: D1
    description: "Late POs per basket (distinct POs, units once each, overdue, promised late, both) and the late view equal the key"
    requirement: "BRF-05"
    verification:
      - kind: unit
        ref: "BriefingBoardTest#TestBasketLate, #TestLateOrder, #TestLateUnavailable"
        status: pass
      - kind: integration
        ref: "bash scripts/check_briefing.sh -> CHECK-BRIEFING-OK with baskets[].late and views.late"
        status: pass
    human_judgment: false
  - id: D2
    description: "Expiring units per basket and the expiring view equal the key"
    requirement: "BRF-05"
    verification:
      - kind: unit
        ref: "BriefingBoardTest#TestBasketExpiring, #TestExpiringOrder"
        status: pass
      - kind: integration
        ref: "bash scripts/check_briefing.sh -> CHECK-BRIEFING-OK with baskets[].expiring and views.expiring"
        status: pass
    human_judgment: false
  - id: D3
    description: "Suppliers per basket, worst first by exact share, and the on-time view equal the key; a failed KPI makes both unavailable with no SQL fallback"
    requirement: "BRF-05"
    verification:
      - kind: unit
        ref: "BriefingBoardTest#TestSuppliersList, #TestOnTimeOrder, #TestSuppliersKpiFails"
        status: pass
      - kind: integration
        ref: "bash scripts/check_briefing.sh -> CHECK-BRIEFING-OK with baskets[].suppliers and views.onTime"
        status: pass
    human_judgment: false
  - id: D4
    description: "On the page, each card filters or orders the board with its line, card 1 lists every supplier per basket, Show all baskets restores the default"
    requirement: "BRF-05"
    verification: []
    human_judgment: true
    rationale: "Needs a person in a browser; the end-of-phase human check of Task 2. The live page answers 401 in the author's browser (ledger entry 7)"

duration: 6min
completed: 2026-12-07
status: complete
---

# Phase 5 Plan 09: Late, expiring and supplier columns, and the D-37 decision Summary

**Each basket on the board now shows its late supplier POs, expiring units and component suppliers with on-time delivery, all four cards filter or order the board as the answer key says, and the author decided at the D-37 point to continue with no cut.**

## D-37 decision and Power BI connection

D-37 decision: continue
Power BI connection: not reported

The author's reply, verbatim: "decision=continue powerbi=not tried, navegador: ta dando 401".

- No cut. 05-10, 05-11, 05-12 and 05-13 are all to be built.
- The Power BI connection is not proven yet. The 05-12 precondition asks for it, and 05-13 needs the author in Power BI Desktop.

## Browser sign-in: the author got 401

The author opened `http://superuser:SYS@localhost:52773/basketrisk/index.html` in a browser and got 401. The pre-authenticated URL that 05-02 recorded as the way to open the page signed in therefore does not work in the browser. The cause was not investigated, and the browser was not named.

- Nothing about authentication was changed. Plan B or another fix is **not decided**; it is the author's decision.
- Windows ledger entry 7 stays open with this fact, and STATE.md carries it as a blocker.
- README "Open" already says that signing in from a browser is not provided yet, so it was left as is.
- Until it is decided, the page can be seen in a browser only through the preview server (sample figures).

## Performance

- **Duration:** about 6 min for Tasks 1 and 2, then the checkpoint wait and this close-out
- **Started:** 2026-12-07T09:23:14Z
- **Completed:** 2026-12-07 (automated tasks ended about 09:29Z)
- **Tasks:** 3
- **Files modified:** 6 (plus the Windows ledger)

## Accomplishments

- Late POs column and the late view behind card 2.
- Expiring and Supplier on time columns, with their views behind cards 3 and 1.
- `scripts/check_briefing.sh` now compares every board column and all five views.

## The four card views at today 2026-12-11 (equal to the key)

| View | Line | Order |
|---|---|---|
| onTime | `Ordered by: lowest supplier on-time delivery.` | PROD001, PROD002, PROD003, PROD004, PROD005, PROD006, PROD007, PROD008 |
| late | `Showing 8 of 8 baskets with late supplier POs, largest first.` | PROD007, PROD001, PROD008, PROD006, PROD003, PROD002, PROD005, PROD004 |
| expiring | `Showing 8 of 8 baskets with expiring components, most units first.` | PROD007, PROD001, PROD008, PROD006, PROD003, PROD005, PROD002, PROD004 |
| issues | `Showing 5 of 8 baskets with components held by humidity, most units first.` | PROD001, PROD007, PROD008, PROD004, PROD002 |

```
CHECK-BRIEFING-OK sections=meta,board,cards,suppliers,baskets[].basket,baskets[].name,baskets[].packable,baskets[].orders,baskets[].held,views.default,views.issues,baskets[].late,baskets[].expiring,baskets[].suppliers,views.onTime,views.late,views.expiring checks=oracle,service,rest,kpi,sql,auth,page,openapi
```

Also run before the checkpoint: compile with 0 errors; the Briefing, Impact and Issue tests; 136 oracle tests and 14 preview tests; `OPENAPI-KEYS-OK cases=13`. The answer key and authentication were not touched. At close-out `check_briefing.sh`, BriefingBoardTest, BriefingOnTimeTest, BriefingStockIssueTest, BriefingSupplyTest (All PASSED) and the plan's grep criteria were run again.

## Task Commits

1. **Task 1 (tracer): late POs per basket and the late view** - `723e3a0` (test, RED), `ac4ea6e` (feat, GREEN). The tracer verify was re-run after the commit, before Task 2.
2. **Task 2: expiring and supplier columns and views** - `8e72be9` (test, RED), `c5c19e5` (feat, GREEN)
3. **README** - `74bc76b` (docs)
4. **Windows ledger** - `afde93c` (docs): entries 4, 8 and 9 fixed; 1, 2, 3 and 7 open
5. **Task 3: D-37 decision point** - no code; recorded in this file

No refactor commit.

## TDD Gate Compliance

Both RED runs returned `RED_EVIDENCE_OK` (targets `TestLateOrder` and `TestOnTimeOrder`) against skeletons that were not committed. The evidence records are under `.gsd/tdd-evidence/05-09/` (ignored).

## Files Created/Modified

- `src/BasketRisk/Briefing/Board.cls` - `Components`, `Key`, `SupplierItems`, `AddLate`, `AddExpiring`, `AddSuppliers`, the three new views and their orders
- `src/BasketRisk/Briefing/Data.cls` - `SupplierRows`; the one result of each source passed to the board
- `src/BasketRisk/Test/BriefingBoardTest.cls` - tests of the new columns, orders and failure cases
- `web/index.html` - the three columns and the card buttons of cards 1 to 3
- `scripts/check_briefing.sh` - six new paths in `SECTIONS`
- `README.md` - board columns and card buttons

## Decisions Made

The only author decision is the D-37 one above. The rest are executor choices, not author rules:

- `LateCard` also outputs the `Classify` result, so late figures are not queried a second time.
- `BasketBlocks` takes the cards, facts, late lines and names.
- `Views` and `OnTimeOrder` take the exact supplier counts.
- New `Data.SupplierRows` reads the supplier names once.
- The block of a source that is not ok is passed to `AddLate`, `AddExpiring` and `AddSuppliers`, so its fix line is copied.
- Ids are matched ignoring case and trailing blanks (`Board.Key`).
- A BOM row without basket or item, or a shipment without supplier, makes the columns unavailable.
- `SupplierItems` uses `%EXACT`.
- A `noData` cell says "No data loaded".
- The singular form is "+1 more supplier".

## Deviations from Plan

**1. README edited** (`74bc76b`), outside the plan's file list: the sentence about card 3 and the two disabled buttons was out of date (Windows ledger entry 8, now fixed).

**2. Extra test `TestBasketExpiring`**, beyond the listed behaviours.

**Impact on plan:** no scope added; no decision, threshold or key value changed.

## Issues Encountered

Two differences between the plan's text and what exists, for the verifier:

- The late view keeps the baskets with late POs above 0, while `scripts/briefing_oracle.py` filters on late units above 0. They differ only for a PO of 0 units; there is none today. The oracle was not changed.
- The plan's human check says `python3 -I scripts/preview_briefing.py --state unavailable` shows the supplier column as Unavailable, but in that state the whole board is Unavailable. The column-only case was checked with a modified fixture and a forced KPI failure.

Also noted: `SuppliersBlock` still calls `Supply.Late` on its own.

## Known Stubs

None added by this plan. The three board stubs from 05-04 and 05-08 are closed (ledger entries 4, 8 and 9).

## Pending human check (end of phase)

- Select each card in turn and see the board filtered and ordered with its line.
- Card 1 lists every supplier per basket.
- Show all baskets restores the default.
- Supplier column Unavailable, never 0% (see the second difference above).

The first three need a way to open the live page in a browser, or the preview server.

## User Setup Required

None for this plan. The Power BI connection test (05-03 user setup) is still to be done before 05-12.

## Next Phase Readiness

- Every item D-37 never cuts is built and checked. 05-10 (row expansion) can start.
- BRF-05 is also declared by 05-10, so `requirements.ready-ids` reports it as blocked and it was not marked by this plan. REQUIREMENTS.md already showed it as Complete before this close-out (05-08 listed it as completed).
- Open for the author: how a browser signs in to `/basketrisk` (needed for BRF-01 and Phase 5 UAT).

## Self-Check: PASSED

- FOUND: the six modified files and this SUMMARY
- FOUND: 723e3a0, ac4ea6e, 8e72be9, c5c19e5, 74bc76b, afde93c on HEAD
