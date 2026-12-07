---
phase: 05-monday-briefing
reviewed: 2026-12-07T11:26:46Z
depth: standard
files_reviewed: 33
files_reviewed_list:
  - .gitignore
  - README.md
  - data/briefing-expected.json
  - docs/openapi.json
  - scripts/briefing_oracle.py
  - scripts/check_briefing.sh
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
  - web/index.html
findings:
  critical: 0
  warning: 6
  info: 8
  total: 14
  necessity: 1
status: issues_found
---

# Phase 5: Code Review Report

**Reviewed:** 2026-12-07T11:26:46Z
**Depth:** standard
**Files Reviewed:** 33
**Status:** issues_found

## Summary

Reviewed the briefing service classes, the REST class, the two modified Phase 3/4 classes, the setup
classes, the page, the scripts, the README and OpenAPI changes (diff base `9a739b1`).

No BLOCKER was found. SQL is bound or constant text, the page writes server data only through
`textContent` and DOM nodes, the REST class holds no business rule, and error bodies carry no internal
text. Six warnings remain. WR-01, WR-02 and WR-04 can show a figure that is smaller or better than the
truth (the "unsafe side" of D-38), each only under a race or a data shape that the loaded data does not
have today.

Limits of this review:

- Read only. Nothing was run against the IRIS container, so no ObjectScript or SQL behaviour was
  executed. Findings that rest on documented IRIS or Power BI behaviour say so.
- `scripts/test_briefing_oracle.py` (136 tests) and `scripts/test_preview_briefing.py` (14 tests) were
  run offline and pass. `test_briefing_oracle.py` was not read line by line, and
  `test_preview_briefing.py` was only scanned. `data/briefing-expected.json` is generated and was only
  probed.
- The two items of `deferred-items.md` (views without the page's untrusted-row rule; supplier without a
  `SC_Data.Supplier` row) and the `/basketrisk` browser sign-in are known and are not repeated as findings.
- Plan 05-13 is in progress: only the README steps of the Power BI report were reviewed.

## Narrative Findings (AI reviewer)

## Warnings

### WR-01: Open issues are read after the last humidity board check

**File:** `src/BasketRisk/Briefing/Data.cls:83-92`, `src/BasketRisk/Briefing/Data.cls:277`, `src/BasketRisk/Briefing/Board.cls:323-331`

**Issue:** `Board.Packables` ends with the last read of the holds and the board, and the `board` block is
fixed from it (line 85). `Issues.Rows` runs later (line 277), after the late and expiring queries. The
ordering rule documented in `Lot/Stock.cls:192-194` (the Service marks the board incomplete before it
sends the sample that deletes issues, so a delete that a reader sees must be followed by another board
read) is broken for this read. Scenario: a live or replay sample arrives between line 83 and line 92 and
deletes the DOCK issue. The answer then has `board.complete=true`, an Open issues card and a This week
sentence without DOCK (possibly "No open issues."), while the packable and held columns of the same
answer still show DOCK lots held. No banner appears. The window is narrow and closed once the replay has
finished.

**Fix:** Read the board once more after `Issues.Rows` and combine it before writing the `board` block
(keep its place with a placeholder, as `thisWeek` does). A failed read makes the board unavailable.

```objectscript
// after IssuesCard
$$$ThrowOnError(##class(BasketRisk.Humidity.BoardState).Read(ctx.boardSource,.complete,.hour))
set packed.board=##class(BasketRisk.Briefing.Board).Combine(packed.board,[],##class(BasketRisk.Lot.Stock).BoardObject(complete,hour))
```

Validate the second read with `Stock.ValidBoard`, as `HoldsAndBoard` does.

### WR-02: An OPEN store order without a requested date is silently "not at risk"

**File:** `src/BasketRisk/Humidity/Impact.cls:117`, used by `src/BasketRisk/Briefing/Board.cls:405-407`; same pattern at `src/BasketRisk/Briefing/Expiry.cls:25`

**Issue:** `o.requestedDeliveryDate < ?` is never true for NULL, so such an order disappears from the
"Store orders at risk" count and from the stores detail, which can then read "No store order at risk for
this basket." The answer-key oracle refuses exactly this row
(`scripts/briefing_oracle.py:257-258`: "an open order that cannot be placed in time ... is never counted
as not at risk"), but the service has no such guard. The late and expiring cards refuse untrusted rows
(D-29); this column does not. In the same way, `Expiry.Lots` filters `quantity > 0`, so a lot with a NULL
quantity is dropped from the stock figures instead of raising, as `Expiry.Card` would for other bad rows.
The loaded data is accepted by the oracle, so neither case exists today.

**Fix:** In the briefing path, count OPEN orders with `requestedDeliveryDate IS NULL` first and make the
orders column unavailable when there is one. Keep the guard outside `Impact.Orders` if the Phase 3 issue
behaviour must not change. Because the rule is shared, confirm the choice with the author.

### WR-03: A split purchase order makes the whole late PO section Unavailable

**File:** `src/BasketRisk/Briefing/Detail.cls:109-111`

**Issue:** Two in-transit shipments of the same PO and item with different committed or requested days (an
ordinary split delivery) raise an error. Every basket that uses the item then shows its "Late supplier
POs" detail as Unavailable, with a fix line that tells Sam to look for a failing query although no query
failed. The Late card and the board column still count the lines, and `BasketRisk_BI.LatePOLine` shows two
rows for the same case (it groups by the days), so page and Power BI disagree. The oracle also stops
(`scripts/briefing_oracle.py:523-525`), so `check_briefing.sh` cannot validate such data. This rule is a
"planner reading, not an author rule" (`05-01-PLAN.md:72`, `05-10-PLAN.md:61`).

**Fix:** Ask the author. The natural alternative is one row per (PO, item, supplier, requested,
committed), as the view already does:

```objectscript
set key=$listbuild(line.po,item,line.supplier,line.requested,line.committed)
```

Add the units only for equal keys, and change the oracle and `TestLatePosConflict` with it.

### WR-04: Power BI "Affected baskets" has no supplier column, so rows can merge

**File:** `README.md:394`

**Issue:** The documented table shows only basket name, basket code, `lateUnits` and `nextDate`, with the
numeric columns set to Don't summarize. A Power BI table visual groups identical rows (documented
behaviour, not executed here). With no supplier selected, two suppliers with the same late units and next
date for one basket collapse into one row, which understates the late units. The README statement "it has
one row per supplier and basket" is then false. Even when no rows merge, a basket repeats with nothing
saying which supplier each row belongs to. The current key has no colliding pair (48 rows, 48 distinct),
so this is latent.

**Fix:** Add `SupplierRanking[name]` = supplier as a column of this table. The column list comes from
`05-UI-SPEC.md:393`, so confirm with the author before the `.pbit` is exported.

### WR-05: The "whole number" guard on shipped units accepts fractions

**File:** `src/BasketRisk/Briefing/Supply.cls:135`

**Issue:** The second argument of `$ISVALIDNUM` is the scale used to round before the range check; it does
not require an integer. By the documented semantics `$isvalidnum("12.5",0,0)` returns 1 (not executed
here). A fractional or slightly negative quantity (`-0.4`) therefore passes a check that the doc comment
(lines 57-58, 126-127) says refuses it, and is summed into the card and basket units.
`BriefingSupplyTest.TestUntrustedRows` only tries `"x"`, so nothing covers this.

**Fix:**

```objectscript
if row.%Get("units")'?1.N quit "units that are not a whole number"
```

Add test cases for `12.5` and `-1`.

### WR-06: Impossible-state guard - empty view DDL skip, which also weakens the setup check

**File:** `src/BasketRisk/Setup/BIViews.cls:71`, `scripts/setup_briefing.sh:54`

**Category:** necessity

**Issue:** `continue:ddl=""` cannot trigger: the four names in the loop (line 69) are class parameters of
the same class with non-empty literal DDL (lines 16-30). If a later edit emptied one, the view would be
skipped silently, and `setup_briefing.sh` would still print `SETUP-BRIEFING-OK` because it only requires
`views > 0`, leaving an old or missing view for Power BI.

**Fix:** Remove the `continue` so an empty statement fails, and require `[ "$views" -eq 4 ]` in the script.

## Info

### IN-01: Store orders match basket ids differently from the other columns

**File:** `src/BasketRisk/Humidity/Impact.cls:121-123`

**Issue:** `$data(baskets(basket))` is case and trailing-blank sensitive, while the late, expiring and
supplier columns match through `Board.Key` (SQL equality). A `SalesOrderLine.productId` that differs in
case from the BOM id would give "0 store orders at risk".

**Fix:** Compare normalised keys on both sides, keeping the stored id for output.

### IN-02: An unexpected exception in the check discards the differences already found

**File:** `scripts/check_briefing.sh:680-701`

**Issue:** Diffs are printed only after every check returns. A `KeyError` or `ValueError` in a later check
ends with `CHECK-BRIEFING-PRECONDITION unexpected ...` (exit 2), which hides real mismatches and reads as
an environment problem.

**Fix:** Wrap each `run_check[name]()` and record the exception as a `DIFF` of that check (keep `Stop` as is).

### IN-03: The page request has no timeout

**File:** `web/index.html:1815-1840`

**Issue:** If `data` never answers (for example the KPI engine waits on a lock), every block stays
"Loading" and Refresh briefing stays disabled until the browser gives up.

**Fix:** Abort with an `AbortController` and fall into `renderFailure`. The duration is the author's choice.

### IN-04: "within 1 days" on the expiring card

**File:** `web/index.html:642`, `web/index.html:682`

**Issue:** `ExpiryWindowDays` may be 1. The server sentence uses the singular (`Week.Plural`), the page does not.

**Fix:** Use `plural(window, "day", "days")` in both places.

### IN-05: OpenAPI omits error answers and carries internal notes

**File:** `docs/openapi.json:162-219`, `docs/openapi.json:551`, `docs/openapi.json:591`

**Issue:** `GET /data` can answer 500 and `GET /index.html` 500 or 503 (`API/Briefing.cls:31`, `:42`,
`:76`); none is described. "A key that is not built yet is left out of the body" and "Rules: thisWeek in
the interfaces of plan 05-05" are build-time notes in a public document (the first also appears at
`Briefing/Data.cls:9`), and the first contradicts the `required` list.

**Fix:** Add the 500 and 503 responses and remove the plan references.

### IN-06: Test header claims HTTP coverage that does not exist

**File:** `src/BasketRisk/Test/BriefingApiTest.cls:1-4`

**Issue:** It says the "Basic challenge", page bytes and data body are checked with curl by
`scripts/setup_briefing.sh`. That script makes no HTTP request, and there is no challenge (accepted
deviation). The checks are in `scripts/check_briefing.sh`.

**Fix:** Point the comment at `check_briefing.sh` and drop "Basic challenge".

### IN-07: A share just under 100% prints as 100.0

**File:** `src/BasketRisk/Briefing/Format.cls:14-16`

**Issue:** A tiny share is protected ("<0.1"), but 1999 of 2000 on time prints "100.0" although a delivery
was late. Current volumes cannot reach it.

**Fix:** Ask the author whether to print ">99.9" when `num<den` (the oracle `percent` would change too).

### IN-08: Repeated helpers and a second late read

**File:** `src/BasketRisk/Briefing/Data.cls:429`, `src/BasketRisk/Briefing/Board.cls:289`, `src/BasketRisk/Briefing/Detail.cls:266`, `src/BasketRisk/Briefing/Week.cls:254`

**Issue:** `SuppliersBlock` runs `Supply.Late` again although `LateCard` already returned the result, so
the card and "Who to chase" can differ within one answer. Three classes also keep their own near-identical
`NotOk`.

**Fix:** Pass `late` to `SuppliersBlock` and keep one `NotOk` in `Briefing.Data`.

---

_Reviewed: 2026-12-07T11:26:46Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
