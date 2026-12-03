# Phase 4: Lot API - Research

**Researched:** 2026-12-03
**Domain:** `%CSP.REST` read-only API over `SC_Data` lots, BOM and SCO issues (ObjectScript), plus three fixes in the humidity pipeline
**Confidence:** HIGH

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### What is a good lot (LOT-01, LOT-03)
- **D-01:** Expiry classes at "today" T with window W (default 21): `expired` = `expirationDate` before T 00:00; `expiringSoon` = not expired and before T+W 00:00. A lot expiring **on day 21** (2027-01-01 at T 2026-12-11; 3 lots) is **good**. This matches the brief's 51 lots expiring. The author's decision; Phase 5's "expiring" KPI should use the same boundary.
- **D-02:** Only lots with `quantity > 0` count or are returned. `quantityReserved` is ignored (discounting demand is v2). Zero-quantity lots are omitted from the excluded/skipped lists too.
- **D-03:** FEFO order = `expirationDate`, then `uid` (same as Phase 3 D-03).
- **D-04:** "Today" is read from the production setting `Today` of the humidity Service (single source). No `?today=` URL parameter and no separate API setting.
- **D-05:** The 21-day window is an **adjustable setting with default 21**, kept in one place that the API (and later the briefing) reads. Reversibility: reversible.

#### Lots in a zone with an open humidity issue
- **D-06:** Humidity holds only **soft** lots (PART001, PART003, PART004, PART005, PART006), in a zone with an open issue **at any level** (alert or critical). Non-soft lots in the same zone stay good.
- **D-07:** Source of truth for "open issue" is the **SCO issue** `BasketRisk-humidity-<zoneId>` and its status in `SC_Data.Issue`, not the Process `ZoneState`. If Sam closes the issue in the Workbench, the lots are good again.
- **D-08:** `/lots/next` does **not** skip held lots: it returns the FEFO lot that passes the expiry rules and flags it with `zoneIssue` (zone, level). It differs on purpose from `packable`.
- **D-09:** `zoneIssue` is set only for soft items. A non-soft lot in a zone with an open issue gets no flag.
- **D-10:** If the lot to zone link is empty or incomplete (a soft lot with stock has no `BasketRiskLotZone` row), the API **fails loud with 503** and a message telling to run the setup. It never calls stock good without knowing the zone of a soft lot.

#### `GET /baskets/{id}/packable` (LOT-02)
- **D-11:** Good stock is consumed across **several lots in FEFO order**; each used lot is listed with the quantity taken. On the demo data without issues PROD002 = 35.
- **D-12:** Per component: quantity per basket, good stock, maximum baskets, used lots, excluded lots. The response also names the limiting components as a **list** (`limitingComponents`, all ties).
- **D-13:** Every excluded lot (with stock) carries one reason: `expired`, `expiringSoon` or `humidityIssue` (with zone and level).
- **D-14:** Each basket is computed **independently** against all good stock (PART016 is in all 8 baskets). No allocation rule. The README says the numbers do not add up.
- **D-15:** Besides `packable` (good stock only) the response gives **`packableIncludingHeld`** (the count if the lots held only by humidity were released after inspection) and lists those held lots with their zone. Expired and expiring lots are never part of it.
- **D-16:** The response has a human-readable **`summary`** sentence in English, built in the service class, for example `PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared`.

#### `GET /lots/next?item=` response and errors
- **D-17:** The lot is returned with uid, item, name, quantity, expiration, days to expiry, zone and `zoneIssue`. The response also lists the **skipped lots** with stock and their reason (`expired` or `expiringSoon`).
- **D-18:** A known item with no good lot answers **200** with `lot: null`, a reason and the skipped lots.
- **D-19:** Errors are JSON `{error, message}`: **400** when `item` is missing or empty; **404** when the item is not a component with a product record/lot, or the basket has no BOM. A basket id passed as `item` is 404. Text with SQL characters is just an unknown item (404).

#### REST exposure
- **D-20:** Base URL `/api/SC/basketrisk/v1` (SCO convention, versioned).
- **D-21:** Authentication with user and password (Basic or IRIS session), like the SCO APIs. No anonymous access. README curl examples use `-u`.
- **D-22:** The API is GET only and reads data only, so that Phase 6 can create the read-only demo user/role for it. The user is not created in this phase.
- **D-23:** The web application is created by an **idempotent ObjectScript setup class** (`BasketRisk.Setup.*`), no Portal clicks, so Phase 6 can call it from the bootstrap.
- **D-24:** A hand-written `%CSP.REST` class `BasketRisk.API.Lots` plus a versioned **`openapi.json`**. Not IRIS spec-first.

#### Answer key (EVAL-02)
- **D-25:** Method as in Phases 2 and 3: a **stdlib Python oracle** computes the expected results from a raw SQL dump, the JSON is committed **before** the code, and `scripts/check_lots.sh` compares service classes, REST and SQL (success criterion 4).
- **D-26:** Two states. **A:** the demo board (replay until 2026-11-26T17:00, DOCK, RECEIVING and STORAGE issues open), through REST on the running production. **B:** no open issues, in controlled unit tests.
- **D-27:** Approved list of 13 cases:

| # | Call | State | Expected (simulated on 2026-12-03, the oracle confirms) |
|---|---|---|---|
| 1 | next PART001 | A | first good lot `179458b8-...` in STORAGE, with `zoneIssue` |
| 2 | next PART004 | A | expired lots skipped; the day-21 lot (2027-01-01, STORAGE, 70 units) is returned |
| 3 | next PART002 | A | the 2027-01-02 lot in PICKING, no `zoneIssue` |
| 4 | next PART016 | A | expired and expiring lots skipped |
| 5 | next, item with no good lot (today moved far ahead) | B | 200, `lot: null` |
| 6 | next, item text with SQL characters | any | 404 |
| 7 | next without `item` | any | 400 |
| 8 | packable PROD002 | A | 0; including held 35 |
| 9 | packable PROD002 | B | 35, limited by PART001 |
| 10 | packable PROD003 | A | 126, limited by PART008 |
| 11 | packable PROD005 | A | 1270 (RECEIVING has an open issue, its items are not soft) |
| 12 | packable PROD008 | A | 0; including held 95 |
| 13 | packable PROD999 | any | 404 |

- **D-28:** The key, the check output and a short README section are delivered in this phase; Phase 6 only consolidates them with the humidity evaluation (EVAL-03).

#### README and demo material
- **D-29:** A README "Lot API" section with 3 or 4 curl commands and real output, plus the web app setup and `check_lots.sh`. No Postman collection.

#### Phase 3 review findings fixed here
- **D-30:** **WR-03**, also in the humidity pipeline: the preflight fails loud (logs an error, does not advance the hour, changes no issue) when a soft lot with stock has no zone link, so API and issue agree.
- **D-31:** **WR-01**: the Service does not declare the replay complete while an action is still not applied, so a transient failure in the last hour is retried (STORAGE opens exactly in that hour). The review notes that `PipelineTest.TestRepeatedHourIgnored` must be adjusted with it.
- **D-32:** **WR-05**: the soft list is bound whole (not five fixed placeholders) in `Exposure` and `Impact`.
- **D-33:** These fixes are the **first** work of the phase, before the API and the answer key.

#### Scope cuts
- **D-34:** If the window gets tight (it overlaps Phase 5 on 12-12 and 12-13), cut `openapi.json` first, then `summary`, then WR-05. Keep both endpoints, the answer key, WR-03 and WR-01.

### Claude's Discretion
- JSON key names and layout beyond the ones named above; names of service and setup classes; where the window setting lives (D-05); case handling of the `item` and basket ids; HTTP handling of other methods.
- A failure to read the issue state or any query must surface as an error, never as "good stock" (same intent as D-10).
- How state B is produced in tests without disturbing the running demo board (Phase 3 note: `MissingReadingTest` must run while the replay is not advancing).

### Deferred Ideas (OUT OF SCOPE)
- Discounting open sales orders from `packable` (OPT-05, v2).
- Read-only demo user and role: Phase 6 (DEMO-01).
- WR-02 (refused replay setting reported as "replay complete"), WR-04 (setup rerun with the production active), WR-06 (README "Check" commands, before packaging), WR-07 (dead guard) and IN-01 to IN-08: stay open.
- Phase 5: the "expiring" KPI should follow the D-01 boundary; whether held lots appear in the briefing is its discussion.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description (REQUIREMENTS.md) | Research Support |
|----|-------------------------------|------------------|
| LOT-01 | `GET /lots/next?item=` returns the earliest-expiring lot for an item, skipping expired lots and lots expiring within 21 days | Patterns 2, 3, 5; classification skeleton; live probe confirms cases 1 to 4 |
| LOT-02 | `GET /baskets/{id}/packable` returns the lot used for each component and how many baskets can be assembled today | Pattern 3 (FEFO consumption), BOM facts, probe confirms cases 8 to 12 |
| LOT-03 | `packable` counts only good stock; lots in a zone with an open issue are excluded | Pattern 4 (holds from `SC_Data.Issue`), link check, Pitfalls 1, 6, 7 |
| LOT-04 | Business rules live in service classes, not in the REST layer; SQL is parameterized | Architectural map, Patterns 1 and 5, Pitfalls 1 and 2, `%INLIST` binding |
| EVAL-02 | About 10 lot queries have the expected result recorded before running and are checked by independent SQL | Pattern 8 (oracle, key, `check_lots.sh`), Validation Architecture |
</phase_requirements>

## Summary

The phase needs no new package, no new SCO object and no new data. Everything is in place in namespace `SC`: lots, BOM, products, the lot to zone link (120 rows, no soft lot unlinked) and the three open humidity issues of the demo board (DOCK critical, RECEIVING critical, STORAGE alert; replay complete at 2026-11-26T17:00) [VERIFIED: live read-only probe 2026-12-03]. A scratch re-computation over a raw read-only dump reproduced every number in CONTEXT D-27 and "Data facts" (8 expired, 51 expiring, 61 good lots; packable without issues and with the demo board; the three day-21 lots). The oracle must still confirm them independently.

The new work is: three pipeline fixes first (D-33), a Python oracle and committed key, a small set of service classes under a new `BasketRisk.Lot` package, a thin `%CSP.REST` class, a setup class for the web application, and `scripts/check_lots.sh`. The one seam that solves testing is a **uid prefix argument** on the hold reader: with the real prefix it reads the demo board; with a test prefix it gives state B (no issues) and also lets a test reproduce state A and the "Sam closes the issue" behaviour with its own issues, never touching the board.

Live probes found two traps that would silently break the rules. SQL equality on these columns ignores case and trailing spaces while ObjectScript comparisons do not, so `item=part001` would find the lots and then be treated as non-soft (held lot served as good). And an `item` of a few thousand characters makes the query fail with `SQLCODE -400` `<SUBSCRIPT>`. Resolve the stored id first and cap the input length. A third item is operational: WR-01 and WR-03 change the running Service and Process, so loading them needs a host restart, which restarts the replay and deletes the demo issues until the replay finishes again. Plan that as an author checkpoint with a lowered `CallInterval`.

**Primary recommendation:** Fix WR-03, WR-01, WR-05 and restore the board; commit the oracle key; then build `BasketRisk.Lot.*` services that take `today`, `windowDays` and `uidPrefix` as arguments, with `BasketRisk.API.Lots` only mapping a service result to a status and a JSON body.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Expiry classification, FEFO, consumption, `packable`, `summary` | API / Backend: service classes `BasketRisk.Lot.*` | - | LOT-04; Phase 5 reuses the same rules |
| Open humidity holds | API / Backend: service class reading `SC_Data.Issue` | Database | D-07 names the SCO issue as the source of truth |
| Soft list and lot link check | API / Backend: `BasketRisk.Humidity.Exposure` | Humidity Process (preflight) | One shared method keeps API and issue in agreement (D-30) |
| HTTP parsing, status codes, JSON `{error, message}` | API / Backend: `BasketRisk.API.Lots` | - | Thin layer, no rule |
| Authentication and database access | IRIS web application (Security) behind the `webgateway` container | - | D-21, D-23 |
| "Today" and window settings | Production configuration (Ens) | - | D-04, D-05 |
| Replay completion and retry (WR-01) | Interop hosts: Service and Process | - | D-31 |
| Answer key and cross-check | Host scripts (Python stdlib, bash) | Database (raw SQL) | D-25 |

## Project Constraints (from CLAUDE.md)

- SCO image is fixed (`containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`); namespace `SC`; container `sco-ce-setup-sco-1`.
- Never edit `sco-ce-setup/`, `sco-workbench/` or `dataset/`. Our code lives at the repo root.
- Package `BasketRisk`, one `.cls` per class, path mirrors package; interop suffixes `.Service` / `.Process` / `.Operation` (so do not name a plain rule class `*.Service`).
- Zone RH index in Embedded Python; everything else ObjectScript. The lot rules are ObjectScript.
- Parameterized SQL only. Business rules in Process / service classes, not in the REST layer.
- Compile after every class change and read the output; never report success without it.
- Decisions belong to the author: never invent or change thresholds, durations, zone factors, soft-product list or KPI definitions. Ask.
- Code, comments, README and commit messages in English; Conventional Commits, one logical change per commit.
- Read the Workbench skills before using SCO APIs. This phase uses no new SCO API; issue reading is plain SQL, and the `kpi` / `manage-production` skills add no rule for it.
- File edits go through a GSD workflow.
- User memory: do not make the author wait hours for simulated checks; lower `CallInterval` and say what it was changed from.
- Project skills: no `.claude/skills/` or `.agents/skills/` directory with a `SKILL.md` exists in the repo.

## Standard Stack

### Core
| Component | Version | Purpose | Why Standard |
|-----------|---------|---------|--------------|
| IRIS / `%CSP.REST` | IRIS 2026.1 (Build 234U) [VERIFIED: `write $zv`] | REST dispatch | Same base class as the SCO APIs (`scbiAPI.disp`, `datamodelAPI.disp`, `scmodelAPI.disp` all extend `%CSP.REST`) [VERIFIED: container dictionary] |
| `%SQL.Statement` with `?` | same | All reads | Project convention (`Impact`, `Exposure`) |
| `%DynamicObject` / `%DynamicArray` | same | Service output and JSON | Project convention (`Impact.Chain`) |
| `%UnitTest` | same | IRIS tests | `scripts/run_tests.sh` |
| `Security.Applications` (in `%SYS`) | same | Web application setup | Documented `Create(Name, .Properties)` [VERIFIED: class description in container] |

### Supporting
| Component | Version | Purpose | When to Use |
|-----------|---------|---------|-------------|
| Python stdlib (`argparse`, `json`, `csv`, `urllib`, `unittest`) | host 3.14.4 [VERIFIED: `python3 --version`] | `lot_oracle.py`, its tests, comparison in `check_lots.sh` | Run with `python3 -I` |
| bash + `curl` | host | `check_lots.sh`, README examples | Same style as `check_humidity.sh` |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Hand-written `%CSP.REST` | Spec-first (`%REST` from OpenAPI) | Excluded by D-24 |
| SQL read of `SC_Data.Issue` | `BasketRisk.Issue.Api.Get` (SCO impl class) | The wrapper creates `%request`/`%response` stubs and documents that only the Operation and tests call it; do not use it inside a web request |

**Installation:** none.

## Package Legitimacy Audit

Not applicable: the phase installs no external package (ObjectScript, Python stdlib, tools already present). No OpenAPI validator is to be installed; validate `openapi.json` with `python3 -I -m json.tool`.

**Packages removed due to [SLOP] verdict:** none
**Packages flagged as suspicious [SUS]:** none

## Architecture Patterns

### System Architecture Diagram

```
 curl / Phase 5 page
        | HTTP GET, Basic auth
        v
 webgateway (Apache, "<Location /> CSP On", host port 52773)
        |
        v
 IRIS web app /api/SC/basketrisk/v1  --(no or bad password)--> 401
        |        (user lacks READ on the namespace database)--> 403
        v
 BasketRisk.API.Lots (UrlMap, GET only; unknown route 404, other verb 405)
        |  reads context: Today + window from the production config
        v
 BasketRisk.Lot services
   1 validate input ------- empty -----------------------------> 400
   2 resolve stored id ---- unknown / over-long ---------------> 404
   3 link check ----------- soft lot with stock, no zone ------> 503
   4 read lots (+zone) FEFO      <--- SC_Data.ProductInventory, BasketRiskLotZone
   5 read holds (uid prefix)     <--- SC_Data.Issue
   6 classify: expired > expiringSoon > held (soft only) > good
   7 next: first non-expiry-skipped lot, flag zoneIssue
     packable: per BOM component -> max baskets -> min -> consume FEFO
        |  any query error ------------------------------------> 500 (never "good")
        v
 {JSON}

 Humidity side (fixes):  Service --sample--> Process [preflight: zones, readings, links]
                         Process --response(pending)--> Service: at end of replay,
                         pending -> resend last hour; not pending -> "replay complete"
```

### Recommended Project Structure (names are discretion)
```
src/BasketRisk/
  Lot/Context.cls        # today (from the Service setting), window, real uid prefix
  Lot/Stock.cls          # bound SQL: resolve id, lots of an item with zone, holds, classification
  Lot/Next.cls           # /lots/next result
  Lot/Packable.cls       # /baskets/{id}/packable result and summary
  API/Lots.cls           # %CSP.REST, UrlMap, status + JSON only
  Setup/WebApp.cls       # idempotent web application
  Humidity/SampleResponse.cls     # WR-01 pending flag
  TestSupport/...        # doubles for WR-01
  Test/LotRuleTest.cls, LotServiceTest.cls, LotApiTest.cls
scripts/lot_oracle.py, scripts/test_lot_oracle.py, scripts/check_lots.sh
data/lot-expected.json
docs/openapi.json
```

### Pattern 1: Service-class contract
**What:** follow `Impact.Chain`: class method, business inputs as arguments, `%Status` result, `%DynamicObject` output set only on success, `ValidToday` on dates, `%Prepare` status checked and `rs.%SQLCODE<0` checked after every loop.
**Additions for this phase:** `today`, `windowDays` and `uidPrefix` have no defaults (same reason `Operation.Apply` gives: the caller says which issues it reads). Return a machine-readable problem kind besides the status (for example `notFound`, `linkIncomplete`, empty for internal), so the REST layer maps kinds to 404 / 503 / 500 without parsing error text.

### Pattern 2: Classification (D-01, D-02, D-03)
Read all lots of the item with `quantity > 0` in one query ordered `expirationDate, uid`, then classify in ObjectScript. With `days = $zdateh($extract(expirationDate,1,10),3) - $zdateh(today,3)`: `days<0` is `expired`, `days<window` is `expiringSoon`, else good. This is exactly D-01 (comparison against T 00:00 and T+W 00:00) and also yields the "days to expiry" of D-17. A lot with an empty `expirationDate` must be an error, never good (none exists today; `LotZone.Build` already refuses it).

Dataset facts [VERIFIED: live probe]: quantities are integers; the BOM has no alternate, dated or non-positive row; BOM unit is `EACH` and inventory `Each` (do not compare units case-sensitively, or not at all). A BOM quantity that is missing or not above 0 must be an error.

### Pattern 3: Packable (D-11 to D-16)
1. Start from **all** BOM rows of the basket; every component gets `goodStock = 0`, `heldStock = 0`, even with no lot.
2. `maxBaskets = goodStock \ quantityPerBasket`; `packable = min(maxBaskets)`; `limitingComponents` = all components with `maxBaskets = packable`.
3. `packableIncludingHeld = min((goodStock + heldStock) \ quantityPerBasket)`.
4. `usedLots`: walk good lots FEFO taking until `packable * quantityPerBasket` is reached (see Open Question 2).
5. Exclusion reason precedence: `expired`, then `expiringSoon`, then `humidityIssue`. An expiring soft lot in a humid zone is never "held" (D-15).
6. Make orders deterministic and fix them in the oracle: components by item id, lots FEFO, held zones in order of first appearance (this reproduces the "STORAGE/DOCK" of D-16).
7. `summary`: `<basket>: <n> packable today, limited by <items joined ", ">`, plus `; <m> if lots held in <zones joined "/"> are cleared` only when `m > n`. The first form is given by D-16; the variants are discretion.

### Pattern 4: Holds from the SCO issue (D-06, D-07, D-09)
Source values, verbatim:

- `src/BasketRisk/Issue/Operation.cls:31` `Parameter UIDPREFIX = "BasketRisk-humidity-";`
- `src/BasketRisk/Issue/Operation.cls:36-38` `Parameter ALERTSEVERITY = 2;` and `Parameter CRITICALSEVERITY = 3;`
- `src/BasketRisk/Humidity/Exposure.cls:12` `Parameter SOFTPRODUCTS = "PART001,PART003,PART004,PART005,PART006";`

[VERIFIED: files read this session]

The `status` column allows more than open and closed. `SPK-01-issue-fields.md:29`: "varchar(50): open, workflow, workflow action triggered, workflow action success, workflow action error, closed" and "`SyncIssue` without `status` leaves it empty" [VERIFIED: file read; compiled property `VALUELIST=,open,workflow,workflow action triggered,workflow action success,workflow action error,closed`]. Recommend: a hold exists when the zone's issue row exists and `status` is anything other than `closed` (empty included). That fails closed (Open Question 1).

Level for `zoneIssue`: use `issueData.level` (written by the Operation; header keys are never dropped by `Fit`), falling back to the severity mapping above, else empty. A missing level never removes the hold.

Read per zone with an exact bound `uid = prefix_zoneId`. Never read `ZoneState` (D-07).

### Pattern 5: Resolve the stored id, then compare in ObjectScript
SQL on `productId`/`uid` ignores case and trailing spaces: `productId = 'part001'` finds PART001 rows, `'PART001   '` finds 8 rows, a leading space finds 0 [VERIFIED: live probe]. As `Impact.ZoneUid` does for zones, select the stored id first and use only that value afterwards (soft-list test, response echo, summary).

Recommended rules (discretion): accept ids case-insensitively and echo the stored id; trim only to decide "empty" (400); reject ids longer than a small bound (for example 128) as unknown (404) before any query. Known item (Open Question 3): a `BOM.itemId` with a product record. Basket: a `BOM.productId` with at least one row, so `PART001` as a basket and `PROD001` as an item are both 404.

### Pattern 6: Web application setup (D-20, D-21, D-23)
Observed SCO applications in `SC`: `/api/SC/sc*/v1`, `AutheEnabled=32`, `Type=2`, `Resource` empty, `UseSession=0`, `CONTENTTYPE=application/json`; for `/api/SC/scdata/v1` `MatchRoles` includes `SC_SC_API_RO:SC_SC_Dictionary_Select` [VERIFIED: live probe of `Security.Applications` and the dispatch classes].

`%CSP.REST.AccessCheck` requires READ on the namespace database resource (`%DB_SC`) [VERIFIED: method source dumped from the container]. `superuser` has `%All`. For Phase 6: role `SC_SC_API_RO` holds `%DB_SC:R,%Service_SQL:U,...` and `SC_SC_Dictionary_Select` has SQL SELECT on `SC_Data.ProductInventory`, `Issue`, `BOM`, `Product`, `BasketRiskLotZone` [VERIFIED: `Security.Roles.Get`, `CheckPrivilege`]. So set `MatchRoles="SC_SC_API_RO:SC_SC_Dictionary_Select"` on the new application, mirroring SCO. Do not use an unconditional grant such as `:%DB_SC` (read-write on the database). No role or user is created in this phase.

Idempotence (follow `Setup.SSL.Ensure`): create when absent; when present, verify `NameSpace`, `DispatchClass`, `AutheEnabled` and `Enabled`, and return an error on a mismatch rather than rewriting it silently. Print one marker line (`@@WEBAPP-OK` / `@@WEBAPP-ERROR`). `MatchRoles` format: `MatchRole1:TargetRole1:TargetRole2,MatchRole2:TargetRole3` [VERIFIED: `Create` method description].

### Pattern 7: Settings (D-04, D-05)
Read the effective value with `Ens.Config.Item.GetModifiedSetting(name,.value)`: it resolves the production configuration, then System Default Settings, then the class `InitialExpression` [VERIFIED: method source in container; returned `2026-12-11` for `Today`]. `FindSetting` alone misses defaults. Open the production with `Ens.Config.Production.%OpenId(##class(BasketRisk.Setup.Production).#PRODUCTION)`; `src/BasketRisk/Setup/Production.cls:13` `Parameter PRODUCTION = "SC.Core.BP.SCDefaultProduction";`. Object access is used on purpose: SQL on `Ens_Config.Item` is not granted to the SCO read roles [VERIFIED: `CheckPrivilege`].

Window setting (recommendation): `Property ExpiryWindowDays As %Integer [ InitialExpression = 21 ]` on `BasketRisk.Humidity.Service`, in its `SETTINGS`, next to `Today` (`Service.cls:33` `Property Today As %String [ InitialExpression = "2026-12-11" ];`), also listed in `Setup.Production.Defaults`. Validate as a whole number (project pattern `?1.3N` and not 0) and fail loud otherwise. Consequence to document: applying any Service setting change restarts the replay. If the planner wants a window change without that side effect, the alternative is the same property on `BasketRisk.Issue.Operation`.

A missing production item, an invalid `Today` (`Weather.ValidToday`) or an invalid window is a 500, never a fallback date. In live mode the humidity samples use the live hour's date, while the API still uses the `Today` setting (D-04); one README sentence covers it.

### Pattern 8: Oracle, key and check (D-25 to D-28)
`scripts/lot_oracle.py` with `dump` and `key --out | --check`, like `zone_oracle.py` (it can `load_module("zone_oracle")` helpers such as `read_soft_items`):
- Dump raw rows with constant SELECTs through `scripts/iris.sh`: lots, products (uid, name), BOM (with quantity), `BasketRiskLotZone`, issues (uid, status, severity). Cross-check the lot links against `data/zone-expected.json` and stop on a difference.
- State A holds: take them from the committed `data/humidity-expected.json`, the run with `today` `2026-12-11`, `until` `2026-11-26T17:00`, whose `final` lists DOCK `open`/`critical`, RECEIVING `open`/`critical`, STORAGE `open`/`alert`, PICKING `none` [VERIFIED: file loaded this session]. This keeps the key independent of the live board.
- Key: `inputs` (hashes, dump counts, today, window), state definitions, and the 13 cases as `{n, state, call, status, body}`. For case 5 record the chosen far `today` (for example 2030-01-01) and item.
- Commit the key alone before any `BasketRisk.Lot` code (precedent: threat T-03-11).

`scripts/check_lots.sh`, in order: (1) precondition: `Today` and the open issues equal state A, else FAIL with a clear reason; (2) fresh dump and `lot_oracle.py key --check`; (3) service classes through `scripts/iris.sh`, one marker line per case (a 20 000-character line comes through unwrapped [VERIFIED: probe]); (4) `curl` for the state A and "any" cases, status and body; (5) independent aggregate SQL for good stock per component; (6) no-credential request answers 401; (7) compare in `python3 -I`; print `CHECK-LOTS-OK cases=<n>` or `CHECK-LOTS-FAIL` plus DIFF lines. Cases 5 and 9 (state B) are service-level, since the REST API has no `today` or prefix parameter; they run in `%UnitTest`.

### Pattern 9: State B and state A in `%UnitTest`
- State B: call the services with a test prefix that has no issues, for example `BasketRisk-test-lots-` (satisfies `Operation.ValidPrefix`: starts `BasketRisk-`, ends `-`, at least 12 characters, `Operation.cls:120-124`).
- State A without the board: create three test issues under that prefix with `Operation.Apply` (open DOCK critical, RECEIVING critical, STORAGE alert), compare with the key, clean with the `reset` action in `OnBeforeOneTest`/`OnAfterAllTests` (pattern in `IssueTest.Clean`).
- D-07: close one test issue (`Operation.CloseAndConfirm`) and assert the lots become good.
- D-10 and WR-03: `tstart`, delete one soft lot's link, assert the error, `trollback`. Other processes read uncommitted data, so run only while the replay is complete and no check is running.

### Pattern 10: The three fixes

**WR-03 (first).** One method on `Exposure` (for example `CheckLinks()`), used by both the Process and the Lot services. Query verified on live data (returns 0):
```sql
SELECT COUNT(*) FROM SC_Data.ProductInventory p
WHERE p.productId %INLIST ? AND p.quantity > ?
  AND NOT EXISTS (SELECT 1 FROM SC_Data.BasketRiskLotZone z
                  JOIN SC_Data.BasketRiskZone b ON b.uid = z.zoneId
                  WHERE z.lotId = p.uid)
```
Call it from `Process.ZoneInputs` (not `ZoneInputsFrom`, which tests call with synthetic lists). `OnRequest` runs `ZoneInputs` before the reset and any step and returns the error, so the Service keeps the hour and no state or issue changes: exactly D-30. The message should say to run `scripts/setup_zones.sh`. The check is global (any soft lot with stock), for the API too.

**WR-01.** Recommended design:
- `Process.OnRequest` returns a new response class (`Extends Ens.Response`, property `Pending`). Set `Pending=1` when any zone's `Step` fails, the Operation call fails or `MarkApplied` fails.
- `Process.Step`: when `hour = state.LastHour` and `Rule.Action(state.AppliedLevel,state.Level)'=""`, rebuild the request from the saved state (`Level`, `LastRh`, `Hour`, `Since`, `asOf`, `PeakRh`, `PeakHour`, `CriticalEpisodes`) without touching counters or saving. An **earlier** hour still sends nothing. For a close the saved `Since` is already empty; the close path does not use it.
- `Service`: property `Pending`, reset in `OnInit`. When `ReplayIndex` returns 0 and `Pending` and `Cursor>0`, resend the hour at `Cursor-1` (Reset 0), do not advance the cursor, take `Pending` from the answer; only declare `ReplayDone` when not pending. A send timeout leaves `Pending` set. A refused `ReplayUntil` (WR-02, open) still behaves as today because nothing was ever pending.
- Do not instead make `OnRequest` return an error on a failed apply: that would stall every hour, change the Phase 2 "next hour retries" behaviour and resend the reset on the first hour.
- Tests: `TestRepeatedHourIgnored` (`PipelineTest.cls:249-266`) repeats hour 01 without `MarkApplied` and expects nothing; add `MarkApplied` before the repeat, and add a test that without it the same action is re-emitted with unchanged counters. Service end-of-replay: a probe like `ServiceProbe` (override `SendRequestSync`, answer pending then not pending, start with `Cursor` at the last index, 161, for the default stop). Process flag: a probe overriding `ZoneInputs` (returns only `TESTZONE`) and `SendRequestSync` (answers not Ok), so no real zone state is touched.

**WR-05.** In `Exposure.ExposedLots` and `Impact.Baskets` replace the five `?`/`$piece` with `productId %INLIST ?` bound to `$listfromstring(##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS)`. `%INLIST` matched upper and lower case lists equally (16 rows) [VERIFIED: live probe]. Keep the Parameter line unchanged: `zone_oracle.read_soft_items` parses it by regex. `ImpactTest.TestDockChainMatchesKey` is the regression check.

Update `03-REVIEW-DISPOSITION.md` (frontmatter and table) to `fixed` for the three, as each lands.

### Anti-Patterns to Avoid
- **Reading `ZoneState` for holds:** contradicts D-07.
- **Rules in `BasketRisk.API.Lots`:** violates LOT-04; the route method should be a few lines.
- **Swallowing a query error into an empty result:** an empty hold list means "everything good". Every read returns a status.
- **Closing or deleting real `BasketRisk-humidity-` issues to get state B.**
- **A `?today=` or prefix URL parameter for testing:** excluded by D-04.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Authentication | Header parsing, tokens | Web application with password authentication | D-21; the gateway answers 401 before our code |
| URL routing, 405 | Manual path split | `XData UrlMap` | `%CSP.REST` already answers 404 for no route and 405 with `Allow` for a wrong verb |
| JSON | String concatenation | `%DynamicObject` with typed `%Set`, `%ToJSON()` | Escaping; numbers and `null` stay typed |
| Soft list | A second copy | `Exposure.#SOFTPRODUCTS` | Single source |
| Zone of a lot | Recomputing the overflow rule | `SC_Data.BasketRiskLotZone` | Computed once by `LotZone.Build` |
| Date validity | Regex only | `Weather.ValidToday` | Rejects impossible dates |
| Effective setting value | Reading the item settings list | `GetModifiedSetting` | Covers defaults |
| Test issues | Direct `INSERT` into `SC_Data.Issue` | `Operation.Apply` with a test prefix | Real SCO path, existing cleanup |

## Runtime State Inventory

Not a rename phase. Runtime state this phase adds or disturbs: one new web application in `%SYS` (created by setup, must be rerun on a fresh `external/dur`); one new production setting; running humidity hosts that need a restart to take the new code.

## Common Pitfalls

### Pitfall 1: Case and trailing spaces
**What goes wrong:** `item=part001` returns PART001 lots, but `soft[(","_item_",")` is false, so a held lot has no `zoneIssue` (and counts as good).
**How to avoid:** Pattern 5. Test `part001` and `PART001%20` against the same expected hold.

### Pitfall 2: Over-long input makes SQL fail
**What goes wrong:** a 5000-character value gives `SQLCODE -400 ... <SUBSCRIPT>` from the index lookup (200 characters is fine) [VERIFIED: live probe].
**How to avoid:** bound the length before querying; apply it to `item` and the basket id.

### Pitfall 3: Default `%CSP.REST` error output
**What goes wrong:** an unhandled error goes to `Http500`, which renders the status text (class names, SQL) to the client; the default 404 for an unknown route and 405 have no body [VERIFIED: method sources].
**How to avoid:** `try/catch` in each route, reply `{error, message}` with a generic message for 500. Logging inside the catch must not itself be able to fail the reply. 503 has no `%CSP.REST` parameter: set `%response.Status="503 Service Unavailable"`. Unknown routes and other verbs may keep the defaults (discretion).

### Pitfall 4: Loading the fixes disturbs the demo board
**What goes wrong:** the running Service does not hot-load a recompile (Phase 3 note), and class-method code may be picked up mid-run. A restart restarts the replay, and its first sample deletes the humidity issues; at `CallInterval` 30 the rebuild takes about 81 minutes.
**How to avoid:** compile while the replay is complete (it is now), ask the author (checkpoint), restart all three hosts, run with a low `CallInterval` (1 or 2: about 3 to 6 minutes), run `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait ...`, then run the state A checks. The Service is currently at `CallInterval` 2 (STATE.md; confirmed by `Status()`). Setting it back to 30 restarts the replay again, so decide that once (Open Question 4). `MissingReadingTest` and the full suite run only after "replay complete".

### Pitfall 5: Independent SQL drops zero rows
**What goes wrong:** a `GROUP BY` of good stock returns no row for a component with none (PROD008 under state A returns only PART008, PART015, PART016) [VERIFIED: live probe].
**How to avoid:** the comparison starts from the BOM components and treats a missing row as 0.

### Pitfall 6: Fail-open on read errors
**What goes wrong:** `%Execute` that fails yields no rows; "no open issue" or "no lot" looks like a valid answer.
**How to avoid:** check the `%Prepare` status and `rs.%SQLCODE<0` after each loop. `%Prepare` checks SQL privileges by default [VERIFIED: class description], so a Phase 6 user without SELECT must get an error response.

### Pitfall 7: Hold semantics after Sam closes an issue
The Process does not reopen an issue until the zone's level changes, so after a manual close the lots stay good even if the zone is still humid (after "replay complete", for good). This is D-07 as decided; state it in the README so a judge does not read it as a bug. Closing a demo issue by hand also breaks state A until the replay is rerun.

### Pitfall 8: JSON typing
Use `%Set(key,value,"number")`, `%Set("lot","","null")`, `"boolean"` where needed; SQL values otherwise serialize as strings. Compare parsed JSON, not text.

### Pitfall 9: `iris.sh` line mode and `%SYS`
One command per line; no multi-line blocks. In setup code use `new $namespace` before switching to `%SYS` (pattern `Setup.SSL.Ensure`) and gather values into locals first.

### Pitfall 10: Day-21 and "expiring" boundary
Three lots expire exactly on day 21 and are good (PART004, PART007, PART011). A `<=` in code, oracle or independent SQL changes cases 2 and others. No lot sits on day 0, -1 or 20 in the data, so test those boundaries with the pure classification method.

## Code Examples

Skeletons; new names are proposals, existing values are quoted in Pattern 4 and Pattern 7.

### Classification
```objectscript
ClassMethod Reason(expires As %String, today As %String, windowDays As %Integer, Output days As %Integer) As %String
{
    set days=$zdateh($extract(expires,1,10),3)-$zdateh(today,3)
    quit $select(days<0:"expired",days<windowDays:"expiringSoon",1:"")
}
```

### Lots of an item
```sql
SELECT p.uid, p.quantity, p.expirationDate, z.zoneId
FROM SC_Data.ProductInventory p
LEFT OUTER JOIN SC_Data.BasketRiskLotZone z ON z.lotId = p.uid
WHERE p.productId = ? AND p.quantity > ?
ORDER BY p.expirationDate, p.uid
```
Product name: `SC_Data.Product.name` by `uid`. Column names verified in `INFORMATION_SCHEMA.COLUMNS`.

### Independent good stock for the check script (verified to run)
```sql
SELECT b.itemId, SUM(p.quantity)
FROM SC_Data.BOM b JOIN SC_Data.ProductInventory p ON p.productId = b.itemId
WHERE b.productId = ? AND p.quantity > ? AND p.expirationDate >= ?
  AND NOT (p.productId %INLIST ? AND EXISTS (
        SELECT 1 FROM SC_Data.BasketRiskLotZone z JOIN SC_Data.Issue i ON i.uid = (? || z.zoneId)
        WHERE z.lotId = p.uid AND (i.status IS NULL OR i.status <> ?)))
GROUP BY b.itemId ORDER BY b.itemId
```

### REST class shape
```objectscript
Class BasketRisk.API.Lots Extends %CSP.REST
{
Parameter CONTENTTYPE = "application/json";
Parameter CHARSET = "utf-8";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/lots/next" Method="GET" Call="Next"/>
  <Route Url="/baskets/:id/packable" Method="GET" Call="Packable"/>
</Routes>
}

ClassMethod Next() As %Status
{
    do ..NextReply($get(%request.Data("item",1)),.status,.body)
    quit ..Send(status,body)
}

/// Sets the HTTP status and writes the body.
ClassMethod Send(status As %String, body As %DynamicObject) As %Status
{
    set %response.Status=status
    do body.%ToJSON()
    quit $$$OK
}
}
```
`NextReply` / `PackableReply` do the try/catch and kind-to-status mapping without any device output, so `%UnitTest` can call them directly. The live HTTP path is tested by `check_lots.sh` with `curl`; do not capture CSP output inside unit tests.

### Web application
```objectscript
ClassMethod Ensure() As %Status
{
    new $namespace
    set name="/api/SC/basketrisk/v1"
    set props("NameSpace")="SC"
    set props("DispatchClass")="BasketRisk.API.Lots"
    set props("AutheEnabled")=32,props("Enabled")=1,props("Type")=2
    set props("CookiePath")=name_"/"
    set props("MatchRoles")="SC_SC_API_RO:SC_SC_Dictionary_Select"
    set $namespace="%SYS"
    if '##class(Security.Applications).Exists(name) quit ##class(Security.Applications).Create(name,.props)
    // present: Get, compare, error on mismatch
    ...
}
```

### Proposed JSON layout (discretion; the oracle fixes it)
```json
{"item":"PART004","today":"2026-12-11","expiryWindowDays":21,
 "lot":{"uid":"...","item":"PART004","name":"...","quantity":70,"expirationDate":"2027-01-01 11:05:00",
        "daysToExpiry":21,"zone":"STORAGE","zoneIssue":{"zone":"STORAGE","level":"alert"}},
 "reason":null,
 "skipped":[{"uid":"...","quantity":320,"expirationDate":"2026-11-30 13:01:00","daysToExpiry":-11,"zone":"...","reason":"expired"}]}
```
`packable`: `basket, name, today, expiryWindowDays, packable, packableIncludingHeld, limitingComponents, summary, components[{item, name, quantityPerBasket, goodStock, maxBaskets, usedLots[{uid, quantityTaken, expirationDate, zone}], excludedLots[{uid, quantity, expirationDate, zone, reason, zoneIssue}]}], heldLots[{uid, item, quantity, expirationDate, zone, level}]`. `zoneIssue` is `null` unless the reason is `humidityIssue`.

## Probe Results (sanity only, not the answer key)

Computed in scratch from a raw read-only dump on 2026-12-03 [VERIFIED: live probe]:

- next: PART001 `179458b8` STORAGE (399 days, nothing skipped); PART002 `1c9129bd` 2027-01-02 PICKING (3 skipped); PART004 `d205327a` 2027-01-01 STORAGE 70 units (4 skipped: 1 expired, 3 expiringSoon); PART016 `19c886cf` 2027-01-25 STORAGE (3 skipped).
- packable without issues: 303, 35, 126, 70, 1270, 980, 35, 95 for PROD001 to PROD008.
- packable with the board: 0, 0, 126, 0, 1270, 980, 0, 0; including held: 303, 35, 126, 70, 1270, 980, 35, 95.
- Several baskets have ties under state A (PROD001: PART003, PART004, PART006), so `limitingComponents` order matters.

## State of the Art

No change relevant to this phase. `%CSP.REST` with a hand-written `UrlMap` is what the SCO dispatch classes in this image use.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Any issue status other than `closed` (workflow values, empty) should hold the lots | Pattern 4 | Lots held or released against the author's intent |
| A2 | `usedLots` are the lots consumed to assemble `packable` baskets (empty when 0) | Pattern 3 | Key and response differ from what the author expects |
| A3 | "Known item" = BOM component with a product record; with no lot at all it would answer 200 `lot: null` | Pattern 5 | Only affects data that does not exist today |
| A4 | A length bound such as 128 is acceptable for ids | Pattern 5 | None on this data |
| A5 | `MatchRoles` as proposed is enough for the Phase 6 read-only user (privileges checked per role, not run end to end; reading the production configuration with `%DB_SC:R` not exercised) | Pattern 6 | Phase 6 needs an extra grant |
| A6 | The web gateway serves a newly created application without a restart | Pattern 6 | Setup needs one more step; the first `curl` will show it |
| A7 | Adding `ExpiryWindowDays` to the production by `Install()` restarts the Service (same as other settings) | Pattern 7 | Timing of the restart checkpoint |
| A8 | The three-host restart (disable, enable) is the right way to load the new Process and Service code | Pitfall 4 | A second restart and replay |

## Open Questions (RESOLVED)

1. **Which issue statuses count as open?** (RESOLVED: author decision D-35, 2026-12-03: every status other than `closed` holds, including the `workflow*` values and an empty status)
   - Known: six values plus empty; only `open` and `closed` were ever observed.
   - Recommendation: everything except `closed` holds. Ask the author in a checkpoint; it is a business reading of D-07.
2. **What is "used lot" when `packable` is 0 or below a component's maximum?** (RESOLVED: author decision D-36, 2026-12-03: `usedLots` lists only the FEFO lots consumed for the `packable` baskets and is empty when `packable` is 0)
   - Recommendation: lots consumed for `packable` baskets; `maxBaskets` and `goodStock` already show the rest. Confirm before the key is committed.
3. **"Not a component with a product record/lot" (D-19):** record, lot or both? No dataset row distinguishes them. Recommend A3 and record it in the plan. (RESOLVED: author decision D-37, 2026-12-03: a known item is a BOM component with a `Product` record; with no lot it answers 200 with `lot: null`, anything else is 404)
4. **`CallInterval` after the restart:** the Service is at 2 (was 30). Restoring 30 restarts the replay (about 81 minutes). Ask once, in the restart checkpoint. (RESOLVED: decided by the author at the 04-03 Task 2 `checkpoint:decision`; the planner does not choose it, and 04-03 Task 3 and 04-07 Task 2 apply the recorded `CALL_INTERVAL_AFTER` value)

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| `sco-ce-setup-sco-1` | compile, tests, API | yes (healthy) | IRIS 2026.1 Build 234U | - |
| `webgateway` | REST on host port 52773 | yes (healthy) | 2026.1 | - |
| `sco-ce-setup-weather-mock-1` | replay, WR-01 tests | yes | python:3.12-alpine | - |
| SCO Workbench (port 3000) | manual look only | yes | - | not required |
| Host `python3` | oracle, check | yes | 3.14.4 | - |
| `curl`, `docker`, `flock` | scripts | yes | - | - |

**Missing dependencies:** none.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | `%UnitTest` (IRIS) for classes; stdlib `unittest` for host scripts |
| Config file | none; `scripts/run_tests.sh` sets `^UnitTestRoot` and copies `data/` to `/tmp/basketrisk-data/` |
| Quick run command | `bash scripts/compile.sh && bash scripts/run_tests.sh LotRuleTest LotServiceTest LotApiTest` |
| Full suite command | `bash scripts/compile.sh && bash scripts/run_tests.sh && for t in scripts/test_*.py; do python3 -I "$t" || exit 1; done && bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 && bash scripts/check_lots.sh` |
| Estimated runtime | about 2 to 3 minutes with the replay complete |

Baseline: 03-08-SUMMARY reports 11 classes and 108 methods passing; the repo now has 12 test classes and 109 `Method Test` lines (`MissingReadingTest` came later). The full suite was not run during research.

### Phase Requirements to Test Map
| Req | Behavior | Type | Automated Command | File Exists? |
|-----|----------|------|-------------------|--------------|
| LOT-01 | boundaries days -1, 0, 20, 21; FEFO with uid tie | unit (pure) | `bash scripts/run_tests.sh LotRuleTest` | no, Wave 0 |
| LOT-01 | cases 1 to 5 against the key; zero-quantity lots omitted | unit + SQL | `bash scripts/run_tests.sh LotServiceTest` | no |
| LOT-02 | cases 8 to 12; used lot quantities add up to `packable * quantityPerBasket`; `summary` | unit | `bash scripts/run_tests.sh LotServiceTest` | no |
| LOT-03 | hold by test issue; closed test issue releases; non-soft not held; missing link is the 503 kind; unreadable or invalid input never "good" | unit | `bash scripts/run_tests.sh LotServiceTest` | no |
| LOT-04 | SQL-character text, lower case, trailing space, over-long id; 400/404/503 mapping; UrlMap has only GET routes | unit | `bash scripts/run_tests.sh LotApiTest` | no |
| LOT-04 | web application setup runs twice with one application and password-only auth | unit | `bash scripts/run_tests.sh LotApiTest` | no |
| LOT-01/02 | service equals REST equals key (state A), 401 without credentials | smoke/e2e | `bash scripts/check_lots.sh` | no |
| EVAL-02 | oracle rules on synthetic dumps | host unit | `python3 -I scripts/test_lot_oracle.py` | no |
| EVAL-02 | committed key equals a fresh dump; independent SQL | check | `bash scripts/check_lots.sh` | no |
| WR-03 | missing link fails `ZoneInputs`; no state or issue change | unit (tx rollback) | `bash scripts/run_tests.sh ZoneTest MissingReadingTest` | extend |
| WR-01 | repeated hour re-emits only unapplied; Service resends the last hour until applied | unit with probes | `bash scripts/run_tests.sh PipelineTest ServiceTest` | adjust and extend |
| WR-05 | chain still equals the zone key | unit | `bash scripts/run_tests.sh ImpactTest LotZoneTest` | yes |
| WR-01/03 | replay on the restarted production still equals the humidity key | e2e | `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900` | yes |

### Sampling Rate
- **Per task commit:** compile plus the touched test classes.
- **Per wave merge:** all `%UnitTest` classes and host tests (only while the replay is complete).
- **Phase gate:** full suite green, `CHECK-HUMIDITY-OK`, `CHECK-LOTS-OK` before `/gsd-verify-work`.

### Wave 0 Gaps
- [ ] `scripts/lot_oracle.py`, `scripts/test_lot_oracle.py`, `data/lot-expected.json` (after the three fixes, before lot code)
- [ ] `src/BasketRisk/Test/LotRuleTest.cls`, `LotServiceTest.cls`, `LotApiTest.cls`
- [ ] `src/BasketRisk/TestSupport/` probes for WR-01
- [ ] `scripts/check_lots.sh`

Suggested order: (1) WR-03, WR-01, WR-05 with tests; author checkpoint to restart hosts and rebuild the board. (2) Author confirms Open Questions 1 to 3; oracle and key committed alone. (3) Tracer: setup class, `/lots/next` end to end. (4) `packable` with held count and `summary`. (5) `check_lots.sh`, README "Lot API" (3 or 4 curl commands with real output, setup, "numbers do not add up", manual-close note), `openapi.json` (cuttable per D-34), review disposition.

## Security Domain

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | yes | Web application `AutheEnabled=32` (password); no unauthenticated bit |
| V3 Session Management | limited | Stateless (`UseSession=0` default), as the SCO APIs |
| V4 Access Control | yes | Namespace database READ (`AccessCheck`) plus SQL SELECT; conditional `MatchRoles` only; GET routes only |
| V5 Input Validation | yes | Required, bounded length, resolved against stored ids; bound SQL |
| V6 Cryptography | no | None introduced. HTTP on localhost; TLS for the public demo is Phase 6 |
| V7 Error Handling | yes | Generic 500 message, no status text to the client; fail loud, never "good stock" |

### Known Threat Patterns

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| SQL injection through `item` or `{id}` | Tampering | `?` binding; case 6 (`PART001' OR '1'='1` matches 0 rows, verified) |
| Over-long input causing errors | Denial of Service | Length bound before SQL |
| Internal details in error bodies | Information Disclosure | try/catch, fixed messages |
| Anonymous access | Spoofing | Password-only application; check 401 |
| Over-granting through the application | Elevation of Privilege | No unconditional `MatchRoles`, no `%All`, no new user |
| Stock reported good when state is unknown | Tampering / Repudiation | 503 link check, error on any failed read |
| Default `superuser`/`SYS` in examples | Spoofing | Documented dev default only; Phase 6 replaces it for the demo |
| Check script or test altering the demo board | Tampering | Test uid prefix, transaction rollback, author checkpoint for restarts |

## Sources

### Primary (HIGH confidence)
- Repo files read this session: `Humidity/Exposure.cls`, `Impact.cls`, `Process.cls`, `Service.cls`, `Rule.cls`, `ZoneState.cls`, `Weather.cls` (lines 120-239), `Issue/Api.cls`, `Issue/Operation.cls`, `Setup/Production.cls`, `LotZone.cls`, `SSL.cls`, `Test/ImpactTest.cls`, `PipelineTest.cls`, `MissingReadingTest.cls`, `TestSupport/ServiceProbe.cls`, `scripts/zone_oracle.py`, `run_tests.sh`, `compile.sh`, `iris.sh`, `setup_zones.sh`, `03-REVIEW.md`, `SPK-02-lots-bom.md`, `SPK-01-issue-fields.md` (lines 10-41)
- Read-only probes of `sco-ce-setup-sco-1`: `%CSP.REST` method sources, `Security.Applications` and roles, SQL privileges, table columns, collation, `%INLIST`, long input, production status and report, `GetModifiedSetting`, lot dump; `curl` of existing REST apps (401 without or with wrong credentials)

### Secondary (MEDIUM confidence)
- None

### Tertiary (LOW confidence)
- Web search on `%CSP.REST` setup and dynamic SQL privileges: [community article](https://community.intersystems.com/node/583105), [isc-rest sample](https://github.com/intersystems/isc-rest/blob/master/docs/sample-phonebook.md), [community node 551886](https://community.intersystems.com/node/551886). The points used were confirmed in the container instead. The official docs page fetch returned only navigation.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH, no new dependency; verified in the container
- Architecture: HIGH for rules and data; MEDIUM for the web application grants (not yet created) and the WR-01 design (not yet run)
- Pitfalls: HIGH, most reproduced by probe

**Research date:** 2026-12-03
**Valid until:** 2026-12-13 (end of the phase window); probe numbers depend on the loaded data and the demo board
