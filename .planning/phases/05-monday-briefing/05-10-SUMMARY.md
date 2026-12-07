---
phase: 05-monday-briefing
plan: 10
subsystem: ui
tags: [briefing, basket-board, row-detail, objectscript, late-pos, stores, vanilla-js]

requires:
  - phase: 05-monday-briefing
    provides: "answer key (05-01, 05-05), Supply lines (05-04), Basket Risk Board rows, perBasket and orders (05-08), board columns and the D-37 decision continue (05-09)"
provides:
  - "data.baskets[].detail {components, heldLots, latePos, stores} in GET /basketrisk/data"
  - "Show details on each basket row: six sections in place, kept open across card selection and Refresh"
  - "scripts/check_briefing.sh compares baskets[].detail"
affects: [05-11, 05-12, 05-13, phase-6-packaging]

actuals:
  tokens: 11000
  tasks: 2
  commits: 5

plan_head_before: 26a95eba10e6e570bceaedf95ec668959e4f59e2
plan_head_after: cbbfb42e64f3f1f33e3ac5cb669ca79a0f54bc72
commits: 5

tech-stack:
  added: []
  patterns:
    - "A detail section takes the state and fix line of the board column it depends on, never an empty list"
    - "The page validates each section's fields; an untrusted section is Unavailable as a whole"
    - "Open rows are kept by basket id, so any redraw of the board opens them again"

key-files:
  created:
    - src/BasketRisk/Briefing/Detail.cls
    - src/BasketRisk/Test/BriefingDetailTest.cls
  modified:
    - src/BasketRisk/Briefing/Data.cls
    - web/index.html
    - scripts/check_briefing.sh
    - README.md

key-decisions:
  - "No author decision was taken or changed in this plan"
  - "Executor choice, not an author rule: the caption Humidity board incomplete also heads the Components and Held lots sections of an open row"
  - "Executor choice, not an author rule: item names in Held lots and Late supplier POs come from the components section, so they show the code only when that section is unavailable"

patterns-established:
  - "Detail.Add and Detail.AddLatePos set row.detail from what the request already read"

requirements-completed: [BRF-05]

coverage:
  - id: D1
    description: "Components and lots to use, held lots and stores with orders at risk of all 8 baskets equal the key"
    requirement: "BRF-05"
    verification:
      - kind: unit
        ref: "BriefingDetailTest#TestComponentsFromAnswer, #TestStoresPerBasket, #TestKeyDetail"
        status: pass
      - kind: integration
        ref: "bash scripts/check_briefing.sh -> CHECK-BRIEFING-OK with baskets[].detail (service and rest)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Late supplier POs per basket: one row per PO and item in the D-25 order, units added, a conflicting pair unavailable"
    requirement: "BRF-05"
    verification:
      - kind: unit
        ref: "BriefingDetailTest#TestLatePosOrder, #TestLatePosUnits, #TestLatePosConflict, #TestLatePosEmpty"
        status: pass
      - kind: integration
        ref: "bash scripts/check_briefing.sh -> CHECK-BRIEFING-OK with baskets[].detail"
        status: pass
    human_judgment: false
  - id: D3
    description: "A source that cannot be read makes only its sections unavailable with a fix line (unreadable board, orders, names, late lines)"
    requirement: "BRF-05"
    verification:
      - kind: unit
        ref: "BriefingDetailTest#TestDetailUnreadableBoard, #TestDetailStoresUnavailable, #TestLatePosUnavailable"
        status: pass
    human_judgment: false
  - id: D4
    description: "On the page, a row opens in place with the six sections, empty copies, 384px late PO scroll with sticky header, and stays open after Refresh"
    requirement: "BRF-05"
    verification: []
    human_judgment: true
    rationale: "The script ran only in a throwaway DOM shim, not in a browser: layout, scrolling, sticky header, wrapping and screen reader output were not seen. This is the end-of-phase human check of Task 2"

duration: 6min
completed: 2026-12-07
status: complete
---

# Phase 5 Plan 10: Basket row detail Summary

**Each basket row now opens in place into its packable summary, lots to use, held lots, late supplier POs, component suppliers and waiting stores, and the whole detail of all 8 baskets equals the answer key over the service and REST.**

## Performance

- **Duration:** about 6 min from the recorded start, plus reading before it
- **Started:** 2026-12-07T09:42:48Z
- **Completed:** 2026-12-07T09:48:39Z
- **Tasks:** 2
- **Files modified:** 6

## PROD002 detail (live, today 2026-12-11)

Peppermint Lovers Basket. Summary: `PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared`

| Section | Content |
|---|---|
| Components and lots to use | 4 components; PART001 Candy Canes is limiting (good 0, held 70); no used lot, because packable is 0 |
| Held lots | 7 lots, 70 units: 4 in STORAGE (alert), 3 in DOCK (critical) |
| Late supplier POs | 26 POs in 29 rows; 12 rows overdue, 21 promised late, 4 both |
| Suppliers of these components | 6, from SUP-0001 55.6% (warning) to SUP-0003 67.0% (below watching) |
| Stores with orders at risk | 7 stores, 10 orders; first CUST007 with 2 orders, earliest 2026-12-10 |

```
CHECK-BRIEFING-OK sections=meta,board,cards,suppliers,baskets[].basket,baskets[].name,baskets[].packable,baskets[].orders,baskets[].held,views.default,views.issues,baskets[].late,baskets[].expiring,baskets[].suppliers,views.onTime,views.late,views.expiring,baskets[].detail checks=oracle,service,rest,kpi,sql,auth,page,openapi
```

## Accomplishments

- `BasketRisk.Briefing.Detail` builds the detail from the packable answers, the late lines of `Supply` and the store order rule of `Impact`.
- Show details / Hide details on each row, with `aria-expanded`, `aria-controls` and the basket name in the accessible name. No link in the page.
- `scripts/check_briefing.sh` compares `baskets[].detail`.

## Task Commits

1. **Task 1 (tracer): summary, components, held lots, stores** - `a8b4072` (test, RED), `e317e76` (feat, GREEN). The tracer verify was re-run after the commit and passed, before Task 2.
2. **Task 2: late POs, suppliers and the check path** - `f8c943f` (test, RED), `c5cc5a3` (feat, GREEN)
3. **README** - `cbbfb42` (docs)

No refactor commit.

## TDD Gate Compliance

Both RED runs returned `RED_EVIDENCE_OK` (targets `TestStoresPerBasket` and `TestLatePosOrder`) against skeletons that were not committed. IRIS %UnitTest writes no report the classifier reads, so the JUnit XML was converted by a script from the `%UnitTest_Result` tables of the same run. The raw console output is kept beside it under `.gsd/tdd-evidence/05-10/` (ignored).

## Other checks run

- Compile with 0 errors. `BriefingDetailTest`, `BriefingBoardTest`, `BriefingSupplyTest`, `BriefingOnTimeTest`, `BriefingStockIssueTest`, `BriefingApiTest`, `ImpactTest`: All PASSED.
- 14 preview tests and 136 oracle tests passed.
- Page script: `node --check` passed. It was run against preview fixtures (ok, unreadable, incomplete, all empty, partial) in a minimal DOM shim kept outside the repository.
- Greps: 0 `<a ` or `href=` in the page; the two required copies appear once each.
- The answer key, authentication, the web application, roles and namespace mappings were not changed. `setup_briefing.sh` was rerun to install the page.

## Files Created/Modified

- `src/BasketRisk/Briefing/Detail.cls` - `Add`, `Components`, `Stores`, `Customers`, `AddLatePos`, `LatePos`
- `src/BasketRisk/Test/BriefingDetailTest.cls` - 10 tests
- `src/BasketRisk/Briefing/Data.cls` - calls `Detail` after the board rows
- `web/index.html` - the row detail
- `scripts/check_briefing.sh` - `baskets[].detail` in `SECTIONS`
- `README.md` - one paragraph on the row detail

## Decisions Made

No author decision was taken or changed. Executor choices, not author rules, for the author to change if wanted:

- The existing caption `Humidity board incomplete` also heads the Components and Held lots sections, so an empty held list on an incomplete board does not read as safe.
- Wording the UI contract does not give: a column header `Tags` for the late tags and `Status` for the supplier chip; a lot to use reads `{id} · {n} units · expires {date} · {zone}`, with `no zone` when it has none (no such lot in the current data).
- Item names in Held lots and Late supplier POs come from the components section; when that section is unavailable they show the item code only.
- A request that fails as a whole closes the open rows, as it already clears the selected card.
- An order without a customer id shows `Unavailable` in the store cell.

## Deviations from Plan

**1. [Beyond interfaces] Two methods added** - `Detail.Add` and `Detail.AddLatePos` set `row.detail`, following `Board.AddLate`.

**2. [Rule 2 - Missing critical] Stores follow the store orders column** - when the orders or the customer names cannot be read, the stores section is unavailable instead of reading "No store order at risk" (`e317e76`, `TestDetailStoresUnavailable`).

**3. [Rule 1 - Bug] Table border selector narrowed** - `tbody tr:last-child td` would also have removed the borders of the tables nested in the last detail row; it is now `> td` (`e317e76`).

**4. README edited**, outside the plan's file list (`cbbfb42`).

**5. Extra tests** `TestDetailStoresUnavailable`, `TestLatePosUnavailable` and `TestKeyDetail`.

**Impact on plan:** no scope added; no decision, threshold or key value changed.

## Issues Encountered

None.

## Known Stubs

None.

## Pending human check (end of phase)

- Open Peppermint Lovers Basket: 0 today with "No lot to use", held lots in STORAGE and DOCK, late POs with tags, suppliers, stores.
- Open two rows at once, press Refresh briefing and see them still open.
- Late POs scroll inside their box with the header staying; the page does not scroll sideways on a narrow window.

The live page still answers 401 in a browser (ledger entry 7, open), so this needs the preview server (`python3 -I scripts/preview_briefing.py`) until that is decided.

## User Setup Required

None.

## Next Phase Readiness

- Row expansion, third in the D-37 cut order, is built. 05-11 can start.
- Open for the author: how a browser signs in to `/basketrisk`, and the Power BI connection test before 05-12.

## Self-Check: PASSED

- FOUND: the two created files, the four modified files and this SUMMARY
- FOUND: a8b4072, e317e76, f8c943f, c5cc5a3, cbbfb42 on HEAD
