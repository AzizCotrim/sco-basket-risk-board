# Roadmap: Basket Risk Board

## Overview

Basket Risk Board turns Sam's three problems (late suppliers, expiring stock, humidity ruining soft products) into one question: which gift baskets and which open store orders are at risk this week. The journey follows the author's plan in `docs/contest-brief.md` (section 4): first learn the SCO APIs by spiking them (Phase 1), then build the humidity pipeline that opens one SCO issue per warehouse zone (Phase 2), give those issues a synthetic zone dataset and the lots → baskets → orders impact list (Phase 3), expose the lot API (Phase 4), put the four KPIs on a Monday briefing page (Phase 5), and finally package everything for judges: evaluation with answer key, clean-clone install, IPM package, README, Open Exchange submission and the mandatory online demo (Phase 6). The official bonuses target all 29 points; the ones that are not phase work are listed under "Bonus Tasks".

**Key dates (ET):**

| Date | Milestone |
|------|-----------|
| 2026-12-07 | Coding starts |
| 2026-12-13 | MVP end-to-end |
| 2026-12-14 | Feature freeze |
| 2026-12-18 | Internal delivery (publish on Open Exchange and submit) |
| 2026-12-19 | Demo video |
| 2026-12-20 23:59 | Last commit (voting 12-21 to 12-27: article and video can still be added, code cannot) |

"Today" in the app is fixed at 2026-12-11 (the dataset is a Friday snapshot) and configurable.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [x] **Phase 1: SCO Spike** - Create, update and close an SCO issue and read lots and BOM from code; dataset loads with no column loss (12-02 to 12-03) (completed 2026-11-30)
- [x] **Phase 2: Humidity Pipeline** - Service → Process → Operation in replay mode, one SCO issue per zone, alert to critical (discuss 12-04 to 12-06, build 12-07 to 12-08) (completed 2026-12-02)
- [x] **Phase 3: Zones and Impact** - Own zone and sensor dataset, lot → zone link, issue lists lots → baskets → open orders (12-09 to 12-10) (completed 2026-12-03)
- [x] **Phase 4: Lot API** - `/lots/next` and `/baskets/{id}/packable` with the answer key for 10 lot queries (12-11 to 12-13) (completed 2026-12-05)
- [x] **Phase 5: Monday Briefing** - `web/index.html` with 4 KPIs, cube + SCO KPI, each KPI pointing to affected baskets, plus the Power BI report (12-12 to 12-13) (completed 2026-12-07)
- [ ] **Phase 6: Packaging and Demo** - Clean-clone install, IPM package, local demo mode, humidity evaluation, README with Bonus Table, Open Exchange submission, online demo (12-14 to 12-18)
- [ ] **Phase 7: Community Idea DPI-I-767 API docs**

## Phase Details

### Phase 1: SCO Spike
**Goal:** As the developer, I want to drive SCO issues, lots and BOM from ObjectScript, so that later phases build on verified SCO APIs.
**Mode:** mvp
**Window (ET)**: 2026-12-02 to 2026-12-03
**Depends on**: Nothing (first phase)
**Requirements**: SPK-01, SPK-02, SPK-03
**Success Criteria** (what must be TRUE):
  1. One ObjectScript call creates an SCO issue, a second call updates it and a third closes it, each change visible in SCO, and the issue fields used are written down for Phase 2 to design from
  2. From ObjectScript the developer can list lots from `SC_Data.ProductInventory` and components from `SC_Data.BOM`, and the counts match the CSVs
  3. After loading the remapped dataset, every `SC_Data` table has the same row count as its CSV and no column was silently dropped (remap checked against the real schema)
**Plans**: 5/5 plans complete in 3 waves

Plans:
**Wave 1**
- [x] 01-01-PLAN.md — Tracer: ObjectScript creates, SCO and Workbench show, and deletes an SCO issue; then the full lifecycle (update, sync, close by two routes, reopen, delete, cube) (wave 1)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 01-02-PLAN.md — Issue field acceptance, severity/urgency bands, payload size and format (D-03), 21-column field table (D-04), cleanup to 0 rows (wave 2)
- [x] 01-03-PLAN.md — Lots and BOM read from ObjectScript with counts against the CSVs, D-11 integrity report, Embedded Python probe (D-10) (wave 2)
- [x] 01-04-PLAN.md — Dataset verifier (CSV vs remapped vs live schema and counts), drops list, HEADER_MAP fix loop (wave 2)

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 01-05-PLAN.md — Load from build/sco-data through a Workbench override, wipe only if the map changed (D-08), phase handoff and open questions (wave 3)
**Notes**:
  - Read the Workbench skills listed in `CLAUDE.md` (kpi, data-model, manage-production, data-integration) before touching SCO APIs; if still unknown, ask instead of inventing.
  - Whether coding before 2026-12-07 is allowed is an open contest question (no answer as of 2026-11-30). Until the author decides, keep spike output as notes under `.planning/` rather than committed `src/` code.
  - How the clean-clone bootstrap is run (password expiry fix, `external/` permission, dataset remap) is pending the author's community question; SPK-03 only verifies the remap against the real schema, it does not decide the bootstrap.

### Phase 2: Humidity Pipeline
**Goal:** As Sam, I want one SCO issue per warehouse zone that turns critical when humidity stays high, so that I see problem zones early.
**Mode:** mvp
**Window (ET)**: discuss 2026-12-04 to 2026-12-06, build 2026-12-07 to 2026-12-08
**Depends on**: Phase 1
**Requirements**: HUM-01, HUM-02, HUM-03, HUM-04, HUM-05, ISS-01, ISS-02, ISS-04
**Success Criteria** (what must be TRUE):
  1. With no environment variable set, the production reads the recorded hourly weather (Open-Meteo history, 2026-11-20 to 2026-12-11) and flags a zone as alert when its estimated RH is at or above 50% for 2 consecutive hours and as critical at or above 60% (the 2-hour duration is adjustable)
  2. Setting the environment variable makes the service read the live Open-Meteo forecast instead, with no API key, and unsetting it returns to replay
  3. The estimated in-zone RH is computed by `BasketRisk.Humidity.Risk` in Embedded Python from outside dew point, zone temperature and zone draft factor, and identical inputs always give the same value
  4. An at-risk zone has exactly one SCO issue: its severity rises from alert to critical in that same issue (never a second issue for the zone), and it closes when the zone normalises
  5. "Today" defaults to 2026-12-11 and can be changed by configuration, and the pipeline evaluates the weather relative to it
**Plans**: 11/11 plans complete (8 in 4 waves, plus 3 gap-closure plans: 02-09 and 02-10 for UAT gap G-02-2, 02-11 for G-02-3)

Plans:
**Wave 1**
- [x] 02-01-PLAN.md — Tracer: record the replay once (2025 replayed as 2026), serve it from weather-mock on the SCO network, read it from the SCO container; host unittest (wave 1)
- [x] 02-02-PLAN.md — Tracer: Embedded Python RH index compiled through LoadDir (D-26) with the provisional zone lookup; answer-key unit tests; IRIS compile/test scripts (wave 1)
- [x] 02-03-PLAN.md — Severity direction check in the Workbench (D-01); author decision on the grace level and the impacted lot; 02-NOTES.md (wave 1, checkpoint)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 02-04-PLAN.md — Event rule (alert/critical/close) with an independent oracle answer key committed before the rule runs (wave 2)
- [x] 02-05-PLAN.md — Issue Operation: one SCO issue per zone that opens, rises, lowers, closes with read-back, reopens, and a fenced reset (wave 2)
- [x] 02-06-PLAN.md — Weather reader in IRIS: replay/live base URL, coordinates from SC_Data.Location, Today cut, validation, verified TLS (wave 2)

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 02-07-PLAN.md — Service, Process, ZoneState and idempotent installer; offline end-to-end chain; three hosts added disabled (wave 3)

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 02-08-PLAN.md — check script and README section; author approves enabling; replays to 2026-11-26 and 2026-12-11 match the answer key; live switch and back (wave 4, checkpoint)

**Gap closure G-02-2** *(critical episodes stay visible: peak RH, its hour and a critical episode counter on the zone's one issue)*
- [x] 02-09-PLAN.md — answer key extended by the oracle first, Rule.Track, ZoneState/Request/Process/Operation write peak and count on open, raise, lower and close (gap wave 1)
- [x] 02-10-PLAN.md — Report and check_humidity.sh compare the new values; author approves host restart and fast replays; both Todays verified; Workbench look (gap wave 3, after 02-09 and 02-11, checkpoint)

**Gap closure G-02-3** *(production deadlock seen 2026-12-02: the Service waited forever on the Process after the Apply retry loop stopped it)*
- [x] 02-11-PLAN.md — Service and Process sync calls with a 30 s timeout (no answer keeps the hour, the action stays unapplied); Apply makes one 120 s update and reports instead of retrying; Enable and SetSettings each end in that one Apply; Status shows a job line per BasketRisk host (gap wave 2, after 02-09)
**Notes**:
  - Decisions to carry into this phase's discuss (from the brief, section 5): 1 (humidity rule), 4 (issue design), 5 (weather source), 6 ("today"). Decision 2 (soft-product list) is already fixed in the brief and is applied in Phase 3.
  - Pending from the author: the "time below the limit" that closes an issue (ISS-04). Never invent it.
  - First task: confirm Embedded Python runs inside the SCO CE image with a one-line call. If it does not, the fallback (index in ObjectScript) is the author's decision.
  - Input dependency: the index needs zone temperature and draft factor, but the zone decision (brief decision 3) is scheduled for Phase 3's discuss on 12-09, after this phase's build on 12-07 to 12-08. The author must supply provisional zone values (and the temperature source) at this phase's discuss, or pull decision 3 forward. Read zone inputs through one lookup so Phase 3 can back it with the real zone dataset.

### Phase 3: Zones and Impact
**Goal:** As Sam, I want each humidity issue to list exposed lots, the baskets using them and the open orders hit, so that I know what is at risk.
**Mode:** mvp
**Window (ET)**: 2026-12-09 to 2026-12-10
**Depends on**: Phase 2
**Requirements**: ZONE-01, ZONE-02, ZONE-03, ZONE-04, ISS-03
**Success Criteria** (what must be TRUE):
  1. `data/zones.csv` defines 3 to 4 zones with a draft factor, and the same zones exist as a custom object in the SCO data model
  2. Running the generator in `scripts/` produces `data/sensor-readings.csv`, and the readings are loaded and available to the pipeline
  3. Every lot is linked to a zone, the December-peak overflow of soft items sits in the dock (the most exposed zone), and that rule is documented
  4. Humidity applies only to PART001, PART003, PART004, PART005 and PART006: a zone issue lists only lots of those items as exposed
  5. An open zone issue shows exposed soft-product lots → the baskets that depend on them (via BOM) → the affected open sales orders
**Plans**: 8/8 plans complete in 5 waves

Plans:
**Wave 1**
- [x] 03-01-PLAN.md — Tracer: zone and item data files, deterministic sensor generator, warmest-hour preview; author decides the cycle hour, the custom object definitions and the item table (wave 1, checkpoint)
- [x] 03-02-PLAN.md — Tracer: ReplayUntil setting stops the weather replay at an hour while Today keeps the business date (wave 1)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 03-03-PLAN.md — Tracer: create the three approved BasketRisk custom objects by script and load zones and readings idempotently; zone row accepted as impacted object (wave 2)
- [x] 03-04-PLAN.md — Tracer: zone and impact answer key from a raw SQL dump; humidity key regenerated on hourly temperatures with (today, until) runs; check_humidity --until (wave 2)

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 03-05-PLAN.md — Tracer: lot to zone link with the overflow rule, exposed soft lots, Impact.Chain proven against the key and independent SQL; README "Zones and impact" (wave 3)
- [x] 03-06-PLAN.md — Tracer: Zones backed by BasketRiskZone with hourly TempAt, fail-loud ZoneInputs preflight, Phase 2 tests re-run on the regenerated key (wave 3)

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 03-07-PLAN.md — Tracer: issue headline and budgeted issueData from the chain, zone fallback object, OrderWindowDays setting, close with long data, per-zone exposed lot (wave 4)

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 03-08-PLAN.md — Tracer: Report and check with the impact fields, README for judges; author picks the ReplayUntil default and approves the run; both replays verified on the running production (wave 5, checkpoint)
**Notes**:
  - Pending from the author (brief decision 3): number of zones, draft factors, zone temperatures and the overflow rule details. Never invent them.
  - All new data is synthetic and must be declared as such in the README (PKG-04).
  - Use the data-model skill (scmodel API is create-only) for the custom zone object.

### Phase 4: Lot API
**Goal:** As Sam, I want to ask which lot to use next and how many baskets I can pack today, so that I ship good stock first.
**Mode:** mvp
**Window (ET)**: 2026-12-11 to 2026-12-13 (overlaps Phase 5)
**Depends on**: Phase 3
**Requirements**: LOT-01, LOT-02, LOT-03, LOT-04, EVAL-02
**Success Criteria** (what must be TRUE):
  1. `GET /lots/next?item=` returns the earliest-expiring lot of the item, skipping expired lots and lots expiring within 21 days
  2. `GET /baskets/{id}/packable` returns the lot used for each component and how many baskets can be assembled today
  3. Expired lots, lots expiring within 21 days and lots in a zone with an open humidity issue are not counted as packable stock
  4. The lot rules answer the same from the ObjectScript service classes and from the REST endpoints, and an `item` value containing SQL characters is treated as data, not SQL (parameterized queries)
  5. About 10 lot queries have their expected result written down before running, and the API results match independent SQL
**Plans**: 33/33 plans complete (7 in 7 waves, plus 26 gap-closure plans: 04-08 for UAT gap G-04-8, 04-09 to 04-13 for G-04-2, 04-14 to 04-19 for G-04-9 and G-04-10, 04-20 to 04-24 for G-04-17, 04-25 to 04-27 for G-04-22 and G-04-23, 04-28 to 04-30 for G-04-32, 04-31 for G-04-38, 04-32 for G-04-43 and G-04-44, 04-33 for G-04-46)

Plans:
**Wave 1**
- [x] 04-01-PLAN.md — Tracer (WR-03): fail-loud zone link preflight in the Process; WR-05 soft list bound with %INLIST (wave 1)

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 04-02-PLAN.md — Tracer (WR-01): an unapplied last hour is retried, the replay is not declared complete while an action is pending (wave 2)

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 04-04-PLAN.md — Tracer: stdlib lot oracle from a raw SQL dump; 13-case answer key committed alone before any lot code (wave 3)

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 04-03-PLAN.md — Tracer: ExpiryWindowDays setting (default 21); author checkpoint to restart the hosts and choose the CallInterval, or not now (production unchanged, deferral recorded); board in state A (wave 4, checkpoint, after 04-04)

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 04-05-PLAN.md — Tracer: GET /lots/next end to end (service classes, %CSP.REST, idempotent web app, 401); errors, holds and key cases 1 to 7 (wave 5)

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 04-06-PLAN.md — Tracer: GET /baskets/{id}/packable end to end; key cases 8 to 13, consumption sums, release on close (wave 6)

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 04-07-PLAN.md — Tracer: check_lots.sh (service, REST, independent SQL against the key); README "Lot API"; docs/openapi.json (wave 7)

**Gap closure G-04-8** *(tests for the Process answering Pending after a failed Step or a failed MarkApplied, D-31)*
- [x] 04-08-PLAN.md — StepErrorProbe and MarkErrorProbe; ReplayRetryTest proves Pending 1 for both failures and the resend that follows (gap wave 1)

**Gap closure G-04-2** *(review WR-01, author option B: both lot answers expose the humidity board state, D-38 to D-40)*
- [x] 04-09-PLAN.md — oracle learns the board rule; answer key regenerated and committed alone; HumidityBoard in openapi.json (gap wave 1)
- [x] 04-10-PLAN.md — BasketRisk.Humidity.BoardState; the Service persists the board state at start, reset, each answer, failed send and replay complete; tests through real Service cycles (gap wave 2, after 04-08)
- [x] 04-11-PLAN.md — author checkpoint, restart of the BasketRisk hosts on the board code, state A and a complete board verified (gap wave 3, checkpoint)
- [x] 04-12-PLAN.md — humidityBoard in /lots/next and /baskets/{id}/packable, summary warning; lot tests and full suite (gap wave 4)
- [x] 04-13-PLAN.md — check_lots.sh compares the board; README rule with the rebuild window and outputs; WR-01 fixed in the disposition (gap wave 5)

**Gap closure G-04-9 and G-04-10** *(review CR-01, author option A: a live board is complete only after ConsecutiveHours answered samples since the start, D-42; WR-03, WR-04, WR-05 fixed; a live cycle test instead of an override; readings D-43; skipped live hour D-44)*
- [x] 04-14-PLAN.md — HoursNeeded on the Process answer, SamplesSinceReset and the new CompleteAfter in the Service; WeatherMode, LiveHour and FetchWeather seams; live Service cycle tests (gap wave 1)
- [x] 04-15-PLAN.md — NotEvaluated answer sends a lost Step hour again (WR-05); owed board saves retried each cycle (WR-04) (gap wave 2, after 04-14)
- [x] 04-16-PLAN.md — both lot answers read the board again after the holds and show complete only when both reads agree (WR-03) (gap wave 1)
- [x] 04-19-PLAN.md — a passed-over live hour restarts the answered-sample count: lost or not-evaluated hour followed by a later one (D-43 (9)), skipped hour (D-44); Service header (IN-08) (gap wave 3, after 04-15)
- [x] 04-17-PLAN.md — author checkpoint, restart of the BasketRisk hosts on the new humidity code, new jobs for the Service and the Process, state A and a complete board verified (gap wave 4, after 04-19, checkpoint)
- [x] 04-18-PLAN.md — full suite, lot and openapi checks on the restarted production; openapi and README board rule; dispositions (gap wave 5, after 04-16 and 04-17)

**Gap closure G-04-17** *(review WR-02, WR-06 and WR-07, author decision D-45: WR-07 option A and one Event Log line per live count restart; planner readings accepted as D-46, WR-02 in the Lot API only with the humidity issue double count recorded as a known limitation)*
- [x] 04-20-PLAN.md — Stock.ItemLots refuses a lot with more than one zone link row; rolled-back tests for a second row in the same zone and in another zone (gap wave 1)
- [x] 04-21-PLAN.md — live mode polls a new clock hour at once, LivePollSeconds spaces only repeated polls of the answered hour; one Event Log warning per live count restart; live tests (gap wave 2, after 04-20: same namespace and working tree)
- [x] 04-22-PLAN.md — an owed answered hour is carried into a newer not-complete board save; live and replay tests (gap wave 3, after 04-21)
- [x] 04-23-PLAN.md — author checkpoint, restart of the BasketRisk hosts on the new Service code or a recorded deferral (gap wave 4, checkpoint)
- [x] 04-24-PLAN.md — full suite and lot checks; README live poll rule, restart warning and link limitation; openapi skipped-hour wording; evidence; WR-02, WR-06, WR-07 dispositions (gap wave 5)

**Gap closure G-04-22 and G-04-23** *(review WR-08 option A, WR-09 and IN-15, and a test instead of an override for the owed board value dropped at a start; author decision D-47)*
- [x] 04-25-PLAN.md — a live clock hour before the last answered one is neither sent nor counted, with a warning and the board saved incomplete (WR-08); poll gate without the redundant condition (WR-09); start test with an owed board value and a mutation run (G-04-23) (gap wave 1)
- [x] 04-26-PLAN.md — author checkpoint, restart of the BasketRisk hosts on the clock fix or a recorded deferral (gap wave 2, checkpoint)
- [x] 04-27-PLAN.md — full suite and lot checks; README clock set back rule; IN-15 wording in README and openapi; evidence; WR-08, WR-09, IN-15 dispositions (gap wave 3)

**Gap closure G-04-32** *(review WR-10 option A: the live clock set back guard compares with the last hour sent, answered or not; author decision D-48, which changes D-47)*
- [x] 04-28-PLAN.md — a live clock hour before the last hour sent, answered or not, is neither sent nor counted, with a warning naming the last sent hour; live test with a lost later send and a clock set back; WR-08 tests on the new term; Service header and LastSentLiveHour comment (gap wave 1)
- [x] 04-29-PLAN.md — author checkpoint, restart of the BasketRisk hosts on the sent hour fix or a recorded deferral (gap wave 2, checkpoint)
- [x] 04-30-PLAN.md — full suite and lot checks; README "A clock set back" bullet on the last sent hour; evidence; WR-10 disposition (gap wave 3)

**Gap closure G-04-38** *(review IN-19, author choice in UAT test 38: correct the one README sentence that compares the last sent hour with `lastHour`, with the review text; no code, setting or openapi change)*
- [x] 04-31-PLAN.md — README "A clock set back" bullet: the last sent hour can differ from `lastHour` (review text, one sentence); IN-19 disposition (gap wave 1)

**Gap closure G-04-43 and G-04-44** *(review WR-12 and IN-21, author choice A in UAT tests 43 and 44: one README sub-bullet for a humidity Service that is not running and one corrected answer key sentence, both in the review's words; no code, setting, restart or openapi change)*
- [x] 04-32-PLAN.md — README Humidity board sub-bullet "A Service that is not running" (WR-12); README Check paragraph dates the answer key as the git history shows (IN-21); WR-12 and IN-21 dispositions (gap wave 1)

**Gap closure G-04-46** *(review WR-13, author choice A in UAT test 46: replace the README sub-bullet "A Service that is not running" with the review text, so a stopped humidity Service can be told in replay as well; no code, setting, restart or openapi change)*
- [x] 04-33-PLAN.md — README sub-bullet "A Service that is not running": `lastHour` in live mode, `BasketRisk.Setup.Production.Status()` in replay (review text, one line); WR-13 disposition (gap wave 1)
**Notes**:
  - Brief decision 7: `packable` counts only good stock; discounting open sales orders is optional (OPT-05, v2).
  - Natural test case from the brief: Candy Canes have 70 units against a minimum of 700, and the Peppermint Lovers Basket uses 2 per basket (cap of 35 on total stock; `packable` counts good stock only, so it can be lower).
  - EVAL-02 sits here because the brief puts the answer key for the lot task in this phase; results are published in the README in Phase 6 (EVAL-03).
  - Business rules live in service classes (`BasketRisk.API.Lots` stays a thin REST layer).

### Phase 5: Monday Briefing
**Goal:** As Sam, I want one Monday briefing page with 4 KPIs that point to affected baskets, so that I see this week's risk at a glance.
**Mode:** mvp
**Window (ET)**: 2026-12-12 to 2026-12-13 (MVP end-to-end on 12-13)
**Depends on**: Phase 3
**Requirements**: BRF-01, BRF-02, BRF-03, BRF-04, BRF-05, BRF-06
**Success Criteria** (what must be TRUE):
  1. Opening `web/index.html` served by IRIS shows 4 KPIs
  2. On-time delivery per supplier (against the committed date) is shown for each supplier, fed by an analytics cube and an SCO KPI
  3. "Promised late" (committed after requested) and "overdue" (committed date passed without delivery) appear as two separate numbers
  4. The share of stock expiring (quantity within 21 days) and the count of open issues are shown
  5. Each KPI points to the baskets it affects, so Sam can see which baskets sit behind each number
  6. An interactive Power BI report connected to the SCO data goes from late suppliers → POs → baskets, so Sam can decide which supplier to chase
**Plans**: 13/13 plans complete in 10 waves

Plans:
**Wave 1**
- [x] 05-01-PLAN.md — Tracer: stdlib briefing oracle from a raw SQL dump; answer key part 1 (cards, supplier table, board, BI rows) committed alone before any briefing code (D-35)
- [x] 05-02-PLAN.md — Tracer: minimal role and /basketrisk web app prove the password dialog (D-47 stop rule); page and /data served; KPI BasketRiskSupplierLate and cube build in an idempotent setup
- [x] 05-03-PLAN.md — Tracer: README Power BI connection steps and the Windows port probe, no checkpoint; the author installs Power BI Desktop and the IRIS ODBC driver and tests the connection in parallel (D-31, D-36), recorded at the D-37 point or by the 05-12 precondition

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 05-04-PLAN.md — Tracer: late POs and on-time cards plus Who to chase from Supply and the SCO KPI engine with every guard, equal to the key
- [x] 05-05-PLAN.md — Answer key part 2: baskets, the five views and the This week sentences, committed alone before the board code

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 05-06-PLAN.md — Tracer: expiring stock and open issues cards, consistent humidity board, banner and both detail panels (four cards done)

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 05-07-PLAN.md — Tracer: scripts/check_briefing.sh four-way check (D-35), OpenAPI routes, README Monday briefing, preview of every UI state

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 05-08-PLAN.md — Tracer: Basket Risk Board with packable, store orders at risk (Impact rule made public) and held units; default and open-issues views

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 05-09-PLAN.md — Tracer: late, expiring and supplier columns and views; cards 1 to 3 filter and order the board; ends at the D-37 decision point (author checkpoint: continue or cut Power BI, This week, row expansion)

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 05-10-PLAN.md — Tracer: row expansion in place (D-25): lots to use, held lots, late POs, suppliers, stores (runs only if the D-37 decision keeps it)

**Wave 8** *(blocked on Wave 7 completion)*
- [x] 05-11-PLAN.md — Tracer: This week, four server sentences (D-24), with its page section, README line and API schema entry, none of which exists before it (runs only if the D-37 decision keeps it)

**Wave 9** *(blocked on Wave 8 completion)*
- [x] 05-12-PLAN.md — Tracer: four versioned BasketRisk_BI views with the page's rules and item and basket names, equal to the key (precondition: D-37 keeps Power BI and the connection is proven, D-31)

**Wave 10** *(blocked on Wave 9 completion)*
- [x] 05-13-PLAN.md — Tracer: author builds the one-page Power BI report, exports a .pbit without data, screenshots (checkpoint, cut first per D-37)

**UI hint**: yes
**Notes**:
  - KPI definitions are brief decision 8 and are not changed here: "promised late", "overdue", expiring = quantity within 21 days, supplier on time = against committed date.
  - Read the cube and kpi Workbench skills before planning.
  - Power BI is the external BI tool of the BI Visualization bonus (3 points); SCO has a connection guide (docs KEY=APOWER). `web/index.html` does not count for it. If it threatens the MVP, it is cut first.
  - Can run in parallel with Phase 4 (both need only Phase 3); the MVP end-to-end checkpoint is 12-13, feature freeze 12-14.

### Phase 6: Packaging and Demo
**Goal:** As a judge, I want to run the app from a clean clone and read the evidence, so that I can score it and try the online demo.
**Mode:** mvp
**Window (ET)**: 2026-12-14 to 2026-12-18 (submitted by 12-18, video 12-19, last commit 12-20 23:59)
**Depends on**: Phase 4, Phase 5
**Requirements**: EVAL-01, EVAL-03, PKG-01, PKG-02, PKG-03, PKG-04, PKG-05, PKG-06, DEMO-01, DEMO-02
**Success Criteria** (what must be TRUE):
  1. From a clean clone on a new container, `docker compose up` brings the app to a working state in at most 3 commands with no API key (CrunchCo dataset downloaded from the template's GitHub at a pinned commit, remapped and loaded, with no CSVs in the repo; own dataset generated; `weather-mock` up; replay mode on), and the same package runs locally in demo mode (read-only user, replay mode, "today" fixed) so it can move to a server unchanged
  2. About 10 humidity scenarios have their expected result recorded before running and match independent SQL, and the humidity and lot evaluation results are published in the README
  3. The README opens with the tagline, the TL;DR (identical on GitHub and Open Exchange), "For judges: two minutes" and a demo script, followed by the criteria → evidence table and the mandatory Bonus Table, and declares all new data as synthetic and Open-Meteo free use as non-commercial
  4. The app is published on Open Exchange and submitted by 2026-12-18, with the demo video by 2026-12-19
  5. The online demo is reachable on a VPS with its own domain or on InterSystems Developer Cloud, with a read-only user and URL and credentials in the README, sized from `docker stats` measured locally, and its deployment does not block the clean-clone, README or submission work
  6. The app or its SCO components install through IPM (`module.xml`), and the install is verified
**Plans**: 15/16 plans executed in 11 waves

Plans:
**Wave 1**
- [x] 06-01-PLAN.md — Tracer: fresh SCO instance from the root compose project (dev instance on 52774/1973, D-25), pinned and checksummed CrunchCo download, LOAD DATA loader with count check, bootstrap first steps
- [x] 06-02-PLAN.md — Tracer: D-18 briefing polish R1 to R17 with a headless Chrome layout check of AC-1 to AC-20 on the preview fixtures, before any screenshot and the 12-14 freeze; live check carried by 06-06 (author's instance untouched)
- [x] 06-03-PLAN.md — Tracer: humidity scenario answer key from the Phase 2 oracle, RH checked on IRIS; author approves the inputs (D-24); key committed alone

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 06-04-PLAN.md — Tracer: IPM 0.10.7 from a pinned file, module basket-risk-board 1.0.0 via zpm load with hosts left disabled (D-27), check_ipm.sh, IPM inside bootstrap
- [x] 06-05-PLAN.md — Tracer: README evidence images after the polish; pinned optional Workbench step; author takes Workbench, Power BI (D-19) and phone screenshots

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 06-06-PLAN.md — Tracer: complete bootstrap chain to a complete board (D-01, D-23), rerun and lock guarantees, CSVs out of the repo; live AC-21 check of the polished page

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 06-09-PLAN.md — Tracer: official clean-clone run 1 on the author's machine after approval (D-05), sizing figures, environment restored; latest by 12-12 (D-33)

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 06-07-PLAN.md — Tracer: local demo mode with Caddy allow-list, D-26 login and read-only IRIS account, every IRIS call on the demo container (D-31); author chooses the published credentials

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 06-08-PLAN.md — Tracer: check_demo.sh surface matrix with staging trust option, restart survival on the rebuilt board, license use under parallel load recorded (never blocking)

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 06-10-PLAN.md — Tracer: deploy_demo.sh with approval gate and listed connections, staging roots, fake-ssh and fake-check tests and runbook (D-11)
- [x] 06-11-PLAN.md — Tracer: ten humidity scenarios through temporary items on the development production (D-30), independent SQL per hour, board unchanged, docs/evaluation.md

**Wave 8** *(blocked on Wave 7 completion)*
- [x] 06-12-PLAN.md — Tracer: first online deploy to sco.azizcotrim.tech after the author's approval (D-12), checked from outside, always ends with a recorded outcome; latest by 12-13 (D-33)
- [x] 06-13-PLAN.md — Tracer: judge README in the D-15 order with approved tagline, TL;DR and demo script (D-16), complete IPM path, evidence and Bonus Tables, data notes, details moved to docs/; not dependent on the deploy; latest by 12-16

**Wave 9** *(blocked on Wave 8 completion)*
- [x] 06-14-PLAN.md — Tracer: pre-publication scan of tree and history (D-28), dated submission checklist, author decides findings

**Wave 10** *(blocked on Wave 9 completion)*
- [x] 06-15-PLAN.md — Tracer: final clean-clone run and redeploy from the submission commit after approval; a not-live deploy is recorded, never blocking; README demo lines aligned

**Wave 11** *(blocked on Wave 10 completion)*
- [ ] 06-16-PLAN.md — Tracer: publish-ready check without VPS connection; the author publishes, submits and records the video (D-17); public links added
**Notes**:
  - Suggested order inside the phase: PKG-01 (clean clone) → PKG-06 (IPM) → DEMO-01 (local demo mode, measure `docker stats`) → EVAL-01 and EVAL-03 → PKG-02 to PKG-04 (README) → PKG-05 (publish and submit) → DEMO-02 (online) last. DEMO-02 only depends on DEMO-01 being tested locally, so it can run in parallel with the README work but must never gate PKG-01 to PKG-05.
  - The demo is mandatory (PROJECT.md): apps without an online demo are not approved by the experts. This supersedes the brief's older clause "demo becomes optional if no server by 12-15". The demo URL must be in the README before the last commit (2026-12-20 23:59 ET).
  - PKG-01: judges run from a clean clone on a new container (InterSystems, 12-01), and the dataset comes from the `sc-developer-contest-setup` GitHub repository at a pinned commit or release (12-02). The setup script also covers folder ownership, password expiry and header remap. Removing the tracked CSVs in `dataset/` is part of this work. Keeping them out of the repo also keeps the IPM package small.
  - EVAL-01 expected results must be recorded before the scenarios run; they can be written as soon as Phase 3 is done.
  - Candidate cuts if time runs short: a bonus that threatens the MVP or the packaging goes first, then the other OPTIONAL items and the `packable` open-order discount; the demo is not on the cut list.

## Bonus Tasks (outside the phases)

Target: all 29 official bonus points (table in PROJECT.md). Code bonuses count only until 12-20; claims go only in the README Bonus Table.

| Task | Window (ET) | Requirement | Done when |
|------|-------------|-------------|-----------|
| Decide the online demo host: request the Developer Cloud credits (openexchange.team@intersystems.com) or stay with the VPS | 12-04 to 12-05 | DEMO-02 | The author's choice is recorded |
| Report the setup problems in github.com/intersystems-community/sco-bug-reports, with reproduction steps (only if the problem is SCO's) | 12-04 to 12-06 | BON-02 | Reports are filed |
| Choose a "Community Opportunity" idea that fits (ideas.intersystems.com); without a reasonable fit, give up the 4 points | by 12-06 | BON-01 | An idea is chosen, or the bonus is dropped |

All three are due by 2026-12-06 at the latest. The phase that implements the chosen idea is not defined yet.
The voting-period bonuses (survey and two articles, BON-03) come after the code freeze.

## Progress

**Execution Order:**
Phases execute in numeric order: 1 → 2 → 3 → 4 → 5 → 6 (Phases 4 and 5 may overlap)

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. SCO Spike | 5/5 | Complete    | 2026-11-30 |
| 2. Humidity Pipeline | 11/11 | Complete    | 2026-12-02 |
| 3. Zones and Impact | 8/8 | Complete    | 2026-12-03 |
| 4. Lot API | 33/33 | Complete    | 2026-12-05 |
| 5. Monday Briefing | 13/13 | Complete    | 2026-12-07 |
| 6. Packaging and Demo | 15/16 | In Progress | - |

## Backlog

### Phase 999.1: Follow-up — Phase 05 deferred UAT follow-up: Test 5 (BACKLOG)

**Goal:** Resolve the UAT checkpoint deferred during Phase 05 verification
**Source phase:** 05
**Deferred at:** 2026-12-07 during /gsd-verify-work 05 session completion
**Follow-ups:**
- [ ] Test 5: 1 P - test the briefing page with a screen reader in Phase 6 (view line and unavailable blocks announced) (deferred 2026-12-07)

### Phase 7: Community Idea DPI-I-767 API docs

**Goal:** Implement Ideas Portal idea DPI-I-767 (https://ideas.intersystems.com/ideas/DPI-I-767): a `%CSP.REST` dispatch class gets interactive API documentation (`/docs`) automatically, applied to the Lot API (bonus Community Idea, BON-01).
Author decisions (2026-12-08): approved as Phase 7; the author states the "Community Opportunity" status was validated. Order: runs before plans 06-14 and 06-15 (publication scan and publication), although Phase 6 is still open. Feature freeze 2026-12-14. Start with a two-hour spike of the route mechanism; if automatic `/docs` does not work, drop the idea.
Open points for discuss: how routes are added (UrlMap is not assumed to be inherited), use of the hand-written docs/openapi.json versus a generated spec, offline swagger-ui assets and their license, the demo proxy allow-list, and an honest "how it helps Sam" text.
**Requirements**: BON-01
**Depends on:** Phase 4
**Plans:** 2/6 plans executed

Plans:
**Wave 1**
- [x] 07-01-PLAN.md — wave 1: author's legitimacy check of swagger-ui-dist 5.36.0 and idea DPI-I-767 text and status, then vendor its files with checksums and licence (D-06); PHASE7-BASE and the deploy ref rule for 06-12

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 07-02-PLAN.md — wave 2: spike on the dev instance (2026-12-09, two hours): /docs from an inherited hook, sign-in front class, assets and spec, author's go/no-go (D-13)

**Wave 3** *(blocked on Wave 2 completion)*
- [ ] 07-03-PLAN.md — wave 3: setup_lots.sh and the exact-state DispatchClass upgrade (D-15) applied to the author's instance, with tests and Lot/briefing regression

**Wave 4** *(blocked on Wave 3 completion)*
- [ ] 07-04-PLAN.md — wave 4: schema pruning, DocsTest, check_docs.sh and the headless render check

**Wave 5** *(blocked on Wave 4 completion)*
- [ ] 07-05-PLAN.md — wave 5: IPM module, generic probe class, bootstrap check, fresh install and demo upgrade with check_demo.sh coverage (D-10, D-12); PHASE7-GREEN

**Wave 6** *(blocked on Wave 5 completion)*
- [ ] 07-06-PLAN.md — wave 6: guide with prerequisites, author's README decision with status re-check, browser and D-13 date check (claim, keep or remove)
