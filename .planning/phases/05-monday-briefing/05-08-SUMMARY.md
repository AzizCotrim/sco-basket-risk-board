---
phase: 05-monday-briefing
plan: 08
subsystem: ui
tags: [briefing, basket-board, objectscript, packable, store-orders, humidity, vanilla-js]

requires:
  - phase: 05-monday-briefing
    provides: "answer key part 2 (05-05), Board.Packables and card selection (05-06), check_briefing.sh and preview states (05-07)"
  - phase: 03-zones-and-impact
    provides: "the store order rule in BasketRisk.Humidity.Impact"
  - phase: 04-lot-api
    provides: "BasketRisk.Lot.Packable"
provides:
  - "data.baskets (basket, name, packable, orders, held) and data.views.default and views.issues in GET /basketrisk/data"
  - "Impact.WindowEnd and public Impact.Orders, OrderList, StoreList"
  - "Basket Risk Board table on the page; card 4 filters and orders it"
affects: [05-09, 05-10, 05-11, phase-6-packaging]

actuals:
  tokens: 11261
  tasks: 2
  commits: 5

plan_head_before: 779837f2fa6925b6823b4a7df2cb6ebc347061dd
plan_head_after: dc7cc5916e8bc93977df9468bdc0e93fb167c010
commits: 5

tech-stack:
  added: []
  patterns:
    - "The server sends each view as an ordered list of basket ids plus its line; the page prints views[selected card or default] and never sorts"
    - "A view that is absent or not ok renders the board Unavailable; another order never stands in for it"
    - "Board failure is per column, with the fix line of its cause"

key-files:
  created:
    - src/BasketRisk/Test/BriefingBoardTest.cls
  modified:
    - src/BasketRisk/Humidity/Impact.cls
    - src/BasketRisk/Briefing/Board.cls
    - src/BasketRisk/Briefing/Data.cls
    - web/index.html
    - scripts/check_briefing.sh
    - README.md

key-decisions:
  - "When the basket list cannot be read, /data sends baskets [] and every view unavailable with the OTHER line, so the page never reads it as no data"
  - "The issues view is unavailable with the fix line of the held column when that column failed for another reason than the board (LINK, OTHER)"
  - "meta.orderWindowEnd now comes from Impact.WindowEnd, so the column caption and the order rule share one source"

patterns-established:
  - "05-09 adds a view by adding its key in Board.Views and BasketBlocks; the page picks it up by the card key (late, expiring, onTime)"

requirements-completed: [BRF-05, BRF-01]

coverage:
  - id: D1
    description: "The 8 baskets with packable today, packableIncludingHeld, zones, store orders at risk and units held equal the key over the service classes and REST"
    requirement: "BRF-05"
    verification:
      - kind: integration
        ref: "src/BasketRisk/Test/BriefingBoardTest.cls#TestKeyBoard"
        status: pass
      - kind: integration
        ref: "bash scripts/check_briefing.sh -> CHECK-BRIEFING-OK with the baskets[] paths and both views"
        status: pass
    human_judgment: false
  - id: D2
    description: "Store orders at risk use the one order rule of Impact; the Phase 3 chain is unchanged"
    requirement: "BRF-05"
    verification:
      - kind: unit
        ref: "BriefingBoardTest#TestWindowEnd, #TestOrdersEqualChain; ImpactTest and IssueTest pass"
        status: pass
    human_judgment: false
  - id: D3
    description: "Default order, its fallback by basket id, the open issues view and the unavailable and empty cases"
    requirement: "BRF-05"
    verification:
      - kind: unit
        ref: "BriefingBoardTest#TestDefaultOrder, #TestDefaultFallback, #TestIssuesOrder, #TestIssuesViewUnreadable, #TestIssuesViewEmpty, #TestRowsUnreadableBoard, #TestRowsFailureKinds, #TestViewsNoBaskets"
        status: pass
    human_judgment: false
  - id: D4
    description: "Board on the page: table, captions, footnote, card 4 filtering, Show all baskets, empty view copy, announced line"
    requirement: "BRF-01"
    verification:
      - kind: other
        ref: "page script run on a small fake DOM under node with the live body and the preview fixtures (not committed)"
        status: pass
    human_judgment: true
    rationale: "No browser in the execution environment: layout, sticky first column, scrolling and keyboard use are unseen. End-of-phase human check of 05-08 Task 2"

duration: 7min
completed: 2026-12-07
status: complete
---

# Phase 5 Plan 08: Basket Risk Board and open issues view Summary

**The page now lists the 8 baskets with packable today, store orders at risk and units held by humidity, in the server's order, and the Open issues card narrows the board to the 5 baskets with held components. Store orders come from the same rule as the humidity issue.**

## Performance

- **Duration:** about 7 min
- **Completed:** 2026-12-07
- **Tasks:** 2
- **Files modified:** 7

## Board at today 2026-12-11 (equal to the key)

Default view, `Ordered by: fewest packable today, then most store orders at risk.`

`PROD007, PROD008, PROD002, PROD004, PROD001, PROD003, PROD006, PROD005`

Issues view, `Showing 5 of 8 baskets with components held by humidity, most units first.`

`PROD001, PROD007, PROD008, PROD004, PROD002`

```
CHECK-BRIEFING-OK sections=meta,board,cards,suppliers,baskets[].basket,baskets[].name,baskets[].packable,baskets[].orders,baskets[].held,views.default,views.issues checks=oracle,service,rest,kpi,sql,auth,page,openapi
```

Also run: BriefingBoardTest, BriefingStockIssueTest, BriefingSupplyTest, BriefingOnTimeTest, BriefingApiTest, ImpactTest and IssueTest (All PASSED); 136 oracle tests and 14 preview tests OK; `OPENAPI-KEYS-OK cases=13`; `CHECK-LOTS-OK cases=13`. `data/briefing-expected.json` was not touched.

## Interim state until 05-09

- Selecting **Expiring stock** opens its panel and shows the board as `Unavailable` with the generic fix line, because `views.expiring` is not sent yet. This follows the plan rule (a missing view is never replaced by the default order). The fix line points to `check_briefing.sh`, which passes: it is only the missing view. Windows ledger entry 9.
- The buttons of the on-time and late cards stay disabled (entry 4).
- The preview states already carry all five views, so card 3 shows its ordered board there.

## Task Commits

1. **Task 1 (tracer)** - `b56e911` (test, RED), `fe7f7b6` (feat, GREEN). Tracer verified end to end (tests and `BOARD-REST-OK` re-run after the commit) before Task 2.
2. **Task 2** - `5d449fe` (test, RED), `dc4b161` (feat, GREEN)
3. **README** - `dc7cc59` (docs)

No refactor commit.

## TDD Gate Compliance

Both RED runs returned `RED_EVIDENCE_OK` (targets `TestWindowEnd` and `TestIssuesOrder`) and failed on their planned assertions against skeletons that were not committed. The classifier does not read the %UnitTest console output, so a small JUnit XML reporter over the stored `%UnitTest_Result` rows was written for these runs. It stayed in the session scratchpad and is not in the repo; the evidence records are under `.gsd/tdd-evidence/05-08/` (ignored). Windows ledger entry 2 (03-02) could be addressed by adding such a reporter to the repo; that was not done here.

## Files Created/Modified

- `src/BasketRisk/Humidity/Impact.cls` - `WindowEnd`; `Orders`, `OrderList`, `StoreList` public; SQL and results unchanged
- `src/BasketRisk/Briefing/Board.cls` - `Rows`, `Views`, `DefaultOrder`, `IssuesOrder`
- `src/BasketRisk/Briefing/Data.cls` - `BasketBlocks`; `views` and `baskets` in the body
- `src/BasketRisk/Test/BriefingBoardTest.cls` - new
- `web/index.html` - board table, view selection, empty view
- `scripts/check_briefing.sh` - board paths and both views in `SECTIONS`
- `README.md` - board paragraph

## Deviations from Plan

**1. [Dispatch instruction] README edited** (`dc7cc59`). The sentence saying the board is not filled was replaced (ledger entry 6, now fixed). The text about card 3 and the two disabled buttons is entry 8 for 05-09.

**2. [Rule 3 - Blocking] `Data.Record` is no longer private**, so `Board.Rows` can log a failed order read the same way as the other blocks.

**3. [Rule 2] The window end shown in the caption uses `Impact.WindowEnd`** instead of its own date sum in `MetaBlock`.

**4. [Rule 2] A failed data request shows the board as `Unavailable`**; before, the section was left empty.

**5. Tests beyond the listed behaviours:** failure kinds per column, rows from an answer, no baskets, and the live board against the key.

**Impact on plan:** no scope added; no decision, threshold or key value changed.

## Issues Encountered

None.

## Known Stubs

| File | Line | Stub | Resolved by |
|---|---|---|---|
| web/index.html | 188 area | on-time and late card buttons disabled | 05-09 (entry 4) |
| web/index.html | `renderBoard` | board Unavailable while card 3 is selected | 05-09 (entry 9) |
| README.md | 300 | sentence describing the two items above | 05-09 (entry 8) |

## Open item for the author (unchanged)

How a browser signs in to `/basketrisk` is still undecided (ledger entry 7). Authentication was not touched. The end-of-phase check of this plan needs either that decision or the preview server.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 05-09: add `late`, `expiring` and `onTime` in `Board.Views` and in the failure branch of `Data.BasketBlocks`; add `VIEWS` entries for the cards on the page; append the paths to `SECTIONS`; replace the README sentence.
- 05-10: `Board.Rows` already returns `perBasket` and `orders` from `Impact.Orders` for the row detail.
- Pending human check (end of phase): 8 rows in the default order; Open issues shows only the baskets with held units and the Showing line; Show all baskets restores; `python3 -I scripts/preview_briefing.py --state empty` shows No baskets affected under card 4.

## Self-Check: PASSED

- FOUND: src/BasketRisk/Test/BriefingBoardTest.cls, src/BasketRisk/Briefing/Board.cls, this SUMMARY
- FOUND: b56e911, fe7f7b6, 5d449fe, dc4b161, dc7cc59 on HEAD
