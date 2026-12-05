# Phase 4: Lot API - Context

**Gathered:** 2026-12-03
**Status:** Ready for planning

<domain>
## Phase Boundary

`BasketRisk.API.Lots` with two read-only endpoints:

- `GET /lots/next?item=`: the in-stock lot of an item that expires next, skipping expired lots and lots expiring too soon to ship (contest task 2).
- `GET /baskets/{id}/packable`: the lots used for each component and how many baskets can be assembled today.

Business rules live in service classes, the REST layer is thin, SQL is parameterized. An answer key of 13 lot queries is written before running and checked by independent SQL. Three Phase 3 review findings (WR-03, WR-01, WR-05) are fixed first.

Requirements: LOT-01, LOT-02, LOT-03, LOT-04, EVAL-02.

Not in this phase: discounting open sales orders from stock (OPT-05), the briefing page and KPIs (Phase 5), the read-only demo user, the clean-clone bootstrap and the demo (Phase 6), any other endpoint.

</domain>

<decisions>
## Implementation Decisions

### What is a good lot (LOT-01, LOT-03)
- **D-01:** Expiry classes at "today" T with window W (default 21): `expired` = `expirationDate` before T 00:00; `expiringSoon` = not expired and before T+W 00:00. A lot expiring **on day 21** (2027-01-01 at T 2026-12-11; 3 lots) is **good**. This matches the brief's 51 lots expiring. The author's decision; Phase 5's "expiring" KPI should use the same boundary.
- **D-02:** Only lots with `quantity > 0` count or are returned. `quantityReserved` is ignored (discounting demand is v2). Zero-quantity lots are omitted from the excluded/skipped lists too.
- **D-03:** FEFO order = `expirationDate`, then `uid` (same as Phase 3 D-03).
- **D-04:** "Today" is read from the production setting `Today` of the humidity Service (single source). No `?today=` URL parameter and no separate API setting.
- **D-05:** The 21-day window is an **adjustable setting with default 21**, kept in one place that the API (and later the briefing) reads. Reversibility: reversible.

### Lots in a zone with an open humidity issue
- **D-06:** Humidity holds only **soft** lots (PART001, PART003, PART004, PART005, PART006), in a zone with an open issue **at any level** (alert or critical). Non-soft lots in the same zone stay good.
- **D-07:** Source of truth for "open issue" is the **SCO issue** `BasketRisk-humidity-<zoneId>` and its status in `SC_Data.Issue`, not the Process `ZoneState`. If Sam closes the issue in the Workbench, the lots are good again.
- **D-08:** `/lots/next` does **not** skip held lots: it returns the FEFO lot that passes the expiry rules and flags it with `zoneIssue` (zone, level). It differs on purpose from `packable`.
- **D-09:** `zoneIssue` is set only for soft items. A non-soft lot in a zone with an open issue gets no flag.
- **D-10:** If the lot to zone link is empty or incomplete (a soft lot with stock has no `BasketRiskLotZone` row), the API **fails loud with 503** and a message telling to run the setup. It never calls stock good without knowing the zone of a soft lot.

### `GET /baskets/{id}/packable` (LOT-02)
- **D-11:** Good stock is consumed across **several lots in FEFO order**; each used lot is listed with the quantity taken. On the demo data without issues PROD002 = 35.
- **D-12:** Per component: quantity per basket, good stock, maximum baskets, used lots, excluded lots. The response also names the limiting components as a **list** (`limitingComponents`, all ties).
- **D-13:** Every excluded lot (with stock) carries one reason: `expired`, `expiringSoon` or `humidityIssue` (with zone and level).
- **D-14:** Each basket is computed **independently** against all good stock (PART016 is in all 8 baskets). No allocation rule. The README says the numbers do not add up.
- **D-15:** Besides `packable` (good stock only) the response gives **`packableIncludingHeld`** (the count if the lots held only by humidity were released after inspection) and lists those held lots with their zone. Expired and expiring lots are never part of it.
- **D-16:** The response has a human-readable **`summary`** sentence in English, built in the service class, for example `PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared`.

### `GET /lots/next?item=` response and errors
- **D-17:** The lot is returned with uid, item, name, quantity, expiration, days to expiry, zone and `zoneIssue`. The response also lists the **skipped lots** with stock and their reason (`expired` or `expiringSoon`).
- **D-18:** A known item with no good lot answers **200** with `lot: null`, a reason and the skipped lots.
- **D-19:** Errors are JSON `{error, message}`: **400** when `item` is missing or empty; **404** when the item is not a component with a product record/lot, or the basket has no BOM. A basket id passed as `item` is 404. Text with SQL characters is just an unknown item (404).

### REST exposure
- **D-20:** Base URL `/api/SC/basketrisk/v1` (SCO convention, versioned).
- **D-21:** Authentication with user and password (Basic or IRIS session), like the SCO APIs. No anonymous access. README curl examples use `-u`.
- **D-22:** The API is GET only and reads data only, so that Phase 6 can create the read-only demo user/role for it. The user is not created in this phase.
- **D-23:** The web application is created by an **idempotent ObjectScript setup class** (`BasketRisk.Setup.*`), no Portal clicks, so Phase 6 can call it from the bootstrap.
- **D-24:** A hand-written `%CSP.REST` class `BasketRisk.API.Lots` plus a versioned **`openapi.json`**. Not IRIS spec-first.

### Answer key (EVAL-02)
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

### README and demo material
- **D-29:** A README "Lot API" section with 3 or 4 curl commands and real output, plus the web app setup and `check_lots.sh`. No Postman collection.

### Phase 3 review findings fixed here
- **D-30:** **WR-03**, also in the humidity pipeline: the preflight fails loud (logs an error, does not advance the hour, changes no issue) when a soft lot with stock has no zone link, so API and issue agree.
- **D-31:** **WR-01**: the Service does not declare the replay complete while an action is still not applied, so a transient failure in the last hour is retried (STORAGE opens exactly in that hour). The review notes that `PipelineTest.TestRepeatedHourIgnored` must be adjusted with it.
- **D-32:** **WR-05**: the soft list is bound whole (not five fixed placeholders) in `Exposure` and `Impact`.
- **D-33:** These fixes are the **first** work of the phase, before the API and the answer key.

### Scope cuts
- **D-34:** If the window gets tight (it overlaps Phase 5 on 12-12 and 12-13), cut `openapi.json` first, then `summary`, then WR-05. Keep both endpoints, the answer key, WR-03 and WR-01.

### Decided after research (plan-phase, 2026-12-03)
- **D-35:** A zone holds its soft lots while its humidity issue exists with any status other than `closed` (`open`, the `workflow*` values and an empty status all hold). Refines D-06 and D-07; answers research Open Question 1.
- **D-36:** In `packable`, `usedLots` lists only the FEFO lots consumed to assemble the `packable` baskets; it is empty when `packable` is 0. The remaining stock shows in good stock and maximum baskets per component. Refines D-11 and D-12.
- **D-37:** A known item is a BOM component with a record in `Product`. With no lot at all it answers 200 with `lot: null`; anything else is 404. Refines D-19.
- **D-38:** (UAT, 2026-12-03, closes WR-01) Both lot responses expose the humidity board state. The board is complete only when the replay reached its stop hour with no action pending; in live mode, when the last sample was evaluated with nothing pending.
- **D-39:** The field is `humidityBoard: {"complete": boolean, "lastHour": "yyyy-mm-ddThh:00"}` in `/lots/next` and `/baskets/{id}/packable`; `lastHour` is the last evaluated hour, null when nothing was ever evaluated.
- **D-40:** When the board is incomplete, the packable `summary` also ends with the warning `(humidity board incomplete: check again before shipping)`; with a complete board the sentence is unchanged. The README "Lot API" rules mention the rebuild window.
- **D-41:** (author, 2026-12-03, accepts the nine planner readings of D-38 to D-40) (1) A replay board turns complete only in the cycle that logs "replay complete" and only if the last evaluated hour equals the stop hour; a run that sent nothing or ran out of hours stays incomplete. (2) `lastHour` is the last new sample answered; a resend does not change it; a Service start marks the board incomplete and keeps the stored `lastHour`. (3) Live mode: complete after an answered sample with nothing pending; a failed send marks it incomplete; a failed weather fetch changes nothing. (4) The sample carrying Reset is sent only after the board was saved incomplete; if that save fails the cycle logs an error and retries. (5) The warning is appended to `summary` after one space. (6) `humidityBoard` follows `expiryWindowDays`, `complete` before `lastHour`. (7) In the answer key, state B gets the same finished board as state A; no case is added to the 13 of D-27. (8) An invalid board value or a failed board read answers 500. (9) `openapi.json` `info.version` stays "1".
- **D-42:** (author, UAT 2026-12-04, review CR-01 option A; UAT gaps G-04-9 and G-04-10) In live mode the humidity board is complete only after at least `ConsecutiveHours` answered samples since the last reset (a start of the humidity Service), with nothing pending. `ConsecutiveHours` is the Process setting the rule already uses: no new number and no new setting. This replaces the live clause of D-38 and the first clause of D-41 (3); a failed send still marks the board incomplete and a failed weather fetch still changes nothing. Review warnings WR-03 (the board is read before the holds), WR-04 (a failed board save is only logged) and WR-05 (a zone hour lost to a failed `Step` is forgotten) are fixed, each with a test. The live board transition gets a live mode Service cycle test instead of an override. The planner readings of this decision, accepted by the author, are D-43.
- **D-43:** (author, 2026-12-04, accepts the eight planner readings of D-42, and chooses option A for the live hour finding of the plan check) (1) A sample counts toward `ConsecutiveHours` once: when its first answer arrives with an OK status and every zone evaluated it. The resend of the stop hour at the end of the replay does not count, and neither does a live poll that finds the same hour again. A sample whose action was not applied (Pending) does count, and the board stays incomplete while anything is pending. The count starts again at every Service start, and the answered sample carrying Reset is the first one counted. (2) The Service takes `ConsecutiveHours` from the Process answer, so a Portal change applies from the next answer and no Service setting is added. An answer without a whole number above 0 never makes the live board complete. (3) The replay rule of D-41 (1) stays. Replay gets no sample count, because the replay always starts at the first recorded hour. (4) A failed send marks the board incomplete and changes neither the count nor the last hour. The next cycle sends again: the same hour in replay; in live mode the current hour, which is the next one once the clock has moved on (then (9) applies). A failed weather fetch changes nothing. (5) An answer in which a zone could not be evaluated (its `Step` failed) is handled like a failed send. The board is incomplete, the sample is not counted, the cursor and the last live hour stay, and the next cycle sends again as in (4), with Reset again if it carried Reset. Zones that already evaluated that hour ignore the repeat. If a `Step` keeps failing, the replay holds at that hour (an error every cycle, board incomplete) instead of skipping it. An action that was evaluated but not applied keeps the D-31 handling. (6) The Service keeps the board value it could not save and saves it again at the start of every cycle, before any early return, until a save succeeds. A newer value replaces the kept one, and each failed save logs an error. Samples keep being sent meanwhile; only the Reset sample waits for its save (D-41 (4)). If saves keep failing, the row keeps its last saved value and the Event Log shows an error every cycle. (7) Each REST answer reads the board before the issues and again after them. It is complete only when both reads are complete with the same `lastHour`. Otherwise it answers 200 with `complete: false` and the `lastHour` of the second read, and the packable summary carries the warning. A failed or invalid second read answers 500 (D-41 (8)). Service-class calls that pass their own board (the tests, `check_lots.sh`) keep that board. (8) A zone that was open before a live start, and is not humid for `ConsecutiveHours` samples in a row after the start, is not reopened, although an uninterrupted run would have kept it open until it was dry for `HoursToClose` samples in a row. A zone that keeps flickering around the threshold can stay without an issue for as long as it flickers. No rule is added for this; the README says it in one sentence. (9) When a live hour is abandoned without being evaluated (its send failed or a zone was not evaluated, and the next sample sent is a later hour), the answered-sample count restarts from zero, so the board is complete again only after `ConsecutiveHours` new answered samples. No new number is added.
- **D-44:** (author, 2026-12-04, option B for the live hour in which nothing was sent) In live mode, when the next sample sent skips one or more hours after the previous sample sent (every weather fetch of the hour failed, or no poll landed in it), the answered-sample count restarts from zero, so the board is complete again only after `ConsecutiveHours` new answered samples. No new number and no new setting. A failed weather fetch by itself still changes nothing (D-43 (4)): while fetches keep failing the board keeps its last saved value, and the rule acts at the next sample sent. This closes the case D-43 (9) did not cover.
- **D-45:** (author, UAT 2026-12-04, test 17, gap G-04-17) The three open review warnings are fixed, each with a test. **WR-02:** a lot with a second zone link row in `SC_Data.BasketRiskLotZone` is refused with an error instead of being counted once per row. **WR-06**, as the review proposes: a failed send no longer discards an owed evaluated `lastHour`; the owed hour is carried into the newer not-complete board value (the review's reading of D-43 (6) against D-41 (2)). **WR-07, option A:** in live mode the Service polls as soon as the clock hour differs from the last live hour, and `LivePollSeconds` only spaces repeated polls of the same hour. This changes the live poll rule of Phase 2 D-19 and D-21 (`02-CONTEXT.md`: live mode uses the real clock; the live interval is one hour, a separate setting); the setting and its default stay. The Service also logs one Event Log line each time the live answered-sample count restarts (D-43 (9), D-44). No new threshold, number or setting. The review's other suggestion for WR-07, to state or reject `LivePollSeconds` above 3600, is not decided. The planner readings of this decision await the author's acceptance as D-46.
- **D-46:** (author, 2026-12-04, accepts the six planner readings of D-45, with (5) limited to the Lot API) (1) "The last live hour" is the last live hour answered (`LastLiveHour`). A failed weather fetch, a failed send and an answer with a zone not evaluated leave it unchanged (D-43 (4), (5)), so the next adapter cycle polls again while the clock hour differs from it: the retry at the next cycle of Phase 2 D-20 and D-43 (4) stays, and `LivePollSeconds` never delays a retry. (2) `LivePollSeconds` spaces only polls whose clock hour equals the last live hour answered, counted from the last of them. Such a repeated poll fetches the weather, sends nothing and counts nothing, as before (D-43 (1)); with the default 3600 no repeated poll happens inside an hour. (3) A live cycle reads the clock hour once, before the poll gate, and that hour is the hour of the sample it sends. (4) The Event Log line is one warning, written when the count restart of D-43 (9) or D-44 acts on the live sample about to be sent, also when both act at once (one line) and also when the count was already zero; it names the hour about to be sent and the hour passed over. A Service start does not write it (the start already logs its weather source line, and every start restarts the count by D-43 (1)); the replay never writes it. (5) WR-02 is fixed in the Lot API only: every lot with stock, soft or not, with more than one zone link row is refused, whether the rows name the same zone or two zones. `Stock.ItemLots` returns the error, so both lot endpoints answer 500 with the generic body `{"error":"internal","message":"internal error"}`, and the error text naming the lot and `scripts/setup_zones.sh` goes to the application error log; a missing link keeps the 503 of D-10. The humidity pipeline is not changed. Known limitation: `Exposure.ExposedLots` returns one element per joined link row and `Impact.Chain` sums the units over them, so a duplicate link row of a soft lot still inflates the lot and unit counts of its zone's humidity issue, and a lot linked to two zones appears in the issues of both, while the Lot API answers 500 for that lot. `scripts/setup_zones.sh` rebuilds one link row per lot. (6) A not-complete save that keeps the stored hour, made while an evaluated hour is owed, becomes a save of that owed hour with complete 0. It applies wherever the Service saves the board not complete: after a failed send, a not-evaluated answer and a failed end-of-replay resend. A Service start still clears the owed value, like the rest of the in-memory state (Phase 2 D-21).
- **D-47:** (author, UAT 2026-12-05, tests 22 to 24, gaps G-04-22 and G-04-23) **WR-08, option A, the review's proposal:** in live mode a clock hour earlier than the last live hour answered (`LastLiveHour`, D-46 (1)) is neither sent nor counted. The Service writes a warning to the Event Log and saves the board not complete, as the review's fix does, in every cycle whose clock hour is earlier. The not-complete save keeps the stored `lastHour`, or saves an owed answered hour with complete 0 (D-46 (6)). Nothing else changes, so when the clock is back at the last answered hour that hour is still not sent again (D-43 (1)), and the first later hour is sent under D-42, D-43 (9) and D-44 as before. Consequence, told to the author: when the clock was ahead and is corrected backwards, the live board stays incomplete until the clock passes the last answered hour or the humidity Service restarts (a start clears the last live hour, Phase 2 D-21, and D-42 then applies from the start). A live test covers the review's sequence. **WR-09:** the check that `LastLiveCall` is not empty is removed from the live poll gate, because it cannot differ. **Test 23:** the drop of an owed board value at a Service start (D-46 (6)) gets a test instead of an override. **Test 24, review IN-15:** the causes of a skipped live hour in `README.md` and `docs/openapi.json` also name a weather answer that did not contain the hour. No new threshold, number or setting.
- **D-48:** (author, UAT 2026-12-05, test 32, gap G-04-32; the author answered "A") **Review WR-10, option A, the review's proposal; changes D-47.** The author's choice: fix WR-10 with a test, so that in live mode the clock set back rule of D-47 compares the clock hour with the last live hour **sent**, answered or not, instead of the last live hour answered (`LastLiveHour`), with no new number. Planner readings under option A, not separately confirmed by the author: the last live hour sent is `LastSentLiveHour`, the hour of the last live sample the Service tried to send, set before the send as D-44 already uses it, and cleared at every start. A clock hour earlier than it is neither fetched, sent nor counted; every such cycle writes a warning to the Event Log and saves the board not complete, keeping the stored `lastHour` or saving an owed answered hour with complete 0 (D-46 (6)), as in D-47. Once this rule holds, the last hour sent is never earlier than the last hour answered, so every clock hour D-47 refused is still refused. What it adds: after a later hour whose send was lost or whose answer said a zone was not evaluated, which the Process may already have evaluated in full or in part, an earlier clock hour is no longer sent and counted, so the board cannot turn complete on samples that evaluate nothing new (WR-10). Nothing else changes: when the clock is back at the last hour sent, that hour is not sent again if it was answered (D-43 (1)) and is sent again if it was not, as the retry of D-43 (4) and (5); later hours follow D-42, D-43 (9) and D-44; a start clears the last hour sent (Phase 2 D-21). The warning names the clock hour and "the last sent hour", as the review's fix writes it. The README "A clock set back" bullet, which the author passed in UAT test 33 for the D-47 rule, changes with the rule; that it uses the same term as the warning, "the last sent hour", is the recommendation Claude gave with test 33, to which the author replied only "pass" (04-UAT.md, note on test 33), so it is a planner reading, not an author request. Consequence, derived and not separately confirmed: a live clock corrected backwards keeps the board incomplete at least until it reaches the last sent hour again, or until the humidity Service restarts. A live test covers the review's sequence (two answered hours, the send of a later hour lost, the clock set back to the hour between). Review IN-16 was offered with UAT test 33 and not requested; IN-17, IN-07, IN-11 and IN-14 are not part of this decision either. No new threshold, number or setting.

### Claude's Discretion
- JSON key names and layout beyond the ones named above; names of service and setup classes; where the window setting lives (D-05); case handling of the `item` and basket ids; HTTP handling of other methods.
- A failure to read the issue state or any query must surface as an error, never as "good stock" (same intent as D-10).
- How state B is produced in tests without disturbing the running demo board (Phase 3 note: `MissingReadingTest` must run while the replay is not advancing).

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project scope and decisions
- `CLAUDE.md` - environment, commands, conventions; decisions belong to the author; never edit `sco-ce-setup/`, `sco-workbench/`, `dataset/`.
- `docs/contest-brief.md` sections 3 (MVP items 4, 6, 7), 5 (decisions 6, 7, 8), 6.
- `CONTEST_DESCRIPTION.md` - official task 2 text (in-stock lot, within the next 3 weeks).
- `.planning/ROADMAP.md` - Phase 4 goal, success criteria, notes.
- `.planning/REQUIREMENTS.md` - LOT-01 to LOT-04, EVAL-02, OPT-05.
- `.planning/PROJECT.md`, `.planning/STATE.md`.

### Previous phases
- `.planning/phases/03-zones-and-impact/03-CONTEXT.md` - D-03, D-05, D-06, D-18, D-24, D-25, D-28 (lot to zone link, soft list, exposure, replay clock).
- `.planning/phases/03-zones-and-impact/03-REVIEW.md` - WR-01, WR-03, WR-05 text and suggested fixes.
- `.planning/phases/03-zones-and-impact/03-REVIEW-DISPOSITION.md` - update the disposition of the three fixed findings.
- `.planning/phases/03-zones-and-impact/03-NOTES.md`.
- `.planning/phases/02-humidity-pipeline/02-CONTEXT.md` - D-03 (issue uid per zone), D-20, D-23.
- `.planning/phases/01-sco-spike/SPK-02-lots-bom.md` - lots and BOM read pattern, 39 BOM rows, `EACH` vs `Each`.
- `.planning/phases/01-sco-spike/SPK-01-issue-lifecycle.md` - issue status and `GetIssueById`.

### Codebase maps
- `.planning/codebase/CONVENTIONS.md`, `.planning/codebase/TESTING.md`.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/BasketRisk/Humidity/Exposure.cls` - `SOFTPRODUCTS` (single source of the soft list); `ExposedLots` joins `BasketRiskLotZone` and `ProductInventory` with bound SQL.
- `src/BasketRisk/Humidity/Impact.cls` - service-class style: `%Status` plus `%DynamicObject` output, bound SQL, errors on a bad date or failed query. BOM and basket reads.
- `src/BasketRisk/Humidity/Weather.cls` - `ValidToday`.
- `src/BasketRisk/Setup/Production.cls` - host settings (`Today` on the Service), idempotent setup pattern.
- `src/BasketRisk/Setup/LotZone.cls` - how the lot to zone link is built (all 120 lots).
- `src/BasketRisk/Issue/Api.cls`, `Operation.cls` - issue uid and the `%request`/`%response` stubs.
- `scripts/zone_oracle.py`, `scripts/check_humidity.sh`, `scripts/setup_zones.sh`, `scripts/compile.sh`, `scripts/run_tests.sh` - oracle and check patterns.
- `data/zone-expected.json` - zone and rank of every lot.

### Established Patterns
- Package `BasketRisk`, one `.cls` per class; parameterized SQL only; business rules in service classes.
- Answer key written before running, checked by independent SQL.

### Integration Points
- `SC_Data.ProductInventory`, `SC_Data.BOM`, `SC_Data.Product`, `SC_Data.BasketRiskLotZone`, `SC_Data.Issue`.
- No BasketRisk web application exists yet. The SCO ones in namespace `SC` are `/api/SC/sc*/v1`, password authentication (`AutheEnabled` 32), dispatch class based.

### Data facts (T = 2026-12-11, boundary of D-01, simulated 2026-12-03)
- 8 expired lots, 51 expiring, 1 zero-quantity lot, 120 lots.
- `packable` without any issue: PROD001 303, PROD002 35, PROD003 126, PROD004 70, PROD005 1270, PROD006 980, PROD007 35, PROD008 95.
- With the demo board open (D-06): PROD001, 002, 004, 007, 008 = 0; PROD003 126, PROD005 1270, PROD006 980.

</code_context>

<specifics>
## Specific Ideas

- The demo story: Peppermint Lovers Basket is capped at 35 by Candy Canes, and today shows 0 until Sam clears the humid zones; `packableIncludingHeld` and `summary` tell him that.

</specifics>

<deferred>
## Deferred Ideas

- Discounting open sales orders from `packable` (OPT-05, v2).
- Read-only demo user and role: Phase 6 (DEMO-01).
- WR-02 (refused replay setting reported as "replay complete"), WR-04 (setup rerun with the production active), WR-06 (README "Check" commands, before packaging), WR-07 (dead guard) and IN-01 to IN-08: stay open.
- Phase 5: the "expiring" KPI should follow the D-01 boundary; whether held lots appear in the briefing is its discussion.

</deferred>

---

*Phase: 4-Lot API*
*Context gathered: 2026-12-03*
