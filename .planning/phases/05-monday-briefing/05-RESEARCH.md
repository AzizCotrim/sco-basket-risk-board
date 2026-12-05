# Phase 5: Monday Briefing - Research

**Researched:** 2026-12-05
**Domain:** SCO analytics cube and Business KPI, IRIS web application serving a static page with a REST data endpoint, SQL views for Power BI
**Confidence:** HIGH for the cube, KPI engine and data facts (probed on the running instance); MEDIUM for the browser sign-in fix (cause probed, fix needs a write); MEDIUM/LOW for Power BI (nothing installed on Windows yet)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
### Late supply KPIs (BRF-03)
- **D-01:** "Promised late" and "overdue" are computed on **supplier shipments still in transit** (`SC_Data.SupplyShipment` with no `actualTimeOfArrival`). Store orders are not the base; they appear as impact behind the baskets. `PurchaseOrder` has no committed date filled, so it cannot be the base.
- **D-02:** Calendar-day rule. **Overdue** = committed arrival day before today. **Promised late** = committed arrival day after the requested arrival day.
- **D-03:** The large number on the card is **POs**, with the units below. At today 2026-12-11: overdue 22 POs / 12,840 units; promised late 48 POs / 20,562 units (each late shipment maps to a different PO).
- **D-04:** A shipment that is both counts in **both** numbers and the card says how many are in both (9 today), so nobody adds them up.

### On-time delivery per supplier (BRF-02)
- **D-05:** Use the **built-in `SupplyShipmentCube`** (dimension `supplier`, level `name`; dimension `actualVsCommittedDelivery`, members Early / OnTime / Late with a ±8 h tolerance). No own cube. The SCO KPI measures **% late** on delivered shipments only; the page shows on-time = 100 − late. The 8 h tolerance is documented (today it gives the same figures as a day rule).
- **D-06:** Period: **all delivered history** (1,667 shipments).
- **D-07:** SCO KPI thresholds on % late: **watching 35, warning 40** (author's numbers). They colour the suppliers.
- **D-08:** The KPI **raises no issues** (`issueKpi` false).
- **D-09:** The value on the page **comes from the SCO KPI / cube engine**. If it fails the card shows an error; there is no SQL fallback. Independent SQL is used only by the answer key.
- **D-10:** Card headline: **overall % on time plus the worst supplier** (today 59.6%, 994 of 1,667; worst North Pole Confections 55.6%). All 6 suppliers are in the supplier table.

### Expiring stock (BRF-04)
- **D-11:** Share = units expiring within the window (Phase 4 D-01 boundary, window from `ExpiryWindowDays`) over **all units in stock**. Expired units are shown next to it, not inside "expiring". Today about 49.8% expiring, 4.1% expired.
- **D-12:** The card also shows the number of lots (51 expiring, 8 expired today) and a **table per item** ordered by expiring units, with the earliest date.

### Open issues (BRF-04)
- **D-13:** Open = **every SCO issue whose status is not `closed`** (same rule as Phase 4 D-35), split into humidity (BasketRisk) and other.
- **D-14:** When the humidity board is incomplete the number is still shown, with the warning "humidity board incomplete: check again before shipping" and the last evaluated hour (as Phase 4 D-38 to D-44).

### KPI → baskets (BRF-05)
- **D-15:** A basket is affected when its BOM uses a component hit by the KPI. Each basket shows **how big** the hit is and the list is ordered by it. No new threshold.
- **D-16:** One **Basket Risk Board** with all 8 baskets: packable today, store orders at risk, one mark per KPI. Clicking a KPI card filters and orders the board.
- **D-17:** Late POs card: size = late POs and units of the basket's components. Expiring card: size = expiring units of its components.
- **D-18:** On-time card: each basket lists the **suppliers of its components (as seen in supply shipments)** with their on-time %; order = the basket whose worst supplier has the lowest % first, tie by basket code.
- **D-19:** Open issues card: affected = uses a component with a **lot held by humidity**; shows zones and **units held**, ordered by units held. Issues with no basket behind them (RECEIVING today, or issues of other processes) are shown as "no baskets affected".
- **D-20:** Held lots: show **both numbers**, packable today and `packableIncludingHeld` with the zones to clear (reuse the Phase 4 packable result and summary). Basket numbers do not add up (Phase 4 D-14).
- **D-21:** Store orders at risk use the **same rule as the humidity issue** (Phase 3 D-19): status OPEN, requested delivery date before today + `OrderWindowDays` (7), overdue included. PARTIALSHIP stays out.
- **D-22:** Default board order (no card selected): **fewest packable today first**, tie by more store orders at risk, then basket code.

### Page (BRF-01)
- **D-23:** Layout, top to bottom: a short **"This week"** block, the **4 KPI cards**, the **basket board**, the **supplier table** ("who to chase").
- **D-24:** "This week" is **one fixed sentence per theme**, generated on the server: baskets with 0 packable (and what clearing the holds would release); the supplier with the most overdue POs; the item with the most expiring units; the open issues. No recommended actions and no new rule.
- **D-25:** A basket row **expands in place**: components, lot to use, held lots, late POs (supplier and date), stores with orders at risk. No links out to the Workbench.
- **D-26:** Supplier table ordered by **most overdue POs first**, then promised late; the on-time % sits beside it with the D-07 colour.
- **D-27:** **One HTML file with plain HTML, CSS and JavaScript**: no library, no CDN, no build step. Text in English.

### Serving and behaviour
- **D-28:** Page and data both require **user and password, one login**; nothing anonymous (consistent with Phase 4 D-21). GET and read only, so the Phase 6 read-only user can be applied.
- **D-29:** A failing query shows **"unavailable" in the affected block only**, with what to run to fix it; the rest of the page works. An error is never shown as zero or as good.
- **D-30:** Data loads **on open plus a Refresh button**; no timer. The page shows the business "today", the last evaluated humidity hour and when it was loaded.

### Power BI (BRF-06)
- **D-31:** The author installs Power BI Desktop and the IRIS ODBC driver on Windows. The **first Power BI step is only proving the connection** to `localhost:1972`.
- **D-32:** **SQL views versioned in the repo** carry the same rules (today, overdue, promised late); Power BI **imports** them.
- **D-33:** **One interactive page**: supplier ranking (overdue, promised late, % on time) → click filters POs and affected baskets, with units and next date.
- **D-34:** The repo gets a **`.pbit` template without data**, connection steps in the README and screenshots or a GIF. No `.pbix` with CrunchCo data.

### Answer key, order and cuts
- **D-35:** A **stdlib Python oracle** computes the expected results from a raw SQL dump; the JSON is committed **before** the code; `scripts/check_briefing.sh` compares service classes, REST, the SCO KPI and SQL.
- **D-36:** Order: (1) thin end-to-end slice with the 4 numbers on the page; (2) basket board and row detail; (3) Power BI. The ODBC connection test starts early, in parallel.
- **D-37:** Cut order if the window gets tight: **Power BI first**, then the "This week" block, then row expansion, then the per-item expiring table. Never cut: the 4 KPIs, cube + SCO KPI, the basket board, the answer key.
- **D-38:** A new gap round opens **only for a code error on the unsafe side** (something shown as good that is not). Text and polish go to Phase 6.

### Decisions from the UI design contract (author, 2026-12-05, `/gsd-ui-phase 5`)
- **D-39:** When the humidity board state **cannot be read** (not the same as incomplete), packable, the held figures, the open issues card and its view, and the packable and issues sentences of "This week" show **Unavailable**. The banner stays.
- **D-40:** "Units held" in D-19 is the Phase 4 `heldStock` (lots held only by humidity). Accepted consequence: a zone whose soft lots are all expired or expiring shows "no baskets affected" although its issue text lists baskets.
- **D-41:** The late POs view (D-17) orders baskets by **late units**, then more late POs, then basket code. A unit both overdue and promised late counts once, in the order and in the figure shown per basket (Power BI too). The two numbers of the card (D-03, D-04) do not change.
- **D-42:** The "lot to use" of D-25 is the packable `usedLots` (empty when packable is 0).
- **D-43:** Ties: sentences and cards name all that are tied; tables and basket views use the code (supplier, item or basket) as the last key. A basket with no supplier percentage sorts last in the on-time view.
- **D-44:** The Power BI "next date" (D-33) is the earliest committed arrival day, today or later, of an in-transit shipment carrying a component of that basket from the selected supplier; `none` if there is none.
- **D-45:** Power BI % on time uses the same 8-hour tolerance as the cube (D-05) and the D-07 colours.
- **D-46:** (a) The expiring card shows the first 3 items and the full per-item table opens when the card is selected; (b) if packable or store orders is unavailable, the board is ordered by basket code and says so; (c) the packable sentence of "This week" also names the zones to clear; (d) the detail panels and the supplier table have their own zero sentences.

### Claude's Discretion
- Class, route and JSON names; one or several briefing endpoints; how IRIS serves the static file (web application setup must be idempotent ObjectScript, as Phase 4 D-23); visual style; how the KPI definition is created by script; names of the SQL views; adding the new routes to `docs/openapi.json`.

### Deferred Ideas (OUT OF SCOPE)
- SCO KPI that raises supplier issues: out (D-08).
- Monthly trend page in Power BI, recent 30-day on-time column, value at risk in US$, links from the page to the Workbench: not in this phase.
- Read-only demo user, bootstrap of the KPI, views and web app on a clean clone, IPM: Phase 6 (scripts built here must be idempotent).
- Outside the phase, due 2026-12-06: choose the Community Idea (BON-01) and report setup bugs (BON-02).
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| BRF-01 | `web/index.html` is served by IRIS and shows 4 KPIs | New password web application with a `%CSP.REST` class serving one fixed file and one data route; sign-in challenge problem and fix (Pattern 6, Pitfall 8) |
| BRF-02 | On-time delivery per supplier against committed date, via an analytics cube and an SCO KPI | Built-in `SupplyShipmentCube` plus one percentage KPI definition; exact conditions probed and reproducing D-05 and D-10 (Patterns 1 to 3) |
| BRF-03 | "Promised late" and "overdue" as separate numbers | Rule on `SC_Data.SupplyShipment` and `SupplyShipmentLine`; D-03 and D-04 figures reproduced by SQL (Pattern 4) |
| BRF-04 | % of stock expiring (21 days) and open issues | Reuse of `Stock.Reason` and the issue holds; D-11 figures reproduced; two small refactors needed (Pattern 5) |
| BRF-05 | Each KPI points to the affected baskets | Reuse of `Lot.Packable` and the Phase 3 order rule; server-computed view lists (Patterns 5, 7) |
| BRF-06 | Interactive Power BI report: late suppliers, POs, baskets | Versioned SQL views, `InterSystems Health Insight` connector, `.pbit` export; Windows prerequisites missing today (Pattern 8, Environment) |
</phase_requirements>

## Summary

The built-in `SupplyShipmentCube` is enough for BRF-02. A percentage KPI with numerator `[actualVsCommittedDelivery].[H1].[status].&[Late]`, base `[actualTimeOfArrival].[H1].[value].&[Delivered]` and dimension `[supplier].[H1].[name]` returns exactly the D-05 counts (673 of 1,667 late; per supplier as in CONTEXT). This was proven on the running instance with an unsaved, in-memory KPI definition passed to the SCO query builder. The Delivered base filter is mandatory: the cube helper uses the **real clock** for undelivered shipments.

Four platform behaviours need planning. (1) The KPI engine's `value` is a **rounded-up integer** (41, not 40.37), so D-10's 59.6% must be computed from `details.rawValue` and `details.baseValue`. (2) The engine returns **no status**: the 35/40 comparison is ours, and the operator is not in CONTEXT. (3) A wrong member key returns **0% late for everyone** (looks perfect), and a zero base raises `<DIVIDE>`. (4) Our existing web application pattern answers 401 **without** `WWW-Authenticate`, so a browser shows a blank page and no password dialog. The cause is that the anonymous user cannot read the `SC` database; the fix is an application role, which is a security decision for the author.

No package is installed from any registry. The page is one HTML file, the logic is ObjectScript service classes reusing Phase 3 and 4 rules, the oracle is stdlib Python, and Power BI Desktop plus the IRIS ODBC driver are installed by the author on Windows (neither is present today; the superserver port is already reachable from Windows).

**Primary recommendation:** Start with two write spikes (browser sign-in on a new web application; create the KPI and read its value in-process), commit the answer key before the service code, then build the thin slice: one web application, one data endpoint, KPI numbers computed on the server from engine counts, with strict guards that turn any doubtful KPI answer into `Unavailable`.

## Conflicts between decisions and platform behaviour (read before planning)

| # | Decision | Platform behaviour | Evidence | Resolution proposed |
|---|----------|--------------------|----------|---------------------|
| C1 | D-10 headline 59.6% "from the SCO KPI" (D-09) | KPI `value` is an integer rounded **up**: total 41 (673/1667 = 40.37%), Cocoa Ridge 33 (32.97%), Golden Oven 44 (43.49%). `100 - value` would print 59 | probe, in-memory KPI | Compute percentages from `details.rawValue` / `details.baseValue`, which are the engine's own counts. Consistent with D-09. No author decision needed unless he wants the engine integer shown |
| C2 | D-07 thresholds 35 / 40 | The value answer carries no status. Whether "at the threshold" counts is not decided anywhere. Boundary case today: Ribbon & Box is 39.78% exact (watching) but engine value 40 (warning if `>=`) | probe; `sco-workbench/backend/src/dashboard/kpi-values.ts` `statusOf` treats `value <= threshold` as the lower band | Author decision (Open Question 2). Recommended: exact share with strict `>` |
| C3 | D-28 and UI-SPEC "the browser's own password dialog" | `SC`-namespace REST apps (ours and `scbi`) answer 401 with **no** `WWW-AUTHENTICATE` header; `%SYS` apps (`/api/atelier`, `/api/mgmnt`) send `WWW-AUTHENTICATE: Basic` | probe (curl headers; anonymous user gets `Access Denied` entering `SC`) | Application role on the new web app (Open Question 1), proven by a first-task spike |
| C4 | UI-SPEC: a supplier with no delivered shipments reads `No delivered shipments` | If any supplier member has a zero base, the whole KPI value call raises `<DIVIDE>` in `ConstructKpiValueResponse` | probe | Does not occur today (all 6 have delivered shipments). Accept: on-time column and card show `Unavailable` (safe side). Only a supplier with **no shipment at all** (absent from the answer) can read `No delivered shipments` |
| C5 | D-39: board unreadable makes only some blocks unavailable | `BasketRisk.Lot.Stock.Context` fails as a whole when the board cannot be read | code read | Refactor so today, window and prefix are readable without the board (Pattern 5) |

## Project Constraints (from CLAUDE.md)

- SCO image is mandatory and never changed (`containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`); namespace `SC`.
- Never edit files inside `sco-ce-setup/` or `sco-workbench/`; never edit `dataset/`.
- Decisions belong to the human author: never invent or change thresholds, durations, zone factors, soft-product lists or KPI definitions. Ask.
- Read the Workbench skill before planning code that uses issues, KPIs, cubes, data model or production. Do not guess SCO APIs.
- ObjectScript package `BasketRisk`, sources in `src/`, one `.cls` per class, path mirrors package. Embedded Python only for the zone RH index.
- Code, comments, README and commit messages in English. Conventional Commits, one logical change per commit.
- Parameterized SQL only. Business rules live in service/process classes, not in the REST layer.
- `src/` is not mounted in the container: copy then compile (`scripts/compile.sh`). Always read the compile output; never report success without it.
- Repo-file edits go through a GSD workflow.
- Dates: coding window for this phase 12-12 to 12-13 (ET), feature freeze 12-14.

No project skills directory exists (`.claude/` holds only `settings.local.json`). Knowledge graph: disabled.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Late / overdue classification | API / Backend (ObjectScript service) | Database (bound SQL) | D-02 is a business rule; the REST layer holds none |
| On-time per supplier | SCO Analytics (cube + KPI engine) | Backend (percentages, status, guards) | D-05, D-09 |
| Expiring share, open issues, baskets, orders | Backend service | Database | Reuses Phase 3 and 4 rules |
| Sentences, orders of views, statuses, formatting | Backend service | none | UI-SPEC: "The page computes no order and no filter rule" |
| Authentication | IRIS web application (password) | none | D-28 |
| Rendering, card selection, row expansion | Browser (`web/index.html`) | none | D-25, D-27 |
| Serving the HTML | IRIS (`%CSP.REST` route) | Web Gateway forwards `/` | BRF-01 |
| Power BI rules (today, overdue, promised late) | Database (versioned SQL views) | Power BI (display only) | D-32 |

## Standard Stack

### Core (all already present in the SCO image or the repo)

| Component | Version | Purpose | Why |
|-----------|---------|---------|-----|
| IRIS for UNIX in SCO CE | 2026.1 (Build 234U) `[VERIFIED: probe $zv]` | Runtime | Mandatory image |
| `SC.Core.Analytics.Cube.SupplyShipmentCube` | built in, 1,777 facts `[VERIFIED: probe]` | On-time cube | D-05 |
| `SC.Core.API.KPI.KpiApiImpl` | built in | Create and read the KPI; same code path as `/api/SC/scbi/v1` | D-09 |
| `%DeepSee.Utils` | built in | `%BuildCube`, `%GetCubeFactCount` | Setup script |
| `%CSP.REST` | built in | Page and data routes | Same as `BasketRisk.API.Lots` |
| `%UnitTest` via `scripts/run_tests.sh` | existing | Service tests | Established |
| Python 3 stdlib | 3.14.4 on host `[VERIFIED: probe]` | `briefing_oracle.py`, host tests | D-35 |

### Windows side (installed by the author, D-31)

| Component | Notes |
|-----------|-------|
| Power BI Desktop | Ships the `InterSystems Health Insight` connector, which replaced `InterSystems IRIS (Beta)` in July 2024 `[CITED: docs.intersystems.com KEY=APOWER]` |
| InterSystems IRIS ODBC35 driver (x64) | Required by the connector; no DSN needed `[CITED: docs KEY=APOWER]`. Source: WRC distributions `[CITED: learn.microsoft.com/en-us/power-query/connectors/intersystems-healthinsight]`, or the courtesy copy `ODBC/windows/ODBC-2026.2.0.221.0-win_x64.exe` in `github.com/intersystems-community/iris-driver-distribution` `[VERIFIED: GitHub API listing]` |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| In-process `KpiApiImpl.GetKpiValue` | HTTP call to `/api/SC/scbi/v1/kpi/values/...` | Needs stored credentials inside IRIS. Reject |
| In-process `GetKpiValue` | `ConstructKpiValueMdx` + `constructKpiValueBaseMdx` + `ExecuteMdxQuery` + `ExtractKpiValueToArray` (raw counts, no division) | Works on an unsaved object (probed) and avoids `<DIVIDE>`, but these are internal helpers. Fallback only if the spike shows `GetKpiValue` is unusable in-process |
| `%CSP.REST` route serving the file | Static-file web application (`Path` + `ServeFiles`) | `ServeFiles=1` serves files **ignoring security** `[VERIFIED: %SYS Security.Applications property doc]`; `ServeFiles=3` answers 404, not a prompt. Reject |
| Generic ODBC source in Power BI | `InterSystems Health Insight` connector | Either works with the same driver; use the named connector, generic ODBC only if it fails |

**Installation:** nothing to install from npm, PyPI or crates.

## Package Legitimacy Audit

Not applicable: this phase installs no registry package (D-27, stdlib oracle). The two Windows installers are installed manually by the author from Microsoft (Power BI Desktop) and InterSystems (ODBC driver, WRC or the `intersystems-community` GitHub repository). The GitHub copy is described by its own page as a courtesy without commitment `[CITED: github.com/intersystems-community/iris-driver-distribution]`.

**Packages removed due to [SLOP] verdict:** none
**Packages flagged as suspicious [SUS]:** none

## Architecture Patterns

### System Architecture Diagram

```
 Browser (Sam)                                   Windows: Power BI Desktop
   | GET /<app>/index.html      GET /<app>/data        | ODBC, localhost:1972, Import
   v                                                   v
 webgateway:52773  (<Location /> CSP On)         SQL views (BasketRisk schema)
   | password web application (new)                    | read SC_Data.*, KPI thresholds,
   | 401 + Basic challenge (needs app role)            | business today via SqlProc
   v                                                   v
 BasketRisk.API.Briefing (thin %CSP.REST)  ---------> SC database
   |-- /index.html : stream one fixed HTML file
   |-- /data ------> Briefing assembler (one JSON, per-block state)
                       |-- Settings: today, ExpiryWindowDays, OrderWindowDays, prefix
                       |-- Humidity board: read before ... read again after
                       |-- Late supply  : SupplyShipment + Line (bound SQL)
                       |-- On-time      : KPI definition check -> KpiApiImpl -> SupplyShipmentCube
                       |                  (fails -> Unavailable, no SQL fallback)
                       |-- Expiring     : ProductInventory + Stock.Reason
                       |-- Open issues  : SC_Data.Issue + Stock.Holds
                       |-- Baskets      : Lot.Packable x 8, Impact order rule, BOM
                       '-- Views, orders, sentences, fix lines
 Cube freshness: SC_MasterTask syncs every minute, SC_SCDailyTask rebuilds daily,
                 scripts/setup_briefing.sh builds once
```

### Recommended Project Structure

Names are discretion (CONTEXT); this is the recommendation.

```
src/BasketRisk/
  Briefing/Supply.cls      # late / overdue rule, supplier and basket totals
  Briefing/OnTime.cls      # KPI definition check, engine counts, percentages, status
  Briefing/Expiry.cls      # expiring and expired share, per item, per basket
  Briefing/Issues.cls      # open issues, baskets per held zone
  Briefing/Board.cls       # basket rows, detail sections, view orders
  Briefing/Data.cls        # assembles blocks, sentences, states, fix lines
  Briefing/Format.cls      # numbers, percentages, dates
  API/Briefing.cls         # thin REST: /index.html, /data
  Setup/Briefing.cls       # web app, KPI definition, cube build (idempotent)
  Setup/BIViews.cls        # SQL view DDL (D-32), plus the SqlProc for today
  Test/Briefing*Test.cls
web/index.html
scripts/briefing_oracle.py, test_briefing_oracle.py, setup_briefing.sh, check_briefing.sh
data/briefing-expected.json
powerbi/                   # .pbit and screenshots; no .pbix
```

### Pattern 1: The KPI definition

All structural values below produced the D-05 figures in the probe. Name and label are discretion; thresholds, `issueKpi` and the measure meaning are D-05, D-07, D-08.

```json
{
  "name": "BasketRiskSupplierLate",
  "label": "Supplier Late Deliveries",
  "description": "Share of delivered supply shipments more than 8 hours after the committed arrival",
  "type": "DeepSee",
  "baseObject": "SupplyShipment",
  "status": "Active",
  "watchingThreshold": 35,
  "warningThreshold": 40,
  "issueKpi": false,
  "deepseeKpiSpec": {
    "namespace": "SC",
    "cube": "SupplyShipmentCube",
    "kpiMeasure": "%COUNT",
    "valueType": "percentage",
    "kpiConditions": ["[actualVsCommittedDelivery].[H1].[status].&[Late]"],
    "baseConditions": ["[actualTimeOfArrival].[H1].[value].&[Delivered]"],
    "kpiDimensions": [{ "name": "supplier", "label": "Supplier", "cubeDimension": "[supplier].[H1].[name]" }]
  }
}
```

Cube source of truth `[VERIFIED: SC.Core.Analytics.Cube.SupplyShipmentCube, fetched by Atelier GET this session, XData lines 24-25, 53, 75]`:

> `<level name="name" displayName="Supplier Name" ... sourceExpression="##class(SC.Core.Util.CubeUtil).getSupplierName(%source.supplierId)" ... nullReplacement="Unknown"`
> `<level name="value" ... sourceProperty="actualTimeOfArrival" list="false" nullReplacement="InTransit" rangeExpression="(-100000,):Delivered;"`
> `<level name="status" sourceExpression="##class(SC.Core.Util.CubeUtil).getHoursLateWithDefaultActual(%source.committedTimeOfArrival,%source.actualTimeOfArrival) " ... rangeExpression="(,-8):Early;[-8,8]:OnTime;(8,):Late;"`

Facts probed `[VERIFIED: probe MDX]`:
- `actualTimeOfArrival` members: `Delivered` 1,667 and `InTransit` 110. `InTransit` is only the display name of the null: `&[InTransit]` matches nothing; the null key is `&[<null>]`.
- Delivered only, Early / OnTime / Late = 758 / 236 / 673. On time = Early + OnTime = 994.
- Independent SQL: `DATEDIFF('ss', committed, actual) > 28800` gives the same per-supplier late counts as the day rule (135, 127, 91, 99, 114, 107) and as the cube.
- Delivered shipments span 2026-11-20 09:00 to 2026-12-11 09:00, so D-06 "all delivered history" holds nothing after the business today.

**Real clock leak (research item 1):** `getHoursLateWithDefaultActual` is documented as "If the actualValue if not provided use the current time" and does so: an undelivered shipment committed `2026-12-05 00:00:00` returned `23.26` at container time 2026-12-05 23:15; committed `2027-01-01` returned `-624.7`. In the cube, 4 in-transit facts are currently `Late` by the real clock. With the Delivered base condition none of them enters the KPI. Delivered facts depend only on stored dates, so they are deterministic.

### Pattern 2: Cube freshness and idempotent KPI setup (research item 2)

`[VERIFIED: probe %SYS.Task and %DeepSee_CubeManager.CubeEvent]`: `SC_MasterTask` runs every minute and logs a `synch` of `SUPPLYSHIPMENTCUBE`; the first load on 2026-11-29 13:31 entered the cube by synch (1,777 facts updated) on a cube built empty on 2026-10-01; `SC_SCDailyTask` ("Daily rebuild of cubes for SC") rebuilds at about 00:00 container time.

Still build explicitly in setup, so a clean clone does not depend on timing:

```objectscript
// synchronous build; the minute task may hold the cube, so check the status and report it
set sc=##class(%DeepSee.Utils).%BuildCube("SupplyShipmentCube",0,0)
```

KPI creation must be idempotent like `BasketRisk.Setup.WebApp.Ensure`: if `KpiApiImpl.GetKpiDefinitionByName(name)` is not an object, create it; else compare every field of Pattern 1 and fail naming the first difference, never rewrite silently. Today `SC_Core_Analytics_KPI.KpiDefinition` has 0 rows `[VERIFIED: probe]`. Whether `KpiApiImpl.CreateKpiDefinition(body)` succeeds when called in-process was **not** proven (it is a write) `[ASSUMED]`; REST `POST /api/SC/scbi/v1/kpi/definitions` is the documented path used by the Workbench `[CITED: sco-workbench kpi skill, agent-workflow.md]`.

### Pattern 3: Reading the value, with guards

`GetKpiValue` reads `%request` (`expandDimension`, dimension filters) and writes `%response`: for a missing KPI it set `%response.Status` to 404 and returned `{"Status":"Error","Message":"KPI not defined (...)."}`; without a `%response` object it raised `<UNDEFINED>` `[VERIFIED: probe]`. Isolate it:

```objectscript
// the engine reads %request and writes %response: give it its own, so no page parameter filters the
// KPI and no engine status leaks into our reply
ClassMethod EngineAnswer(name As %String, dimension As %String) As %DynamicAbstractObject [ Private ]
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    if dimension'="" set %request.Data("expandDimension",1)=dimension
    quit ##class(SC.Core.API.KPI.KpiApiImpl).GetKpiValue(name)
}
```

Row shape returned by the engine's response builder `[VERIFIED: probe, ConstructKpiValueResponse]`:
`[{"label":"Cocoa Ridge Chocolatiers","value":33,"details":{"rawValue":91,"baseValue":276}}, ...]`; without expansion `[{"label":"kpi","value":41,"details":{"rawValue":673,"baseValue":1667}}]`.
The envelope `GetKpiValue` puts around these rows for an existing KPI could not be observed (no KPI saved). The Workbench client types it as `{kpiName, expandDimension, values:[...]}` `[CITED: sco-workbench/backend/src/iris/kpi-value-client.ts]`. The spike must print it.

Make **two calls**: expanded by `supplier` (table, worst supplier) and not expanded (headline). Guards, all leading to `Unavailable` with the KPI fix line (D-09, D-29, D-38):
1. Stored definition exists, `status` Active, and cube, valueType, measure, conditions and supplier dimension equal Pattern 1. Thresholds are **read** from it (UI-SPEC legend).
2. Answer is not an error envelope; no exception (`<DIVIDE>`, lock during rebuild).
3. Expanded rows are supplier rows, not the single `kpi` row (a bad expand dimension is silently ignored `[CITED: kpi-values.ts comment]`).
4. Every row has numeric `rawValue` and `baseValue`, `baseValue > 0`, `0 <= rawValue <= baseValue`.
5. The rows' sums equal the total call's counts.
6. Rows carry supplier **names**, not ids: map each label to exactly one `SC_Data.Supplier` row (6 names, 6 distinct today `[VERIFIED: probe]`); an unmatched or duplicate label (for example `Unknown`) is a failure.

Percentages: `late = 100*raw/base`, `onTime = 100*(base-raw)/base`, one decimal, from counts. Compare and rank on exact fractions (cross-multiply `raw1*base2` against `raw2*base1`), so D-18 order and D-43 ties do not depend on rounding. Status with the recommended rule of Open Question 2: `raw*100 > warning*base` is Warning, else `raw*100 > watching*base` is Watching.

### Pattern 4: Late supply rule (BRF-03)

Columns `[VERIFIED: probe INFORMATION_SCHEMA]`: `SupplyShipment.uid, supplierId, committedTimeOfArrival, requestedTimeOfArrival, actualTimeOfArrival`; `SupplyShipmentLine.supplyShipmentId, productId, purchaseOrderId, quantityShipped`.

```sql
SELECT s.uid, s.supplierId, s.committedTimeOfArrival, s.requestedTimeOfArrival,
       l.productId, l.purchaseOrderId, l.quantityShipped
FROM SC_Data.SupplyShipment s
LEFT OUTER JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = s.uid
WHERE s.actualTimeOfArrival IS NULL
```

Classify in ObjectScript on the first 10 characters: `overdue = committedDay ] "" and today ] committedDay` (strictly before); `promisedLate = committedDay ] requestedDay`. Reproduced at 2026-12-11 `[VERIFIED: probe SQL]`: overdue 22 shipments / 22 POs / 44 lines / 12,840 units; promised late 48 / 48 / 80 / 20,562; both 9 POs (4,860 units); either 61 POs / 28,542 units (the D-41 "each unit once" total). No in-transit shipment lacks a line, no line lacks a `purchaseOrderId`, no shipment lacks committed or requested time. An in-transit shipment missing a date, a line or a PO id must make the block fail, not disappear from the counts.

Counting grain: card numbers are distinct `purchaseOrderId`; section 4 of the row detail is one row per (PO, component item); each line counts once per basket.

### Pattern 5: Reuse of Phase 3 and 4 rules, and the refactors they need

| Need | Existing | Gap and change |
|------|----------|----------------|
| Today, window, issue prefix | `Stock.Context` | Fails as a whole when the board is unreadable (C5); `Setting` is `[ Private ]`. Add a public settings reader that `Context` also uses; read the board separately |
| `OrderWindowDays` | setting on `BasketRisk.Issue.Operation` | Same new reader |
| Store orders at risk (D-21) | `Impact.Orders`, `[ Private ]` | Expose one public method (window end plus basket set) and let `Chain` call it. The rule stays in one place |
| Packable, held, limiting, used lots, summary | `Lot.Packable.Packable` | Reuse as is, once per basket (`SELECT DISTINCT productId FROM SC_Data.BOM`, 8) |
| Expiry class | `Stock.Reason` | Compute expiring independently of `Packable` and `ItemLots`, so it survives a missing zone link or unreadable board. Refuse a lot without a readable `expirationDate`, as `ItemLots` does |
| Issue holds and levels | `Stock.Holds` / `HoldsAndBoard`; `Level` is `[ Private ]` | Open issues list reads all `SC_Data.Issue` rows; level for humidity zones comes from `holds(zone)` |

Source values `[VERIFIED: read this session]`:
- `src/BasketRisk/Issue/Operation.cls:28,35,38`: `Property OrderWindowDays As %Integer [ InitialExpression = 7 ];` `Property ExpiryWindowDays As %Integer [ InitialExpression = 21 ];` `Parameter UIDPREFIX = "BasketRisk-humidity-";`
- `src/BasketRisk/Lot/Stock.cls:88`: `quit $select(days<0:"expired",days<windowDays:"expiringSoon",1:"")`
- `src/BasketRisk/Lot/Stock.cls:149`: `if rows.%Get("status")'="closed" set found(zone)=..Level(rows.%Get("issueData"),rows.%Get("severity"))`
- `src/BasketRisk/Humidity/Impact.cls:107`: `"SELECT o.uid, o.customerId, o.requestedDeliveryDate, l.productId FROM SC_Data.SalesOrder o JOIN SC_Data.SalesOrderLine l ON l.salesOrderId = o.uid WHERE o.orderStatus = ? AND o.requestedDeliveryDate < ?"` executed with `"OPEN",windowEnd` (line 109); `Impact.cls:33`: `set windowEnd=$zdate($zdateh(today,3)+windowDays,3)_" 00:00:00"`
- `src/BasketRisk/Lot/Packable.cls:136-138`: summary `basket_": "_packable_" packable today, limited by "...`, `"; "_including_" if lots held in "_..Join(zones,"/")_" are cleared"`, `" (humidity board incomplete: check again before shipping)"`

Running instance `[VERIFIED: probe Stock.PrintContext]`: today 2026-12-11, window 21, board complete at 2026-11-26T17:00, holds DOCK critical, RECEIVING critical, STORAGE alert.

Expiring figures reproduced `[VERIFIED: probe SQL]`: 119 lots with stock, 122,783 units, 61,189 expiring (49.8%), 5,091 expired (4.1%); every lot with stock is a BOM component.

**Board consistency across 8 packable calls:** read the board first; pass `boardSource` to `Packable`; after all reads call `Stock.HoldsAndBoard` once more. Show the board complete only if every read was complete with the same `lastHour` (generalises D-43 (7) of Phase 4). If the first or any later read fails, apply D-39 (unavailable, banner), which is different from incomplete.

**Held per issue (D-19, D-40):** from each basket's `heldLots`, sum `quantity` by `zone`. Zones with no held lot and non-humidity issues read "no baskets affected". Zone names for a basket are the `heldLots` zones in order of first appearance, the order `Packable` uses in its summary.

### Pattern 6: Serving the page behind one login (research item 3)

Facts:
- Web Gateway forwards everything: `<Location />` `CSP On`, and `CSP.ini` has `[APP_PATH_INDEX] /=Enabled` `[VERIFIED: docker exec webgateway, read]`. A new application path needs no edit in `sco-ce-setup/`.
- `%CSP.REST.Login` sets `WWW-Authenticate` from `GetAuthChallenge()` (default `Basic`), and its `Catch` sets 401 **without** the header `[VERIFIED: %CSP.REST source via Atelier GET]`.
- `/api/SC/basketrisk/v1` and `/api/SC/scbi/v1` answer 401 without the header; `/api/atelier` and `/api/mgmnt` send it `[VERIFIED: curl]`.
- `UnknownUser` has no roles, `%DB_SC` has no public permission, and a process logged in as `UnknownUser` gets `Access Denied` entering namespace `SC` `[VERIFIED: probe]`.
- `/csp/sc` carries the unconditional role `:%DB_SC` and does show anonymous users the IRIS login page `[VERIFIED: probe]`.

Conclusion `[ASSUMED until the spike]`: the dispatch class in `SC` cannot be run for an anonymous request, so the challenge is lost; an unconditional application role giving the anonymous request access to the `SC` database restores it. Anonymous requests still cannot reach a route, because the application allows password authentication only.

Recommended shape:
- A **new** application (for example `/basketrisk`), so the Lot API application and its `Ensure` comparison stay untouched. `DispatchClass="BasketRisk.API.Briefing"`, `NameSpace="SC"`, `AutheEnabled=32`, `Enabled=1`, `ServeFiles=0` (the default 1 means static files ignore security), `MatchRoles` = the unconditional role of Open Question 1 plus the conditional read roles for Phase 6, such as `SC_SC_API_RO:SC_SC_Dictionary_Select` (used by the Lot API, `WebApp.cls:21`) and `SC_SC_API_Analytics:SC_SC_KPI_Select` (used by `scbi`). Whether a read-only user can run the cube query is a Phase 6 check.
- Routes `GET /index.html` and `GET /data`. Page and data in one application and directory: one browser sign-in covers both, and `fetch("data")` sends it `[ASSUMED]` (browser behaviour; confirm in UAT).
- One data endpoint. A sessionless REST request holds a license unit for about ten seconds `[CITED: %CSP.REST UseSession doc]` and this instance has 8 units, 7 free `[VERIFIED: probe]`.
- File location: `src/` and `web/` are not mounted. `setup_briefing.sh` does `docker cp web/. <container>:/tmp/basketrisk-web/` and an ObjectScript setup method copies the file into a directory under `$system.Util.DataDirectory()` (`/external/dur/`), which survives container recreation. The route reads that one fixed file name; no path comes from the request. A compose volume for `web/` is the alternative, but it recreates the `sco` container. IPM (Phase 6) can copy the same file.
- Keep the HTML ASCII-only (entities and `\u` escapes for `·`, `…`) or read it with a UTF-8 translate table; check one such character in the served bytes.
- `Ensure` run twice must succeed: verify how `Security.Applications.Get` returns a multi-entry `MatchRoles` before comparing strings.

### Pattern 7: One JSON, per-block state

```json
{ "meta": {"today": "...", "todayText": "Business today: Fri, Dec 11, 2026"},
  "board": {"state": "ok|unavailable", "complete": true, "lastHour": "...", "fix": null},
  "thisWeek": [{"theme": "packable", "state": "ok", "text": "...", "fix": null}],
  "cards": {"onTime": {"state": "ok|unavailable|noData", "fix": null}, "late": {}, "expiring": {}, "issues": {}},
  "views": {"default": {"order": ["..."], "line": "..."}, "onTime": {}, "late": {}, "expiring": {}, "issues": {}},
  "baskets": [{"id": "...", "columns": {"packable": {"state": "ok"}}, "detail": {}}],
  "suppliers": [] }
```

Each block is built in its own `try`; a failure logs the status (as `API.Lots.Record` does) and sends only a fixed fix line. The server writes sentences, orders and chips. Formatting in ObjectScript `[VERIFIED: probe]`: `$zdate(h,5)` gives `Dec 11, 2026`, `$zdate(h,11)` gives `Fri`, `$fnumber(12840,",")` gives `12,840`, `$justify(x,0,1)` rounds halves up (`0.25` to `0.3`). The Python oracle must use `decimal` with `ROUND_HALF_UP`, not `round()`.

### Pattern 8: SQL views and Power BI (D-31 to D-34, D-41, D-44, D-45)

- Create views from `BasketRisk.Setup.BIViews` with `CREATE OR REPLACE VIEW` `[CITED: docs.intersystems.com KEY=RSQL_createview]`; the `.cls` is the versioned source.
- Business today: a class method with `SqlProc` that reads the same setting reader as the page; use it in a one-row context view `[ASSUMED: view calling a SqlProc over ODBC; prove in the first view task]`. It must **raise** on failure: a NULL today would silently give zero overdue.
- Suggested views: `Context` (today, thresholds from `SC_Core_Analytics_KPI.KpiDefinition`), `SupplierRanking` (supplier, overdue POs, promised late POs, delivered, late over 8 h, on-time % null when delivered is 0, status text with the same operator as the page), `LatePOLine` (PO, supplier, item, units, requested, committed, two flags), `SupplierBasket` (supplier, basket, late units each once, next date = minimum committed day `>= today` of in-transit shipments from that supplier carrying any component, null shown as `none`). Rows in `SupplierBasket` only where late units exist.
- Model: `SupplierRanking` one-to-many to the other two on supplier id; table selection cross-filters natively and clicking again clears `[ASSUMED]`. Set numeric and date columns to "Don't summarize".
- Connect: Get Data, More, `InterSystems Health Insight`; host `localhost`, port `1972`, namespace `SC`, authentication Basic `[CITED: docs KEY=APOWER, learn.microsoft.com]`. Use **Import** (D-32). The docs list EXECUTE on four `%DeepSee_SQL` procedures (GetCubes, GetDimensionTables, GetDimensionColumns, GetUnsupportedFeatures) for the user; `superuser` is enough here. If license errors appear, disable parallel table loading `[ASSUMED]`.
- `.pbit`: File, Export, Power BI template. Templates contain pages, model and queries, no data, but "report metadata can be saved with data values" such as filter selections `[CITED: learn.microsoft.com/en-us/power-bi/create-reports/desktop-templates]`. Clear every selection and filter before export; then list the zip and search its entries for supplier names and PO ids (they may be UTF-16 encoded) `[ASSUMED: file internals]`.
- Building the report is a human task. Plan it as checkpoints: (1) install driver and Power BI, prove a connection by importing `SC_Data.Supplier` (early, in parallel, D-36); (2) after the views, build the page from written steps; (3) export `.pbit`, capture screenshots or GIF.

### Anti-Patterns to Avoid
- Using `value` from the KPI answer for display, ranking or status.
- Any SQL substitute for the on-time numbers on the page (D-09).
- Re-implementing packable, expiry classes or the order rule inside the briefing.
- Thresholds, orders or sentences computed in JavaScript; `innerHTML`.
- Serving the HTML through `ServeFiles=1`.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| On-time per supplier | Own cube or SQL aggregation on the page | `SupplyShipmentCube` + KPI | D-05, D-09 |
| Packable, held lots, summary | New stock walk | `BasketRisk.Lot.Packable` | FEFO, holds, WR-02 and D-43 handled |
| Expiry boundary | New date math | `BasketRisk.Lot.Stock.Reason` | D-11 refers to Phase 4 D-01 |
| Store orders at risk | Second copy of the query | Public method on `Humidity.Impact` | D-21, one place |
| Holds and board | Reading `ZoneState` | `Stock.Holds` / `HoldsAndBoard` | Phase 4 D-07, D-35 |
| Login form | Custom sign-in in HTML | Browser Basic dialog | D-28, UI-SPEC |
| BI file | Generating `.pbit` by code | Power BI Desktop export | Undocumented format |

## Common Pitfalls

1. **Real clock in the KPI.** Without the Delivered base condition, in-transit facts are judged against `$horolog` at build or synch time. Guard 1 of Pattern 3.
2. **Rounded-up `value`.** See C1.
3. **A wrong member key looks perfect.** Numerator `&[Nope]` returned `value` 0, `rawValue` 0 for all six suppliers `[VERIFIED: probe]`, that is 100% on time. This is the unsafe side (D-38). Check the stored definition and let the answer key compare counts.
4. **Zero base raises `<DIVIDE>`**, for the whole expanded answer (C4). Catch it.
5. **Stale cube.** A reload that bypasses synch, or a stopped task, leaves old counts that look valid. `check_briefing.sh` must compare engine counts with SQL; see Open Question 3 for a runtime guard.
6. **Request parameters filter the KPI.** The engine takes dimension filters from `%request`; use the isolated request of Pattern 3 so `?supplier=x` on the data URL changes nothing.
7. **Engine writes `%response`.** Same isolation.
8. **Blank page instead of password dialog** (C3). `curl -u` sends credentials up front and hides it; the check must assert the `WWW-Authenticate: Basic` header on an anonymous `GET` of both routes.
9. **Anonymous static file.** After setup assert that anonymous `GET /index.html` is 401 and the body is empty.
10. **`status <> 'closed'` in SQL drops NULL status** and compares without case. Read all issue rows and compare in ObjectScript as `Stock.Holds` does.
11. **`SupplyShipment.purchaseOrder` is empty** on the sampled rows `[VERIFIED: probe]`; the PO is `SupplyShipmentLine.purchaseOrderId`.
12. **One failure takes the page down** if one `Context` call feeds everything (C5).
13. **Daily rebuild and minute synch** can lock the cube briefly; `setup_briefing.sh` must report a failed `%BuildCube`, and the page shows `Unavailable` rather than retrying silently.
14. **Compiling `Impact` and `Stock` touches the running production's classes.** Keep signatures compatible; recompiling does not hot-load a running Service (STATE, 03-02). Run the full suite while the replay is not advancing (`MissingReadingTest`).
15. **Answer key depends on humidity state A** (as `check_lots.sh`): `check_briefing.sh` needs the same precondition check and exit code 2.
16. **Zone without a held lot** is expected to read "no baskets affected" (D-40); do not "fix" it from issue text.

## Code Examples

### Web application properties (extends the existing idempotent pattern)

`[VERIFIED: src/BasketRisk/Setup/WebApp.cls:17-22]` current Lot API values: `set props("NameSpace")="SC"`, `set props("DispatchClass")="BasketRisk.API.Lots"`, `set props("AutheEnabled")=32`, `set props("Enabled")=1`, `set props("MatchRoles")="SC_SC_API_RO:SC_SC_Dictionary_Select"`; create adds `Type` 2, `CookiePath`, `Description`.

```objectscript
// briefing application: same Ensure shape; <WEBROLE> is the author's answer to Open Question 1
set props("DispatchClass")="BasketRisk.API.Briefing"
set props("ServeFiles")=0
set props("MatchRoles")=":<WEBROLE>,SC_SC_API_RO:SC_SC_Dictionary_Select,SC_SC_API_Analytics:SC_SC_KPI_Select"
```

The multi-entry `MatchRoles` text form is `[ASSUMED]`.

### Serving the file

```objectscript
// fixed file name; nothing from the request reaches the path
set %response.ContentType="text/html"
set stream=##class(%Stream.FileCharacter).%New()
set stream.TranslateTable="UTF8"
set sc=stream.LinkToFile(..FilePath())
```

`[ASSUMED]` until compiled; the class `CONTENTTYPE` parameter must not force JSON on this route.

## State of the Art

| Old | Current | When | Impact |
|-----|---------|------|--------|
| `InterSystems IRIS (Beta)` Power BI connector | `InterSystems Health Insight` | July 2024 `[CITED: docs KEY=APOWER]` | README steps name the new connector |
| Client drivers shipped under `install-dir/dev/` | Direct distribution only, phased by end of 2027 `[CITED: iris-driver-distribution]` | announced | The container has no Windows installer anyway |
| MDX sets and ranges in KPI conditions | Only a single member key or `&[<null>]` per condition in this release `[CITED: kpi-definition.md]` | 1.8.0 lifts it | Pattern 1 uses one key per condition |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | An unconditional application role restores the Basic challenge | Pattern 6 | BRF-01 sign-in design must change; spike first |
| A2 | `CreateKpiDefinition` works in-process | Pattern 2 | Use REST POST with credentials in the setup script |
| A3 | `GetKpiValue` for a saved KPI returns the probed rows inside a `values` envelope | Pattern 3 | Parser change; spike prints it |
| A4 | A REST route named `/index.html` is dispatched to the class with `ServeFiles=0` | Pattern 6 | Use another route name |
| A5 | One browser sign-in covers page and `fetch` | Pattern 6 | Confirm in UAT |
| A6 | A view may call a `SqlProc` for today over ODBC | Pattern 8 | Store today in a refreshed context table instead |
| A7 | ODBC driver 2026.2 works with the 2026.1 server | Standard Stack | Get a 2026.1 driver from WRC; connection test is early |
| A8 | `.pbit` internals and Power BI interaction defaults | Pattern 8 | Manual inspection and visual interaction settings |
| A9 | Multi-entry `MatchRoles` text and `Security.Roles.Create` arguments | Pattern 6, OQ1 | Setup error in the spike |

## Open Questions (RESOLVED)

Resolved by the author on 2026-12-05: 1 -> D-47 (option a); 2 -> D-48 (exact share, strict `>`); 3 -> D-49 (runtime guard approved); 4 -> D-50 (`Unavailable` accepted). See 05-CONTEXT.md.

1. **Which role restores the password dialog? (author, security; blocks BRF-01)**
   - Known: cause in Pattern 6. Phase 4 D-22 created no role, user or grant for the Lot API.
   - Options: (a) new minimal role with resource `%DB_SC:R` only, applied unconditionally to the briefing app; (b) existing `%DB_SC` (`%DB_SC:RW` `[VERIFIED: probe Security.Roles.Get]`), as the platform's own `/csp/sc` does; (c) a sign-in that is not the browser dialog, which changes the approved UI-SPEC.
   - Recommendation: (a), because every user of the app would otherwise gain write access to `SC` inside it, which defeats the Phase 6 read-only user. It means creating one role. Spike (a); if it is not enough, report and ask before using (b).

2. **How do the 35 / 40 thresholds compare? (author)**
   - Recommendation: compare the exact late share with strict `>`. For whole-number thresholds this classifies exactly as the Workbench does on the engine's rounded-up value (`ceil(x) > T` equals `x > T`), and matches the one-decimal figure shown. Today: Warning North Pole (44.4), Golden Oven (43.5), Prairie (42.7); Watching Ribbon (39.8), Harvest Hollow (38.2); below Cocoa Ridge (33.0). Using `>=` on the exact share gives the same six results today; `>=` on the engine integer would turn Ribbon into Warning.

3. **Runtime guard against a stale or half-built cube? (author)**
   - Known: D-09 forbids a SQL fallback; "Independent SQL is used only by the answer key".
   - Option: the page compares the engine's delivered base with a SQL count of delivered shipments and shows `Unavailable` when they differ (never a SQL figure). A newly arrived shipment would blank the card for up to a minute.
   - Recommendation: ask. Without approval, keep the guard only in `check_briefing.sh`.

4. **Supplier with shipments but none delivered (C4).** Accept `Unavailable`; mention it to the author, no work unless he asks.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| SCO container, webgateway, weather-mock, Workbench | everything | yes (up, healthy) | IRIS 2026.1 | none |
| Python 3 | oracle, checks | yes | 3.14.4 | none needed |
| curl, jq | checks | yes | curl 8.18.0 | none needed |
| Port 1972 and 52773 from Windows | Power BI, browser | yes (`Test-NetConnection` true) | n/a | none needed |
| IRIS ODBC driver on Windows | BRF-06 | **no** | n/a | none; author installs (D-31) |
| Power BI Desktop | BRF-06 | **no** (not found as Store package or in Program Files) | n/a | none; author installs. D-37 cuts Power BI first if needed |
| Headless browser in WSL | automated page test | no | n/a | server-side tests, static checks on the HTML, manual UAT in the Windows browser |
| SCO license units | REST + ODBC | 8, 7 free | key valid to 2027-09-15 | single data request; limit ODBC parallelism |

**Missing with no fallback:** ODBC driver and Power BI Desktop (BRF-06 only; human checkpoint).

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | IRIS `%UnitTest` (`src/BasketRisk/Test`), Python stdlib `unittest` (`scripts/test_*.py`), shell checks against answer keys |
| Config file | none |
| Quick run command | `bash scripts/compile.sh && bash scripts/run_tests.sh Briefing<Name>Test` ; `python3 -I scripts/test_briefing_oracle.py` |
| Full suite command | `bash scripts/run_tests.sh` ; `bash scripts/check_briefing.sh` ; `bash scripts/check_lots.sh` ; `python3 -I scripts/check_openapi.py` |

### Phase Requirements to Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| BRF-01 | Anonymous `GET` of page and data is 401 with `WWW-Authenticate: Basic`; authorised page is 200 `text/html` equal to `web/index.html`; HTML has no external URL and no `innerHTML`; data has 4 cards; setup runs twice | smoke | `bash scripts/check_briefing.sh` | no, Wave 0 |
| BRF-01 | Browser shows its password dialog, one login, Refresh, selection, expansion, responsive layout, unavailable styles | manual UAT | none (no headless browser) | n/a |
| BRF-02 | KPI definition equals Pattern 1; engine counts equal SQL (`>28800 s`) per supplier and total; percentages and status equal the key | integration | `bash scripts/check_briefing.sh` | no, Wave 0 |
| BRF-02 | Parser and guards on fake answers: error envelope, single `kpi` row, zero base, unknown label, raw over base, status boundaries (exactly 35, exactly 40, 39.78), ties | unit | `bash scripts/run_tests.sh BriefingOnTimeTest` | no, Wave 0 |
| BRF-02 | KPI name that does not exist gives `Unavailable` (name passed as a test seam, never delete the real KPI) | integration | same | no, Wave 0 |
| BRF-03 | Boundaries: committed today is not overdue; committed day equal to requested day is not promised late; both counted twice, units once; missing date, line or PO fails the block; real data equals key | unit + integration | `bash scripts/run_tests.sh BriefingSupplyTest` | no, Wave 0 |
| BRF-04 | Day 21 lot not expiring; expired apart; zero stock text; share rounding; non-closed and empty status open; humidity versus other split; incomplete versus unreadable board | unit + integration | `bash scripts/run_tests.sh BriefingStockIssueTest` | no, Wave 0 |
| BRF-05 | Five view orders and filter lists, tie rules D-22, D-41, D-43; order rule equals `Impact.Chain` after the refactor | unit + integration | `bash scripts/run_tests.sh BriefingBoardTest ImpactTest` | no, Wave 0 (ImpactTest exists) |
| BRF-06 | Views equal the key (ranking, late lines, supplier-basket units and next date) | integration over SQL | `bash scripts/check_briefing.sh` | no, Wave 0 |
| BRF-06 | Connection, cross-filter, clear, colours; `.pbit` without data | manual + zip inspection | none | n/a |

### Answer key (D-35)

`scripts/briefing_oracle.py` dumps raw rows with constant `SELECT`s (as `lot_oracle.py`), computes every join and rule in Python, shares no code with IRIS classes, and `data/briefing-expected.json` is committed alone before service code. Tables needed: `SupplyShipment`, `SupplyShipmentLine`, `Supplier`, `ProductInventory`, `Product`, `BOM`, `SalesOrder`, `SalesOrderLine`, `Customer`, `Issue`, `BasketRiskLotZone`, `BasketRiskZone`. Humidity holds come from state A, as in the lot key. `check_briefing.sh` compares service classes, REST, the SCO KPI (`GET /api/SC/scbi/v1/kpi/values/<name>?expandDimension=supplier`) and SQL.

### Sampling Rate
- **Per task commit:** compile plus the touched test class (or the Python test).
- **Per wave merge:** `bash scripts/run_tests.sh` and `bash scripts/check_briefing.sh` once it exists.
- **Phase gate:** full suite command green on the running board in state A before `/gsd-verify-work`.

### Wave 0 Gaps
- [ ] `scripts/briefing_oracle.py`, `scripts/test_briefing_oracle.py`, `data/briefing-expected.json`
- [ ] `scripts/check_briefing.sh`, `scripts/setup_briefing.sh`
- [ ] `src/BasketRisk/Test/Briefing*Test.cls`
- [ ] Spike tasks (first writes): role plus web application challenge; KPI create plus printed value envelope and `<DIVIDE>`-free real call; `%BuildCube`
- [ ] Add the new routes to `docs/openapi.json` (own `servers` entry, since the base path differs)

## Security Domain

### Applicable ASVS Categories (level 1)

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | yes | IRIS password only (`AutheEnabled=32`), browser Basic dialog; no credential in the HTML or repo |
| V3 Session Management | limited | Sessionless `%CSP.REST` (`UseSession` 0) |
| V4 Access Control | yes | Least-privilege application role (OQ1), conditional read roles, GET routes only |
| V5 Input Validation | yes | No request parameter is used; bound SQL; isolated `%request` for the KPI engine |
| V6 Cryptography | no | Local HTTP; TLS belongs to the Phase 6 deployment |
| V7 Errors and logging | yes | Fixed fix lines to the client; status text only to the application error log |
| V12 Files | yes | One fixed file served; no path from input |
| V14 Configuration | yes | `ServeFiles=0`; idempotent setup that refuses to rewrite a differing application |

### Known Threat Patterns

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Anonymous static file | Information disclosure | REST route, `ServeFiles=0`, anonymous 401 check |
| Over-broad unconditional role | Elevation of privilege | Read-only resource; route methods only read |
| Stored text rendered as HTML (supplier, item, store, issue text) | Tampering / XSS | `textContent` and DOM nodes only |
| Path traversal | Information disclosure | Constant file name |
| Internal status text in replies | Information disclosure | Fixed messages |
| CrunchCo data in the template | Information disclosure | No `.pbix`; clear selections; inspect the `.pbit` |
| Superserver on `0.0.0.0:1972` with default password | Spoofing | Local only in this phase; Phase 6 demo must not publish it with defaults |
| Failed logins disable the account | Denial of service | Never send a wrong password for an existing user in checks (as `check_lots.sh`) |

## Sources

### Primary (running instance and repo, this session, read only)
- Atelier `GET` of `SC.Core.Analytics.Cube.SupplyShipmentCube`, `SC.Core.Util.CubeUtil`, `SC.Core.API.KPI.KpiApiImpl`, `scbiAPI.disp`, `scbiAPI.impl`, `%CSP.REST`, `Security.Applications` (SCO classes expose signatures and doc comments only)
- Probes: helper function calls, MDX queries, KPI query builder on unsaved objects, SQL counts, `%SYS.Task`, `%DeepSee_CubeManager.CubeEvent`, security settings, curl headers, web gateway configuration, Windows port and install checks. Nothing was saved to the instance; MDX queries may fill the DeepSee result cache
- `sco-workbench` skills `kpi`, `cube`, `compile-class`; `backend/src/dashboard/kpi-values.ts`, `kpi-health.ts`, `src/iris/kpi-value-client.ts`, `cube-ops.ts`
- `src/BasketRisk` classes `Setup/WebApp`, `API/Lots`, `Lot/Stock`, `Lot/Packable`, `Humidity/Impact`, `Issue/Operation`, `Humidity/Exposure`

### Secondary (official documentation, fetched)
- https://docs.intersystems.com/irislatest/csp/docbook/DocBook.UI.Page.cls?KEY=APOWER
- https://learn.microsoft.com/en-us/power-query/connectors/intersystems-healthinsight
- https://learn.microsoft.com/en-us/power-bi/create-reports/desktop-templates
- https://github.com/intersystems-community/iris-driver-distribution

### Tertiary (search result summaries)
- https://docs.intersystems.com/irislatest/csp/docbook/DocBook.UI.Page.cls?KEY=RSQL_createview

## Metadata

**Confidence breakdown:**
- Cube, KPI engine, data figures: HIGH (executed)
- Reuse and refactor needs: HIGH (code read)
- Web sign-in fix and file serving: MEDIUM (cause probed, fix unproven)
- KPI create and saved-KPI envelope: MEDIUM to LOW (needs a write)
- Power BI: MEDIUM for documented steps, LOW for internals (nothing installed)

**Research date:** 2026-12-05
**Valid until:** 2026-12-14 (feature freeze); data figures valid while the loaded dataset and humidity state A are unchanged
