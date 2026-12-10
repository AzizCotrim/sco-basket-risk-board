---
phase: 05-monday-briefing
verified: 2026-12-10T23:45:00Z
status: passed
score: 113/113 must-haves verified
covered_files:
  - .gitignore
  - .planning/phases/05-monday-briefing/05-01-PLAN.md
  - .planning/phases/05-monday-briefing/05-01-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-02-PLAN.md
  - .planning/phases/05-monday-briefing/05-02-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-03-PLAN.md
  - .planning/phases/05-monday-briefing/05-03-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-04-PLAN.md
  - .planning/phases/05-monday-briefing/05-04-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-05-PLAN.md
  - .planning/phases/05-monday-briefing/05-05-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-06-PLAN.md
  - .planning/phases/05-monday-briefing/05-06-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-07-PLAN.md
  - .planning/phases/05-monday-briefing/05-07-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-08-PLAN.md
  - .planning/phases/05-monday-briefing/05-08-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-09-PLAN.md
  - .planning/phases/05-monday-briefing/05-09-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-10-PLAN.md
  - .planning/phases/05-monday-briefing/05-10-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-11-PLAN.md
  - .planning/phases/05-monday-briefing/05-11-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-12-PLAN.md
  - .planning/phases/05-monday-briefing/05-12-SUMMARY.md
  - .planning/phases/05-monday-briefing/05-13-PLAN.md
  - .planning/phases/05-monday-briefing/05-13-SUMMARY.md
  - README.md
  - data/briefing-expected.json
  - docs/openapi.json
  - powerbi/basket-risk-board.pbit
  - powerbi/screenshots/supplier-ranking.png
  - powerbi/screenshots/supplier-selected.png
  - scripts/briefing_oracle.py
  - scripts/check_briefing.sh
  - scripts/compile.sh
  - scripts/lot_oracle.py
  - scripts/preview_briefing.py
  - scripts/setup_briefing.sh
  - scripts/test_briefing_oracle.py
  - scripts/test_preview_briefing.py
  - src/BasketRisk/API/Briefing.cls
  - src/BasketRisk/Briefing/Board.cls
  - src/BasketRisk/Briefing/Data.cls
  - src/BasketRisk/Briefing/Detail.cls
  - src/BasketRisk/Briefing/Expiry.cls
  - src/BasketRisk/Briefing/Format.cls
  - src/BasketRisk/Briefing/Issues.cls
  - src/BasketRisk/Briefing/OnTime.cls
  - src/BasketRisk/Briefing/Supply.cls
  - src/BasketRisk/Briefing/Week.cls
  - src/BasketRisk/Humidity/Impact.cls
  - src/BasketRisk/Lot/Stock.cls
  - src/BasketRisk/Setup/BIViews.cls
  - src/BasketRisk/Setup/Briefing.cls
  - src/BasketRisk/Test/BriefingApiTest.cls
  - src/BasketRisk/Test/BriefingBoardTest.cls
  - src/BasketRisk/Test/BriefingDetailTest.cls
  - src/BasketRisk/Test/BriefingOnTimeTest.cls
  - src/BasketRisk/Test/BriefingStockIssueTest.cls
  - src/BasketRisk/Test/BriefingSupplyTest.cls
  - src/BasketRisk/Test/BriefingViewsTest.cls
  - src/BasketRisk/Test/BriefingWeekTest.cls
  - src/BasketRisk/TestSupport/BriefingDataProbe.cls
  - src/BasketRiskFront/Briefing.cls
  - web/index.html
covered_digest: "v4:sha256:d3b2d309ab55f2032195af923858e9a640d17c8f23043ec620213744291d6952"
behavior_unverified: 0
overrides_applied: 1
overrides:
  - must_have: "src/BasketRisk/API/Briefing.cls provides %CSP.REST dispatch with GET /index.html and GET /data"
    reason: "Dispatch moved to BasketRiskFront.Briefing so a browser gets the Basic challenge (05-FIX-signin.md)"
    accepted_by: "Aziz Cotrim"
    accepted_at: "2026-12-07T21:02:29Z"
re_verification:
  previous_status: gaps_found
  previous_score: 112/113
  gaps_closed:
    - "05-07.1: scripts/check_briefing.sh is the four-way check and ends in CHECK-BRIEFING-OK (fixed in c59b376: the oracle hashes only the SOFTPRODUCTS list; key refreshed, only inputs.exposure_sha256 changed)"
  gaps_remaining: []
  regressions: []
coincidental_reliance_items:
  - truth: "Who to chase lists the suppliers behind the late POs the card counts"
    reason: undeclared-precondition
    harden: "SuppliersBlock iterates SC_Data.Supplier; it relies on every in-transit shipment's supplier having a Supplier row (deferred-items.md)"
  - truth: "Store orders at risk follow the D-21 rule for every open order"
    reason: undeclared-precondition
    harden: "Impact.Orders compares requestedDeliveryDate; an OPEN order without one would not count (review WR-02, deferred)"
  - truth: "The Power BI views carry the page's late and on-time rules"
    reason: undeclared-precondition
    harden: "The views have no untrusted-row rule and do not check that the KPI definition is Active and unchanged (deferred-items.md)"
---

# Phase 5: Monday Briefing Verification Report

**Phase Goal:** As Sam, I want one Monday briefing page with 4 KPIs that point to affected baskets, so that I see this week's risk at a glance.
**Verified:** 2026-12-10T23:45:00Z
**Status:** passed
**Re-verification:** Yes, after gap closure (commit c59b376). The previous report (gaps_found, 112/113) had one gap, in the checking tool.

The phase goal holds on the running instance and the single gap is closed. `bash scripts/check_briefing.sh` (full run, all nine checks) now prints `CHECK-BRIEFING-OK`. The screen reader test (`05-UAT.md` test 5) was deferred by the author on 2026-12-07 and was dropped from the backlog by the author on 2026-12-10 (the ARIA markup is in the page; no real screen reader run). The author confirmed on 2026-12-10 that it is not needed to close this phase, so it is a recorded deferral, not an open human item. No gap and no blocker remain.

## Gap closure check (c59b376)

| Check | Evidence | Result |
|---|---|---|
| Fix is what the commit says | `git show c59b376`: `scripts/briefing_oracle.py` gains `soft_list_sha256()`, which reads the list with the zone oracle's `read_soft_items` and hashes `",".join(items)`; `build()` uses it for `inputs.exposure_sha256`. The rest of the file is untouched (11 lines added, 1 changed) | OK |
| Key diff touches one field only | `git diff c59b376~1 c59b376 -- data/briefing-expected.json`: one line changed, `inputs.exposure_sha256` from `9016736700...` to `239b3ff3b6d3...`. Every other key, including all data values, `dump_sha256` and the other `inputs` hashes, is unchanged | OK |
| Prohibition 05-01 (key never regenerated to match IRIS output, no figure, threshold or KPI definition change) | No data value, threshold, KPI definition or state field moved. The new hash is a provenance record of the soft-product list, which the oracle reads from the class and the human author owns. `git diff --stat c59b376~1 HEAD` shows only three files: the key, the oracle and its test, and no `.cls` file | Holds |
| Regression test added | `scripts/test_briefing_oracle.py` +19 lines. `python3 -I scripts/test_briefing_oracle.py`: `Ran 138 tests ... OK` (was 136) | OK |
| Full check | `bash scripts/check_briefing.sh`: `CHECK-BRIEFING-OK sections=meta,board,cards,suppliers,baskets[].basket,baskets[].name,baskets[].packable,baskets[].orders,baskets[].held,views.default,views.issues,baskets[].late,baskets[].expiring,baskets[].suppliers,views.onTime,views.late,views.expiring,baskets[].detail,thisWeek checks=oracle,service,rest,kpi,sql,auth,page,openapi,bi` | OK |
| Other host tests | `test_briefing_polish.py`: 30 OK. `test_preview_briefing.py`: 14 OK | OK |
| Working tree | `git status`: only this report (modified) and `.planning/research/` (untracked, not part of the phase). No source file edited by this pass | OK |

One observation. The hash design is now sound: it covers only the part of `Exposure.cls` the oracle reads, so an unrelated edit of the class (like the earlier `LINKTABLE` change) no longer breaks the check. A change to the soft-product list still does, which is intended (that list is an author decision).

## Delta since the first verification (carried over)

| Changed file | What changed | Effect found |
|---|---|---|
| `web/index.html` | CSS only and one `classList.add("components")` on the detail table | `CHECK page` passes; script parses; ASCII only; no timer, no `innerHTML`; polish tests 30 OK |
| `src/BasketRisk/Lot/Stock.cls` | `Stock.Level` calls `BasketRisk.Issue.Details.Level` | `CHECK service`, `rest` and `check_lots.sh` pass |
| `scripts/briefing_oracle.py` | `ORDER BY` of the line dumps, now also the soft-list hash | Host tests 138 OK; fresh dump matches the key |
| `data/briefing-expected.json` | Only `inputs.dump_sha256` (Phase 6) and `inputs.exposure_sha256` (c59b376) changed. No data value changed | Check against live: all values equal |
| `.gitignore`, `05-01-SUMMARY.md`, `README.md`, screenshots | Phase 6 housekeeping and retaken screenshots | Figures in the screenshots equal the key; README points to `check_briefing.sh` at lines 52 and 128, which now ends in OK |

## Goal Achievement

### Evidence terms

- **CHK-full**: `bash scripts/check_briefing.sh` (all nine checks, oracle and auth included) printed `CHECK-BRIEFING-OK`, run in this pass.
- **HOST**: `test_briefing_oracle.py` 138 OK, `test_preview_briefing.py` 14 OK, `test_briefing_polish.py` 30 OK, run in this pass.
- **Carried over from the previous report (run 2026-12-10, no relevant file changed since except the three in c59b376)**: `check_lots.sh` `CHECK-LOTS-OK cases=13`; anonymous requests to both routes answer 401 with `WWW-Authenticate: Basic`; zip listing of the `.pbit` holds 8 entries and no `DataModel`.
- **Human evidence**: `05-UAT.md` (status complete, 11 pass, 1 skipped) and `05-HUMAN-CHECKS.md`, reported by the author. Not repeated here.
- **Not rerun**: the IRIS unit-test classes and `BriefingApiTest` (it creates security objects). Their stored results are not claimed as fresh evidence for `Stock.cls`.

### Observable Truths

Rows 1 to 6 are the ROADMAP success criteria; rows 7 to 113 are the 107 plan truths.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | SC1: `web/index.html` served by IRIS shows 4 KPIs | VERIFIED | CHK-full page and rest; author's browser check |
| 2 | SC2: on-time per supplier from the cube and an SCO KPI | VERIFIED | CHK-full kpi: 673 late of 1667 delivered, per supplier |
| 3 | SC3: promised late and overdue are two separate numbers | VERIFIED | CHK-full sql: 22 overdue POs (12,840 units), 48 promised late (20,562), 9 both |
| 4 | SC4: expiring share (21 days) and open issues | VERIFIED | CHK-full sql: 61,189 of 122,783 (49.8%); 3 open issues |
| 5 | SC5: each KPI points to the baskets it affects | VERIFIED | CHK-full views onTime, late, expiring, issues; author's card checks |
| 6 | SC6: interactive Power BI report, late suppliers to POs to baskets | VERIFIED (human) | Author opened the committed `.pbit`, clicked a supplier, filter and clear worked (`05-UAT.md` test 1); screenshots equal the key |
| 7-12 | 05-01.1 to 05-01.6 key from the stdlib oracle, late supply, on-time, statuses, expiry | VERIFIED | HOST 138 OK; CHK-full oracle |
| 13-18 | 05-01.7 to 05-01.12 open issues, order, boundaries, formatting, `bi` section | VERIFIED | HOST; CHK-full bi |
| 19 | 05-02.1 anonymous 401 with Basic challenge | VERIFIED | curl (carried over); CHK-full auth |
| 20-25 | 05-02.2 to 05-02.7 role, page bytes, idempotent setup, KPI definition | VERIFIED | CHK-full page, rest, kpi, auth |
| 26-29 | 05-03.1 to 05-03.4 Power BI connection steps and port probe | VERIFIED | README "Power BI"; 05-03/05-12 summaries |
| 30-41 | 05-04.1 to 05-04.12 late and on-time cards, Who to chase, guards, states | VERIFIED | CHK-full; HOST polish tests |
| 42-49 | 05-05.1 to 05-05.8 key part 2, five views, This week | VERIFIED | CHK-full service and rest |
| 50-59 | 05-06.1 to 05-06.10 expiring and issues cards, banner, Stock.Context unchanged | VERIFIED | CHK-full; LOTS 13 cases |
| 60 | 05-07.1 four-way check ends in `CHECK-BRIEFING-OK` | VERIFIED | CHK-full prints `CHECK-BRIEFING-OK` with all nine checks (was FAILED, closed by c59b376) |
| 61-66 | 05-07.2 to 05-07.7 precondition, kpi/sql/auth/page sections, OpenAPI, preview, README | VERIFIED | CHK-full; HOST 14 OK; README |
| 67-74 | 05-08.1 to 05-08.8 board, one order rule, default and issues views | VERIFIED | CHK-full views |
| 75-83 | 05-09.1 to 05-09.9 late, expiring, supplier columns and views | VERIFIED | CHK-full |
| 84-90 | 05-10.1 to 05-10.7 row expansion | VERIFIED | CHK-full `baskets[].detail`; author's row checks |
| 91-100 | 05-11.1 to 05-11.10 This week | VERIFIED | CHK-full `thisWeek`, openapi |
| 101-108 | 05-12.1 to 05-12.8 four BI views equal the key | VERIFIED | CHK-full bi |
| 109 | 05-13.1 one page, three tables, today | VERIFIED | Screenshots read |
| 110 | 05-13.2 click filters and clears, no slicer | VERIFIED (human) | Author's check, `05-UAT.md` test 1 |
| 111-113 | 05-13.3 colours, 05-13.4 no data in template, 05-13.5 documented behaviour | VERIFIED | Screenshots; zip listing; README |

**Score:** 113/113 truths verified (0 behavior-unverified).

### Prohibitions

- **Test tier (16):** 12 verified with wired enforcement (HOST stop tests and loopback test, API-UT and role read, `*.pbix` ignored and none tracked, state and block tests, TestOrdersEqualChain, TestNoAdvice and others). Four have no complete wired enforcement (05-04 tests never change the real KPI, 05-10 no link leaves the row detail, 05-12 views only read, 05-13 no data in the `.pbit`). The author accepted the one-off inspection on 2026-12-07 (`05-UAT.md` test 12). Flagged as before, not silently passed.
- **Judgment tier (6):** 05-01, 05-02, 05-05, 05-07, 05-08 and 05-13 were confirmed by the author (`05-UAT.md` tests 6 to 11). Re-check for 05-01 in this pass: the key moved after sign-off only in `inputs.dump_sha256` (Phase 6) and `inputs.exposure_sha256` (c59b376). No data value, figure, threshold or KPI definition changed. Prohibition still holds.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/BasketRisk/Briefing/*.cls` (9) | Service rules | VERIFIED | Called from `Data.Build`; output equals the key live |
| `web/index.html` | The page | VERIFIED | Served equal to the file (CHK page) |
| `src/BasketRisk/API/Briefing.cls` | 05-02 asked for `Extends %CSP.REST` | PASSED (override) | Dispatch moved to `src/BasketRiskFront/Briefing.cls`; override carried over unchanged |
| `src/BasketRisk/Setup/{Briefing,BIViews}.cls`, `scripts/*` | Setup, views, oracle, check, preview | VERIFIED | `check_briefing.sh` full run OK |
| `data/briefing-expected.json` | Key | VERIFIED | Provenance hash now matches the soft list |
| `docs/openapi.json`, `README.md` | API, docs | VERIFIED | CHK openapi |
| `powerbi/basket-risk-board.pbit`, screenshots | Report | VERIFIED | Opened by the author |

### Key Link Verification

All links WIRED (8 patterns the tool cannot parse were checked by search). `Stock.Level` to `BasketRisk.Issue.Details.Level` exists and is exercised by the live hold read behind the board state.

### Data-Flow Trace (Level 4)

| Artifact | Data | Source | Real data | Status |
|---|---|---|---|---|
| Cards 1 to 4, supplier table, board | KPIs, lots, issues | SCO KPI engine, `SC_Data.*`, `SC_Data.Issue` | yes (CHK-full sql and kpi compare them with independent queries) | FLOWING |
| Power BI tables | views | four `BasketRisk_BI` views | yes (CHK-full bi) | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Live data equals the key, full check | `bash scripts/check_briefing.sh` | `CHECK-BRIEFING-OK`, nine checks | PASS |
| Oracle host tests | `python3 -I scripts/test_briefing_oracle.py` | 138 OK | PASS |
| Page polish tests | `python3 -I scripts/test_briefing_polish.py` | 30 OK | PASS |
| Preview tests | `python3 -I scripts/test_preview_briefing.py` | 14 OK | PASS |

### Probe Execution

No `scripts/*/tests/probe-*.sh` exists. Skipped.

### Requirements Coverage

All six IDs appear in plan frontmatter and in REQUIREMENTS.md; none is orphaned.

| Requirement | Source plans | Status | Evidence |
|---|---|---|---|
| BRF-01 page served with 4 KPIs | 02, 04, 05, 06, 07, 08, 11 | SATISFIED | Truth 1 |
| BRF-02 on-time per supplier, cube and SCO KPI | 01, 02, 04, 07 | SATISFIED | Truth 2 |
| BRF-03 promised late and overdue separate | 01, 04, 07 | SATISFIED | Truth 3 |
| BRF-04 expiring share and open issues | 01, 06, 07 | SATISFIED | Truth 4 |
| BRF-05 each KPI points to baskets | 05, 08, 09, 10 | SATISFIED | Truth 5 |
| BRF-06 interactive Power BI report | 01, 03, 12, 13 | SATISFIED | Truth 6 (author-confirmed) |

### Anti-Patterns Found

No `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` or `PLACEHOLDER` in `web/index.html`; no `innerHTML` or timer. No blocker. Deferred review items (WR-02, WR-03, WR-05, WR-06, IN-01 to IN-08), the UI-review warnings, and the Power BI screenshots with Portuguese buttons are unchanged warnings. The earlier advisory about the answer key hashing the whole `Exposure.cls` is resolved by c59b376 and removed from `coincidental_reliance_items`.

### Deferred (not blocking)

1. **Screen reader on `web/index.html`** (`05-UAT.md` test 5): deferred by the author on 2026-12-07, dropped from the backlog by the author on 2026-12-10 (the ARIA markup is in the page; no real screen reader run).

### Gaps Summary

None. The one gap from the previous report is closed and independently confirmed. The phase goal is achieved; only the deferred accessibility test remains.

---

_Verified: 2026-12-10T23:45:00Z_
_Verifier: Claude (gsd-verifier)_
