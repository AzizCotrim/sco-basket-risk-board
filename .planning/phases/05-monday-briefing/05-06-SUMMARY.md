---
phase: 05-monday-briefing
plan: 06
subsystem: api
tags: [objectscript, iris, briefing, expiring-stock, open-issues, humidity-board, html]

requires:
  - phase: 05-04
    provides: Briefing.Data blocks and contract, Format, page cards 1 and 2
  - phase: 05-05
    provides: data/briefing-expected.json part 2 (the key this plan is judged against)
  - phase: 04-lot-api
    provides: Lot.Stock (Reason, Holds, HoldsAndBoard), Lot.Packable
provides:
  - "Stock.Settings: production settings (today, both windows, uid prefix) read apart from the humidity board"
  - "Briefing.Expiry: the expiring stock card from ProductInventory, classed by Stock.Reason"
  - "Briefing.Board: Packables (8 packable answers plus one last HoldsAndBoard read) and Combine"
  - "Briefing.Issues: the open issues card with baskets held per humidity zone"
  - "Data blocks board, cards.expiring, cards.issues; page cards 3 and 4, humidity banner and header line, both detail panels, card selection"
affects: [05-07, 05-08, 05-09, 05-10, 05-11, 05-12]

actuals:
  tokens: 16162
  tasks: 2
  commits: 2
plan_head_before: 44e2e40991d5eaa1330ee36af57204b5771f3640
plan_head_after: 1dbfee880f521e9e4fa7dcc79ca7f45cf5230575
commits: 2

tech-stack:
  added: []
  patterns:
    - "The humidity board is read apart from the settings (LiveContext boardError), so an unreadable board hides only the board and card 4"
    - "Packable answers are computed once per /data answer and shared with later blocks through a local object, not a global"
    - "One selected-card variable and one detail panel on the page; Refresh keeps the key and reapplies it only when the new block is usable"

key-files:
  created:
    - src/BasketRisk/Briefing/Expiry.cls
    - src/BasketRisk/Briefing/Board.cls
    - src/BasketRisk/Briefing/Issues.cls
    - src/BasketRisk/Test/BriefingStockIssueTest.cls
  modified:
    - src/BasketRisk/Lot/Stock.cls
    - src/BasketRisk/Briefing/Data.cls
    - web/index.html

key-decisions:
  - "Stock.Context does not call Settings: both call a private Stock.Base, so Context keeps exactly its old errors (a bad OrderWindowDays cannot break the Lot API)"
  - "A closed-status test is the exact text closed, an empty status is open (the Stock.Holds rule); noBaskets includes other issues, as the oracle does"
  - "An other issue with an empty SCO description is labelled with its uid (the oracle has no such row; the live data has none)"

requirements-completed: [BRF-01, BRF-04]

coverage:
  - id: D1
    description: "Expiring stock card equals the key: 61,189 of 122,783 units (49.8%) in 51 lots, 5,091 units (4.1%) in 8 lots expired, 15 items"
    requirement: "BRF-01"
    verification:
      - kind: integration
        ref: "BriefingStockIssueTest#TestKeyExpiringCard and EXPIRING-REST-OK over GET /basketrisk/data"
        status: pass
      - kind: unit
        ref: "BriefingStockIssueTest#TestExpiryBoundary, TestExpiryItems, TestExpiryZeroStock, TestExpiryBadDate"
        status: pass
    human_judgment: false
  - id: D2
    description: "Open issues card and board equal the key: 3 open (3 humidity, 0 other), RECEIVING with no baskets, board complete at 2026-11-26T17:00"
    requirement: "BRF-04"
    verification:
      - kind: integration
        ref: "BriefingStockIssueTest#TestKeyBoardAndIssues and ISSUES-REST-OK (board, all four cards and suppliers equal the key)"
        status: pass
      - kind: unit
        ref: "BriefingStockIssueTest#TestCombine, TestIssuesOpen, TestIssuesHumidity, TestIssuesBaskets, TestUnreadableBoard, TestIncompleteBoardKeepsCount"
        status: pass
    human_judgment: false
  - id: D3
    description: "Lot API unchanged by the Stock refactor"
    requirement: "BRF-04"
    verification:
      - kind: integration
        ref: "LotServiceTest, LotApiTest and scripts/check_lots.sh (CHECK-LOTS-OK cases=13)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Page: cards 3 and 4, banner, both panels, selection kept over Refresh, unavailable states"
    requirement: "BRF-01"
    verification:
      - kind: other
        ref: "web/index.html script run in a DOM stub against the live answer and four edited answers (incomplete, unreadable, zero stock, long lists); node --check of the script"
        status: pass
    human_judgment: true

duration: about 35 min
completed: 2026-12-06
status: complete
---

# Phase 5 Plan 06: Expiring stock, open issues and the humidity board Summary

**GET /basketrisk/data now carries the humidity board, the expiring stock card and the open issues card, equal to the answer key, with the 8 packable answers read once and the board kept consistent across them; the page shows cards 3 and 4, the humidity banner and both detail panels.**

## Accomplishments

- `Stock.Settings` returns today, the expiry and order windows and the uid prefix without touching the board. `Context` keeps its signature, errors and outputs (it shares a private `Base` with `Settings`).
- `Briefing.Expiry` classes every lot with stock by `Stock.Reason` (day 21 is not expiring, day 20 is, before today is expired and outside expiring). Unreadable dates or quantities are an error, so the card is unavailable and never a lower count. Zero stock gives null percentages, an empty table gives noData.
- `Briefing.Board.Packables` runs `Lot.Packable` for each of the 8 baskets with the board read first, then `Stock.HoldsAndBoard` once more; `Combine` keeps `complete` only when the first read, every packable read and the last read are complete with the same hour.
- `Briefing.Issues` lists every non-closed `SC_Data.Issue` row. Humidity rows (prefix plus a `BasketRiskZone` id) carry the zone level and the baskets with units held there (sum of the packable `heldLots`), most units first then basket id.
- `Data.LiveContext` reads settings and board separately (`boardError`). An unreadable board makes `board` and card 4 unavailable with the PRODUCTION fix while the dates, cards 1 to 3 and the supplier table stay.
- Page: card 3 (value, two lines, first 3 items, "All n items..." note, or "No stock on hand"), card 4 (total, humidity/other, no-baskets line, incomplete warning), banner and header line "Humidity last evaluated", one selected card at a time with an accent border and "Show all baskets" label, the "Expiring units by item" and "Open issues" panels (384px scroll, sticky header). Refresh keeps the selected key; the panel reopens only if the new block is usable, otherwise the selection clears and the button is disabled.

### Evidence

- REST comparison (`setup_briefing.sh`, then GET /basketrisk/data as superuser):
  - `EXPIRING-REST-OK` (cards.expiring, cards.late and meta equal the key)
  - `ISSUES-REST-OK` (board, all four cards and suppliers equal the key)
- Board seen: `{"state":"ok","fix":null,"complete":true,"lastHour":"2026-11-26T17:00"}`
- Tests: `BriefingStockIssueTest BriefingSupplyTest BriefingOnTimeTest LotServiceTest LotApiTest` All PASSED; `bash scripts/check_lots.sh` CHECK-LOTS-OK cases=13; page script passes `node --check`; page file ASCII only, no HTML-string APIs.

## Task Commits

1. **Task 1 (tracer): Stock.Settings, expiring card, card selection and its panel** - `1de2866`. Tracer gate: REST card 3 equals the key and the Lot API tests stayed green, so expansion went ahead.
2. **Task 2: open issues card, consistent board, banner, issues panel** - `1dbfee8`.

Tests were written with the code in the same commit per task (no separate RED commit): I wrote the test class first but compiled and ran it with the implementation, so there is no recorded RED run.

## Decisions Made

- `Stock.Context` and `Stock.Settings` share a private `Stock.Base` instead of `Context` calling `Settings` (the plan's wording). Reason: `Settings` also validates `OrderWindowDays`, and routing `Context` through it would make a bad order window break the Lot API, against "unchanged errors".
- The "Level unknown" chip covers a humidity level that is empty or not critical/alert.
- Wording from the plan's flagged assumptions kept: unreadable board header "Humidity last evaluated: unavailable"; a basket in the panel reads "{name} {code}: {units} units". For Phase 6 polish: an issue with an empty status prints "No status".

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Silent early exit in Expiry.Card**
- **Found during:** Task 1, before the first compile
- **Issue:** a first draft used `quit` inside the lot loop for an unusable quantity, which would have dropped the remaining lots from the count without an error
- **Fix:** it now returns an error status naming the lot, so the card is unavailable (D-29)
- **Files modified:** src/BasketRisk/Briefing/Expiry.cls
- **Commit:** 1de2866

**2. [Rule 1 - Bug] Selection lost during loading**
- **Found during:** Task 1 DOM-stub run
- **Issue:** calling `applySelection` while the answer loads cleared the selected key (the model is null with no data)
- **Fix:** `suspendSelection` closes the panel and disables the buttons but keeps the key
- **Files modified:** web/index.html
- **Commit:** 1de2866

Besides these, the `Stock.Base` split above departs from the plan's "Context calls Settings". `Data.OrderWindowDays` was removed because `Stock.Settings` replaces it (no other caller).

## Issues Encountered

No browser was available in the environment, so the page was exercised through a small DOM stub (scratchpad, not committed) running the real script against the live JSON and edited copies of it. It covers render, selection, Refresh and the unavailable/incomplete/zero states, but not layout, sticky headers or the stretched card hit area. Those need the human check below.

## Known Stubs

- `web/index.html`: the Basket Risk Board section still holds only its heading and Loading (05-08), and the card buttons of cards 3 and 4 open their detail panel but do not filter the board yet (05-08/05-09). Both are already recorded in `.planning/WINDOWS.md` (entries 4 and 5); no new entry added.

## Threat Flags

None. No new endpoint or write path: the new classes only read, and the page inserts text through `textContent` and created nodes (T-05-22).

## Human check pending (end-of-phase UAT)

Open http://localhost:52773/basketrisk/index.html, sign in, see four cards in the order on-time, late POs, expiring, open issues. Select card 3, then card 4, and see each panel. With card 4 selected press Refresh briefing and see it stay selected with its panel. With the board in state A there is no banner.

## Self-Check: PASSED

- FOUND: src/BasketRisk/Briefing/Expiry.cls, Board.cls, Issues.cls, src/BasketRisk/Test/BriefingStockIssueTest.cls, web/index.html
- FOUND: 1de2866 and 1dbfee8 are ancestors of HEAD; `git rev-list --count` from the ledger base is 2
- Compile: COMPILE-ERRORS=0; all five test classes passed; check_lots.sh CHECK-LOTS-OK
