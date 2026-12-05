---
phase: 04-lot-api
verified: 2026-12-05T01:45:27Z
status: human_needed
score: 58/58 must-haves verified
covered_files:
  - .planning/phases/04-lot-api/04-01-PLAN.md
  - .planning/phases/04-lot-api/04-01-SUMMARY.md
  - .planning/phases/04-lot-api/04-02-PLAN.md
  - .planning/phases/04-lot-api/04-02-SUMMARY.md
  - .planning/phases/04-lot-api/04-03-PLAN.md
  - .planning/phases/04-lot-api/04-03-SUMMARY.md
  - .planning/phases/04-lot-api/04-04-PLAN.md
  - .planning/phases/04-lot-api/04-04-SUMMARY.md
  - .planning/phases/04-lot-api/04-05-PLAN.md
  - .planning/phases/04-lot-api/04-05-SUMMARY.md
  - .planning/phases/04-lot-api/04-06-PLAN.md
  - .planning/phases/04-lot-api/04-06-SUMMARY.md
  - .planning/phases/04-lot-api/04-07-PLAN.md
  - .planning/phases/04-lot-api/04-07-SUMMARY.md
  - .planning/phases/04-lot-api/04-08-PLAN.md
  - .planning/phases/04-lot-api/04-08-SUMMARY.md
  - .planning/phases/04-lot-api/04-09-PLAN.md
  - .planning/phases/04-lot-api/04-09-SUMMARY.md
  - .planning/phases/04-lot-api/04-10-PLAN.md
  - .planning/phases/04-lot-api/04-10-SUMMARY.md
  - .planning/phases/04-lot-api/04-11-PLAN.md
  - .planning/phases/04-lot-api/04-11-SUMMARY.md
  - .planning/phases/04-lot-api/04-12-PLAN.md
  - .planning/phases/04-lot-api/04-12-SUMMARY.md
  - .planning/phases/04-lot-api/04-13-PLAN.md
  - .planning/phases/04-lot-api/04-13-SUMMARY.md
  - .planning/phases/04-lot-api/04-14-PLAN.md
  - .planning/phases/04-lot-api/04-14-SUMMARY.md
  - .planning/phases/04-lot-api/04-15-PLAN.md
  - .planning/phases/04-lot-api/04-15-SUMMARY.md
  - .planning/phases/04-lot-api/04-16-PLAN.md
  - .planning/phases/04-lot-api/04-16-SUMMARY.md
  - .planning/phases/04-lot-api/04-17-PLAN.md
  - .planning/phases/04-lot-api/04-17-SUMMARY.md
  - .planning/phases/04-lot-api/04-18-PLAN.md
  - .planning/phases/04-lot-api/04-18-SUMMARY.md
  - .planning/phases/04-lot-api/04-19-PLAN.md
  - .planning/phases/04-lot-api/04-19-SUMMARY.md
  - README.md
  - data/lot-expected.json
  - docs/openapi.json
  - scripts/check_lots.sh
  - scripts/check_openapi.py
  - scripts/lot_oracle.py
  - scripts/test_lot_oracle.py
  - src/BasketRisk/API/Lots.cls
  - src/BasketRisk/Humidity/BoardState.cls
  - src/BasketRisk/Humidity/Exposure.cls
  - src/BasketRisk/Humidity/Impact.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Humidity/SampleResponse.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Lot/Next.cls
  - src/BasketRisk/Lot/Packable.cls
  - src/BasketRisk/Lot/Stock.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Setup/WebApp.cls
  - src/BasketRisk/Test/LotApiTest.cls
  - src/BasketRisk/Test/LotRuleTest.cls
  - src/BasketRisk/Test/LotServiceTest.cls
  - src/BasketRisk/Test/MissingReadingTest.cls
  - src/BasketRisk/Test/PipelineTest.cls
  - src/BasketRisk/Test/ProductionTest.cls
  - src/BasketRisk/Test/ReplayRetryTest.cls
  - src/BasketRisk/Test/ServiceTest.cls
  - src/BasketRisk/Test/ZoneTest.cls
  - src/BasketRisk/TestSupport/MarkErrorProbe.cls
  - src/BasketRisk/TestSupport/RetryProcessProbe.cls
  - src/BasketRisk/TestSupport/RetryServiceProbe.cls
  - src/BasketRisk/TestSupport/StepErrorProbe.cls
covered_digest: "v4:sha256:d918e5a17fd61f07570d1caf2466aad142b1259d7ea4d7f5035603d3fb523a66"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: 36/38
  gaps_closed:
    - "G-04-9: live board complete only after ConsecutiveHours answered samples (D-42 to D-44), second board read (WR-03), owed board save (WR-04), lost Step hour sent again (WR-05), README, openapi.json and Service header updated"
    - "G-04-10: live mode Service cycle tests through the WeatherMode, LiveHour and FetchWeather seams (10 live tests plus TestFailedLiveSaveIsRetried, all passed in this run)"
  gaps_remaining: []
  regressions: []
human_verification:
  - test: "UAT test 11 (04-13 human-check, rewritten by 04-18): read the README \"Humidity board\" rule and the Try it outputs as Sam on a December Monday, in replay and in live mode"
    expected: "From humidityBoard and the summary you understand when the numbers are complete and when to check again before shipping"
    why_human: "Usability judgment; blocked in UAT until gap closure G-04-9 rewrote the rule"
  - test: "UAT test 12 (04-07 human-check): read the README \"Lot API\" section as Sam, run the first curl command and read the packable example"
    expected: "The next-lot answer names the lot, its zone and the humidity flag in a way you would act on; the packable summary sentence reads clearly"
    why_human: "Usability judgment; passed in UAT test 1, but the section changed since"
  - test: "Triage the open review warnings WR-06, WR-07 and WR-02 and record a disposition for each in 04-REVIEW-DISPOSITION.md"
    expected: "Fix, defer or accept per finding. WR-07 needs an author decision on the live poll rule (D-19, D-21); WR-06 needs a reading of D-43 (6) against D-41 (2)"
    why_human: "Decisions belong to the author. No must-have fails, so the verifier does not turn them into gaps"
  - test: "Judgment prohibition, stated in 04-14, 04-15 and 04-19: 'The running production is not restarted by this plan; the restart is the author's decision in 04-17'"
    expected: "Resolve as held or violated, per plan. Non-authoritative verifier verdict: held (the Event Log of the Service shows start lines at 2026-12-04 23:22:41 and 2026-12-05 01:21:33 UTC only; the second is the approved restart of 04-17)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-18: 'README outputs are copied from a run in this plan; no value is typed or adjusted by hand'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (5 of 5 README command blocks in Try it reproduce the printed output today)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-18: 'No new threshold, duration, poll interval or KPI figure appears in the README or openapi text: only the settings and decisions already recorded and measured times'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (the figures are ConsecutiveHours 2, LivePollSeconds 3600, CallInterval 2 and 30, and measured or derived rebuild times; the 81 minute sentence predates this round)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Acknowledge the 6 test-tier prohibitions of plans 04-14, 04-15, 04-16 (two), 04-17 and 04-19 listed in the report section 'Prohibitions'"
    expected: "Accept the verifier evidence per item, or ask for a wired enforcement check"
    why_human: "unverified-prohibition: none carries a wired check descriptor, so each is flagged fail-closed even where checks passed"
---

# Phase 4: Lot API Verification Report

**Phase Goal:** As Sam, I want to ask which lot to use next and how many baskets I can pack today, so that I ship good stock first.
**Verified:** 2026-12-05T01:45:27Z
**Status:** human_needed
**Re-verification:** Yes, after gap closure plans 04-14 to 04-19 (UAT gaps G-04-9 and G-04-10)

The previous report had no `gaps:` section; the gaps come from 04-UAT.md. All truths were checked again on this pass.

## Note on MVP mode

`user-story.validate` rejects the goal because it reads "As Sam, ..." instead of "As a ...". As in the two previous passes, the verification was not refused: role, capability and outcome are all present. To follow the rule strictly, run `/gsd-mvp-phase 4`.

## User Flow Coverage

User story: "As Sam, I want to ask which lot to use next and how many baskets I can pack today, so that I ship good stock first."

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Sam asks which lot is next | The FEFO lot, its zone and any humidity flag | All 16 components recomputed from the contest CSVs match REST | pass |
| Sam asks how many baskets he can pack | Count, limiting components, sentence | All 8 baskets recomputed: 0, 0, 126, 0, 1270, 980, 0, 0 | pass |
| Sam sees which lots each component uses | Lots and quantities | `usedLots` equal the recomputation (empty when the count is 0, D-36) | pass |
| Sam knows whether the humidity holds are complete | `humidityBoard` in both answers, warning when incomplete | `complete: true`, `lastHour: 2026-11-26T17:00` on the running board; incomplete and live cases proven by tests | pass |
| Outcome: "so that I ship good stock first" | Expired, expiring and held stock never counts | 24 REST requests against an independent recomputation, 0 differences | pass |

## Goal Achievement

### Observable Truths

Truths 1 to 5 are the ROADMAP success criteria; 6 to 22 come from the first pass; 23 to 38 from the first gap closure; 39 to 58 from plans 04-14 to 04-19.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | SC1: `/lots/next` returns the earliest-expiring lot, skipping expired and expiring lots | VERIFIED | Independent recomputation of every component; `TestDayBoundaries` passed |
| 2 | SC2: `packable` returns the lots used and the baskets that can be assembled today | VERIFIED | Recomputation of all 8 baskets: counts, usedLots, excludedLots, heldLots, limiting |
| 3 | SC3: expired, expiring and humidity-held lots are not packable | VERIFIED | Same recomputation; `TestPackableStateA`, `TestPackableReleaseOnClose` passed |
| 4 | SC4: service classes and REST agree; SQL characters are data | VERIFIED | `CHECK-LOTS-OK cases=13`; SQL-text item answers 404; prepared SQL with `?` |
| 5 | SC5: about 10 lot queries written before running, equal to independent SQL | VERIFIED | 13 cases; fresh dump gives the same key; independent SQL layer passed |
| 6 | 04-01: unlinked soft lot fails the preflight and changes nothing | VERIFIED | `ZoneTest`, `MissingReadingTest` passed; 120 links after the suite |
| 7 | 04-01: soft list bound whole; WR-03 and WR-05 of Phase 3 fixed | VERIFIED | `ImpactTest` passed |
| 8 | 04-02: refused or unanswered action is Pending 1; repeated hour re-emits only the unapplied action | VERIFIED | `PipelineTest` passed |
| 9 | 04-02 and G-04-8: Pending 1 also when Step or MarkApplied fails | VERIFIED | `TestStepErrorAnswersPending`, `TestMarkAppliedErrorAnswersPending` passed |
| 10 | 04-02: the Service resends the stop hour until applied, then logs replay complete | VERIFIED | `ReplayRetryTest` passed |
| 11 | 04-03: `ExpiryWindowDays` setting, default 21 | VERIFIED | `Status()` shows 21; `ProductionTest` passed |
| 12 | 04-03: restart approved; hosts run the code; board in state A | VERIFIED | `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3`; 47 classes in IRIS equal to `src/` (storage blocks ignored) |
| 13 | 04-04: stdlib oracle, approved cases and boundaries | VERIFIED | `test_lot_oracle.py` 48 OK |
| 14 | 04-05: web application idempotent, password only, GET only | VERIFIED | `LotApiTest` passed; POST, PUT, DELETE 405; anonymous 401 |
| 15 | 04-05: Today and window from settings, no URL override | VERIFIED | `Stock.Context` |
| 16 | 04-05: held soft lots flagged, not skipped; closing releases | VERIFIED | `LotServiceTest` passed |
| 17 | 04-05: 400/404, id resolution, FEFO order | VERIFIED | REST edge requests; `LotServiceTest` |
| 18 | 04-05: missing soft link 503; bad context or failed read 500 | VERIFIED | `LotServiceTest` passed; read-failure branches by inspection |
| 19 | 04-06: per-component rules, sums, ties, independence | VERIFIED | Tests and recomputation |
| 20 | 04-06: cases 8 to 13, release, errors never give a count | VERIFIED | `LotServiceTest` passed |
| 21 | 04-07: `check_lots.sh` compares three ways and proves 401 | VERIFIED | Run by the verifier |
| 22 | 04-07: README "Lot API", `openapi.json`, notes | VERIFIED | 5 of 5 README Try it blocks reproduce; `OPENAPI-KEYS-OK cases=13` |
| 23 | G-04-2: both endpoints expose the board state, so an incomplete board is not read silently as free stock | VERIFIED | Field and warning work; the live mode case left open in the previous pass is closed by truths 29 and 39 to 50. Windows the author accepted are listed below |
| 24 | 04-09: oracle places humidityBoard in 200 bodies only, warns when incomplete (D-38 to D-40) | VERIFIED | Host tests; `OPENAPI-KEYS-OK` |
| 25 | 04-09: key regenerated by the oracle | VERIFIED | `data/lot-expected.json` last commit 2d6ce3a; fresh dump matches inside `check_lots.sh` |
| 26 | 04-09: `openapi.json` HumidityBoard in both responses | VERIFIED | `OPENAPI-KEYS-OK cases=13` |
| 27 | 04-10: board persisted per Service host and readable by the API | VERIFIED | Row `BasketRisk.Humidity.Service 1 2026-11-26T17:00` |
| 28 | 04-10: replay board complete only at replay complete with the last hour at the stop hour | VERIFIED | `TestBoardFollowsTheReplay`, `TestDoneWithoutTheStopHourStaysIncomplete` passed |
| 29 | Live board rule (replaces the 04-10 live clause, D-42): complete only when nothing is pending and at least ConsecutiveHours samples were answered | VERIFIED | `TestLiveFirstSampleAfterStart`, `TestLivePendingAndLostSend` passed (real `OnProcessInput` cycles). Previously PRESENT_BEHAVIOR_UNVERIFIED |
| 30 | 04-10: a start marks the board incomplete and keeps lastHour; the Reset sample waits for that save | VERIFIED | `TestOnInitMarksIncomplete`, `TestResetWaitsForTheBoard` passed |
| 31 | 04-10: test probes write only their own row | VERIFIED | Production snapshot identical before and after the full suite |
| 32 | 04-11: author reply recorded, state A rebuilt | VERIFIED | 04-NOTES `APPROVED_BOARD_RESTART=yes`, `VERIFIED-BOARD-RESTART=1` |
| 33 | 04-12: both endpoints carry humidityBoard, read per request | VERIFIED | `API/Lots.cls` calls `Context` in both routes; REST bodies carry it |
| 34 | 04-12: incomplete board appends the D-40 warning | VERIFIED | `TestIncompleteBoard` passed |
| 35 | 04-12: never evaluated board is false and null; invalid board is 500 | VERIFIED | `TestNeverEvaluatedBoard`, `TestBadBoard` passed |
| 36 | 04-12: rule stays in `BasketRisk.Lot`; full suite passes | VERIFIED | `API/Lots.cls` holds no query; 16 classes, 176 methods passed |
| 37 | 04-13: `check_lots.sh` compares the board | VERIFIED | OK cases=13; script reads `@@LOT-BOARD` and the row by bound SQL |
| 38 | 04-13: README board rule, rebuild window and warning; Phase 4 WR-01 recorded fixed | VERIFIED | README "Humidity board"; disposition row `WR-01 fixed` |
| 39 | 04-14: the count starts at every start, the Reset sample is the first counted, a repeated hour counts nothing (D-43 (1)) | VERIFIED | `TestLiveRestartStartsTheCountAgain`, `TestLiveRepeatedHourCountsOnce` passed |
| 40 | 04-14: ConsecutiveHours arrives as `HoursNeeded` on the Process answer; an invalid number never completes the board | VERIFIED | `Process.cls` sets `HoursNeeded`; `TestCompleteAfter` and the live cycles passed |
| 41 | 04-14, G-04-10: live cycle tests through seams cover first sample, nothing pending, pending, failed send, repeated hour, failed fetch, restart | VERIFIED | Test bodies read; all passed in this run |
| 42 | 04-14, 04-15, 04-19: probes write only the probe board row and the TESTZONE row | VERIFIED | `Snapshot` assertions passed; production snapshot identical |
| 43 | 04-15, WR-05: a not-evaluated answer is handled like a failed send; in the review example the hour is sent again, the zone opens at the stop hour, then the board turns complete | VERIFIED | `TestLostStepHourIsSentAgain`, `TestLiveNotEvaluatedResetIsSentAgain` passed |
| 44 | 04-15: an evaluated but unapplied action answers NotEvaluated 0 and keeps D-31 | VERIFIED | `TestMarkAppliedErrorAnswersPending` passed |
| 45 | 04-15, WR-04: an unsaved board value is saved again at every cycle before early returns; only the Reset sample waits | VERIFIED | `TestFailedCompletionSaveIsRetried`, `TestFailedLiveSaveIsRetried`, `TestResetWaitsForTheBoard` passed. See WR-06 for a double-failure corner of `lastHour` |
| 46 | 04-16, WR-03: each answer is complete only when the reads before and after the issues agree; otherwise false, warning in packable, no count change | VERIFIED | `TestBoardReadTwiceNext`, `TestBoardReadTwicePackable` passed; `Stock.cls` 173 to 180 reads after `Holds`; `API/Lots.cls` 31 and 69 pass `Stock.#SERVICE` (REST wiring by reading, IN-13) |
| 47 | 04-16: a failed or invalid second read answers 500 | VERIFIED | `TestBadSecondBoard` passed |
| 48 | 04-16: calls with their own board and no source keep it; the 13 key cases pass; the rule lives in `Lot.Stock` | VERIFIED | `CHECK-LOTS-OK cases=13`; full suite |
| 49 | 04-19, D-43 (9): a live hour abandoned without being evaluated restarts the count; a retry of the same hour keeps it | VERIFIED | `TestLiveLostHourRestartsTheCount`, `TestLiveNotEvaluatedHourRestartsTheCount` passed |
| 50 | 04-19, D-44: a skipped hour restarts the count at the next sample; a failed fetch alone changes nothing | VERIFIED | `TestLiveUnpolledHourRestartsTheCount`, `TestLiveFailedFetchHourRestartsTheCount`, `TestLiveFailedFetchChangesNothing`, `TestHourAfter` passed |
| 51 | 04-14, 04-19: no new number or setting; replay rule unchanged | VERIFIED | Diff `9175e35..HEAD`: no `SETTINGS` line and no `Setup` file changed; new properties are in-memory state and test seams; replay board tests passed |
| 52 | 04-19, IN-08: the Service header states the board rules once and no longer says a failed send changes nothing | VERIFIED | `Service.cls` 14 to 39. A different stale sentence remains at lines 10 to 12 (IN-12) |
| 53 | 04-17: the author answered the restart checkpoint before any production change | VERIFIED | 04-NOTES: reply verbatim, `APPROVED_RULE_RESTART=yes` |
| 54 | 04-17: restarted production in state A, board row 1 at 2026-11-26T17:00, new jobs for Service and Process, CallInterval 2 | VERIFIED | `CHECK-HUMIDITY-OK` and the row and setting read today; jobs 1055/1056 to 12344/12345 per 04-NOTES; Service start line 01:21:33 UTC in the Event Log |
| 55 | 04-18: full suite, `check_lots.sh` and `check_openapi.py` pass on the restarted production | VERIFIED | Rerun by the verifier |
| 56 | 04-18: openapi `HumidityBoard.complete` states the replay, live, restart-of-count and two-read rules; `info.version` stays 1 | VERIFIED | `docs/openapi.json` read |
| 57 | 04-18: README "Humidity board" rule covers replay, live, failed sample, hour without sample, two reads and the D-43 (8) caveat; old live clause gone | VERIFIED | README read and diffed |
| 58 | 04-18: README outputs match a run; `VERIFIED-BOARD-RULE=1`; CR-01, WR-03, WR-04, WR-05, IN-08, IN-09 recorded fixed | VERIFIED | 5 of 5 blocks reproduce; 04-NOTES line present; disposition table read |

**Score:** 58/58 truths verified (0 present, behavior-unverified).

### Windows where `complete: true` can coexist with a missing or old hold

The headline of G-04-9 says the API never answers `complete: true` while holds may be missing. It holds as the author's later decisions narrow it. These cases are recorded decisions, not gaps:

- D-43 (6): while board saves keep failing, the row keeps its last saved value, which can be complete (error in the Event Log every cycle).
- D-43 (8): after a live start, a zone that was open before is not held again until it is humid for `ConsecutiveHours` samples in a row. README says so.
- D-44: while weather fetches keep failing, the board keeps its last saved value; `lastHour` shows its age. README says so.

One shorter window is not named by a decision: review IN-11 (a live sample that skipped an hour restarts the count in memory only, so the row keeps its previous value for at most `SYNCTIMEOUT`, 30 s, while that sample is in flight). Info.

### Advisory (New Scope, Unevidenced)

None. No new blocker was raised.

### Required Artifacts

`verify.artifacts` on the 19 plans: 81 of 81 passed. `Service`, `Process`, `SampleResponse`, `BoardState`, `Lot/Stock`, `Lot/Next`, `Lot/Packable`, `API/Lots` and the test probes were read: substantive and wired.

### Key Link Verification

`verify.key-links`: 39 of 43 verified by the tool. The other four (04-06, 04-08, 04-10, 04-15) were not evaluated because their patterns are not valid RE2; checked by reading and by the passing tests: WIRED (for 04-15, `SaveBoard` writes `BoardState` through `BoardIncomplete` and `BoardEvaluated`).

### Data-Flow Trace (Level 4)

| Data | Source | Real data | Status |
|---|---|---|---|
| Lots, quantities, expiry | `SC_Data.ProductInventory` joined to `BasketRiskLotZone` | yes | FLOWING |
| Basket components | `SC_Data.BOM`, `SC_Data.Product` | yes | FLOWING |
| Holds | `SC_Data.Issue` | yes | FLOWING |
| humidityBoard | `BasketRisk_Humidity.BoardState`, written by the running Service, read twice per request | yes | FLOWING |
| HoursNeeded | `ConsecutiveHours` of the Process, on its answer | yes | FLOWING |
| Today and window | production settings | yes | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Full IRIS suite (once) | `bash scripts/run_tests.sh` | 16 classes, 176 methods passed, `All PASSED` | PASS |
| Host tests | `python3 -I scripts/test_*.py` | 26, 48, 9, 13, 17 OK | PASS |
| Lot check | `bash scripts/check_lots.sh` | `CHECK-LOTS-OK cases=13` | PASS |
| OpenAPI keys | `python3 -I scripts/check_openapi.py` | `OPENAPI-KEYS-OK cases=13` | PASS |
| Humidity board | `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` | `CHECK-HUMIDITY-OK` | PASS |
| Independent recomputation | verifier script over `dataset/*.csv` and `data/zone-expected.json` | 24 requests, 0 differences | PASS |
| REST edges | missing and empty item, lower case, SQL text, non-basket id, wrong methods, anonymous | contract statuses | PASS |
| README Try it | 5 command blocks rerun | 5 of 5 identical | PASS |
| WR-06 reproduction | rolled-back probe transaction: save of hour 14 fails, then a lost send at 15 | row `0 2026-11-26T13:00`, nothing owed, last answered hour 14 | confirms WR-06 |

The production report, settings, board row, holds, 3 issues, 120 lot links and 4 zone rows were identical before and after the suite and after the reproduction. No host was restarted, enabled, disabled or reconfigured, nothing was compiled and no source file was modified.

### Probe Execution

No `scripts/*/tests/probe-*.sh` exists or is declared.

### Test Quality Audit

| Tests | Requirement | Circular | Assertion level | Verdict |
|---|---|---|---|---|
| `LotServiceTest`, `LotApiTest`, `LotRuleTest` | LOT-01 to LOT-04 | No (key from the Python oracle) | value | OK. `TestContext` only checks the board is valid (IN-10); no test drives `Next()` and `Packable()` with a changing board (IN-13) |
| `ReplayRetryTest`, `ServiceTest` | LOT-03 | No | behavioral | OK. Live cycles run through real `OnProcessInput`; mode, hour, fetch failure and send are seams |
| `test_lot_oracle.py`, `check_lots.sh` | EVAL-02 | No | value | OK |

Disabled tests: none found. Circular patterns: none.

### Requirements Coverage

| Requirement | Source plans | Description | Status | Evidence |
|---|---|---|---|---|
| LOT-01 | 03, 04, 05, 07, 09, 12 | `/lots/next` earliest-expiring, skipping expired and within 21 days | SATISFIED | truths 1, 17, 33 |
| LOT-02 | 04, 06, 07, 09, 12 | `packable` lots used and baskets today | SATISFIED | truths 2, 19, 20 |
| LOT-03 | 01 to 06, 08 to 19 | only good stock; lots in a zone with an open issue excluded | SATISFIED | truths 3, 6, 16, 29, 39 to 50 |
| LOT-04 | 01, 05, 06, 07, 12, 13, 16, 18 | rules in service classes; parameterized SQL | SATISFIED | truths 4, 14, 36, 48 |
| EVAL-02 | 03, 04, 07, 09, 13, 18 | about 10 queries recorded before running, checked by independent SQL | SATISFIED | truths 5, 13, 25, 37, 55 |

All five IDs appear in plan frontmatter and map to Phase 4 in REQUIREMENTS.md. No orphaned requirement.

### Prohibitions

Prohibitions of plans 04-01 to 04-13 were resolved by the author in UAT tests 3 to 7 and 13 to 16. New since then, test tier, flagged `unverified` fail-closed (no wired check descriptor):

| Plan | Prohibition (short) | Evidence seen |
|---|---|---|
| 14 | no threshold or setting added or changed; ConsecutiveHours only read | diff `9175e35..HEAD`; settings read: 50, 60, 2, 2, 3600, CallInterval 2 |
| 15 | no threshold or setting added or changed | same |
| 16 | tests write no issue, board row or setting of the running production | `TestBoardReadTwice*` roll back; production snapshot identical |
| 16 | answer key not edited, no case added | key last changed in 2d6ce3a; 13 cases |
| 17 | only the three BasketRisk hosts restarted; no setting or foreign issue changed | 04-NOTES record; `@@OTHER 0`, CallInterval 2 (limited evidence) |
| 19 | no threshold or setting added or changed | diff |

The judgment-tier items of 04-14, 04-15, 04-18 and 04-19 are in `human_verification`.

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts (44 of 44).

### Anti-Patterns Found

No `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` or `PLACEHOLDER` in the files changed since `9175e35`.

Open findings of 04-REVIEW.md, weighed against the must-haves:

| Finding | Where | Verifier reading | Breaks a must-have | Severity |
|---|---|---|---|---|
| WR-06 | `Service.cls` 280 to 293 | Reproduced. Needs a failed board save followed by a failed send. `lastHour` falls behind the last answered sample (D-39, D-41 (2)); `complete` stays false, the safe side. The code follows "a newer value replaces the kept one" (D-43 (6)) and truth 45 as written | No | Warning |
| WR-07 | `Service.cls` 143, 237 | Confirmed by reading: the next poll is timed from the end of the previous send, so the poll minute drifts until a clock hour gets none; D-44 then restarts the count and the board warns although nothing failed. A `LivePollSeconds` of 7200 or more would never let a live board complete with ConsecutiveHours 2. Errs on the safe side for `complete`; that hour of weather is also never evaluated. Live mode only; default replay and demo unaffected | No | Warning, author decision |
| WR-02 | `Stock.cls` 214 to 235 | Still present by reading: a second zone link row for a lot would count it twice. Current data: 120 rows, 120 distinct lots, as the Phase 3 setup builds them | No, on the data the setup builds | Warning |
| IN-11 | `Service.cls` 200 to 212 | See "Windows" above | No | Info |
| IN-12 | `Service.cls` 10 to 12 | Confirmed: "never sends the same hour twice" contradicts the retry rule at lines 14 to 17 | No | Info |
| IN-13 | `API/Lots.cls` 31, 69 | Confirmed: dropping the board source argument would reopen WR-03 with no failing test | No | Info |
| IN-07 | live mode date | API uses the `Today` setting (D-04), live samples use the UTC date | No | Info |
| IN-01 to IN-06, IN-10 | various | Not re-assessed beyond the review text, except IN-10 above | No | Info |

04-REVIEW-DISPOSITION.md shows 14 findings open.

### Human Verification Required

1. **README "Humidity board" read** (UAT test 11).
2. **README "Lot API" read** (UAT test 12; can be done together with item 1).
3. **Triage of WR-06, WR-07 and WR-02.** WR-07 is worth deciding before the demo if live mode is to be shown.
4. **Judgment prohibition "production not restarted"** (04-14, 04-15, 04-19).
5. **Judgment prohibition 04-18, README outputs copied from a run.**
6. **Judgment prohibition 04-18, no new figure in README or openapi.**
7. **Six test-tier prohibitions** of plans 04-14 to 04-19.

### Gaps Summary

No blocking gap. Both endpoints work on the running board and agree with the answer key, independent SQL and an independent recomputation. Gaps G-04-9 and G-04-10 are closed in the code as D-42 to D-44 describe, with live and replay cycle tests that pass. No open review finding breaks a must-have. What remains belongs to the author: two README reads, the triage of three open warnings and the flagged prohibitions.

---

_Verified: 2026-12-05T01:45:27Z_
_Verifier: Claude (gsd-verifier)_
