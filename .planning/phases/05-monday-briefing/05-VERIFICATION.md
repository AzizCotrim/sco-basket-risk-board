---
phase: 05-monday-briefing
verified: 2026-12-07T19:05:00Z
status: human_needed
score: 111/113 must-haves verified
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
covered_digest: "v4:sha256:a498cfcad5aeae42d5bec1e53cae25368d4d9f170081e77bee6245da6234c348"
behavior_unverified: 2
overrides_applied: 1
overrides:
  - must_have: "src/BasketRisk/API/Briefing.cls provides %CSP.REST dispatch with GET /index.html and GET /data"
    reason: "Dispatch moved to BasketRiskFront.Briefing so a browser gets the Basic challenge (05-FIX-signin.md)"
    accepted_by: "Aziz Cotrim"
    accepted_at: "2026-12-07T21:02:29Z"
behavior_unverified_items:
  - truth: "SC6: an interactive Power BI report connected to the SCO data goes from late suppliers to POs to baskets"
    test: "Open the committed powerbi/basket-risk-board.pbit in Power BI Desktop and sign in so that it imports from localhost:1972"
    expected: "The four BasketRisk_BI views import, the page Which supplier to chase appears, and clicking Cocoa Ridge Chocolatiers filters Late POs and Affected baskets"
    why_human: "The file was changed by script (cached queries and SecurityBindings removed) after Power BI last opened a template; Power BI Desktop cannot be driven from here"
  - truth: "05-13: clicking a supplier in Supplier ranking filters Late POs and Affected baskets, and clicking again clears"
    test: "In the same opened template, click a supplier twice"
    expected: "First click filters both tables, second click clears the filter"
    why_human: "Native Power BI interaction; relationships and absence of overrides are present in the file, but the behaviour of this exact file was not exercised"
coincidental_reliance_items:
  - truth: "Who to chase lists the suppliers behind the late POs the card counts"
    reason: undeclared-precondition
    harden: "SuppliersBlock iterates SC_Data.Supplier; it relies on every in-transit shipment's supplier having a Supplier row (deferred-items.md)"
  - truth: "Store orders at risk follow the D-21 rule for every open order"
    reason: undeclared-precondition
    harden: "Impact.Orders compares requestedDeliveryDate; an OPEN order without one would not count (review WR-02, deferred; 0 such rows queried in this pass)"
  - truth: "The Power BI views carry the page's late and on-time rules"
    reason: undeclared-precondition
    harden: "The views have no untrusted-row rule and do not check that the KPI definition is Active and unchanged (deferred-items.md)"
human_verification:
  - test: "Open the committed powerbi/basket-risk-board.pbit in Power BI Desktop, sign in, import, then click Cocoa Ridge Chocolatiers twice"
    expected: "Four views import; one page titled Which supplier to chase with Business today Dec 11, 2026; the first click filters Late POs and Affected baskets, the second clears; status colours with no green"
    why_human: "This exact file has not been opened since it was edited by script (SC6 and one 05-13 truth)"
  - test: "Run python3 -I scripts/preview_briefing.py --state STATE and open http://127.0.0.1:8765/index.html for unavailable, incomplete, unreadable, notoday, empty, nodata, http401 and fail (plans 05-07, 05-08, 05-09, 05-11)"
    expected: "A failed block reads Unavailable with its fix line and no number; the supplier column is never 0 percent; notoday keeps card 1; empty shows No baskets affected under card 4; incomplete shows the banner"
    why_human: "05-HUMAN-CHECKS.md lists the error states as not checked by a person; only the page script was exercised by machine (stub DOM)"
  - test: "Narrow the browser window below 1024px and below 640px (plan 05-04)"
    expected: "Cards reflow to 2x2 and then 1 column; tables scroll inside their own box; the board stays readable"
    why_human: "Visual layout; not checked by a person, and 05-UI-REVIEW.md reports the board very hard to read at 375px"
  - test: "Open Peppermint Lovers Basket and a second basket, then press Refresh briefing (plan 05-10)"
    expected: "0 today with No lot to use, held lots in STORAGE and DOCK, late POs with tags, suppliers and stores; both rows stay open after Refresh"
    why_human: "The author confirmed expanding and collapsing a row and Refresh, not this combination or its content; machine check passed on a stub DOM"
  - test: "Use the page with the keyboard only and with a screen reader"
    expected: "Tab order follows reading order, focus ring visible, the live region announces the view line and unavailable blocks"
    why_human: "Screen reader and focus behaviour cannot be observed from here"
  - test: "Judgment prohibition 05-01: the answer key was never edited or regenerated to match IRIS output"
    expected: "Author confirms. Non-authoritative verdict: held (two key commits only, each before the code it covers; part 1 sections equal to commit 7ee79f2)"
    why_human: "unverified-prohibition - human review recommended"
  - test: "Judgment prohibition 05-02: no switch to %DB_SC, %All or a login form without asking"
    expected: "Author confirms. Non-authoritative verdict: held (live role holds %DB_SC:R only; the later sign-in change is recorded as author-approved plan B)"
    why_human: "unverified-prohibition - human review recommended"
  - test: "Judgment prohibition 05-05: This week recommends no action and applies no undecided rule"
    expected: "Author confirms. Non-authoritative verdict: held (sentences equal the key and state figures only; TestNoAdvice passed)"
    why_human: "unverified-prohibition - human review recommended"
  - test: "Judgment prohibition 05-07: the check sends no wrong password for an existing user and changes nothing"
    expected: "Author confirms. Non-authoritative verdict: held (script read: anonymous and random non-existent user only; GET, SELECT and print calls)"
    why_human: "unverified-prohibition - human review recommended"
  - test: "Judgment prohibition 05-08: the page never sorts or filters baskets itself"
    expected: "Author confirms. Non-authoritative verdict: held (no sort, filter or reverse call in web/index.html; viewRows prints view.order)"
    why_human: "unverified-prohibition - human review recommended"
  - test: "Judgment prohibition 05-13: no measure or column in the report recomputes a rule of the views"
    expected: "Author confirms. Non-authoritative verdict: held (only the two colour measures, mapping status to colour)"
    why_human: "unverified-prohibition - human review recommended"
  - test: "Test-tier prohibitions with no complete wired enforcement: 05-04 (tests never change the real KPI), 05-10 (no link leaves the row detail), 05-12 (views and procedures only read), 05-13 (no data inside the .pbit)"
    expected: "Author accepts the one-off inspection of each, or asks for a repository check (Phase 6). Inspection result in this pass: all four held"
    why_human: "unverified-prohibition - human review recommended (fail closed: no repository test or check fully enforces them)"
---

# Phase 5: Monday Briefing Verification Report

**Phase Goal:** As Sam, I want one Monday briefing page with 4 KPIs that point to affected baskets, so that I see this week's risk at a glance.
**Verified:** 2026-12-07T19:05:00Z
**Status:** human_needed
**Re-verification:** No, initial verification

No failed truth, missing artifact, unwired link or blocker was found. The status is `human_needed` because the committed Power BI template has not been exercised and some visual and judgment items have no human answer.

## Note on MVP mode

`user-story.validate` returns false for the goal: it reads "As Sam, I want one ..." and the pattern asks for "As a ..., I want to ...". As in phases 3 and 4, verification was not refused, because role, capability and outcome are all present. To follow the rule strictly, run `/gsd-mvp-phase 5`.

## User Flow Coverage

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Sam opens the page and signs in | Browser asks for a login, then the page loads | Anonymous GET of both routes: 401, `WWW-Authenticate: Basic`, 0 bytes (this pass); served page equals `web/index.html`; author confirmed the dialog and the loaded page (05-HUMAN-CHECKS.md) | pass |
| Sam reads This week | Four sentences | `thisWeek` equals the key over service and REST; page script renders four lines | pass |
| Sam reads the 4 KPIs | On-time, late POs, expiring, open issues | 59.6%; 22 overdue and 48 promised late; 49.8% expiring; 3 open issues (key equal to live, this pass) | pass |
| Sam selects a KPI card | Board filtered or ordered to the affected baskets | Four views equal the key; clicks on a stub DOM reorder the board as the server says; author confirmed in the browser | pass |
| Sam opens a basket and sees whom to chase | Row detail, supplier table | `baskets[].detail` and `suppliers` equal the key | pass |
| Sam uses Power BI to pick a supplier | Supplier to POs to baskets | Template and screenshots present; committed file not opened | needs human |
| Outcome: "so that I see this week's risk at a glance" | First screen answers what is at risk | This week and the cards are on the first screen; 05-UI-REVIEW.md reports the board starts at y=1167 at 1440 wide | pass, with that warning |

## Goal Achievement

### Evidence terms (all run in this pass unless said otherwise)

- **CHK**: `bash scripts/check_briefing.sh --only oracle,service,rest,kpi,sql,page,openapi,bi` printed `CHECK-BRIEFING-OK`. The `auth` check was left out (it logs in as a non-existent user); anonymous requests were probed with curl instead.
- **UT**: `run_tests.sh` on BriefingSupply, OnTime, StockIssue, Board, Detail, Week and Views tests: all passed.
- **API-UT**: BriefingApiTest was not rerun (it creates security objects). IRIS `%UnitTest_Result` shows its 8 methods passed at 2026-12-07 18:46:31, after the last code commit (6c9377d).
- **DOM**: the inline script of `web/index.html` run in node against a stub DOM with the fixtures of `preview_briefing.py`; 38 assertions passed. This is not a browser.
- **HOST**: `test_briefing_oracle.py` 136 tests OK, `test_preview_briefing.py` 14 OK, `check_openapi.py` OPENAPI-KEYS-OK cases=13.
- **CODE**: source read. The deployed non-test classes of this phase are identical to `src/` (Atelier compare; the only differences in the tree are generated Storage sections of older classes).

### Observable Truths

Rows 1 to 6 are the ROADMAP success criteria. Rows 7 to 113 are the 107 plan truths, listed as `plan.number`; none was merged away.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | SC1: `web/index.html` served by IRIS shows 4 KPIs | VERIFIED | CHK page and rest; DOM; author's browser check |
| 2 | SC2: on-time per supplier, from the cube and an SCO KPI | VERIFIED | CHK kpi (673 late of 1667, per supplier); `OnTime.Read` calls `KpiApiImpl.GetKpiValue` |
| 3 | SC3: promised late and overdue are two separate numbers | VERIFIED | CHK sql and rest: 22 / 12,840 and 48 / 20,562, 9 in both |
| 4 | SC4: expiring share (21 days) and open issues count | VERIFIED | CHK sql: 61,189 of 122,783 (49.8); 3 issues; window 21 |
| 5 | SC5: each KPI points to the baskets it affects | VERIFIED | CHK views onTime, late, expiring, issues; DOM card clicks |
| 6 | SC6: interactive Power BI report, late suppliers to POs to baskets | PRESENT_BEHAVIOR_UNVERIFIED | Template, relationships, 3 tables, screenshots present; committed file not opened |
| 7 | 05-01.1 key from stdlib oracle, committed alone before briefing code | VERIFIED | git: 7ee79f2 holds only the key, before the first briefing code |
| 8 | 05-01.2 oracle shares no code with IRIS | VERIFIED | CODE; HOST |
| 9 | 05-01.3 late supply figures | VERIFIED | CHK oracle and sql |
| 10 | 05-01.4 on-time with 8-hour tolerance | VERIFIED | CHK sql and kpi |
| 11 | 05-01.5 supplier statuses, strict comparison | VERIFIED | CHK; HOST |
| 12 | 05-01.6 expiring and expired figures | VERIFIED | CHK sql |
| 13 | 05-01.7 open issues, humidity and other | VERIFIED | CHK service and sql |
| 14 | 05-01.8 supplier table order | VERIFIED | CHK rest `suppliers` |
| 15 | 05-01.9 day and status boundaries | VERIFIED | HOST; UT TestDayBoundaries, TestStatusBoundaries |
| 16 | 05-01.10 percentage formatting | VERIFIED | HOST; UT TestPct |
| 17 | 05-01.11 `bi` section of the key | VERIFIED | CHK bi and oracle |
| 18 | 05-01.12 total order, stored id last | VERIFIED | HOST; UT order tests |
| 19 | 05-02.1 anonymous 401 with Basic challenge | VERIFIED | curl this pass |
| 20 | 05-02.2 role `%DB_SC:R` only, password only, no static files | VERIFIED | Live read: role resources `%DB_SC:R`, AutheEnabled 32, ServeFiles 0, role unconditional |
| 21 | 05-02.3 signed-in page bytes and data | VERIFIED | CHK page and rest |
| 22 | 05-02.4 setup safe to rerun, differences reported not rewritten | VERIFIED | API-UT TestRoleIdempotent, TestWebAppIdempotent, TestKpiEnsureIdempotent |
| 23 | 05-02.5 KPI definition values | VERIFIED | API-UT TestKpiDefinitionValues; CHK kpi |
| 24 | 05-02.6 engine answer recorded | VERIFIED | 05-NOTES.md; CHK kpi gives the same counts |
| 25 | 05-02.7 one ASCII page, no library, request or timer | VERIFIED | CHK page; no timer call in the page |
| 26 | 05-03.1 first Power BI step proves the connection | VERIFIED | README Connect; recorded answer in 05-12-SUMMARY.md |
| 27 | 05-03.2 README connection steps | VERIFIED | README "Power BI" |
| 28 | 05-03.3 port probe recorded | VERIFIED | 05-03-SUMMARY.md: True (record; not rerun) |
| 29 | 05-03.4 no checkpoint holding wave 2 | VERIFIED | Plan has no checkpoint task |
| 30 | 05-04.1 late card with both numbers and the both line | VERIFIED | DOM; CHK |
| 31 | 05-04.2 on-time card from engine counts | VERIFIED | DOM; CHK; CODE |
| 32 | 05-04.3 Who to chase | VERIFIED | CHK rest |
| 33 | 05-04.4 service and REST equal the key | VERIFIED | CHK |
| 34 | 05-04.5 engine guards and D-49 | VERIFIED | UT TestGuards, TestMissingKpi; CODE |
| 35 | 05-04.6 strict status on exact share | VERIFIED | UT TestStatusBoundaries |
| 36 | 05-04.7 late boundaries; untrusted rows unavailable | VERIFIED | UT TestDayBoundaries, TestBothCountedTwice, TestUntrustedRows |
| 37 | 05-04.8 request parameter changes nothing | VERIFIED | UT TestRequestIsolated |
| 38 | 05-04.9 loading state | VERIFIED | DOM: no old value in flight, button disabled |
| 39 | 05-04.10 header error and announcement | VERIFIED | DOM notoday fixture: header unavailable with fix line, card 1 kept, blocks counted |
| 40 | 05-04.11 card states | VERIFIED | DOM unavailable, nodata and failure; UT TestBlockStates; CODE (visual wrap: see human items) |
| 41 | 05-04.12 supplier table states | VERIFIED | UT TestBlockStates, TestSuppliersKpiFails; CODE (scroll: see human items) |
| 42 | 05-05.1 key part 2 alone, part 1 unchanged | VERIFIED | git 065340d; part 1 sections equal to 7ee79f2 |
| 43 | 05-05.2 per-basket packable, orders, held | VERIFIED | CHK oracle, service |
| 44 | 05-05.3 per-basket late, expiring, suppliers | VERIFIED | CHK |
| 45 | 05-05.4 five view orders and lines | VERIFIED | CHK; UT order tests |
| 46 | 05-05.5 four sentences | VERIFIED | CHK `thisWeek`; UT TestAnswerKey |
| 47 | 05-05.6 units counted once, id tie-break | VERIFIED | UT TestBasketLate, TestLateOrder |
| 48 | 05-05.7 empty views and zero blocks | VERIFIED | HOST; UT TestIssuesViewEmpty |
| 49 | 05-05.8 stable total order | VERIFIED | HOST; CHK oracle on a fresh dump |
| 50 | 05-06.1 expiring card equals the key | VERIFIED | CHK |
| 51 | 05-06.2 issues card and board equal the key | VERIFIED | CHK; UT TestKeyBoardAndIssues |
| 52 | 05-06.3 expiry boundary, bad date, zero stock | VERIFIED | UT TestExpiryBoundary, TestExpiryBadDate, TestExpiryZeroStock |
| 53 | 05-06.4 incomplete keeps count, unreadable is unavailable | VERIFIED | UT TestIncompleteBoardKeepsCount, TestUnreadableBoard; DOM |
| 54 | 05-06.5 board complete only when every read agrees | VERIFIED | UT TestCombine, TestBoardReadAfterIssues, TestBoardUnreadableAfterIssues |
| 55 | 05-06.6 Stock.Context unchanged for the Lot API | VERIFIED | `CHECK-LOTS-OK cases=13`; IRIS stored results: LotServiceTest 27/27 and LotApiTest 5/5 at 18:46:31, after the last code commit |
| 56 | 05-06.7 card 3 and 4 panels, one selected | VERIFIED | DOM; author's browser check |
| 57 | 05-06.8 Refresh keeps or clears the selection | VERIFIED | DOM: kept with panel when ok, cleared and disabled when unavailable |
| 58 | 05-06.9 banner, card and panel states | VERIFIED | DOM unreadable and incomplete; CODE (wrap: see human items) |
| 59 | 05-06.10 no extra edge category applied | VERIFIED | CODE |
| 60 | 05-07.1 four-way check | VERIFIED | CHK; a changed key figure gave `CHECK-BRIEFING-FAIL diffs=3`, exit 1 |
| 61 | 05-07.2 refuses another board state | VERIFIED | A changed `today` gave `CHECK-BRIEFING-PRECONDITION`, exit 2 |
| 62 | 05-07.3 kpi and sql sections | VERIFIED | CHK |
| 63 | 05-07.4 auth and page sections | VERIFIED | CODE; CHK page; curl for the anonymous half |
| 64 | 05-07.5 OpenAPI routes | VERIFIED | CHK openapi; HOST |
| 65 | 05-07.6 preview states, loopback only | VERIFIED | HOST test_binds_loopback_only; 9 states in the script |
| 66 | 05-07.7 README Monday briefing | VERIFIED | README, before "Power BI" |
| 67 | 05-08.1 board of 8 baskets | VERIFIED | CHK |
| 68 | 05-08.2 one store order rule | VERIFIED | UT TestOrdersEqualChain; no SalesOrder query in `Briefing/` |
| 69 | 05-08.3 default order | VERIFIED | CHK; UT TestDefaultOrder; DOM |
| 70 | 05-08.4 fallback order and unreadable board | VERIFIED | UT TestDefaultFallback, TestRowsUnreadableBoard |
| 71 | 05-08.5 open issues view | VERIFIED | CHK; DOM: 5 of 8 |
| 72 | 05-08.6 page computes no order | VERIFIED | CODE `viewRows`, `renderBoard` |
| 73 | 05-08.7 board states | VERIFIED | UT TestViewsNoBaskets; CODE; DOM nodata and empty fixtures |
| 74 | 05-08.8 ties on basket id | VERIFIED | UT TestDefaultOrder, TestIssuesOrder |
| 75 | 05-09.1 late, expiring, supplier columns | VERIFIED | CHK |
| 76 | 05-09.2 late view | VERIFIED | CHK; UT TestLateOrder; DOM |
| 77 | 05-09.3 expiring view | VERIFIED | CHK; UT TestExpiringOrder; DOM |
| 78 | 05-09.4 on-time view | VERIFIED | CHK; UT TestOnTimeOrder; DOM |
| 79 | 05-09.5 failed KPI, no fallback | VERIFIED | UT TestSuppliersKpiFails |
| 80 | 05-09.6 components from BOM | VERIFIED | CODE `Board.Components` |
| 81 | 05-09.7 zero, one, many copies | VERIFIED | CODE cell renderers |
| 82 | 05-09.8 units once per basket | VERIFIED | UT TestBasketLate |
| 83 | 05-09.9 D-37 decision recorded | VERIFIED | 05-09-SUMMARY.md: `D-37 decision: continue` |
| 84 | 05-10.1 row expands in six sections, no link | VERIFIED | DOM; no anchor in the page |
| 85 | 05-10.2 lots to use are usedLots | VERIFIED | UT TestComponentsFromAnswer; DOM Peppermint |
| 86 | 05-10.3 late PO rows and order | VERIFIED | UT TestLatePosOrder, TestLatePosUnits |
| 87 | 05-10.4 stores with orders at risk | VERIFIED | UT TestStoresPerBasket |
| 88 | 05-10.5 detail equals the key | VERIFIED | CHK `baskets[].detail` |
| 89 | 05-10.6 unreadable board sections | VERIFIED | UT TestDetailUnreadableBoard |
| 90 | 05-10.7 row expansion states | VERIFIED | UT detail tests; CODE; DOM (scroll and wrap: see human items) |
| 91 | 05-11.1 This week, four server sentences | VERIFIED | DOM; CHK |
| 92 | 05-11.2 packable sentence | VERIFIED | UT TestPackableSentence |
| 93 | 05-11.3 supplier sentence | VERIFIED | UT TestSupplierSentence; CHK |
| 94 | 05-11.4 expiring sentence | VERIFIED | UT TestExpiringSentence |
| 95 | 05-11.5 issues sentence | VERIFIED | UT TestIssuesSentence |
| 96 | 05-11.6 incomplete and unreadable board | VERIFIED | UT TestIncompleteBoard, TestUnreadableBoard |
| 97 | 05-11.7 failed theme stays alone, no advice | VERIFIED | UT TestThemeFails, TestNoAdvice |
| 98 | 05-11.8 thisWeek equals the key | VERIFIED | CHK |
| 99 | 05-11.9 page, README and schema carry This week | VERIFIED | CHK page and openapi; README |
| 100 | 05-11.10 This week states | VERIFIED | UT week tests; CODE `renderWeek`; DOM |
| 101 | 05-12.1 views built after the decision and connection | VERIFIED | Records in 05-09 and 05-12 summaries (record only) |
| 102 | 05-12.2 four versioned views | VERIFIED | `BIViews.cls`; CHK bi reads all four |
| 103 | 05-12.3 Context never has a NULL today | VERIFIED | UT TestBusinessToday, TestTodayNeverNull, TestContextRow |
| 104 | 05-12.4 SupplierRanking rules | VERIFIED | UT TestRankingRows, TestRankingBoundaries; CHK bi |
| 105 | 05-12.5 LatePOLine and SupplierBasket | VERIFIED | UT row and rule tests; CHK bi |
| 106 | 05-12.6 every view row equals the key | VERIFIED | CHK bi; UT |
| 107 | 05-12.7 setup installs views, reports the count | VERIFIED | CODE: `CREATE OR REPLACE`, `views=$views`; setup not rerun here |
| 108 | 05-12.8 BI boundaries | VERIFIED | UT TestStatusBoundary, TestLatePOLineBoundaries, TestPct |
| 109 | 05-13.1 one page with three tables and today | VERIFIED | Template layout read; screenshots |
| 110 | 05-13.2 click filters and clears, no slicer | PRESENT_BEHAVIOR_UNVERIFIED | Two relationships, no slicer, no interaction override; click not exercised on the committed file |
| 111 | 05-13.3 status colours | VERIFIED | Two measures bound in the ranking table; screenshots |
| 112 | 05-13.4 template without data, no `.pbix` | VERIFIED | 67 supplier names and PO ids: 0 hits (UTF-8, UTF-16LE); no `DataModel` entry; no tracked `.pbix` |
| 113 | 05-13.5 empty and error behaviour documented | VERIFIED | README "What the import shows" |

**Score:** 111/113 truths verified (2 present, behavior-unverified)

### Prohibitions

- **Test tier (16): 12 verified, 4 flagged.** Verified with wired enforcement: HOST oracle stop tests (05-01) and loopback test (05-07); API-UT and a live role read (05-02); `*.pbix` in `.gitignore` and none tracked (05-03); UT TestMissingKpi and TestBlockStates (05-04, two items); the oracle check holding the key to its own output, with part 1 also equal to its first commit (05-05); UT state tests and TestCallsPhase4Rules (05-06); TestOrdersEqualChain with no SalesOrder query (05-08); TestSuppliersKpiFails (05-09); TestNoAdvice (05-11).
  Flagged `unverified-prohibition - human review recommended`, because no repository test or check fully enforces them, although inspection in this pass found all four held: 05-04 tests never change the real KPI (search of the tests); 05-10 no link leaves the row detail (no anchor in the page; the check only forbids http addresses and external resources); 05-12 views only read (no write keyword in `BIViews.cls`); 05-13 no data inside the `.pbit` (zip scan).
- **Judgment tier (6): flagged, not passed silently.** `unverified-prohibition - human review recommended` for each; non-authoritative verdicts are in `human_verification` above.

### Required Artifacts

`verify.artifacts` passed for 12 of 13 plans.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/BasketRisk/Briefing/*.cls` (9) | Service rules | VERIFIED | Substantive, called from `Data.Build` |
| `web/index.html` | The page | VERIFIED | Served by IRIS, fetches `data` |
| `src/BasketRisk/API/Briefing.cls` | 05-02 asked for `Extends %CSP.REST` | VERIFIED (relocated) | The pattern check fails: the dispatch moved to `src/BasketRiskFront/Briefing.cls` (commit 1a4ce0b, author-approved plan B). Both GET routes exist and call this class. No override was recorded; one is suggested below |
| `src/BasketRisk/Setup/{Briefing,BIViews}.cls`, `scripts/*` | Setup, views, oracle, check, preview | VERIFIED | Exercised in this pass, except the setup script |
| `data/briefing-expected.json`, `docs/openapi.json`, `README.md` | Key, API, docs | VERIFIED | |
| `powerbi/basket-risk-board.pbit`, screenshots | Report | VERIFIED as files; behaviour unverified | Zip test clean |

Suggested override, for the author to accept or not:

```yaml
overrides:
  - must_have: "src/BasketRisk/API/Briefing.cls provides %CSP.REST dispatch with GET /index.html and GET /data"
    reason: "Dispatch moved to BasketRiskFront.Briefing so a browser gets the Basic challenge (05-FIX-signin.md)"
    accepted_by: "{name}"
    accepted_at: "{ISO timestamp}"
```

### Key Link Verification

`verify.key-links` verified all links except 8 whose patterns it cannot parse. Those were checked by search and are all WIRED: `Board` to `Packable.Packable` and `Stock.HoldsAndBoard`; `Data` to `Stock.Settings`; `Board` to `Impact.Orders`; `Board` to `OnTime.Worse`; `Detail` to `Impact.OrderList` and `StoreList`; `BIViews` to `Stock.Settings` and to `OnTime.Status`.

### Data-Flow Trace (Level 4)

| Artifact | Data | Source | Real data | Status |
|---|---|---|---|---|
| Card 1, supplier table | on-time | SCO KPI engine over `SupplyShipmentCube` | yes | FLOWING |
| Card 2 | late POs | SQL on `SupplyShipment` and lines | yes | FLOWING |
| Card 3 | expiring | `ProductInventory`, `Stock.Reason` | yes | FLOWING |
| Card 4, banner | issues, board | `SC_Data.Issue`, `BoardState` | yes | FLOWING |
| Basket board | columns, views | BOM, Packable, Impact, the above | yes | FLOWING |
| Power BI tables | views | four `BasketRisk_BI` views | yes (views) | FLOWING to the views; import not exercised |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Live data equals the key | CHK | `CHECK-BRIEFING-OK` | PASS |
| The check is not vacuous | CHK with altered keys | FAIL exit 1; PRECONDITION exit 2 | PASS |
| Anonymous access refused | curl, no credentials | 401, Basic, 0 bytes | PASS |
| Page state transitions | node stub DOM | 38 of 38 | PASS |
| Lot API unchanged | `bash scripts/check_lots.sh` | `CHECK-LOTS-OK cases=13` | PASS |
| IRIS and host tests | UT, HOST | all passed | PASS |

### Probe Execution

No `scripts/*/tests/probe-*.sh` exists. Skipped.

### Test Quality Audit

| Tests | Requirement | Skipped | Circular | Assertion level | Verdict |
|---|---|---|---|---|---|
| Briefing IRIS tests (8 classes) | BRF-01 to 06 | 0 | no: expected values come from the Python oracle or literals | value and behavior | adequate |
| `test_briefing_oracle.py` | BRF-02 to 06 | 0 executed skips (one conditional `skipTest`, not triggered) | no | value | adequate |
| `test_preview_briefing.py` | BRF-01 | 0 | no | value; does not run the page script | limited: no repository test exercises the JavaScript |

### Requirements Coverage

All six IDs appear in plan frontmatter and in REQUIREMENTS.md; none is orphaned.

| Requirement | Source plans | Status | Evidence |
|---|---|---|---|
| BRF-01 page served with 4 KPIs | 02, 04, 05, 06, 07, 08, 11 | SATISFIED | Truth 1 |
| BRF-02 on-time per supplier, cube and SCO KPI | 01, 02, 04, 07 | SATISFIED | Truth 2 |
| BRF-03 promised late and overdue separate | 01, 04, 07 | SATISFIED | Truth 3 |
| BRF-04 expiring share and open issues | 01, 06, 07 | SATISFIED | Truth 4 |
| BRF-05 each KPI points to baskets | 05, 08, 09, 10 | SATISFIED | Truth 5 |
| BRF-06 interactive Power BI report | 01, 03, 12, 13 | NEEDS HUMAN | Truth 6. REQUIREMENTS.md already marks it Complete |

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts (50 of 50, non-blocking gate).

### Anti-Patterns Found

No `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` or `PLACEHOLDER` marker in the files changed by the phase (`.planning/` and the binary files excluded). No `innerHTML` or timer in the page. No blocker.

| Item | Severity | Note |
|---|---|---|
| WR-02, WR-03, WR-05, WR-06, IN-01 to IN-08 | warning / info | Deferred in 05-REVIEW-DISPOSITION.md. WR-02 is on the unsafe side only for a data shape with 0 rows today |
| 05-UI-REVIEW.md findings (17/24) | warning | Narrow width, board far below the cards, nested header weight; Power BI screenshots show Portuguese buttons and editing handles |
| Project class in `IRISLOCALDATA`; anonymous OPTIONS answers 200; Basic over HTTP | warning | Recorded in 05-FIX-signin.md; relevant to Phase 6 |
| No repository test of the page JavaScript | info | Behaviour was exercised here with a temporary harness only |

### Open author decision (not a must-have, does not set the status)

05-SECURITY.md has 4 non-blocking `accept` threats (T-05-03, T-05-11, T-05-12, T-05-44) with no recorded acceptance; its approval is pending.

### Already confirmed by the author (not asked again)

Sign-in dialog, board table fit, selection of each card, row expand and collapse, Refresh briefing, and the fixed card 3.

### Human Verification Required

The 12 items are in `human_verification` in the frontmatter:

1. Open the committed Power BI template and click a supplier twice. This is the one that closes SC6 and BRF-06.
2. Preview error states in a browser.
3. Narrow window reflow.
4. Two open basket rows across Refresh, with the Peppermint content.
5. Keyboard and screen reader.
6. to 11. Six judgment-tier prohibitions, each with a non-authoritative verdict of "held".
12. Four test-tier prohibitions without full wired enforcement.

### Gaps Summary

No gap was found. The page, its four KPIs, the basket pointers, the SCO KPI path and the SQL views match the answer key on the running instance. What is not proven is that the committed Power BI template still opens and filters.

---

_Verified: 2026-12-07T19:05:00Z_
_Verifier: Claude (gsd-verifier)_
