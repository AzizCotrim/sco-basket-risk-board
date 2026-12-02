# Phase 3: Zones and Impact - Context

**Gathered:** 2026-12-02
**Status:** Ready for planning

<domain>
## Phase Boundary

Give the humidity pipeline of Phase 2 its real inputs and its real payload:

1. An own, synthetic zone dataset (zones, hourly zone-temperature sensor readings, lot -> zone link) stored as custom objects in the SCO data model and loaded by script.
2. The lot -> zone link, including the December-peak overflow of soft items into the dock (brief decision 3).
3. The impact list inside each zone issue: exposed soft-product lots -> baskets that depend on them (BOM) -> affected open sales orders (ISS-03).
4. The two Phase 2 seams (`BasketRisk.Humidity.Zones`, `BasketRisk.Humidity.Exposure`) are backed by this data, and the replay clock is decoupled from "today" so the demo can end with open issues.

Requirements: ZONE-01, ZONE-02, ZONE-03, ZONE-04, ISS-03.

Not in this phase: the Lot API and `packable` (Phase 4, it will read the lot -> zone link built here), the briefing page and KPIs (Phase 5), the clean-clone bootstrap, replay pace tuning and the online demo (Phase 6).

</domain>

<decisions>
## Implementation Decisions

### Zones and lot -> zone link (brief decision 3)
- **D-01:** The four provisional zones of Phase 2 D-14 become the **final** zones, values unchanged: DOCK 14 C / Td_base 5 C / factor 0.8 (most exposed), RECEIVING 16 / 6 / 0.5, STORAGE 18 / 6 / 0.25, PICKING 20 / 7 / 0.1 (most protected). `data/zones.csv` becomes the single source of these numbers. The Phase 2 answer key stays valid for these values (it still changes for the temperature source, see D-08).
- **D-02:** Normal placement: a **fixed item -> zone table** in `data/item-zones.csv` (committed). All five soft items sit in STORAGE (the protected zone) by default. The 11 non-soft items are grouped by product type, only to populate the zones (they never enter a humidity issue). **Provisional table, the author reviews it at plan review:**

| Items | Zone |
|---|---|
| PART001, PART003, PART004, PART005, PART006 (soft) | STORAGE |
| PART002, PART007, PART008, PART009 (peppermint bark, chocolates, cocoa) | PICKING |
| PART010 to PART015 (nuts, popcorn, granola, pretzels) | RECEIVING |
| PART016 (gift basket and wrap set) | STORAGE |

- **D-03:** Overflow rule (December peak): per soft item, order all its lots by `expirationDate`, then `uid`. The first **K = 5** lots stay in STORAGE; every lot after the fifth (the newest arrivals, FEFO ships the old ones first) goes to **DOCK** "for lack of space". On the current data this puts 15 soft lots in DOCK (PART001 3, PART003 3, PART004 4, PART005 2, PART006 3) and 25 in STORAGE. K is a setting the author owns, stored with the zone data, not hard-coded. The rule is documented in the README (PKG-04 / ZONE-03).
- **D-04:** Every one of the 120 lots gets a zone (success criterion 3). The zero-quantity PART001 lot (`3a96c0df-...`, expires 2028-08-23) gets a zone and **counts toward K**, but is **not exposed** (D-18).
- **D-05:** The link is **computed at setup by an ObjectScript class** reading `SC_Data.ProductInventory` (the lots already loaded) with bound SQL, then written to the LotZone object. It does not read CrunchCo CSVs (the brief forbids CSVs of the contest dataset in the repo) and uses the real loaded `uid`s. It is **static**: recomputed only when setup runs.
- **D-06:** Humidity applies only to PART001, PART003, PART004, PART005, PART006 (ZONE-04, brief decision 2). A zone issue lists only lots of those items as exposed. The list lives in one place (`Exposure` already has `SOFTPRODUCTS`; reuse it, do not duplicate it).

### Synthetic sensor readings (ZONE-02)
- **D-07:** A reading is the **hourly temperature of a zone** (hour UTC, zone, temperature in C). The Process reads the zone temperature of the simulated hour from the readings and keeps computing RH with the Magnus index of Phase 2 D-09. This closes the Phase 2 gap "source of the zone temperature". `Td_base` and the draft factor stay per zone in `zones.csv`.
- **D-08:** Generator `scripts/` (Python, stdlib, deterministic, **no noise**, a pure function of the hour): `temperature = zone_base + amplitude * daily_cycle(hour)`, with `amplitude = factor * 2.5 C` (DOCK +/-2.0, RECEIVING +/-1.25, STORAGE +/-0.625, PICKING +/-0.25). The 2.5 C constant is the author's number (accepted). The zone base is the D-01 temperature, so the daily mean of each zone equals its D-14 value. The CSV is identical on every machine.
- **D-09:** Period and grain: **hourly, 2026-11-20T00:00Z to 2026-12-11T23:00Z** (528 hours x 4 zones = 2112 rows), the same window as the replay. `data/sensor-readings.csv` is generated, **gitignored**.
- **D-10:** Live mode has no readings for its hours: the Process falls back to the constant zone temperature of `zones.csv` for live hours only, and the README says so. In replay mode a missing reading is an error (D-17), not a fallback.
- **D-11:** Because the temperature source changes, the Phase 2 answer key (`data/humidity-expected.json`, `scripts/humidity_oracle.py`) must be **regenerated from the readings and Phase 2's verification re-run** (`scripts/check_humidity.sh`, `RiskTest`, `RuleTest`, `PipelineTest`). This is part of this phase, not optional.

### Custom objects in the SCO data model (one-way, create-only)
- **D-12:** Three custom objects: **`BasketRiskZone`** (zones.csv), **`BasketRiskSensorReading`** (sensor-readings.csv), **`BasketRiskLotZone`** (lot -> zone link, with a `Foreign key to ProductInventory` wording in the attribute description so the Workbench ER diagram draws the edge). `SC_Data.ProductInventory` is **not** altered (no custom attribute on it). — **Reversibility:** one-way — the scmodel API is create-only (no update, no delete), so a wrong object or attribute name needs a wipe of `sco-ce-setup/external/dur` to fix.
- **D-13:** The `BasketRisk` prefix is on all three names. Attribute names are lowerCamelCase; **descriptions use only letters, digits, spaces and `, . " ? ! ( ) / ; # ' &`** (SCO rejects `-`, `:`, `%` with a bare 400, bug SC-2647). — **Reversibility:** one-way — same reason as D-12; the planner should put a `checkpoint:decision` with the exact names and attributes before the task that creates them.
- **D-14:** Creation is a **script, idempotent, no UI clicks**: an ObjectScript setup class calls `scmodelAPI.impl.CreateCustomObject` and `AddAttribute` (methods confirmed to exist in the container: `AddAttribute`, `CreateCustomObject`, `GetObjectDefinitionByName`, `GetObjects`), checking `GetObjectDefinitionByName` first so a rerun creates nothing twice. **First task of the phase:** prove the call works with the `%request`/`%response` stubs from Phase 1; if it does not, fall back to the REST route through the Workbench proxy and report it. A manual UI step in the README is the last resort.
- **D-15:** Versioned in the repo: `data/zones.csv` and `data/item-zones.csv` (small, author decisions). **Generated and gitignored:** `data/sensor-readings.csv`. The lot -> zone link is not a file (D-05). `data/weather-replay.json` stays versioned: it is **real** Open-Meteo data, not synthetic, and the mock needs it offline. The README declares this as the one exception to "own data is generated".
- **D-16:** Loading CSVs into the custom objects is an **ObjectScript loader with bound SQL** (the repo `data/` is copied into the container like `src/`). It is not the Workbench "Load sample data".
- **D-17:** If zone or sensor data are missing (empty tables) the pipeline **fails loud**: logs an error in the production, does not advance the simulated hour, changes no issue (same behavior as Phase 2 D-20). `BasketRisk.Humidity.Zones` has **one source**, the `BasketRiskZone` object. The hard-coded D-14 table in `Zones.cls` is removed, not kept as a fallback.
- **D-17b:** Rerunning the data setup **deletes and reloads only the three `BasketRisk*` objects**, so the result is always the same; it never touches `SC_Data.*` of the CrunchCo dataset.

### Impact list in the issue (ISS-03)
- **D-18:** Exposed lot of a zone = a lot of the zone (via LotZone) that is a soft item, has `quantity > 0` and is **not expired at "today"** (`expirationDate >= Today`). Lots expiring within 21 days **are** exposed (they can still be saved). Same date criterion as Phase 2 `MostExposedLot`.
- **D-19:** Affected open order = status **OPEN** (the 400 of the brief; PARTIALSHIP is out) with at least one line of a basket that depends, through the BOM, on an exposed lot's item, **and** `requestedDeliveryDate < Today + 7 days` (**no lower bound**: an open order already past its requested date is the most at risk, the author chose to include it). The 7-day window is "at risk this week"; it is the author's number (accepted) and a setting. On the dataset at Today 2026-12-11 this selects 29 orders (27 due in `[Today, Today + 7)` plus 2 already overdue; 346 without any window; 7 if the committed date were used instead). The independent SQL in D-28 must use the same rule.
- **D-20:** The Operation always opens the zone issue when the humidity rule says so, **even when the zone has no exposed soft lot** (RECEIVING and PICKING hold none in normal placement). Humidity is a warehouse event; this keeps Phase 2 behavior and the answer key (3 issues in the replay). The text says there are no exposed soft lots. Impacted object (Phase 2 D-02): the zone's earliest-expiring exposed lot (the Phase 2 LOT rule, now per zone through LotZone); when the zone has none, the zone's own row in `BasketRiskZone`, **to be validated in the first task** (`CreateIssue` requires an object that exists in `SC_Data`). If the SCO refuses a custom object there, stop and ask the author.
- **D-21:** The impact is recomputed and rewritten (`description` and `issueData`) on **every level transition** the Operation already receives (open, raise, lower, reopen). Not on every Service cycle (no extra `UpdateIssue` per zone per hour). Phase 2 D-24 stays: the Process sends only state changes.
- **D-22:** `issueData` (<= 512 characters) stays a **short JSON** (Phase 2 D-07). Content: zone, exposed lot count and units, baskets each with its affected-order count, total affected orders, orders summarized **per store (customer) with count and earliest requested date**, and `more:N` for whatever does not fit. The cut is made by our code **before** the call, in a fixed priority (header counts first, then baskets by affected orders descending, then stores by earliest date); the JSON is never cut mid-token. An over-limit value is refused by the SCO, so the builder must guarantee `length <= 512`.
- **D-23:** `description` (<= 128) becomes a headline with zone, RH, level and impact, for example `DOCK 61% critical: 11 lots, 5 baskets, 29 orders`. It replaces the Phase 2 text and must stay under 128.
- **D-24:** The **full, uncut chain** (all lots, baskets, orders with their `uid`) is computed **on demand** by a service class, `BasketRisk.Humidity.Impact`, from a zone and "today", with bound SQL. The issue stores only the summary. The builder of `issueData`, tests, Phase 4 and Phase 5 call the same class (business rules live in service classes, not in REST). No fourth custom object, no snapshot table.

### Replay clock vs "today" (Phase 2 open item, decided here)
- **D-25:** "Today" stays **2026-12-11** and governs everything business: expiry, the 7-day order window, exposure. A **new production setting "replay until" (an hour, UTC)** decides where the simulated weather clock stops. This replaces Phase 2 D-12's "stop at the last hour of today". Reason: at Today 12-11 every humidity issue of the replay is closed (last activity 2026-11-27T01:00), and lowering "today" to see open issues would also empty the order window (the first open order is due 2026-12-10).
- **D-26:** The default of "replay until" is **not fixed yet**. After the answer key is regenerated (D-11), the oracle lists the hour with the most zones open at the highest levels (with the current constants it would be around 2026-11-26T17:00 to 19:00, with DOCK and RECEIVING critical and STORAGE at alert). The plan must stop at a **checkpoint** and write the default only after the author's explicit approval. — **Reversibility:** reversible — it is a host setting.
- **D-27:** `check_humidity.sh` and the oracle gain the second axis (Today, replay until). The existing `today=2026-11-26` and `today=2026-12-11` runs are replaced or re-expressed in the new terms; the plan decides how, the answer key is written before running (Phase 2 D-25).

### Testing
- **D-28:** Same method as Phase 2 D-25: an **answer key written before running** and checked by independent SQL. Needed fixed cases: item/lot -> zone for all 120 lots (counts per zone, K rule, the zero-quantity lot), the DOCK exposed set at Today 2026-12-11 (15 lots), the affected-order count (29, to be recomputed by independent SQL, not by the code under test), the `issueData` and `description` length limits, and the regenerated humidity transitions. Feeds Phase 6's evaluation.

### Claude's Discretion
- Exact class and method names beyond the ones above; layout of the loader and setup classes; how `Zones` exposes the hourly temperature (a new method next to `Get`); the shape and key names of the `issueData` JSON (short keys are fine) and how `more:N` is expressed; the phase of the daily temperature cycle (warmest hour, in UTC with the D-13 convention) as long as it is documented and deterministic; attribute lists of the three objects as long as the planner raises the D-13 checkpoint; the order of tasks; whether the item -> zone table lives as `item-zones.csv` or a section of `zones.csv`.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project scope and decisions
- `CLAUDE.md` - environment, commands, conventions; decisions belong to the author; never edit `sco-ce-setup/`, `sco-workbench/`, `dataset/`.
- `docs/contest-brief.md` sections 3 (MVP items 2, 3, 8), 5 (decisions 2, 3, 4, 7), 6 (all new data synthetic and declared), 7.
- `.planning/ROADMAP.md` - Phase 3 goal, success criteria, notes; Phase 4 note on "lots in a zone with an open issue".
- `.planning/REQUIREMENTS.md` - ZONE-01 to ZONE-04, ISS-03, PKG-04.
- `.planning/PROJECT.md`, `.planning/STATE.md`.

### Phase 2 (what this phase builds on and changes)
- `.planning/phases/02-humidity-pipeline/02-CONTEXT.md` - D-02, D-07, D-09 to D-14, D-20 to D-25 (seams, issue fields, replay clock).
- `.planning/phases/02-humidity-pipeline/02-NOTES.md` - GRACE=keep, LOT=today, the "all issues closed at Today 12-11" open item resolved here (D-25), weather file exception (D-15).
- `.planning/phases/02-humidity-pipeline/02-VERIFICATION.md` - what passed and the accepted limits L1, L2, L7.
- `data/humidity-expected.json`, `scripts/humidity_oracle.py`, `scripts/check_humidity.sh` - answer key and oracle to regenerate (D-11, D-27).

### Phase 1 evidence
- `.planning/phases/01-sco-spike/SPK-handoff.md` - open questions 4 (ISS-03 storage), 9 (impacted object), 12 (zero-quantity lot).
- `.planning/phases/01-sco-spike/SPK-01-issue-payload.md` - 128 / 512 / 512 limits, 8861-character full payload for five soft items, JSON round trip.
- `.planning/phases/01-sco-spike/SPK-01-issue-lifecycle.md` and `SPK-01-issue-fields.md` - create requirements (`impactedObjectType`/`impactedObjectId` must exist in `SC_Data`).
- `.planning/phases/01-sco-spike/SPK-02-lots-bom.md` - lots and BOM read pattern, 39 BOM rows, case-insensitive unit collation.

### SCO skills
- `sco-workbench/backend/.claude/skills/data-model/SKILL.md` and `references/object-definition.md`, `references/agent-workflow.md` - custom objects and attributes, create-only API, description character set (SC-2647), `Foreign key to <Object>` wording.
- `sco-workbench/backend/.claude/skills/manage-production/SKILL.md` - adding the "replay until" host setting.
- `sco-workbench/backend/.claude/skills/kpi/SKILL.md` - issue conventions (severity direction already reconciled in Phase 2 D-01).

### Data (read-only)
- `dataset/` - `ProductInventory`, `BOM`, `salesOrders`, `salesOrderLines`, `products` (never edited, never copied into the repo for the link; D-05).

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/BasketRisk/Humidity/Zones.cls` - the single lookup (`List()`, `Get(zoneId, .tempC, .tdBase, .factor)`); currently a hard-coded `$case` table. Phase 3 backs it with `BasketRiskZone` (D-17) and adds an hourly temperature lookup (D-07).
- `src/BasketRisk/Humidity/Exposure.cls` - `SOFTPRODUCTS` parameter and `MostExposedLot(zoneId, refDate, .lotUid)`; `zoneId` is ignored today and is the Phase 3 seam (D-20).
- `src/BasketRisk/Humidity/Rule.cls`, `Process.cls`, `Service.cls`, `ZoneState.cls`, `Weather.cls`, `Risk.cls` (Embedded Python Magnus index, pure) - the Phase 2 pipeline.
- `src/BasketRisk/Issue/Operation.cls`, `Api.cls`, `Request.cls`, `Response.cls` - issue lifecycle and the field builder for `description` / `issueData` (D-22, D-23).
- `src/BasketRisk/Setup/Production.cls` - host settings, `Enable`, `Status`, `Report` (add "replay until").
- `scripts/iris.sh`, `scripts/compile.sh`, `scripts/run_tests.sh`, `scripts/check_humidity.sh`, `scripts/humidity_oracle.py`, `scripts/record_weather.py` - script patterns and the oracle to extend.
- `src/BasketRisk/Test/*Test.cls` - %UnitTest style of Phase 2 (`ZoneTest`, `RiskTest`, `RuleTest`, `PipelineTest`, `IssueTest`).

### Established Patterns
- Package `BasketRisk`, one `.cls` per class mirroring the path; `.Service/.Process/.Operation`; parameterized SQL only; business rules in service/process classes, not REST.
- Direct ClassMethod calls from `iris session` need `%request`/`%response` stubs for SCO API classes.
- One command per line in `scripts/iris.sh` (line mode breaks multi-line blocks); real logic goes into class methods.
- Answer key written before running, checked by independent SQL (Phase 2 D-25).

### Integration Points
- `SC_Data.ProductInventory` (lots), `SC_Data.BOM` (basket <- component), `SC_Data.SalesOrder` and `SC_Data.SalesOrderLine` (open orders, `orderStatus = 'OPEN'`, `requestedDeliveryDate`, `customerId`).
- `scmodelAPI.impl` (`CreateCustomObject`, `AddAttribute`, `GetObjectDefinitionByName`) for the three custom objects.
- `SC.Core.API.Data.IssueApiImpl` / `SC.Core.API.KPI.IssueApiImpl` through `BasketRisk.Issue.Operation`.
- Data facts (2026-12-02): 40 soft lots (PART001 8, PART003 8, PART004 9, PART005 7, PART006 8), 5 baskets depend on soft items (PROD001, 002, 004, 007, 008), 346 of 400 open orders depend on them, first open order due 2026-12-10.

</code_context>

<specifics>
## Specific Ideas

- The demo must end on a board that is not empty: 3 open zone issues at the "replay until" hour, DOCK showing its lots -> baskets -> orders.
- README must state: all zone, sensor and link data are synthetic and generated; the overflow rule (K lots per soft item, newest to the dock, "for lack of space"); the order window (open orders due before today + 7 days, overdue ones included); `weather-replay.json` is real Open-Meteo data and the one versioned exception; live mode has no sensor readings and uses constant zone temperatures.
- Item -> zone table (D-02) is provisional and for the author to review; K = 5, the 2.5 C amplitude constant and the 7-day window are the author's accepted numbers and live in data/settings, not code.

</specifics>

<deferred>
## Deferred Ideas

- Persisting the full impact list as a snapshot object (history of what the issue showed): declined for v1, a fourth create-only object was judged not worth it.
- PARTIALSHIP orders as "open" for the impact list: out here (brief says 400 open = OPEN); a KPI-level question for Phase 5.
- Overdue orders are included in the impact list here (D-19); how the Phase 5 "overdue" KPI relates to them is that phase's definition (brief decision 8).
- Lots in a zone with an open issue leaving the good stock (`packable`): Phase 4, reads `BasketRiskLotZone` and the zone issue status.
- Replay pace: at 30 s per simulated hour the first alert (hour 27) is about 14 minutes in and a "replay until" of 2026-11-26T18:00 is about 77 minutes in; a fast-forward or a start-from-hour option for the demo is a Phase 6 question.
- Exercising the load into an empty `SC_Data` and bootstrapping the three objects from a clean clone: Phase 6 (the scripts built here must already be idempotent, D-14, D-17b).
- Discounting open orders from stock, supplier-history risk of open POs: unchanged from the brief (optional, v2).

</deferred>

---

*Phase: 3-Zones and Impact*
*Context gathered: 2026-12-02*
