---
phase: 05-monday-briefing
plan: 12
subsystem: database
tags: [sql-views, power-bi, odbc, sqlproc, iris]

requires:
  - phase: 05-monday-briefing
    provides: "answer key bi section (05-01), KPI definition and setup_briefing.sh (05-02), OnTime.Status and Format.Pct (05-04), Stock.Settings (05-06), D-37 decision continue (05-09)"
provides:
  - "BasketRisk.Setup.BIViews: SqlProcs BusinessToday, BriefingPct, BriefingStatus in schema BasketRisk_Setup, and Install"
  - "views BasketRisk_BI.Context, SupplierRanking, LatePOLine, SupplierBasket"
  - "setup_briefing.sh installs the views; its success line ends with views=4"
  - "bi check in scripts/check_briefing.sh"
affects: [05-13, phase-05-uat, phase-06]

actuals:
  tokens: 9286
  tasks: 2
  commits: 5

tech-stack:
  added: []
  patterns:
    - "A view is one constant Parameter of a setup class; a test runs the same SELECT with SC_Data tables replaced by literal rows, so boundaries are proven without writing data"

key-files:
  created:
    - src/BasketRisk/Setup/BIViews.cls
    - src/BasketRisk/Test/BriefingViewsTest.cls
  modified:
    - scripts/setup_briefing.sh
    - scripts/check_briefing.sh
    - README.md

key-decisions:
  - "05-12 executor choice, not an author rule: BriefingStatus raises when the KPI thresholds are not numbers, so a missing threshold is never shown as a status"
  - "05-12 executor choice, not an author rule: LatePOLine groups by PO, supplier, item, requested day and committed day, so one PO and item with two dates would show as two rows instead of hiding one (the answer key oracle stops on that case)"

patterns-established:
  - "A failing SqlProc shows at %Execute as SQLCODE -149; check it before %Next, which overwrites it with -102"

requirements-completed: [BRF-06]

coverage:
  - id: D1
    description: "The four views give the rows of the key bi section (context 1, ranking 6, late PO lines 107, supplier baskets 48)"
    requirement: BRF-06
    verification:
      - kind: integration
        ref: "bash scripts/check_briefing.sh (checks end in bi)"
        status: pass
      - kind: unit
        ref: "bash scripts/run_tests.sh BriefingViewsTest (11 methods)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Boundaries: committed today not overdue, equal days not promised late, 28800 s on time and 28801 s late, 40.0 is watching, one decimal half up, units once, nextDate or none, null names"
    requirement: BRF-06
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/BriefingViewsTest.cls#TestRankingBoundaries, TestLatePOLineBoundaries, TestSupplierBasketRules, TestStatusBoundary, TestPct"
        status: pass
    human_judgment: false
  - id: D3
    description: "A business today that cannot be read raises in every view"
    requirement: BRF-06
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/BriefingViewsTest.cls#TestTodayNeverNull"
        status: pass
    human_judgment: false
  - id: D4
    description: "setup_briefing.sh installs the views idempotently (views=4 on a second run)"
    requirement: BRF-06
    verification:
      - kind: integration
        ref: "bash scripts/setup_briefing.sh twice, grep -Ec '^SETUP-BRIEFING-OK .* views=4$'"
        status: pass
    human_judgment: false
  - id: D5
    description: "Power BI imports the four views over ODBC, SqlProcs included (research A6)"
    requirement: BRF-06
    verification: []
    human_judgment: true
    rationale: "The views were queried inside IRIS only. The import over ODBC is the author's step in 05-13"

duration: 7min
completed: 2026-12-07
status: complete
plan_head_before: cb05ef75c7c3c1d1e48ccf10cb0ea7bc3e3dd87e
plan_head_after: d8c65e57d237f57b92670954049752013a8de20f
---

# Phase 5 Plan 12: Power BI views Summary

**Four versioned SQL views (Context, SupplierRanking, LatePOLine, SupplierBasket) carry the page's rules for Power BI and equal the answer key row by row.**

## Performance

- **Duration:** about 7 min from the precondition check (context reading before it not counted)
- **Started:** 2026-12-07T10:12:16Z
- **Completed:** 2026-12-07T10:18:33Z
- **Tasks:** 2
- **Files modified:** 5 (plus deferred-items.md)

## Precondition: D-37 and the Power BI connection (D-31)

- `05-09-SUMMARY.md` has `D-37 decision: continue`. It says `Power BI connection: not reported`, so the connection was confirmed afterwards.
- The author's answer, given after running README "Power BI, Connect" and relayed to this executor in its dispatch prompt: `connected rows=6 connector=InterSystems Health Insight`.
- Driver, listed by `Get-OdbcDriver -Platform 64-bit`: `InterSystems IRIS ODBC35`, `IRISODBC3564.dll`, version 2026.2.0.221.
- Rows: 6. Recorded: 2026-12-07 (the day the author ran the test was not reported separately).
- README correction for 05-13: none was reported; the connector name equals README step 3.

The precondition was satisfied.

## KpiDefinition columns read

`INFORMATION_SCHEMA.COLUMNS` for `SC_Core_Analytics_KPI.KpiDefinition`: ID, name, label, description, type, baseObject, status, watchingThreshold, warningThreshold, issueKpi, defaultIssueSeverity, analysisService, deepseeKpiSpec. The thresholds are plain numeric columns, so Context reads them directly (stored row: 35 and 40).

## View row counts (today 2026-12-11)

| View | Rows |
|---|---|
| BasketRisk_BI.Context | 1 |
| BasketRisk_BI.SupplierRanking | 6 |
| BasketRisk_BI.LatePOLine | 107 |
| BasketRisk_BI.SupplierBasket | 48 |

## Check line

```
CHECK-BRIEFING-OK sections=meta,board,cards,suppliers,baskets[].basket,baskets[].name,baskets[].packable,baskets[].orders,baskets[].held,views.default,views.issues,baskets[].late,baskets[].expiring,baskets[].suppliers,views.onTime,views.late,views.expiring,baskets[].detail,thisWeek checks=oracle,service,rest,kpi,sql,auth,page,openapi,bi
```

## Task Commits

1. **Task 1: Context and SupplierRanking (tracer)** - `f63cd77` (test), `957e2ce` (feat)
2. **Task 2: LatePOLine, SupplierBasket, bi check** - `3fceea6` (test), `e095a6d` (feat), `d8c65e5` (docs)

Tracer gate: the Task 1 verify was run again after its commit and passed before Task 2 started.

## TDD record

- **RED 1:** all 7 methods failed because the class, procedures and views did not exist. Two assertions passed for that same reason ("an empty today raises", "a status without thresholds is an error"). The second was tightened in the GREEN commit to require SQLCODE -149 with the procedure's message, as were the two "fails without a today" assertions.
- **RED 2:** the four new methods and `TestTodayNeverNull` (extended to the two new views) failed on the missing views; the Task 1 methods passed.
- The RED evidence was judged by reading the %UnitTest output. No machine verdict: the classifier does not parse that format (WINDOWS entry 2).
- No refactor commit.

## Verification

| Check | Result |
|---|---|
| `compile.sh` of BIViews and BriefingViewsTest | `@@COMPILE-ERRORS=0` |
| `run_tests.sh` with the eight Briefing classes | All PASSED |
| `setup_briefing.sh` twice | `views=2` after Task 1, `views=4` at the end |
| `check_briefing.sh` | CHECK-BRIEFING-OK with `bi` |
| `bi` check against a copy of the key with six planted differences | all six reported, exit 1 |
| `test_briefing_oracle.py` | 136 tests OK |
| Acceptance greps | SqlProc 3, `OnTime).Status(` 1, write statements 0, views 4, 28800 2, names 2 |

The full `run_tests.sh` suite (humidity and lot classes) was not run. `data/briefing-expected.json` was not edited. Nothing about authentication, roles, the web application or namespace mappings was changed.

## Decisions Made

See `key-decisions`: both are executor choices, not author rules.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing critical check] Status without thresholds**
- **Found during:** Task 1
- **Issue:** with no stored thresholds, `OnTime.Status` would have received empty values and still returned a status.
- **Fix:** `BriefingStatus` raises. Test in `TestStatusBoundary`.
- **Files modified:** `src/BasketRisk/Setup/BIViews.cls`
- **Committed in:** `957e2ce`

**2. [Rule 2 - Missing test coverage] Tests beyond the listed behaviours**
- **Found during:** Tasks 1 and 2
- **Issue:** the live data cannot show 28800 against 28801 seconds, a missing Product row or a repeated BOM row.
- **Fix:** boundary tests over literal rows, and `TestTodayNeverNull` for T-05-39. `RequireDay` is a public method so the raise can be tested.
- **Committed in:** `f63cd77`, `957e2ce`, `3fceea6`

**3. [Rule 1 - Stale documentation] README setup line and check description**
- **Found during:** Task 2
- **Issue:** README quoted the old `SETUP-BRIEFING-OK` line, and the file was not in the plan's list.
- **Fix:** three sentences in "Monday briefing". The "Power BI" section was left for 05-13.
- **Committed in:** `d8c65e5`

---

**Total deviations:** 3 auto-fixed. No new threshold, rule or view column.

## Issues Encountered

**Limit of the views, for the author (recorded in `deferred-items.md`).** The page shows `Unavailable` for a supply row it cannot trust. The views have no such rule, and the plan gives none: with bad data they would show a smaller or better figure. The loaded data has no such row (0 found), and no change was made.

## Known Stubs

None.

## User Setup Required

None for this plan. The report itself is built by the author in 05-13.

## Next Phase Readiness

- 05-13 can import `BasketRisk_BI.Context`, `SupplierRanking`, `LatePOLine` and `SupplierBasket` after `bash scripts/compile.sh` and `bash scripts/setup_briefing.sh`.
- Not proven yet: the import of the views over ODBC (research A6). If it fails on the function, 05-13 stops and asks the author.
- Still open: browser sign-in for `/basketrisk` (WINDOWS entry 7).

---
*Phase: 05-monday-briefing*
*Completed: 2026-12-07*

## Self-Check: PASSED

Both created files exist and the five task commits are ancestors of HEAD.
