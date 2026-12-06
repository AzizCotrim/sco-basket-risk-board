---
phase: 05-monday-briefing
plan: 04
subsystem: api
tags: [objectscript, sco-kpi, deepsee, csp-rest, briefing, javascript]

requires:
  - phase: 05-01
    provides: data/briefing-expected.json answer key and the /data contract
  - phase: 05-02
    provides: /basketrisk web application, API.Briefing, Setup.Briefing (KpiDefinition, Differs, ReadKpi), the saved KPI BasketRiskSupplierLate and the built cube
provides:
  - BasketRisk.Briefing.Supply (Lines, Classify, Late, ShipmentCount) - overdue and promised late POs from the shipments in transit
  - BasketRisk.Briefing.OnTime (Read, Definition, Engine, Parse, Rows, Status, Worse, DeliveredCount, SupplierNames) - SCO KPI figures behind every guard
  - BasketRisk.Briefing.Format (Pct, TodayText, Day, Count, Join)
  - BasketRisk.Briefing.Data (LiveContext, Build, PrintLive, MetaBlock, LateCard, OnTimeFacts, OnTimeCard, SuppliersBlock, OnTimeCell, Blocked, Fix, OrderWindowDays)
  - GET /basketrisk/data answers contract, meta, cards.onTime, cards.late, suppliers equal to the key
  - page cards Supplier on-time delivery and Late supplier POs, and the Who to chase table
affects: [05-05, 05-06, 05-07, 05-08, 05-09, 05-11, 05-12, 06]

actuals:
  tokens: 22600
  tasks: 2
  commits: 2
plan_head_before: 73aee09e905fb7b640b10a2c9c729a088d9e5b56
plan_head_after: 13ca105410f62b9146ca112394a6c5a3744e03a7
commits: 2

tech-stack:
  added: []
  patterns:
    - "Each data block is built in its own try; a failure is logged and sends only {state, fix}; a figure never appears in a block that is not ok"
    - "SCO engine calls in a fresh %request and %response with %response.IgnoreRESTOutput set, so the engine's request dump never reaches the JSON"
    - "Counts and percentages from the engine's rawValue and baseValue; the rounded-up value is never read"

key-files:
  created:
    - src/BasketRisk/Briefing/Supply.cls
    - src/BasketRisk/Briefing/OnTime.cls
    - src/BasketRisk/Briefing/Format.cls
    - src/BasketRisk/Briefing/Data.cls
    - src/BasketRisk/Test/BriefingSupplyTest.cls
    - src/BasketRisk/Test/BriefingOnTimeTest.cls
  modified:
    - src/BasketRisk/API/Briefing.cls
    - web/index.html

key-decisions:
  - "The engine's debug dump of its request is silenced with %response.IgnoreRESTOutput on the caller's and the engine's own response for the call only"
  - "A settings failure (no business today) makes the whole Who to chase block unavailable with PRODUCTION, because its PO columns need today; cards.onTime does not need today and stays"
  - "A supplier the engine has no delivered shipment for reads noData (page: No delivered shipments); a failed KPI read makes every on-time and status cell unavailable with the KPI line and leaves the PO columns"
  - "OnTimeCard and SuppliersBlock take a shared facts object (one shipment count and one engine read per request)"

requirements-completed: [BRF-01, BRF-02, BRF-03]

duration: about 30 min
completed: 2026-12-06
status: complete
---

# Phase 5 Plan 04: Late supplier POs, supplier on-time and Who to chase Summary

**GET /basketrisk/data now answers the Late supplier POs card (22 overdue / 48 promised late, 9 in both), the Supplier on-time card (59.6%, 994 of 1,667, worst North Pole Confections 55.6% Warning) and the six-row Who to chase table from the SCO KPI engine counts with seven guards, byte-equal to data/briefing-expected.json, and the page renders all three with per-block failure states.**

## Accomplishments

- `Briefing.Supply` reads the shipments in transit with one bound query and classifies them on calendar days (overdue = committed day before today, promised late = committed day after requested day, a PO that is both counts in both numbers and in `bothPos`). A row without committed or requested day, line, PO id, supplier, or with non-integer units is an error naming the shipment, never a smaller count. At 2026-12-11 it gives 22 / 12,840 and 48 / 20,562 with 9 in both, equal to the key.
- `Briefing.OnTime.Read` reads the KPI through `GetKpiValue` twice (by supplier, total) in a fresh request and response and refuses the answer unless: the stored definition is Active with the Pattern 1 spec (`Setup.Briefing.Differs` on status and `deepseeKpiSpec`, thresholds read from it); both answers are envelopes with a `values` array of the right dimension; the total is the single `kpi` row and the expanded rows are not; every count is a whole number with `0 <= rawValue <= baseValue` and `baseValue > 0`; each label is exactly one `SC_Data.Supplier` name and appears once; the rows add up to the total; the total base equals a SQL count of delivered shipments (D-49, never displayed). A `<DIVIDE>` (D-50) is caught as an error. Percentages come from the counts through `Format.Pct` (integer half-up, `<0.1` for a tiny share); status is `raw*100 > warning*base` then `> watching*base` (exactly 35.0 is below, exactly 40.0 is watching); suppliers tied at the lowest exact share are all `worst`, by supplier id.
- `Briefing.Data.Build` assembles `contract`, `meta`, `cards.onTime`, `cards.late`, `suppliers`, each block in its own try. Not-ok blocks hold only `state` and `fix`. No shipment at all is `noData` before any KPI call; a failed KPI leaves the PO columns and the late card and makes every on-time and status cell unavailable with the KPI line; a settings failure makes meta, the late card and the supplier table unavailable with PRODUCTION while `cards.onTime` stays (D-06). `PrintLive` prints `@@BRIEFING-DATA <json>` for the later check script.
- `API.Briefing.Data` is now thin: `Data.LiveContext`, `Data.Build`, `Send`. No SQL and no rule remain in the class (`OrderWindowDays` moved into `Data`). Request parameters change nothing.
- `web/index.html`: the header shows the business today or `Business today: unavailable` with the fix line; the cards Supplier on-time delivery (value, `994 of 1,667 delivered shipments on time`, `Worst supplier: ...` with its chip, definition) and Late supplier POs (two equal 32px values with units, the both line in its three forms, definition); the Who to chase table (sticky first column, scroll container, chips with label plus 4px bar, no green, legend with the thresholds from the server, footnote); Loading..., Unavailable plus fix line in a dashed border, and No data loaded states; the polite live region says `Briefing loaded`, `1 block unavailable` or `{n} blocks unavailable`, counted from the rendered page; text only through `textContent` and created nodes. Card buttons are disabled until 05-09.

## REST and test evidence

```
bash scripts/setup_briefing.sh   -> SETUP-BRIEFING-OK role=1 webapp=1 page=<bytes> kpi=1 cube=1777
GET /basketrisk/data?supplier=x  (superuser)   LATE-REST-OK   (meta and cards.late equal the key)
GET /basketrisk/data             (superuser)   ONTIME-REST-OK (cards.onTime, suppliers, cards.late equal the key)
GET /basketrisk/data?supplier=Cocoa%20Ridge%20Chocolatiers&expandDimension=nonsense&kpiName=zzz   ONTIME-REST-OK
Content-Type: application/json; charset=utf-8; anonymous GET data: 401
Data.PrintLive through scripts/iris.sh equals the key (service == True); served page bytes equal web/index.html
bash scripts/run_tests.sh BriefingOnTimeTest BriefingSupplyTest BriefingApiTest -> All PASSED (234 assertions)
node --check on the inline script -> PAGE-JS-OK
```

Tests: `BriefingSupplyTest` (day boundaries, both counted twice, untrusted rows, live key comparison of the card and of meta byte for byte, settings error) and `BriefingOnTimeTest` (status boundaries, Pct, nine guards plus label twice and bad threshold, ties, live key comparison of cards.onTime and suppliers, a block-state matrix, a missing KPI through the kpiName seam, request isolation). Neither class changes or deletes the real KPI.

## Task Commits

1. **Task 1 (tracer): Late supplier POs card end to end** - `d5f0342` `feat(05-04): late supplier POs card end to end`. The tracer gate (re-run of its automated verify, no human-check) passed: tests All PASSED, LATE-REST-OK, acceptance greps. Logged `Tracer verified end-to-end - expanding`.
2. **Task 2: supplier on-time card and Who to chase** - `13ca105` `feat(05-04): supplier on-time card and who to chase from the SCO KPI`.

The metadata commit (this SUMMARY, STATE.md, ROADMAP.md, REQUIREMENTS.md, WINDOWS.md) follows; `commits: 2` is measured from the plan ledger before it.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] The KPI engine writes a dump of `%request` into the response body**
- **Found during:** Task 2, first REST check (the body began with two `%request=...@%CSP.Request` dumps and Content-Type was text/html, so the JSON did not parse; the test classes could not show it because the dump went to the test log).
- **Issue:** `GetKpiValue` (through `ExtractKpiFilter`) dumps `%request` to the principal device on every call, with a fresh request and with the real gateway request alike. The real SCO REST application hides it with `Parameter IgnoreWrites = 1`.
- **Fix:** `OnTime.Engine` sets `%response.IgnoreRESTOutput` (the flag `IgnoreWrites` sets in `%CSP.REST.Page`) to 1 on the caller's response and on the engine's own for the call, then restores the caller's value. Tried first and dropped: keeping the real request with its Data set aside (still dumps), and a redirect routine through `ReDirectIO` (`LoadDir` in `scripts/compile.sh` does not load `.mac` files, and class methods named `wstr` compile as `zwstr`).
- **Files modified:** `src/BasketRisk/Briefing/OnTime.cls`
- **Commit:** `13ca105`

**2. [Rule 1 - Bug] Own test had the `Worse` direction reversed**
- **Found during:** Task 2 first test run (`TestWorstTies`: two assertions failed, every other test passed).
- **Issue:** the test treated rawValue as the on-time count; it is the late count, so 60 late of 100 is the worse supplier.
- **Fix:** expectations corrected in `BriefingOnTimeTest`; the class code was right.
- **Commit:** `13ca105`

### Plan variations (no behavior deviation)

- `Format.cls` (with `Pct`) was created in Task 1, not Task 2, because `Data.MetaBlock` needs `TodayText`; Task 2 only used it.
- `OnTimeCard(facts)` and `SuppliersBlock(ctx, facts)` take a shared `facts` object from `OnTimeFacts(ctx)` instead of `(ctx)` alone: one shipment count and one pair of engine calls per request, and the same facts feed the card and the table.
- `Engine` returns a `%Status` with the answer as an output argument (the plan names only the call).
- TDD: for each task the tests were written first and run red (`CLASS DOES NOT EXIST` for the missing classes), then the code made them green; the plan's single `feat(05-04)` commit per task was followed instead of separate `test(...)` commits.
- The page JavaScript was checked with `node --check` and with a throwaway fake-DOM harness in the scratchpad (not committed; no browser or jsdom is available) over the key data and mutations (KPI failure, no data, no business today, empty rows, one/zero both-PO counts, absent field, `<0.1`, script text in a supplier name, HTTP 401 and 500). Live regions read `Briefing loaded`, `2 blocks unavailable` (KPI failure), `3 blocks unavailable` (no business today), `4 blocks unavailable` (request failure) as designed.

**Total deviations:** 2 auto-fixed (1 Rule 3, 1 Rule 1 in the plan's own test). **Impact:** none on scope; the engine fix is needed for the page to work at all.

## Known Stubs

| File | Line | Reason |
|------|------|--------|
| web/index.html | 188 | Card buttons are disabled until 05-09 wires the card views (UI-SPEC: a button of an unavailable card is disabled; here it is disabled for every card by design) |
| web/index.html | 199 | The Basket Risk Board section holds its heading and `Loading...` only, until 05-08 builds the board; it is cleared after the answer. Recorded in `.planning/WINDOWS.md` |

The anonymous 401 text of the page still says "enter your user and password" although the author accepted that `/basketrisk` shows no browser dialog (05-02); not touched, out of scope for this plan.

## Threat Flags

None. No endpoint, auth path or schema was added; `/data` stays authenticated and read only.

## Open items for the end of the phase

- The visual human-check (card 1 59.6% with Warning chip for North Pole Confections, card 2 22 and 48 side by side, Who to chase starting with Cocoa Ridge Chocolatiers 8 overdue / 67.0%, six rows, narrow-window reflow and in-box scroll) is for the end of the phase; the fake-DOM run covers the rendering logic, not the CSS layout.

## Self-Check: PASSED

- Created files exist: `src/BasketRisk/Briefing/Supply.cls`, `OnTime.cls`, `Format.cls`, `Data.cls`, `src/BasketRisk/Test/BriefingSupplyTest.cls`, `BriefingOnTimeTest.cls`.
- Commits `d5f0342` and `13ca105` are on `gsd/phase-05-monday-briefing`.
- Plan verification re-run after the last commit: tests All PASSED, ONTIME-REST-OK, LATE-REST-OK, PAGE-JS-OK, every acceptance grep at its expected value.
