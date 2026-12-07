---
phase: 05-monday-briefing
plan: 11
subsystem: ui
tags: [objectscript, briefing, this-week, openapi]

requires:
  - phase: 05-monday-briefing
    provides: "answer key part 2 with data.thisWeek (05-05), the blocks of GET data: cards, views.default, baskets, suppliers (05-04 to 05-10), D-37 decision continue (05-09)"
provides:
  - "BasketRisk.Briefing.Week: the four This week sentences, built from the blocks of the same answer"
  - "thisWeek in the body of GET /basketrisk/data, in its contract position after board"
  - "This week block at the top of web/index.html"
  - "check path thisWeek in scripts/check_briefing.sh, thisWeek in the BriefingData schema, README row"
affects: [05-12, 05-13, phase-05-uat, phase-06]

actuals:
  tokens: 9842
  tasks: 2
  commits: 5

tech-stack:
  added: []
  patterns: ["A sentence is written only from blocks already in the body; a missing figure throws and the theme reads unavailable, never zero"]

key-files:
  created:
    - src/BasketRisk/Briefing/Week.cls
    - src/BasketRisk/Test/BriefingWeekTest.cls
  modified:
    - src/BasketRisk/Briefing/Data.cls
    - web/index.html
    - scripts/check_briefing.sh
    - docs/openapi.json
    - README.md

key-decisions:
  - "05-11 executor choice, not an author rule: a This week theme with state noData reads '{Theme}: unavailable.' followed by the existing load-the-dataset line"
  - "05-11 executor choice, not an author rule: 'No supplier PO is overdue today.' is not said while the late card of the same answer counts overdue POs; the theme is unavailable instead"

patterns-established:
  - "Server sentences: one helper per theme, each in its own try, returning {theme, state, fix, text} or {theme, state, fix}"

requirements-completed: [BRF-01]

coverage:
  - id: D1
    description: "The four server sentences (packable, supplier, expiring, issues) equal the answer key over the service classes and REST"
    requirement: BRF-01
    verification:
      - kind: integration
        ref: "bash scripts/check_briefing.sh (CHECK-BRIEFING-OK, sections end in thisWeek)"
        status: pass
      - kind: unit
        ref: "src/BasketRisk/Test/BriefingWeekTest.cls#TestAnswerKey"
        status: pass
    human_judgment: false
  - id: D2
    description: "Sentence forms, ties, zero cases, incomplete and unreadable board, per-theme failure and no advice (D-14, D-24, D-29, D-39, D-43)"
    requirement: BRF-01
    verification:
      - kind: unit
        ref: "bash scripts/run_tests.sh BriefingWeekTest (11 methods)"
        status: pass
    human_judgment: false
  - id: D3
    description: "This week block at the top of the page: Loading, four lines, unavailable form with the fix line, wrapping"
    requirement: BRF-01
    verification:
      - kind: other
        ref: "node --check of the page script; DOM stub run of the page script over the preview fixtures (scratchpad, not committed)"
        status: pass
    human_judgment: true
    rationale: "Layout and readability were not seen in a real browser; browser sign-in for /basketrisk does not work yet (WINDOWS entry 7)"
  - id: D4
    description: "This week in the README Monday briefing table and in the BriefingData schema of docs/openapi.json"
    verification:
      - kind: other
        ref: "WEEK-README-OK and WEEK-OPENAPI-OK acceptance checks; python3 -I scripts/check_openapi.py (OPENAPI-KEYS-OK cases=13)"
        status: pass
    human_judgment: false

duration: 4min
completed: 2026-12-07
status: complete
plan_head_before: 1910761b033b5961ccc4df64b934f6526a378686
plan_head_after: c235d1cfc202f65e378f54e3d21cb4a3944b0918
---

# Phase 5 Plan 11: This week Summary

**Four server-written sentences (packable, supplier, expiring, issues) now open the Monday briefing, equal to the answer key over the service classes and REST, each failing on its own.**

## Performance

- **Duration:** about 4 min from the start of Task 1 (context reading not counted)
- **Started:** 2026-12-07T09:51:06Z
- **Completed:** 2026-12-07T09:54:19Z
- **Tasks:** 2
- **Files modified:** 7

## The four sentences as served (today 2026-12-11)

1. `Cannot be packed today: Winter Wonderland Grand Basket (35 if lots held in STORAGE/DOCK are cleared), Office Party Sharing Tray (95 if lots held in DOCK/STORAGE are cleared), Peppermint Lovers Basket (35 if lots held in STORAGE/DOCK are cleared), Gingerbread House Kit Basket (70 if lots held in STORAGE/DOCK are cleared), Classic Holiday Cookie Basket (303 if lots held in DOCK/STORAGE are cleared).`
2. `Most overdue POs: Cocoa Ridge Chocolatiers, 8 overdue.`
3. `Most expiring stock: Butter Sugar Cookies (12 ct), 18,894 units within 21 days, earliest Dec 14, 2026.`
4. `Open issues: 3. Humidity: DOCK critical, RECEIVING critical, STORAGE alert. Other: 0.`

## Check line

```
CHECK-BRIEFING-OK sections=meta,board,cards,suppliers,baskets[].basket,baskets[].name,baskets[].packable,baskets[].orders,baskets[].held,views.default,views.issues,baskets[].late,baskets[].expiring,baskets[].suppliers,views.onTime,views.late,views.expiring,baskets[].detail,thisWeek checks=oracle,service,rest,kpi,sql,auth,page,openapi
```

## Accomplishments

- `Week.Build` reads only meta, board, cards, views.default, baskets and suppliers of the answer, so a sentence cannot show another figure than the page below it.
- A failed or missing source reads `{Theme}: unavailable. {fix}`: an unread basket list is never "All 0 baskets can be packed today.", and a board order that leaves a basket out makes the packable theme unavailable.
- The page shows This week first, with Loading while the request is in flight, and all server text goes through textContent (T-05-37).

## Task Commits

1. **Task 1: packable and issues sentences (tracer)** - `545d6b0` (test), `3413186` (feat)
2. **Task 2: supplier and expiring sentences, check path, README** - `2ad7415` (test), `05ffb2a` (feat), `c235d1c` (docs)

TDD: both test commits were run and failed before their implementation (first: class does not exist; second: supplier and expiring still unavailable). `TestSupplierNeverGuesses` already passed in the second RED run, because the placeholder answered unavailable.

Tracer gate: the Task 1 verify was run again after its commit and passed (`WEEK-TRACER-OK`) before Task 2 started.

## Decisions Made

Executor choices, not author rules:

- **noData theme on the page:** the plan gives one form for every entry that is not ok, and a noData entry has no fix line. It reads `{Theme}: unavailable. Load the CrunchCo dataset (see the README), then press Refresh briefing.`
- **OpenAPI:** `thisWeek` is marked nullable, because `Data.Build` leaves it null if the block cannot be built at all (the page then shows four unavailable lines). `text` is listed as a property but not required, because only an ok entry has it.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing critical check] "No supplier PO is overdue today." could contradict the late card**
- **Found during:** Task 2
- **Issue:** the sentence reads the supplier table, which lists only the suppliers of `SC_Data.Supplier`. An overdue PO of a supplier missing from that table would have read as no overdue PO.
- **Fix:** when the highest count of the table is 0 and `cards.late.overduePos` is above 0, the supplier theme is unavailable with the generic fix line.
- **Files modified:** `src/BasketRisk/Briefing/Week.cls`, `src/BasketRisk/Test/BriefingWeekTest.cls` (`TestSupplierNeverGuesses`)
- **Verification:** BriefingWeekTest passes; check_briefing.sh equals the key
- **Committed in:** `05ffb2a`

**2. [Rule 2 - Missing critical check] Guards against reassuring sentences from missing data**
- **Found during:** Tasks 1 and 2
- **Issue:** an empty basket list, a missing figure or a short board order could have produced a sentence that reads as good (T-05-38).
- **Fix:** each of those makes its theme unavailable. Tests: `TestPackableNeverGuesses` and the missing-figure assertions.
- **Committed in:** `3413186`, `05ffb2a`

---

**Total deviations:** 2 auto-fixed (both Rule 2). No new threshold, rule or advice.

## Verification

| Check | Result |
|---|---|
| `compile.sh BasketRisk/Briefing BasketRisk/Test/BriefingWeekTest.cls` | `@@COMPILE-ERRORS=0` |
| `run_tests.sh` with the seven Briefing classes | All PASSED |
| `check_briefing.sh` | CHECK-BRIEFING-OK, sections include thisWeek |
| `check_openapi.py` | OPENAPI-KEYS-OK cases=13 |
| `test_briefing_oracle.py` / `test_preview_briefing.py` | 136 / 14 tests OK |
| Page script `node --check` | PAGE-JS-OK |
| Acceptance greps (advice words 0, zero sentence 1, README, schema) | as expected |

`setup_briefing.sh` was run to install the page, as the plan's verify says; it changes no existing role or web application. `data/briefing-expected.json` was not edited.

## Issues Encountered

- A pre-existing limit outside this plan is recorded in `deferred-items.md`: "Who to chase" omits a supplier that is not in `SC_Data.Supplier`.

## Known Stubs

None.

## Notes for end of phase UAT

- Browser sign-in for `/basketrisk` still does not work (WINDOWS entry 7, open, not part of this plan). To look at the block in a browser use `python3 -I scripts/preview_briefing.py`.
- `--state incomplete` of the preview only flips the board flag: the fixture sentences are printed as sent, without the incomplete suffix, and the banner shows. The suffix itself is covered by `TestIncompleteBoard`.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- The HTML briefing has This week, four cards, the board with row detail and Who to chase.
- Ready for 05-12. Open: the author's decision on browser sign-in before Phase 5 UAT.

---
*Phase: 05-monday-briefing*
*Completed: 2026-12-07*

## Self-Check: PASSED

Both created files exist and the five task commits are ancestors of HEAD.
