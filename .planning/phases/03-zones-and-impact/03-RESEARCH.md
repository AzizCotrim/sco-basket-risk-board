# Phase 3: Zones and Impact - Research

**Researched:** 2026-12-02
**Domain:** InterSystems IRIS ObjectScript on SCO 2026.1 (custom data-model objects via scmodel API, bound-SQL impact chain, interoperability Process/Operation changes) plus a deterministic Python data generator
**Confidence:** MEDIUM overall (HIGH on data facts and existing code, MEDIUM on the scmodel create path because the source is deployed and one write probe was not allowed)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Zones and lot -> zone link (brief decision 3)**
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

**Synthetic sensor readings (ZONE-02)**
- **D-07:** A reading is the **hourly temperature of a zone** (hour UTC, zone, temperature in C). The Process reads the zone temperature of the simulated hour from the readings and keeps computing RH with the Magnus index of Phase 2 D-09. This closes the Phase 2 gap "source of the zone temperature". `Td_base` and the draft factor stay per zone in `zones.csv`.
- **D-08:** Generator `scripts/` (Python, stdlib, deterministic, **no noise**, a pure function of the hour): `temperature = zone_base + amplitude * daily_cycle(hour)`, with `amplitude = factor * 2.5 C` (DOCK +/-2.0, RECEIVING +/-1.25, STORAGE +/-0.625, PICKING +/-0.25). The 2.5 C constant is the author's number (accepted). The zone base is the D-01 temperature, so the daily mean of each zone equals its D-14 value. The CSV is identical on every machine.
- **D-09:** Period and grain: **hourly, 2026-11-20T00:00Z to 2026-12-11T23:00Z** (528 hours x 4 zones = 2112 rows), the same window as the replay. `data/sensor-readings.csv` is generated, **gitignored**.
- **D-10:** Live mode has no readings for its hours: the Process falls back to the constant zone temperature of `zones.csv` for live hours only, and the README says so. In replay mode a missing reading is an error (D-17), not a fallback.
- **D-11:** Because the temperature source changes, the Phase 2 answer key (`data/humidity-expected.json`, `scripts/humidity_oracle.py`) must be **regenerated from the readings and Phase 2's verification re-run** (`scripts/check_humidity.sh`, `RiskTest`, `RuleTest`, `PipelineTest`). This is part of this phase, not optional.

**Custom objects in the SCO data model (one-way, create-only)**
- **D-12:** Three custom objects: **`BasketRiskZone`** (zones.csv), **`BasketRiskSensorReading`** (sensor-readings.csv), **`BasketRiskLotZone`** (lot -> zone link, with a `Foreign key to ProductInventory` wording in the attribute description so the Workbench ER diagram draws the edge). `SC_Data.ProductInventory` is **not** altered (no custom attribute on it). — **Reversibility:** one-way — the scmodel API is create-only (no update, no delete), so a wrong object or attribute name needs a wipe of `sco-ce-setup/external/dur` to fix.
- **D-13:** The `BasketRisk` prefix is on all three names. Attribute names are lowerCamelCase; **descriptions use only letters, digits, spaces and `, . " ? ! ( ) / ; # ' &`** (SCO rejects `-`, `:`, `%` with a bare 400, bug SC-2647). — **Reversibility:** one-way — same reason as D-12; the planner should put a `checkpoint:decision` with the exact names and attributes before the task that creates them.
- **D-14:** Creation is a **script, idempotent, no UI clicks**: an ObjectScript setup class calls `scmodelAPI.impl.CreateCustomObject` and `AddAttribute` (methods confirmed to exist in the container: `AddAttribute`, `CreateCustomObject`, `GetObjectDefinitionByName`, `GetObjects`), checking `GetObjectDefinitionByName` first so a rerun creates nothing twice. **First task of the phase:** prove the call works with the `%request`/`%response` stubs from Phase 1; if it does not, fall back to the REST route through the Workbench proxy and report it. A manual UI step in the README is the last resort.
- **D-15:** Versioned in the repo: `data/zones.csv` and `data/item-zones.csv` (small, author decisions). **Generated and gitignored:** `data/sensor-readings.csv`. The lot -> zone link is not a file (D-05). `data/weather-replay.json` stays versioned: it is **real** Open-Meteo data, not synthetic, and the mock needs it offline. The README declares this as the one exception to "own data is generated".
- **D-16:** Loading CSVs into the custom objects is an **ObjectScript loader with bound SQL** (the repo `data/` is copied into the container like `src/`). It is not the Workbench "Load sample data".
- **D-17:** If zone or sensor data are missing (empty tables) the pipeline **fails loud**: logs an error in the production, does not advance the simulated hour, changes no issue (same behavior as Phase 2 D-20). `BasketRisk.Humidity.Zones` has **one source**, the `BasketRiskZone` object. The hard-coded D-14 table in `Zones.cls` is removed, not kept as a fallback.
- **D-17b:** Rerunning the data setup **deletes and reloads only the three `BasketRisk*` objects**, so the result is always the same; it never touches `SC_Data.*` of the CrunchCo dataset.

**Impact list in the issue (ISS-03)**
- **D-18:** Exposed lot of a zone = a lot of the zone (via LotZone) that is a soft item, has `quantity > 0` and is **not expired at "today"** (`expirationDate >= Today`). Lots expiring within 21 days **are** exposed (they can still be saved). Same date criterion as Phase 2 `MostExposedLot`.
- **D-19:** Affected open order = status **OPEN** (the 400 of the brief; PARTIALSHIP is out) with at least one line of a basket that depends, through the BOM, on an exposed lot's item, **and** `requestedDeliveryDate < Today + 7 days` (**no lower bound**: an open order already past its requested date is the most at risk, the author chose to include it). The 7-day window is "at risk this week"; it is the author's number (accepted) and a setting. On the dataset at Today 2026-12-11 this selects 29 orders (27 due in `[Today, Today + 7)` plus 2 already overdue; 346 without any window; 7 if the committed date were used instead). The independent SQL in D-28 must use the same rule.
- **D-20:** The Operation always opens the zone issue when the humidity rule says so, **even when the zone has no exposed soft lot** (RECEIVING and PICKING hold none in normal placement). Humidity is a warehouse event; this keeps Phase 2 behavior and the answer key (3 issues in the replay). The text says there are no exposed soft lots. Impacted object (Phase 2 D-02): the zone's earliest-expiring exposed lot (the Phase 2 LOT rule, now per zone through LotZone); when the zone has none, the zone's own row in `BasketRiskZone`, **to be validated in the first task** (`CreateIssue` requires an object that exists in `SC_Data`). If the SCO refuses a custom object there, stop and ask the author.
- **D-21:** The impact is recomputed and rewritten (`description` and `issueData`) on **every level transition** the Operation already receives (open, raise, lower, reopen). Not on every Service cycle (no extra `UpdateIssue` per zone per hour). Phase 2 D-24 stays: the Process sends only state changes.
- **D-22:** `issueData` (<= 512 characters) stays a **short JSON** (Phase 2 D-07). Content: zone, exposed lot count and units, baskets each with its affected-order count, total affected orders, orders summarized **per store (customer) with count and earliest requested date**, and `more:N` for whatever does not fit. The cut is made by our code **before** the call, in a fixed priority (header counts first, then baskets by affected orders descending, then stores by earliest date); the JSON is never cut mid-token. An over-limit value is refused by the SCO, so the builder must guarantee `length <= 512`.
- **D-23:** `description` (<= 128) becomes a headline with zone, RH, level and impact, for example `DOCK 61% critical: 11 lots, 5 baskets, 29 orders`. It replaces the Phase 2 text and must stay under 128.
- **D-24:** The **full, uncut chain** (all lots, baskets, orders with their `uid`) is computed **on demand** by a service class, `BasketRisk.Humidity.Impact`, from a zone and "today", with bound SQL. The issue stores only the summary. The builder of `issueData`, tests, Phase 4 and Phase 5 call the same class (business rules live in service classes, not in REST). No fourth custom object, no snapshot table.

**Replay clock vs "today" (Phase 2 open item, decided here)**
- **D-25:** "Today" stays **2026-12-11** and governs everything business: expiry, the 7-day order window, exposure. A **new production setting "replay until" (an hour, UTC)** decides where the simulated weather clock stops. This replaces Phase 2 D-12's "stop at the last hour of today". Reason: at Today 12-11 every humidity issue of the replay is closed (last activity 2026-11-27T01:00), and lowering "today" to see open issues would also empty the order window (the first open order is due 2026-12-10).
- **D-26:** The default of "replay until" is **not fixed yet**. After the answer key is regenerated (D-11), the oracle lists the hour with the most zones open at the highest levels (with the current constants it would be around 2026-11-26T17:00 to 19:00, with DOCK and RECEIVING critical and STORAGE at alert). The plan must stop at a **checkpoint** and write the default only after the author's explicit approval. — **Reversibility:** reversible — it is a host setting.
- **D-27:** `check_humidity.sh` and the oracle gain the second axis (Today, replay until). The existing `today=2026-11-26` and `today=2026-12-11` runs are replaced or re-expressed in the new terms; the plan decides how, the answer key is written before running (Phase 2 D-25).

**Testing**
- **D-28:** Same method as Phase 2 D-25: an **answer key written before running** and checked by independent SQL. Needed fixed cases: item/lot -> zone for all 120 lots (counts per zone, K rule, the zero-quantity lot), the DOCK exposed set at Today 2026-12-11 (15 lots), the affected-order count (29, to be recomputed by independent SQL, not by the code under test), the `issueData` and `description` length limits, and the regenerated humidity transitions. Feeds Phase 6's evaluation.

### Claude's Discretion
Exact class and method names beyond the ones above; layout of the loader and setup classes; how `Zones` exposes the hourly temperature (a new method next to `Get`); the shape and key names of the `issueData` JSON (short keys are fine) and how `more:N` is expressed; the phase of the daily temperature cycle (warmest hour, in UTC with the D-13 convention) as long as it is documented and deterministic; attribute lists of the three objects as long as the planner raises the D-13 checkpoint; the order of tasks; whether the item -> zone table lives as `item-zones.csv` or a section of `zones.csv`.

### Deferred Ideas (OUT OF SCOPE)
- Persisting the full impact list as a snapshot object (history of what the issue showed): declined for v1, a fourth create-only object was judged not worth it.
- PARTIALSHIP orders as "open" for the impact list: out here (brief says 400 open = OPEN); a KPI-level question for Phase 5.
- Overdue orders are included in the impact list here (D-19); how the Phase 5 "overdue" KPI relates to them is that phase's definition (brief decision 8).
- Lots in a zone with an open issue leaving the good stock (`packable`): Phase 4, reads `BasketRiskLotZone` and the zone issue status.
- Replay pace: at 30 s per simulated hour the first alert (hour 27) is about 14 minutes in and a "replay until" of 2026-11-26T18:00 is about 77 minutes in; a fast-forward or a start-from-hour option for the demo is a Phase 6 question.
- Exercising the load into an empty `SC_Data` and bootstrapping the three objects from a clean clone: Phase 6 (the scripts built here must already be idempotent, D-14, D-17b).
- Discounting open orders from stock, supplier-history risk of open POs: unchanged from the brief (optional, v2).
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| ZONE-01 | Zone dataset (3-4 zones with draft factor) as `data/zones.csv` and as a custom object in the SCO data model | scmodel create contract (body shape, types, `uid` PK, SC-2647 charset), idempotence via `GetObjectDefinitionByName` (200 / 404 verified), loader pattern |
| ZONE-02 | Synthetic sensor readings produced by a generator in `scripts/` and loaded | Generator design (pure function, 2-decimal rounding, UTC hour key), `BasketRiskSensorReading` shape, daily-cycle phase finding (F1) that decides whether STORAGE ever opens |
| ZONE-03 | Each lot linked to a zone; December-peak overflow of soft items in DOCK; rule documented | Independent computation of the D-03 rule on the 120 loaded lots (DOCK 15 / STORAGE 30 / RECEIVING 45 / PICKING 30), LotZone design, doc location |
| ZONE-04 | Soft list PART001/003/004/005/006 is the only set humidity applies to | `Exposure.SOFTPRODUCTS` already exists; exposure SQL filters on it; no duplicate list |
| ISS-03 | Issue lists exposed soft lots -> baskets (BOM) -> affected open orders | Verified impact SQL and numbers (15 lots, 5 baskets, 29 orders, 9 stores), 512-character budget analysis (F3), Operation/Texts/MergedData changes |
</phase_requirements>

## Summary

The phase is almost entirely ObjectScript plus one Python generator, with no new external packages. The data facts of CONTEXT reproduce exactly on the live SCO data: the D-03 overflow rule gives DOCK 15 / STORAGE 30 / RECEIVING 45 / PICKING 30 lots (120 total); at Today 2026-12-11 all 15 DOCK lots are exposed (11,563 units, all five soft items, earliest exposed `7c6c1fec-...` PART004 2027-01-04) and STORAGE has 23 exposed soft lots; the order chain gives 5 baskets (PROD001, 002, 004, 007, 008) and 29 distinct open orders from 9 stores; summing per-basket order counts gives 50, so the total must be `COUNT(DISTINCT order)`. The scmodel API methods exist and the read side works from `iris session` with the Phase 1 stubs; the create side could not be exercised in this session (one-way, and the probe was denied), so the first task must prove it.

Three findings change how the plan should be shaped and need the author. **(F1)** The phase of the daily temperature cycle (left to Claude's discretion in CONTEXT) decides whether the STORAGE zone ever opens an issue: with the draft constants, STORAGE crosses 50% RH only once (peak 50.6% at 2026-11-26T17:00 with constant temperature), so a natural afternoon-warm cycle (warmest hour 13 to 21 UTC) removes that issue entirely and the demo board shows 2 zones, one of which (RECEIVING) has no exposed soft lots. This contradicts the "3 open zone issues" the demo is meant to show, so the phase is a decision for the author, not the planner. **(F3)** `issueData` already carries about 170 characters of Phase 2 fields; the DOCK impact summary adds about 330, so the 512 limit is within a handful of characters on the real data and the builder must count the whole object, and the close path (`MergedData`) must not fail when an impact-bearing `issueData` is merged. **(F5)** The Phase 2 tests (`IssueTest`, `PipelineTest`, `ZoneTest`) assert exact description text, use a `TESTZONE` that has no zone or lot rows, and pin the old hard-coded zone table; all of them must be updated deliberately.

**Primary recommendation:** Build in this order: author checkpoints (object names and attributes, cycle phase) -> scmodel create probe -> generator + CSVs + loader -> LotZone setup class -> `Impact` service + `Exposure` per zone -> `Zones` backed by the objects with a preflight in the Process -> Operation texts and issueData builder with a counted budget -> oracle/answer-key regeneration and `check_humidity.sh` second axis -> replay-until setting and its checkpoint.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Zone, sensor and lot-zone data model | Database / Storage (SCO custom objects) | — | Created through scmodel so SCO owns the class and the Workbench shows the ER edge |
| Sensor reading generation | Host script (Python, build time) | — | Pure function, produces a gitignored CSV |
| CSV load and lot -> zone link computation | API / Backend (ObjectScript setup classes) | Database | Reads `SC_Data.ProductInventory`, writes the three custom tables; idempotent |
| Zone temperature lookup for the simulated hour | API / Backend (`Zones`) | Database | One lookup class, one source (D-17) |
| Exposure and impact chain (lots -> baskets -> orders) | API / Backend (`BasketRisk.Humidity.Impact`) | Database | Business rule in a service class, bound SQL, reused by Phase 4 and 5 |
| Issue text and issueData budget | API / Backend (`Issue.Operation` builder) | — | The 128 / 512 limits are enforced by our code before the call |
| Replay clock stop ("replay until") | API / Backend (Service host setting) | — | Host setting, editable in the Portal |
| Answer key and verification | Host script + container tests | — | Independent oracle (Python) plus `%UnitTest` plus SQL |

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| IRIS for UNIX (SCO CE image) | 2026.1 (Build 234U) [VERIFIED: `write $zv` in container] | ObjectScript, SQL, interoperability | Mandatory image, never changes |
| `scmodelAPI.impl` | shipped in image | Create custom objects and attributes | The same implementation the Workbench REST proxy calls |
| Python stdlib (host) | 3.14.4 on host [VERIFIED: `python3 --version`]; 3.12.3 in container [VERIFIED] | Sensor generator and oracle | Project rule: stdlib only, run with `python3 -I` |
| `%UnitTest` | shipped | Class tests | Phase 2 pattern (`scripts/run_tests.sh`) |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `%SQL.Statement` bound queries | shipped | All reads and writes of the three objects | Every query (project rule: parameterized SQL only) |
| `%DynamicObject` / `%ToJSON()` | shipped | Build issueData | `%ToJSON()` emits compact JSON, so counted length equals sent length |
| Python `unittest` | stdlib | Generator tests (`scripts/test_*.py` pattern) | Host-side checks |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `%New()`/`%Save()` loader | Bound SQL `INSERT` | D-16 says bound SQL. The only evidenced load path for custom objects is `%New`/`$PROPERTY`/`%Save` (Workbench test helper); SQL INSERT into a custom SC table is untested here (`recordCreatedTime` is a SQL-computed field on built-ins so INSERT very likely works). Prove one row each way in the first task and keep the one that works; deletion must be `DELETE FROM`, not `%DeleteExtent` (built-in classes carry journal triggers `%OBJJRND`) |
| Rest through Workbench proxy | Direct `scmodelAPI.impl` call | Direct is D-14's first choice. The REST fallback needs the web gateway, which is stopped right now (see Environment Availability) |

**Installation:** none. No external packages are added in this phase.

**Version verification:** not applicable (no registry packages). Runtime versions verified above.

## Package Legitimacy Audit

No external packages are installed by this phase (ObjectScript, Python stdlib, shell). `gsd_run query package-legitimacy check` was therefore not run.

**Packages removed due to [SLOP] verdict:** none
**Packages flagged as suspicious [SUS]:** none

## Architecture Patterns

### System Architecture Diagram

```
 SETUP (idempotent, rerunnable)                                 RUNTIME (hourly, replay)
 -------------------------------                                -------------------------
 data/zones.csv ----------+
 data/item-zones.csv -----+--> Setup.Zones.Load (bound SQL) --> BasketRiskZone
 scripts/gen_sensor.py --> data/sensor-readings.csv -----------> BasketRiskSensorReading
 SC_Data.ProductInventory (120 lots) --> Setup.LotZone.Build --> BasketRiskLotZone
        (rank per soft item by expirationDate, uid;
         rank <= K stay in item zone, rank > K -> overflow zone)

 weather-replay.json --> Service (ReplayUntil, Today) --Sample(hour, Today)--> Process
                                                                                |
        Process.OnRequest: PREFLIGHT all zone temps for the hour ---------------+
           missing/empty -> return $$$ERROR (hour does not advance, no state touched)
        per zone: Zones.TempAt(zone,hour) -> Risk.Rh (Python) -> Rule -> state change?
                                                                                |
                                           Issue.Request(action, zone, level, Today)
                                                                                v
 Issue.Operation.Apply --> Impact.Summary(zone, Today)            (bound SQL, full chain on demand)
        ProductInventory + LotZone  -> exposed lots (soft, qty>0, expiry>=Today)
        BOM (itemId in exposed items) -> baskets
        SalesOrder + SalesOrderLine (OPEN, requestedDeliveryDate < Today+7) -> orders, stores
     -> description (<=128 headline), issueData (<=512, counted, cut by priority)
     -> impacted object: earliest exposed lot of the zone, else BasketRiskZone row (to validate)
     -> Issue.Api Create / Update (SC.Core.API.Data.IssueApiImpl)
```

### Recommended Project Structure
```
data/
  zones.csv                  # versioned: zoneId, description, tempC, tdBaseC, draftFactor, exposureRank, softLotSlots, overflowZone
  item-zones.csv             # versioned: itemId, zoneId (16 rows)
  sensor-readings.csv        # generated, gitignored (add to .gitignore)
  weather-replay.json        # existing, real data
  humidity-expected.json     # regenerated by the oracle
scripts/
  gen_sensor_readings.py     # pure function of the hour, writes rounded values
  humidity_oracle.py         # extended: reads sensor CSV, second axis (today, until)
  check_humidity.sh          # extended to (today, until)
  zone_oracle.py (new)       # independent K-rule and impact answer key from a SQL dump of the lots
src/BasketRisk/
  Setup/DataModel.cls        # idempotent scmodel creation of the three objects
  Setup/ZoneData.cls         # loader for zones, item zones, sensor readings (+ delete and reload)
  Setup/LotZone.cls          # computes the lot -> zone link
  Humidity/Zones.cls         # now backed by BasketRiskZone (+ TempAt)
  Humidity/Impact.cls        # full chain on demand + Summary builder input
  Humidity/Exposure.cls      # MostExposedLot per zone via LotZone
  Issue/Operation.cls        # Texts takes a summary; MergedData sheds impact detail
  Test/                      # ZoneTest (rewritten), LotZoneTest, ImpactTest, ExposureTest; IssueTest/PipelineTest updated
docs/zones-and-impact.md     # overflow rule, order window, synthetic-data declaration (feeds README, PKG-04)
```

### Pattern 1: Idempotent scmodel creation
**What:** Read first, create only what is missing. `GetObjectDefinitionByName(name)` returns a `%DynamicObject` with `%response.Status` `200 OK` for a known object and `404` with `{"Status":"Error","Message":"Object [X] not found."}` for an absent one [VERIFIED: probe in this session against `ProductInventory` and `NoSuchObjectXyz`]. A found object lists `attributes[].name`, so a rerun can call `AddAttribute` only for attribute names that are missing.
**When to use:** the `Setup.DataModel` class.
**Example:**
```objectscript
// Verified in this session (read side); the create call shape comes from the Workbench test suite
// sco-workbench/backend/test/integration/data-model.it.test.ts (D3/D4), body keys objectName, description,
// attributes[{name,dataType,required (1/0),description}]. The create itself is NOT yet proven from the terminal.
set %request=##class(%CSP.Request).%New()
set %response=##class(%CSP.Response).%New()
set def=##class(scmodelAPI.impl).GetObjectDefinitionByName("BasketRiskZone")
if %response.Status["404" {
    // CreateCustomObject(body As %DynamicObject), AddAttribute(objectName As %String, body As %DynamicObject)
    set result=##class(scmodelAPI.impl).CreateCustomObject(body)
}
```
Signatures [VERIFIED: `%Dictionary.CompiledClass` listing, `AddAttribute | objectName:%String,body:%DynamicObject`, `CreateCustomObject | body:%DynamicObject`, `GetObjectDefinitionByName | objectName:%String`, `GetObjects |`, `UpdateApiJSON |`, all class methods]. The class source is deployed (the method implementation is empty in `%Dictionary.MethodDefinition`), so the body contract cannot be read from the container and rests on the Workbench tests.

### Pattern 2: Impact chain with bound SQL (verified numbers)
**What:** One class, `BasketRisk.Humidity.Impact`, builds the full chain; the Operation consumes a summary of it. Three queries, all with `?` parameters and the soft list from `Exposure.SOFTPRODUCTS`.
```sql
-- exposed lots of a zone (zone = ?, today = ?). Expiry compared as a date at 00:00:00, same as Exposure.MostExposedLot.
SELECT l.uid, l.productId, l.quantity, l.expirationDate
FROM SC_Data.BasketRiskLotZone z JOIN SC_Data.ProductInventory l ON l.uid = z.uid
WHERE z.zoneId = ? AND l.productId IN (?,?,?,?,?) AND l.quantity > 0 AND l.expirationDate >= ?
ORDER BY l.expirationDate, l.uid

-- baskets that depend on the exposed items (items bound as IN list built from the first query)
SELECT DISTINCT productId FROM SC_Data.BOM WHERE itemId IN (...)

-- orders: distinct per basket and in total (the basket sets overlap, so never sum the per-basket counts)
SELECT l.productId, COUNT(DISTINCT o.uid)
FROM SC_Data.SalesOrder o JOIN SC_Data.SalesOrderLine l ON l.salesOrderId = o.uid
WHERE o.orderStatus = 'OPEN' AND o.requestedDeliveryDate < ? AND l.productId IN (...)
GROUP BY l.productId
```
The date bound is `Today + 7` computed in ObjectScript (`$zdate($zdateh(today,3)+7,3)_" 00:00:00"`), with no lower bound (D-19).

Verified results on the loaded data [VERIFIED: SQL run in container this session], with window end `2026-12-18 00:00:00`: per-basket distinct orders PROD001 7, PROD002 10, PROD004 8, PROD007 13, PROD008 12 (sum 50); distinct orders overall 29; 9 distinct customers; earliest requested date `2026-12-10`, latest `2026-12-17`; without a window 346; `orderStatus` values CLOSED 2950, FULLSHIP 150, OPEN 400, PARTIALSHIP 120; 0 order lines without an order. Per customer (orders, earliest requested date): CUST007 3 12-10, CUST009 7 12-10, CUST001 2 12-11, CUST003 4 12-13, CUST005 3 12-13, CUST004 3 12-14, CUST010 4 12-14, CUST006 1 12-15, CUST008 2 12-15 (sum 29).

BOM facts [VERIFIED: SQL]: soft item to basket pairs are PART001 -> PROD002, 004, 007; PART003 -> PROD001, 007, 008; PART004 -> PROD001, 004, 008; PART005 -> PROD004, 007; PART006 -> PROD001 (12 pairs, 5 baskets). No BOM row has `isAlternate = 1`, a `substituteFor`, or an `effectiveEndDate` (0 of 39), so no alternate or date filter is needed; keep the join plain and do not invent one.

### Pattern 3: Preflight before any state change (fail loud, D-17)
**What:** The Service advances its cursor only when the Process answers OK. `Process.OnRequest` today logs a per-zone error and still returns `$$$OK`, so a missing reading would silently skip a zone and advance the hour. Resolve every zone's temperature for the hour first; if the zone table is empty or any reading is missing in replay mode, `quit $$$ERROR(...)` before `Step` runs. The retry of the same hour is safe because `Step` ignores an hour that is not later than `ZoneState.LastHour` (Phase 2 Pitfall 6) [VERIFIED: Process.cls, `if (state.LastHour'="")&&('(hour]state.LastHour)) quit $$$OK`].
**When to use:** `Process.OnRequest`, replay mode. Live mode (`pRequest.Mode="live"`) uses the constant zone temperature from `BasketRiskZone` (D-10); the zone table must still exist.

### Pattern 4: issueData budget counted as a whole
Phase 2 `Operation.Texts` builds `zone, level, rh, since, hour, peakRh, peakHour, criticalEpisodes`; a critical example measures 170 characters [VERIFIED: computed with the real key set]. The DOCK impact summary (lots, units, five baskets with counts, total orders, nine stores with count and earliest date) measures about 330 characters in compact form, total about 500 of 512. Therefore: count `$length(json.%ToJSON())` of the merged object, shed in the D-22 priority (stores last-first by earliest date, then baskets with the fewest orders, header counts never), set `more` to the number of omitted rows, and assert in a unit test with a synthetic summary of 30 stores that the result is `<= 512` and parses.

### Anti-Patterns to Avoid
- **Summing per-basket order counts for the total:** gives 50 instead of 29 on the real data.
- **Recomputing the answer key from the code under test:** the key must come from the Python oracle and the SQL dump (D-28).
- **Creating a probe object to "see if it works" without a checkpoint:** scmodel is create-only; see Pitfall 1.
- **A second source of zone numbers:** `Zones.cls` loses its `$case` table (D-17); the oracle's private copy of D-14 becomes a read of `data/zones.csv` plus `data/sensor-readings.csv`.
- **Reading the soft list from two places:** reuse `Exposure.#SOFTPRODUCTS`.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Creating the custom classes | A hand-written persistent class in `src/` | `scmodelAPI.impl.CreateCustomObject` / `AddAttribute` | The data-model skill says SCO must own class generation and cataloguing; a hand-written class is not in the Workbench model or ER diagram |
| JSON length handling | String concatenation of JSON | `%DynamicObject` + `%ToJSON()` and a length check | No mid-token cuts, no escaping bugs |
| Date arithmetic | Hand-rolled day counters | `$zdateh` / `$zdate` with format 3 | Handles month ends (window end `2026-12-18`) |
| Idempotent existence checks | Try-create and parse the error text | `GetObjectDefinitionByName` 200 / 404 | Verified behavior, no pollution |
| Daily temperature cycle | Noise or random jitter | `math.cos` plus `round(x, 2)` | D-08 says no noise; the CSV must be identical on every machine |
| Independent answer key | The Process or Impact output | Python oracle plus a SQL dump of the lots | D-28; the code under test cannot be its own oracle |

**Key insight:** every rule here is small, but each has an exactness edge (distinct orders, rounding of a decimal attribute, 512 characters). The plan wins by pinning those edges with an oracle written before the code.

## Common Pitfalls

### Pitfall 1: One-way creation of the wrong object
**What goes wrong:** A wrong object or attribute name or type cannot be edited through the scmodel API.
**Why it happens:** create-only API [CITED: sco-workbench/backend/.claude/skills/data-model/references/object-definition.md, "Create-only - no update or delete"].
**How to avoid:** the `checkpoint:decision` of D-13 before the creating task, exact names and types listed (see "Proposed object definitions"). Note a softer fact: the Workbench integration suite removes its generated test classes with `%SYSTEM.OBJ.Delete(className,'d-d')` and states "Deleting the generated class removes the object from the scmodel list too" [CITED: sco-workbench/backend/test/integration/helpers/provision.ts, createCustomObject cleanup comment; not verified live]. If that holds in this container, a wrong object is recoverable without wiping `external/dur`; treat it as an unconfirmed escape hatch and do not rely on it when choosing names.
**Warning signs:** a 400 with a bare message (see Pitfall 2).

### Pitfall 2: Descriptions rejected with a bare 400
**What goes wrong:** `-`, `:`, `%` (also `_ * + = @ $ [ ] { } < > | ~` and line breaks) in an object or attribute description reject the whole create [CITED: object-definition.md, SC-2647]. Allowed: letters, digits, spaces and `, . " ? ! ( ) / ; # ' &`.
**How to avoid:** write every description in that set; add a Python or ObjectScript pre-check of the descriptions in the setup class before any call. The attribute wording must contain `Foreign key to ProductInventory` (case-insensitive) for the ER edge [CITED: object-definition.md, Relationships]. The `ProductInventory` built-in descriptions themselves read `associated product foreign key to Product` [VERIFIED: GetObjectDefinitionByName output].

### Pitfall 3: Custom `uid` primary key
**What goes wrong:** every SCO object has a required `uid` String primary key (maxLength 256 on built-ins) [VERIFIED: ProductInventory definition `"uid" ... "required":true,"maxLength":"256"`]; custom objects get it too ("SCO adds a required uid primary key") [CITED: sco-workbench/backend/test/e2e/custom-object-flow.e2e.test.ts]. A loader that omits it fails to save.
**How to avoid:** set `uid` explicitly and deterministically: zone id for a zone, a zone-and-hour key for a reading, the lot uid for a LotZone row (1:1, so a rerun can never duplicate).

### Pitfall 4: Numeric scale of a decimal attribute
**What goes wrong:** built-in `Numeric` attributes carry `"scale":"2"` (for example `quantity`) [VERIFIED: ProductInventory definition]. If a custom `Numeric` has the same scale, a temperature such as 15.9375 is stored as 15.94 and the Process and the oracle disagree by a hair; near a threshold that moves a transition hour.
**How to avoid:** the generator writes values already rounded to 2 decimals (`round(x, 2)`), the oracle reads those CSV values (never recomputes the formula), and a test compares a stored reading with the CSV text. The scale of a custom `Numeric` is `[ASSUMED]`; confirm it in the first task by reading back the definition and one saved row.

### Pitfall 5: issueData over 512 on the real data, and a close that can never succeed
**What goes wrong:** described in Pattern 4. Worse, `Operation.MergedData` (used by `DoClose`) returns `""` when the merged JSON exceeds 512, and `DoClose` then calls `Fail`, so the issue is never closed and every hour retries the same failure [VERIFIED: Operation.cls, `if $length(data)>512 quit ""` and `do ..Fail(resp,"issueData would be longer than 512 characters")`].
**How to avoid:** `MergedData` must shed impact detail (stores, then baskets) before giving up, and a test closes an issue whose issueData is at 500+ characters.

### Pitfall 6: Phase 2 tests encode the old behavior
**What goes wrong:** `IssueTest` asserts the exact Phase 2 description (`Humidity alert in zone TESTZONE: estimated RH 55.2% at 2026-11-21T03:00Z`) and the key set `zone, level, rh, since, hour`; `PipelineTest` line 264 asserts the closed issue keeps those keys; `ZoneTest` pins the `$case` table; `IssueTest` calls `MostExposedLot("DOCK", ...)` expecting the global earliest lot; the pipeline tests use a `TESTZONE` with DOCK inputs that has no `BasketRiskZone` or lot rows [VERIFIED: grep and reads of the test files].
**How to avoid:** make the impact an injected summary (`Texts(req, summary)` with the Operation calling `Impact` in one place) so tests pass a fixed summary; give the test zone an explicit path to an impacted object (a `BasketRiskZone` row for `TESTZONE` created and removed by the test, or a documented test seam), and update the exact-text assertions to the D-23 headline in the same task that changes the text.

### Pitfall 7: The daily cycle decides whether STORAGE ever opens (author decision, F1)
See the table under "Findings that need the author". The phase of the cycle looks like a numeric detail but decides the demo.

### Pitfall 8: `check_humidity.sh` and the oracle assume one axis
The oracle builds each run from `today` alone (hours up to `today T23:00`) and the script validates `--today` against `runs[].today`; the key's `zones` block is a private copy of D-14 [VERIFIED: humidity_oracle.py, check_humidity.sh]. Add `until` to the run key and to `--today`/`--until`, generalize `count` to the last stamp, and replace the zones block with a read of `data/zones.csv`. The answer key is written before the IRIS run (Phase 2 D-25) and not edited to match.

### Pitfall 9: Replay-until semantics
`Weather.ReplayIndex` stops when `candidate] today_"T23:00"`. The new setting must use the same hour text (`2026-11-26T18:00`), the same `]` string comparison, validate the pattern, and treat empty as "end of Today 23:00" so the Phase 2 behavior and `WeatherTest` stay valid until the author approves a default (D-26). Hosts need the new setting in `Service.SETTINGS` and in `Production.cls` `Install` item settings (line 35 lists Today, LivePollSeconds, SSLConfig, TargetConfigName, CallInterval); Install "adds only missing settings", so an existing production gets it on the next Install [VERIFIED: STATE.md decision, Production.cls].

### Pitfall 10: CSV parsing
`$piece`/`$listfromstring` do not handle quoted commas. Keep `zones.csv` and `item-zones.csv` free of commas and quotes inside fields (descriptions use the SC-2647 character set anyway), check the field count per line and fail loud.

## Findings that need the author (carry into the plan as checkpoints)

### F1. Warmest hour of the daily cycle (Claude's discretion in CONTEXT, but it decides the demo)
Preview computed in this session by importing the Phase 2 oracle functions (`humidity_oracle.zone_rh`, `run_zone`) with the committed `data/weather-replay.json` dew points and the committed settings (50 / 60 / 2 / 2, GRACE keep), temperature `base + factor*2.5*cos(2*pi*(hourUTC - warmest)/24)`, unrounded [VERIFIED: ran in container host this session; values are a preview, not an answer key]. With constant temperatures STORAGE opens once (peak 50.62% at 2026-11-26T17:00) [VERIFIED: same run, `max(rh)` 50.616]:

| Warmest hour (UTC) | STORAGE issues | STORAGE max RH | Best hour (most zones open) | Levels at that hour (DOCK, RECEIVING, STORAGE, PICKING) |
|---|---|---|---|---|
| 0 to 10 | 1 (2 transitions) | 51.1 to 52.6 | 2026-11-26T16:00 or 17:00 | critical, critical, alert, none |
| 11 | 1 | 50.6 | 2026-11-26T18:00 | critical, critical, alert, none |
| 12 and 22 | 1 | 50.1 (0.1 above the threshold, fragile to rounding) | 2026-11-26T17:00 or 18:00 | critical, critical, alert, none |
| 13 to 21 (the natural local afternoon: 15:00 local is about 20:00 UTC) | **0** | 48.7 to 49.6 | 13-14: 2026-11-26T18:00; 15-19: 2026-11-21T22:00 to 11-22T01:00 (only DOCK critical, RECEIVING alert); 20-21: 2026-11-26T17:00 | critical, critical, none, none (13-14 and 20-21); critical, alert, none, none (15-19) |
| 23 | 1 | 50.6 | 2026-11-26T17:00 | critical, critical, alert, none |

Consequences: (a) with an afternoon-warm cycle there is no STORAGE issue at all, the board has DOCK plus RECEIVING, and RECEIVING lists no exposed soft lots, so only DOCK shows a chain; (b) every cycle phase changes the number of DOCK transitions over the replay from 10 in the current key (3 open, 2 raise, 2 lower, 3 close at Today 12-11) to between 8 and 20, which is more `UpdateIssue` calls and more impact recomputation but within D-21; (c) the author's expectation in D-26 ("STORAGE at alert") holds only for the cycle phases that open STORAGE. **The planner must not pick the phase.** Put a `checkpoint:decision` before the generator is finalized, with this table, and let the author choose either a phase that opens STORAGE (robust margin: 0 to 10 UTC) or accept two issues.

### F2. `weather` hours are UTC at a Pennsylvania site
`weather-replay.json` is `timezone GMT, utc_offset_seconds 0`, latitude 40.246, longitude -76.854 [VERIFIED: file header]; Phase 2 D-13 fixes all times as UTC. The outside weather has a real daily cycle in UTC, so the zone cycle's phase relative to it is a modelling choice the author should see, not an implementation detail.

## Proposed object definitions (for the D-13 checkpoint; all descriptions inside the SC-2647 character set)

These are suggestions inside Claude's discretion; the author confirms exact names, types and `required` flags before anything is created. `uid` is added by SCO and is not listed.

| Object | uid value | Attributes (name : type : required) | Notes |
|---|---|---|---|
| `BasketRiskZone` | zone id (`DOCK`) | `zoneName : String : 1`, `zoneTempC : Numeric : 1`, `tdBaseC : Numeric : 1`, `draftFactor : Numeric : 1`, `exposureRank : Integer : 1` (1 = most exposed), `softLotSlots : Integer : 0` (K, set on STORAGE), `overflowZone : String : 0` (set on STORAGE: DOCK) | Keeps K with the zone data as D-03 requires and generalizes the rule: a soft item's first `softLotSlots` lots stay, later ones go to `overflowZone` |
| `BasketRiskSensorReading` | `<zone>-<yyyymmddThh>` (no colon) | `zoneId : String : 1` (description `Foreign key to BasketRiskZone`), `hourUtc : String : 1` (text form `2026-11-21T03:00`, equal to `Sample.Hour`), `tempC : Numeric : 1` | String hour avoids DateTime time zone ambiguity and matches the Process key |
| `BasketRiskLotZone` | the lot uid (1:1, idempotent) | `lotId : String : 1` (description `Foreign key to ProductInventory`), `zoneId : String : 1` (description `Foreign key to BasketRiskZone`), `lotRank : Integer : 0` (rank of the lot among the item's lots), `placement : String : 0` (`normal` or `overflow for lack of space`) | `lotRank` and `placement` make the rule visible to judges and testable |

`item-zones.csv` stays a committed file (CONTEXT allows file or section); it is read by `Setup.LotZone`, so it needs no fourth object. `zones.csv` columns should carry `softLotSlots` and `overflowZone` so the K setting travels with the zone data.

## Independent expectations for the answer key (computed in this session)

Method: SQL dump of the 120 lots from the container, then a Python rank-and-assign using D-02 and D-03 (K = 5) [VERIFIED: reproduced D-03's figures exactly].

| Fact | Value |
|---|---|
| Lots per zone | DOCK 15, STORAGE 30 (25 soft + 5 PART016), RECEIVING 45, PICKING 30, total 120 |
| Soft lots per zone | STORAGE 25, DOCK 15 (PART001 3, PART003 3, PART004 4, PART005 2, PART006 3) |
| Zero-quantity PART001 lot `3a96c0df-e41a-4aa3-a82c-c1aac5ea5f48` | rank 5 of 8 by expiry, so it **stays in STORAGE** (counts toward K) and is not exposed |
| Expired soft lot at Today 2026-12-11 | PART004 `dfed08d5-0030-47df-8786-98d6baad9e6b` (2026-11-30), rank 1, in STORAGE, not exposed. 8 lots in the whole table are expired at 12-11 |
| Exposed at Today 2026-12-11 | DOCK 15 lots, 11,563 units, all five soft items; STORAGE 23 lots, 24,309 units |
| Earliest exposed lot | DOCK `7c6c1fec-05e8-4c04-864c-c1be8d6d942e` (PART004, 2027-01-04 16:46); STORAGE `d9abe5f0-6cc5-4c2d-afac-3991f6893ea7` (PART003, 2026-12-14 11:53) |
| Items in inventory | 16 (PART001 8 lots, 002 6, 003 8, 004 9, 005 7, 006 8, 007 8, 008 9, 009 7, 010 6, 011 8, 012 8, 013 8, 014 8, 015 7, 016 5); one site `LOC-WARE-001` |

Note for D-20: because overflow takes the newest lots, the DOCK impacted lot is the PART004 2027-01-04 lot, not the globally earliest soft lot of Phase 2.

## Code Examples

### Deterministic generator core (stdlib, no noise)
```python
# Source: derived from CONTEXT D-08/D-09; run with python3 -I
import math
def temperature(base, factor, hour_utc, warmest):   # warmest chosen by the author (F1)
    return round(base + factor * 2.5 * math.cos(2 * math.pi * (hour_utc - warmest) / 24), 2)
# 24 equally spaced samples of a cosine sum to zero, so the daily mean equals base before rounding.
```

### Reading the zone temperature of an hour (single lookup, bound SQL)
```objectscript
// Proposed shape; the table name assumes className SC.Data.X maps to SC_Data.X, which holds for all 33 built-ins
// [VERIFIED: GetObjects output] and is how the Workbench test helper countRowsOf maps custom classes
// [CITED: provision.ts countRowsOf]. Confirm for the custom class in the first task.
ClassMethod TempAt(zoneId As %String, hour As %String, Output tempC As %Double) As %Boolean
{
    set tempC=""
    set st=##class(%SQL.Statement).%New()
    if $$$ISERR(st.%Prepare("SELECT tempC FROM SC_Data.BasketRiskSensorReading WHERE zoneId = ? AND hourUtc = ?")) quit 0
    set rs=st.%Execute(zoneId,hour)
    if 'rs.%Next() quit 0
    set tempC=rs.%Get("tempC")
    quit 1
}
```

### Stubs needed for direct scmodel and issue calls (Phase 1 pattern, verified again)
```objectscript
set %request=##class(%CSP.Request).%New()
set %response=##class(%CSP.Response).%New()
```
`GetObjects()` returned a `%DynamicArray` with 33 objects, none custom (`custom=0` for all) [VERIFIED: probe], so the three objects do not exist yet.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Hard-coded `$case` zone table, constant zone temperature (Phase 2) | Zones and readings from custom objects, hourly temperature, constant only in live mode | This phase | Answer key and four Phase 2 test classes change |
| Replay stops at the last hour of Today | Replay stops at "replay until" while Today stays 2026-12-11 | This phase | Open issues at the end of the demo |
| One global "most exposed lot" | Per-zone through LotZone | This phase | `Exposure.MostExposedLot` gains its zone filter |

**Deprecated/outdated:** the `ZONES` private copy in `scripts/humidity_oracle.py` and the `$case` in `Zones.cls` (both replaced by the CSV).

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `CreateCustomObject(body)` called from `iris session` with the stubs accepts the Workbench REST body shape and creates the object | Pattern 1 | First task fails; fall back to REST through the Workbench proxy (needs the web gateway), then UI step |
| A2 | A custom `Numeric` attribute has scale 2 like the built-ins | Pitfall 4 | Readings with more than 2 decimals would be stored rounded or unrounded; mitigated by writing 2-decimal CSV values |
| A3 | A custom object's SQL table is `SC_Data.<objectName>` and its class `SC.Data.<objectName>` | Code Examples | Every query in the phase uses the wrong table; check in the first task |
| A4 | `CreateIssue` accepts `impactedObjectType=BasketRiskZone` with `impactedObjectId=<zone uid>` (D-20) | Architecture | Zones without exposed lots cannot open an issue; CONTEXT says stop and ask |
| A5 | Class deletion `%SYSTEM.OBJ.Delete(class,"d-d")` removes a custom object from the scmodel list (Workbench test comment) | Pitfall 1 | A wrong object would still need a wipe of `external/dur` |
| A6 | Bound SQL `INSERT` into the custom tables works as well as `%New`/`%Save` | Alternatives | Loader switches to the object API (evidenced path) |
| A7 | `%DeleteExtent` / SQL `DELETE` on custom tables does not fire side effects that break a reload | Alternatives | Reload (D-17b) needs another reset path |
| A8 | The warmest-hour table in F1 (computed with unrounded temperatures and cosine) is representative; rounding to 2 decimals can move cases that sit within 0.1 point of 50 | F1 | The author picks a phase whose margin is thin; re-run the oracle with rounded CSV values before the checkpoint |

## Open Questions (RESOLVED)

1. **Warmest hour of the cycle (F1)** (RESOLVED: author decides at the 03-01 Task 2 `checkpoint:decision`)
   - What we know: phases 13 to 21 UTC remove the STORAGE issue; 0 to 10 UTC open it with margin.
   - What's unclear: whether the author prefers a physically natural cycle or the three-issue demo.
   - Recommendation: `checkpoint:decision` before finalizing the generator, with the table.

2. **Impacted object when a zone has no exposed lot (D-20, A4)** (RESOLVED: probed in 03-03 Task 1, stop-and-ask on refusal)
   - What we know: `CreateIssue` looks the object up by `uid` (`No Product with uid [NOPE999] was found.`) [CITED: SPK-01-issue-lifecycle.md]; `ProductInventory` as a type already works (Phase 2). The container holds a single site `LOC-WARE-001` with 17 `Location` rows [VERIFIED: SQL].
   - What's unclear: whether a custom object type is accepted.
   - Recommendation: first task tries it after the objects exist; on refusal the planner stops and asks, offering `Location` row `LOC-WARE-001` as a candidate only (the author decides).

3. **Name of the `K` setting home** (RESOLVED: confirmed at the 03-01 Task 2 checkpoint) - on `BasketRiskZone` (`softLotSlots`) is proposed; confirm at the D-13 checkpoint.

4. **Where the overflow rule is documented now** (RESOLVED: 03-05 README/docs section) - proposed `docs/zones-and-impact.md`, folded into the README in Phase 6 (the README is still the contest template).

5. **How tests get a zone** (RESOLVED: ISSUEZONE seam in 03-07) - `TESTZONE` has no zone or lot rows (Pitfall 6); the planner picks the seam.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| SCO container `sco-ce-setup-sco-1` | everything | yes (was stopped, started during this research, healthy) | IRIS 2026.1 (Build 234U) | start it with `docker start` or `bash scripts/weather_up.sh` |
| Workbench `sco-workbench-workbench-1` | optional ER diagram check | yes (Up) | port 3000 returns 200 | none needed |
| `webgateway` container (port 52773) | REST fallback for scmodel, Portal | no (Exited 1) | — | start with compose; not needed for the ObjectScript path |
| `weather-mock` container | replay runs, `check_humidity.sh` | no (Exited 255) | — | `bash scripts/weather_up.sh` before any production run |
| Python 3 host | generator, oracle, host tests | yes | 3.14.4 | — |
| Python in container | Embedded Python `Risk` | yes | 3.12.3 | — |

**Missing dependencies with no fallback:** none for the code work.
**Missing dependencies with fallback:** `weather-mock` and `webgateway` are stopped; bring them up when the plan reaches runs that need them. Starting the SCO container autostarts the production; with the mock down the Service only logs fetch errors and changes no issue.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | `%UnitTest` (IRIS) for classes; stdlib `unittest` for host scripts [VERIFIED: 02-VALIDATION.md] |
| Config file | none; `scripts/run_tests.sh` sets `^UnitTestRoot` and copies `data/` to `/tmp/basketrisk-data/` |
| Quick run command | `bash scripts/compile.sh && bash scripts/run_tests.sh ZoneTest LotZoneTest ImpactTest` |
| Full suite command | `bash scripts/compile.sh && bash scripts/run_tests.sh && python3 -I scripts/test_weather_data.py && python3 -I scripts/test_sensor_readings.py && bash scripts/check_humidity.sh --today 2026-12-11` (second axis per D-27) |

### Phase Requirements -> Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| ZONE-01 | zones.csv has 4 rows with the D-01 numbers; `BasketRiskZone` holds the same; Zones reads them | unit + SQL | `bash scripts/run_tests.sh ZoneTest` | rewrite (exists) |
| ZONE-02 | generator output is identical twice, 2112 rows, mean per zone equals base, 2-decimal values; readings loaded 2112 | host unit + SQL | `python3 -I scripts/test_sensor_readings.py` | Wave 0 |
| ZONE-03 | 120 lots linked; counts per zone 15/30/45/30; zero-quantity lot in STORAGE; K read from the zone data | unit vs `zone_oracle.py` answer key | `bash scripts/run_tests.sh LotZoneTest` | Wave 0 |
| ZONE-04 | exposed set contains only the five soft items | unit | `bash scripts/run_tests.sh ImpactTest` | Wave 0 |
| ISS-03 | DOCK at Today 2026-12-11: 15 lots, 11,563 units, 5 baskets, 29 orders, 9 stores; description <= 128; issueData <= 512 and parses; 30-store synthetic summary still <= 512; close with a 500-character issueData succeeds | unit + SQL | `bash scripts/run_tests.sh ImpactTest IssueTest` | Wave 0 + update |
| HUM re-key | regenerated transitions for (today, until) match the replay | integration | `bash scripts/check_humidity.sh ...` | extend |

### Sampling Rate
- **Per task commit:** `bash scripts/compile.sh` for the touched classes plus the quick run command.
- **Per wave merge:** `bash scripts/run_tests.sh` (all classes) plus host tests.
- **Phase gate:** full suite green and `check_humidity.sh` for the approved (today, until), before `/gsd-verify-work`.

### Wave 0 Gaps
- [ ] `src/BasketRisk/Test/LotZoneTest.cls`, `ImpactTest.cls` — answer-key tests for ZONE-03, ZONE-04, ISS-03
- [ ] `scripts/zone_oracle.py` — independent K-rule and impact key from a SQL dump of lots and orders
- [ ] `scripts/test_sensor_readings.py` — determinism, count, mean, rounding
- [ ] Rewrites of `ZoneTest`, `IssueTest`, `PipelineTest` assertions (Pitfall 6)

## Security Domain

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | No new endpoints; SCO and Workbench auth unchanged |
| V3 Session Management | no | — |
| V4 Access Control | limited | Direct ClassMethod calls skip the `SC_Data_API:WRITE` checks the REST routes enforce [CITED: SPK-handoff.md]; keep the setup scripts local and the three-object delete scoped by table name |
| V5 Input Validation | yes | Bound SQL everywhere; CSV field-count and numeric validation; zone-id pattern (`1.32(1U,1N,1"_")`) reused; description charset pre-check |
| V6 Cryptography | no | — |

### Known Threat Patterns for ObjectScript + SQL + CSV

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| SQL injection through zone id, hour or date | Tampering | `?` parameters only; table names are constants, never built from input |
| Path traversal in the CSV loader | Tampering | Fixed paths under `/tmp/basketrisk-data/`, file names are constants |
| CSV or JSON content executed as code | Elevation | Parse as data (`%DynamicObject.%FromJSON`, `$piece`), never `xecute` or indirection |
| A reload deleting foreign data | Tampering | D-17b: DELETE only from the three `BasketRisk*` tables, assert table list before running |
| Oversized issue text refused or truncating the close | Denial of service | Count before the call, shed detail (Pitfall 5) |

## Sources

### Primary (HIGH confidence)
- Container probes this session (IRIS 2026.1): `scmodelAPI.impl` method list and signatures, `GetObjects`, `GetObjectDefinitionByName` (200 and 404), SQL for lots, BOM, orders, `INFORMATION_SCHEMA.COLUMNS` of `SalesOrder`, `SalesOrderLine`, `BOM`, compiled class facts of `SC.Data.BOM`
- Repository files read: `src/BasketRisk/Humidity/{Zones,Exposure,Process,Service,Weather,Sample,ZoneState}.cls`, `src/BasketRisk/Issue/{Operation,Request}.cls`, `src/BasketRisk/Setup/Production.cls`, `src/BasketRisk/Test/{ZoneTest,PipelineTest,IssueTest}.cls`, `scripts/{iris,compile,run_tests,check_humidity,humidity_oracle}`, `data/humidity-expected.json`, `data/weather-replay.json`, `.planning/phases/01-sco-spike/SPK-*.md`
- SCO data-model skill: `sco-workbench/backend/.claude/skills/data-model/SKILL.md` and `references/object-definition.md`, `references/agent-workflow.md`

### Secondary (MEDIUM confidence)
- Workbench test suite as evidence of the create REST body and cleanup: `sco-workbench/backend/test/integration/data-model.it.test.ts`, `data-model-invalid.it.test.ts`, `helpers/provision.ts`, `test/e2e/custom-object-flow.e2e.test.ts`, `frontend/src/app/services/sc-model.types.ts` (custom objects' scdata path is `objectName + 's'` lowercased)

### Tertiary (LOW confidence)
- None used as a basis for a recommendation; unverified items are in the Assumptions Log.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH, nothing new is introduced.
- Architecture: MEDIUM, the create path and the custom-object impacted-issue path are unproven (A1, A4).
- Pitfalls: HIGH for the Phase 2 coupling points (read in code), MEDIUM for scmodel behavior.
- Data and impact numbers: HIGH, reproduced with SQL and an independent Python rank.

**Research date:** 2026-12-02
**Valid until:** 2026-12-16 (the contest deadline is 2026-12-20; the image is pinned)
