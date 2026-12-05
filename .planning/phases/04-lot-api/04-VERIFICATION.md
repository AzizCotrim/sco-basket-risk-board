---
phase: 04-lot-api
verified: 2026-12-05T12:40:00Z
status: human_needed
score: 95/96 must-haves verified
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
  - .planning/phases/04-lot-api/04-20-PLAN.md
  - .planning/phases/04-lot-api/04-20-SUMMARY.md
  - .planning/phases/04-lot-api/04-21-PLAN.md
  - .planning/phases/04-lot-api/04-21-SUMMARY.md
  - .planning/phases/04-lot-api/04-22-PLAN.md
  - .planning/phases/04-lot-api/04-22-SUMMARY.md
  - .planning/phases/04-lot-api/04-23-PLAN.md
  - .planning/phases/04-lot-api/04-23-SUMMARY.md
  - .planning/phases/04-lot-api/04-24-PLAN.md
  - .planning/phases/04-lot-api/04-24-SUMMARY.md
  - .planning/phases/04-lot-api/04-25-PLAN.md
  - .planning/phases/04-lot-api/04-25-SUMMARY.md
  - .planning/phases/04-lot-api/04-26-PLAN.md
  - .planning/phases/04-lot-api/04-26-SUMMARY.md
  - .planning/phases/04-lot-api/04-27-PLAN.md
  - .planning/phases/04-lot-api/04-27-SUMMARY.md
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
covered_digest: "v4:sha256:6ece8011a636f31703496a2bbfb52e34b3aa3b901ae07418cd22845769f21621"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 47
  total: 47
  not_honored: []
re_verification:
  previous_status: human_needed
  previous_score: 77/79
  gaps_closed:
    - "G-04-22 / WR-08: a live clock hour before the last answered one is neither sent nor counted, with a warning and the board saved incomplete (D-47); truth 39 is verified again"
    - "G-04-22 / WR-09: the redundant condition left the live poll gate"
    - "G-04-22 / IN-15: README and openapi name a weather answer without the hour as a cause of a skipped live hour"
    - "G-04-23: a test shows that a Service start drops an owed board value; truth 68 is verified"
  gaps_remaining: []
  regressions: []
human_verification:
  - test: "Decide WR-10. Live mode: hour 14 answered and complete; nothing sent at 15; the send at 16 gets no answer but the Process evaluates it; the clock is set back to 15 and then reaches 16 again"
    expected: "The author states whether the clock rule must compare with the last hour sent (review proposal, no new number), or accepts the residual path. Today: board complete 1 at 16 after the zones evaluated one hour since the gap; on a forward clock the same weather leaves it incomplete and opens the zone one hour later. Verifier recommendation: fix with a test before feature freeze (12-14), because the error is on the unsafe side and it is the failure the author already chose to fix in WR-08; accepting it with one README sentence is defensible given the three coinciding conditions"
    why_human: "D-47 names the last live hour answered. Changing the comparison changes the author's rule; the verifier does not choose it"
  - test: "04-27 human-check: read the new 'A clock set back' bullet and the 'A live hour with no sample' parenthesis of the Humidity board rule as Sam on a December Monday"
    expected: "You understand what a clock set back does to the live board, what the Event Log warning tells you and when the board turns complete again. Note while reading: the README says 'last evaluated hour', the Event Log message says 'last answered hour'. Verifier recommendation: pass, the bullet matches the code for D-47; if WR-10 is fixed, this bullet changes with it"
    why_human: "Usability judgment"
  - test: "04-24 human-check (passed in UAT test 24): read the live poll paragraph in 'Replay and live' and the Live and 'A live hour with no sample' bullets as Sam"
    expected: "Recorded pass. The parenthesis changed since (IN-15, asked for in that test). Verifier recommendation: confirm together with the 04-27 read"
    why_human: "Usability judgment"
  - test: "04-13 and 04-18 human-check (passed in UAT test 25): read the 'Humidity board' rule and the Try it outputs as Sam, in replay and in live mode"
    expected: "Recorded pass. One bullet was added since. Verifier recommendation: confirm together with the 04-27 read"
    why_human: "Usability judgment"
  - test: "04-07 and 04-18 human-check (passed in UAT test 26): read the README 'Lot API' section as Sam, run the first curl command and read the packable example"
    expected: "Recorded pass. Try it blocks unchanged. Verifier recommendation: carry the pass, nothing to reread beyond the 04-27 bullet"
    why_human: "Usability judgment"
  - test: "Judgment prohibition 04-25: 'The running production is not restarted by this plan; a restart is the author's decision in 04-26'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (Service start lines in the Event Log at 11:15:30 and 12:19:37 UTC only; 04-25 ran from 12:11 to 12:15). Recommendation: held"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-27: 'No README Try it output block is edited and no value is typed or adjusted by hand'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (the diff since 977b34b touches no Try it block). Recommendation: held"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-27: 'No new threshold, duration, poll interval or KPI figure appears in the README or openapi text'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (the added sentences carry no number). Recommendation: held"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Acknowledge the test-tier prohibitions of plans 04-25 (no setting added or changed) and 04-26 (only the three BasketRisk hosts restarted; no container, SCO host, setting or foreign issue changed)"
    expected: "Accept the verifier evidence per item, or ask for a wired enforcement check. Recommendation: accept; the 'no SCO host touched' part rests on the 04-NOTES record"
    why_human: "unverified-prohibition: neither carries a wired check descriptor, so each is flagged fail-closed even where checks passed"
---

# Phase 4: Lot API Verification Report

**Phase Goal:** As Sam, I want to ask which lot to use next and how many baskets I can pack today, so that I ship good stock first.
**Verified:** 2026-12-05T12:40:00Z
**Status:** human_needed
**Re-verification:** Yes, after gap closure plans 04-25 to 04-27 (UAT gaps G-04-22 and G-04-23)

The previous report had no `gaps:` section; the gaps come from 04-UAT.md tests 22 to 24. Truths 1 to 79 got a regression pass (39 and 68, not counted before, got a full check), truths 80 to 96 a full check.

## Verdict in short

The phase goal is achieved on the running demo board (replay, the default). Both endpoints answer, agree with the answer key and independent SQL, and the two UAT gaps are closed as D-47 describes them, with passing tests. No blocking gap. One truth is not counted: the closing clause of gap G-04-22 ("a clock set back never turns the board complete") has a counterexample in live mode (review WR-10), now reproduced. It needs three conditions together and lies outside the wording of D-47, so the author decides. If the author reads "never" literally, truth 96 is FAILED and the phase has a gap.

## Note on MVP mode

`user-story.validate` returns false for the goal because it reads "As Sam, ..." instead of "As a ...". As in the earlier passes, the verification was not refused: role, capability and outcome are all present. To follow the rule strictly, run `/gsd-mvp-phase 4`.

## User Flow Coverage

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Sam asks which lot is next | The FEFO lot, its zone and any humidity flag | PART004 today: lot `d205327a`, STORAGE, alert flag, 4 skipped lots | pass |
| Sam asks how many baskets he can pack | Count, limiting components, sentence | REST today: 0, 0, 126, 0, 1270, 980, 0, 0 (PROD001 to PROD008) | pass |
| Sam sees which lots each component uses | Lots and quantities | `CHECK-LOTS-OK cases=13` | pass |
| Sam knows whether the humidity holds are complete | `humidityBoard` in both answers | `complete: true`, `lastHour: 2026-11-26T17:00` in replay. Live mode has the open WR-10 case | pass (replay), see truth 96 (live) |
| Outcome: "so that I ship good stock first" | Expired, expiring and held stock never counts | Lot check against independent SQL | pass |

## Goal Achievement

### Observable Truths

Truths 1 to 5 are the ROADMAP success criteria; 6 to 79 come from plans 04-01 to 04-24; 80 to 95 from plans 04-25 to 04-27; 96 is the part of the UAT gap truth G-04-22 that the plan truths do not restate.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | SC1: `/lots/next` returns the earliest-expiring lot, skipping expired and expiring lots | VERIFIED | Lot check three ways run today; `LotServiceTest` in the full suite |
| 2 | SC2: `packable` returns the lots used and the baskets that can be assembled today | VERIFIED | 8 baskets read through REST today; lot check |
| 3 | SC3: expired, expiring and humidity-held lots are not packable | VERIFIED | Lot check run today; `LotServiceTest` in the full suite |
| 4 | SC4: service classes and REST agree; SQL characters are data | VERIFIED | `CHECK-LOTS-OK cases=13`; SQL-text item answers 404 today |
| 5 | SC5: about 10 lot queries written before running, equal to independent SQL | VERIFIED | 13 cases; `data/` unchanged since 977b34b, last key commit 2d6ce3a |
| 6 | 04-01: unlinked soft lot fails the preflight and changes nothing | VERIFIED | Full suite (orchestrator run just before this pass); 120 links, 120 distinct lots |
| 7 | 04-01: soft list bound whole; Phase 3 WR-03 and WR-05 fixed | VERIFIED | Full suite; class unchanged |
| 8 | 04-02: refused or unanswered action is Pending 1; repeated hour re-emits only the unapplied action | VERIFIED | Full suite (orchestrator run just before this pass) |
| 9 | 04-02, G-04-8: Pending 1 also when Step or MarkApplied fails | VERIFIED | Full suite (orchestrator run just before this pass) |
| 10 | 04-02: the Service resends the stop hour until applied, then logs replay complete | VERIFIED | `ReplayRetryTest` passed in the verifier's own run |
| 11 | 04-03: `ExpiryWindowDays` setting, default 21 | VERIFIED | `Status()` shows `ExpiryWindowDays=21` |
| 12 | 04-03: hosts run the code; board in state A | VERIFIED | `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3` today; 31 non-test classes exported from IRIS equal to `src/` (storage blocks ignored) |
| 13 | 04-04: stdlib oracle, approved cases and boundaries | VERIFIED | `test_lot_oracle.py` 48 OK today |
| 14 | 04-05: web application idempotent, password only, GET only | VERIFIED | POST 405, anonymous 401 today |
| 15 | 04-05: Today and window from settings, no URL override | VERIFIED | `Stock.Context` unchanged |
| 16 | 04-05: held soft lots flagged, not skipped; closing releases | VERIFIED | Full suite (orchestrator run just before this pass) |
| 17 | 04-05: 400/404, id resolution, FEFO order | VERIFIED | REST edge requests today |
| 18 | 04-05: missing soft link 503; bad context or failed read 500 | VERIFIED | Full suite (orchestrator run just before this pass) |
| 19 | 04-06: per-component rules, sums, ties, independence | VERIFIED | Full suite (orchestrator run just before this pass); lot check |
| 20 | 04-06: cases 8 to 13, release, errors never give a count | VERIFIED | Full suite (orchestrator run just before this pass) |
| 21 | 04-07: `check_lots.sh` compares three ways and proves 401 | VERIFIED | Run today |
| 22 | 04-07: README "Lot API", `openapi.json`, notes | VERIFIED | `openapi.json` and README read; `OPENAPI-KEYS-OK cases=13`; Try it blocks not edited |
| 23 | G-04-2: both endpoints expose the board state, so an incomplete board is not read silently as free stock | VERIFIED | Field and warning work. Windows: see "Windows" below |
| 24 | 04-09: oracle places humidityBoard in 200 bodies only, warns when incomplete | VERIFIED | Host tests |
| 25 | 04-09: key regenerated by the oracle | VERIFIED | Last commit of the key 2d6ce3a |
| 26 | 04-09: `openapi.json` HumidityBoard in both responses | VERIFIED | `OPENAPI-KEYS-OK` |
| 27 | 04-10: board persisted per Service host, readable by the API | VERIFIED | Row `BasketRisk.Humidity.Service 1 2026-11-26T17:00` |
| 28 | 04-10: replay board complete only at replay complete with the last hour at the stop hour | VERIFIED | `ReplayRetryTest` passed today |
| 29 | D-42: live board complete only when nothing is pending and at least ConsecutiveHours samples were answered | VERIFIED | `ReplayRetryTest` passed today |
| 30 | 04-10: a start marks the board incomplete and keeps lastHour; the Reset sample waits for that save | VERIFIED | `ReplayRetryTest` passed today |
| 31 | 04-10: test probes write only their own row | VERIFIED | State snapshot identical before and after the verifier's probe; no probe row or TESTZONE row left |
| 32 | 04-11: author reply recorded, state A rebuilt | VERIFIED | 04-NOTES |
| 33 | 04-12: both endpoints carry humidityBoard, read per request | VERIFIED | `API/Lots.cls` unchanged; REST bodies today |
| 34 | 04-12: incomplete board appends the warning | VERIFIED | `LotServiceTest` passed |
| 35 | 04-12: never evaluated board is false and null; invalid board is 500 | VERIFIED | `LotServiceTest` passed |
| 36 | 04-12: rule stays in `BasketRisk.Lot`; full suite passes | VERIFIED | `API/Lots.cls` unchanged; orchestrator suite All PASSED |
| 37 | 04-13: `check_lots.sh` compares the board | VERIFIED | OK cases=13 |
| 38 | 04-13: README board rule, rebuild window and warning; WR-01 recorded fixed | VERIFIED | README and disposition read |
| 39 | 04-14, D-43 (1): the count starts at every start, the Reset sample is the first counted, a repeated hour counts nothing | VERIFIED | WR-08 closed by D-47: the sequence H, H-1, H now counts H once (`TestLiveEarlierHourIsNotSent` passed today). `TestLiveRepeatedHourCountsOnce`, `TestLiveRestartStartsTheCountAgain` passed. The separate WR-10 path is truth 96 |
| 40 | 04-14: ConsecutiveHours arrives as `HoursNeeded`; an invalid number never completes the board | VERIFIED | `Process.cls` unchanged; `ReplayRetryTest` passed |
| 41 | 04-14, G-04-10: live cycle tests through seams | VERIFIED | `ReplayRetryTest` passed today |
| 42 | 04-14, 04-15, 04-19: probes write only the probe board row and the TESTZONE row | VERIFIED | Snapshot assertions passed |
| 43 | 04-15, WR-05: a not-evaluated answer is handled like a failed send | VERIFIED | `ReplayRetryTest` passed today |
| 44 | 04-15: an evaluated but unapplied action answers NotEvaluated 0 and keeps D-31 | VERIFIED | `ReplayRetryTest` passed today |
| 45 | 04-15, WR-04: an unsaved board value is saved again at every cycle; only the Reset sample waits | VERIFIED | `ReplayRetryTest` passed today |
| 46 | 04-16, WR-03: an answer is complete only when the reads before and after the issues agree | VERIFIED | Full suite (orchestrator run just before this pass) (REST wiring by reading, IN-13) |
| 47 | 04-16: a failed or invalid second read answers 500 | VERIFIED | Full suite (orchestrator run just before this pass) |
| 48 | 04-16: calls with their own board and no source keep it; the 13 key cases hold | VERIFIED | `CHECK-LOTS-OK cases=13` |
| 49 | 04-19, D-43 (9): an abandoned live hour restarts the count; a retry of the same hour keeps it | VERIFIED | `TestLiveLostHourRestartsTheCount` passed today; the not-evaluated variant is in the same class |
| 50 | 04-19, D-44: a skipped hour restarts the count; a failed fetch alone changes nothing | VERIFIED | `TestLiveUnpolledHourRestartsTheCount` and the other skipped-hour tests passed today |
| 51 | 04-14, 04-19: no new number or setting; replay rule unchanged | VERIFIED | No SETTINGS line and no `Setup` file changed since 977b34b; replay branch not in the diff |
| 52 | 04-19, IN-08: the Service header states the board rules once | VERIFIED | Header read; it now also states the clock rule |
| 53 | 04-17: author answered the restart checkpoint first | VERIFIED | 04-NOTES |
| 54 | 04-17: restart verified in state A | VERIFIED | 04-NOTES; superseded by the 04-23 and 04-26 restarts |
| 55 | 04-18: suite and checks pass on the restarted production | VERIFIED | Suite and checks pass on the production restarted in 04-26 |
| 56 | 04-18: openapi `HumidityBoard.complete` states the replay, live, restart and two-read rules; version 1 | VERIFIED | Read; skipped-hour wording extended by 04-27; version 1 |
| 57 | 04-18: README "Humidity board" rule | VERIFIED | Read; one bullet extended and one added by 04-27 |
| 58 | 04-18: README outputs match a run; dispositions recorded | VERIFIED | No Try it block edited; PART004 and PROD002 fields read today match the printed output; dispositions recorded |
| 59 | 04-20: a lot with a second zone link row (same or other zone) makes both endpoints answer 500; every lot with stock; a missing link stays 503 | VERIFIED | Full suite (orchestrator run just before this pass); `Stock.cls` unchanged |
| 60 | 04-20: with one link row per lot nothing changes; the extra row only lives in a rolled-back transaction | VERIFIED | 120/120 links; `CHECK-LOTS-OK cases=13` |
| 61 | 04-20: the humidity pipeline is unchanged; its double count is a recorded known limitation | VERIFIED | `Exposure`/`Impact` not in the diff; README "One link row per lot"; 04-NOTES `KNOWN LIMITATION (D-46 (5))` |
| 62 | 04-21, WR-07: a new clock hour is polled at once; LivePollSeconds only spaces repeated polls of the answered hour, which send and count nothing | VERIFIED | `TestLiveNewHourIsPolledAtOnce` passed. D-47 now limits "new" to a later hour; an earlier one is refused (truth 80) |
| 63 | 04-21: failed fetch, failed send and not-evaluated answer keep the last live hour; the next cycle polls again | VERIFIED | `TestLiveFailureIsRetriedAtTheNextCycle` passed today |
| 64 | 04-21: exactly one Event Log warning per count restart, none otherwise | VERIFIED | `ReplayRetryTest` passed today |
| 65 | 04-21: no number or setting changed; header and setting doc state the rule | VERIFIED | `LivePollSeconds` default 3600; no setting changed since |
| 66 | 04-22, WR-06: an owed answered hour survives a failed send, with complete 0 | VERIFIED | `ReplayRetryTest` passed today |
| 67 | 04-22: the carry applies in replay and to every not-complete save; the replay turns complete only when declared complete | VERIFIED | `ReplayRetryTest` passed today |
| 68 | 04-22: a Service start still drops any owed value | VERIFIED | Now tested: `TestStartDropsAnOwedBoardValue` passed today (owes hour 3, lets saves work, calls `OnInit`, asserts nothing owed, row not complete with the stored hour, hour 3 never written). The mutation run is recorded in 04-25-SUMMARY (not repeated, it changes code) |
| 69 | 04-22: no setting or number added; probes write only their own rows | VERIFIED | Diff; snapshot identical |
| 70 | 04-23: the author answered before any production change; reply recorded verbatim | VERIFIED | 04-NOTES `APPROVED_REVIEW_RESTART=yes` (the "not now" branch does not apply) |
| 71 | 04-23: restarted hosts rebuilt state A, board complete at 17:00, new jobs | VERIFIED | 04-NOTES `VERIFIED-REVIEW-RESTART=1`; superseded by the 04-26 restart (truth 88) |
| 72 | 04-23: no setting changed; CallInterval 2 | VERIFIED | `Status()` today |
| 73 | 04-24: full suite, lot check and openapi check pass | VERIFIED | Orchestrator suite All PASSED; `CHECK-LOTS-OK` and `OPENAPI-KEYS-OK` run today |
| 74 | 04-24: README "Replay and live" states the live poll rule | VERIFIED | README read |
| 75 | 04-24: README Live bullet gives the rebuild time in UTC hours; skipped-hour bullet names the restart warning | VERIFIED | README read; skipped-hour parenthesis extended by 04-27 |
| 76 | 04-24: openapi names the two causes in the README words; version 1 | VERIFIED | Superseded by truth 92: three causes, same words in both files; version 1 |
| 77 | 04-24: the D-46 (5) limitation is in the README and 04-NOTES | VERIFIED | Both read |
| 78 | 04-24: `VERIFIED-REVIEW-FIXES=1`; WR-02, WR-06, WR-07 recorded fixed | VERIFIED | Files read; WR-02, WR-06, WR-07 still recorded fixed |
| 79 | 04-24: no new figure in the README; no Try it output changed | VERIFIED | The diff since 977b34b adds no figure and touches no Try it block |
| 80 | 04-25, D-47: a live clock hour earlier than the last answered one sends and counts nothing, writes one warning naming both hours and saves the board not complete | VERIFIED | `Service.cls` lines 154 to 159; `TestLiveEarlierHourIsNotSent` passed today |
| 81 | 04-25: the review's sequence (H answered, back to H-1, forward to H, then H+1) gives one send until H+1, then count 2 and a complete board | VERIFIED | `TestLiveEarlierHourIsNotSent` passed today |
| 82 | 04-25: a complete live board turns not complete under a clock set back, one warning per such cycle; after a start the earlier hour is sent first, with Reset | VERIFIED | `TestLiveEarlierHourAfterACompleteBoard` passed today |
| 83 | 04-25, G-04-23: a Service start drops any owed board value and the old owed hour is never written | VERIFIED | `TestStartDropsAnOwedBoardValue` passed today |
| 84 | 04-25, WR-09: the poll gate keeps only the two conditions that can differ; the other humidity tests pass | VERIFIED | `Service.cls` line 162; `ReplayRetryTest` and `ServiceTest` (40 methods) passed in the verifier's run, full suite by the orchestrator |
| 85 | 04-25: no threshold, number or setting changed; the header states the clock rule; probes write only their own rows | VERIFIED | Diff; header lines 13 to 15; snapshot identical |
| 86 | 04-26: the author answered the restart checkpoint before any production change; reply verbatim | VERIFIED | 04-NOTES `APPROVED_CLOCK_RESTART=yes`, pre-restart jobs read at 12:19:18Z, restart at 12:19:36 |
| 87 | 04-26: after the restart the board is state A and issues that are not ours are unchanged | VERIFIED | `CHECK-HUMIDITY-OK` with `--other 0` run again today; `@@OTHER 0` |
| 88 | 04-26: board row complete 1 at 17:00; Service and Process in new jobs; `VERIFIED-CLOCK-RESTART=1` | VERIFIED | Row `1 2026-11-26T17:00`; jobs 10302 and 10303 (before: 3854, 3855); Service start line 12:19:37.082, after the 12:14:22 compile; no error or warning of the humidity hosts since |
| 89 | 04-26: no setting changed; CallInterval 2 | VERIFIED | `Status()` today |
| 90 | 04-26: the "not now" branch changes nothing | VERIFIED | Does not apply: the author approved |
| 91 | 04-27: full suite, lot check and openapi check pass on that production | VERIFIED | Orchestrator suite All PASSED; `CHECK-LOTS-OK cases=13`, `OPENAPI-KEYS-OK cases=13` run today |
| 92 | 04-27: the README states what a clock set back does in live mode | VERIFIED | "A clock set back" bullet and the pointer in "Replay and live"; it matches `Service.cls` for D-47 |
| 93 | 04-27, IN-15: README and openapi name a weather answer without the hour, in the same words; version 1 | VERIFIED | Diff; `info.version` 1 |
| 94 | 04-27: evidence with `VERIFIED-CLOCK-FIXES=1`; WR-08, WR-09, IN-15 fixed; other findings keep their disposition | VERIFIED | 04-NOTES and 04-REVIEW-DISPOSITION read; the later review added WR-10, IN-16, IN-17 as open (15 open of 28) |
| 95 | 04-27: no new figure in README or openapi; no Try it block changed | VERIFIED | Diff since 977b34b |
| 96 | G-04-22 (UAT gap truth, closing clause): "so a clock set back never turns the board complete or counts an hour twice" | UNCERTAIN (WARNING) | Holds for an hour before the last answered one (truths 80 to 82). Counterexample reproduced when the later hour was sent, not answered and still evaluated by the Process (review WR-10): the board turns complete after a backward step although the zones evaluated one hour since the gap. Author decision requested |

**Score:** 95/96 truths verified (0 present, behavior-unverified; 1 uncertain).

### WR-10 assessment (clock set back after an unanswered send)

Reproduced with the repository test doubles in two rolled-back transactions, `LivePollSeconds` at its default 3600. The doubles' "lost" answer does not call the Process, so the late processing of the timed-out sample was simulated by handing the same hour (16:00) to the Process double right after it. Dry weather at 13:00 and 14:00, humid from 15:00.

| Cycle (clock hour) | Backward step: counted / board / lastHour / zone | Forward control: counted / board / lastHour / zone |
|---|---|---|
| 13:00, reset | 1 / 0 / 13:00 / none | 1 / 0 / 13:00 / none |
| 14:00 | 2 / 1 / 14:00 / none | 2 / 1 / 14:00 / none |
| 16:00, unanswered | 0 / 0 / 14:00 / none | 0 / 0 / 14:00 / none |
| 16:00 evaluated late | zone last hour 16:00, 1 hour at alert | zone last hour 16:00, 1 hour at alert |
| next cycle | 15:00: 1 / 0 / 15:00 / unchanged | 16:00: 1 / 0 / 16:00 / unchanged |
| last cycle | 16:00: 2 / **1** / 16:00 / **no issue**, 1 hour | 17:00: 2 / 1 / 17:00 / **critical**, 2 hours |

Both transactions were rolled back (`$tlevel` 0). The snapshot of zone states, humidity issues and board rows was identical before and after, no TESTZONE or probe row remained, and the production report still read complete.

| Question | Reading |
|---|---|
| Does a ROADMAP success criterion fail? | No. SC3 is about open issues; SC1 to SC5 hold |
| Do the 04-25 to 04-27 plan must-haves fail? | No. The code compares with the last hour answered, as D-47 says |
| Is any earlier promise touched? | Yes. The closing clause of G-04-22 (truth 96); the intent of D-44 and D-42 (complete only after `ConsecutiveHours` newly evaluated hours after a gap); D-43 (1) in effect (the hour 15 counts although no zone evaluated it); README "A sample that fails" ("complete again only after `ConsecutiveHours` new evaluated samples") |
| Is it a regression of this round? | No. Before D-47 any earlier hour passed; the round narrowed the path |
| Does it break the phase goal? | Not on the default replay board. It needs live mode (opt-in, D-19) and, together, an hour passed over, a later send without an answer that the Process still evaluates at least in part, and a clock set back between them |
| Severity | WARNING, not blocker: narrow trigger, no roadmap criterion fails, and the rule belongs to the author. It has deterministic evidence, so the author may rank it higher |
| Not checked | The variant with a zone not evaluated (several zones) was not run; a real timed-out Ensemble send was not produced |

The review's proposed fix (compare with `LastSentLiveHour`) would close the reproduced sequence by reading: 15:00 is refused and 16:00 counts as 1. It also keeps the board incomplete after any clock step behind an unanswered hour until the clock reaches that hour again, changes the warning text, two tests, the Service comment and the README, and needs another restart, which the author approves.

**This could also be accepted as a known limitation.** To do so, add to this frontmatter:

```yaml
overrides:
  - must_have: "G-04-22 (UAT gap truth, closing clause): so a clock set back never turns the board complete or counts an hour twice"
    reason: "{why the residual WR-10 path is acceptable}"
    accepted_by: "{name}"
    accepted_at: "{ISO timestamp}"
```

### Windows where `complete: true` can coexist with a missing or old hold

Recorded decisions, not gaps: D-43 (6) (board saves keep failing), D-43 (8) (zone open before a live start), D-44 (weather fetches keep failing). Not covered by a decision: WR-10 above, and IN-11 (a sample that skipped an hour restarts the count in memory only, so the row keeps its value for at most 30 s while it is in flight).

### Deferred Items

None. No open item is covered by a later phase of the roadmap.

### Advisory (New Scope, Unevidenced)

None. No new blocker was raised.

### Required Artifacts

`verify.artifacts` on the 27 plans: all passed. The code changed in this round (`Service.cls`, `ReplayRetryTest.cls`, README, openapi) was read: substantive and wired.

### Key Link Verification

`verify.key-links`: all links of 04-25 to 04-27 verified. Four earlier links (04-06, 04-08, 04-10, 04-15) are not evaluated by the tool because their patterns are not valid RE2; checked by reading and tests in earlier passes.

| From | To | Via | Status |
|---|---|---|---|
| `ReplayRetryTest.cls` | `Service.cls` | live cycles with the hour moved back | WIRED |
| `Service.cls` | `BoardState.cls` | clock rule calls `SaveBoard("",0)` | WIRED |
| `04-NOTES.md` | `data/humidity-expected.json` | restart check | WIRED |
| `README.md` | `04-CONTEXT.md` D-47 | "A clock set back" | WIRED |
| `04-REVIEW-DISPOSITION.md` | `04-UAT.md` | G-04-22 on the fixed rows | WIRED |

### Data-Flow Trace (Level 4)

| Data | Source | Real data | Status |
|---|---|---|---|
| Lots, quantities, expiry | `SC_Data.ProductInventory` joined to `BasketRiskLotZone` | yes | FLOWING |
| Basket components | `SC_Data.BOM`, `SC_Data.Product` | yes | FLOWING |
| Holds | `SC_Data.Issue` | yes | FLOWING |
| humidityBoard | `BasketRisk_Humidity.BoardState`, written by the running Service | yes | FLOWING |
| Today and window | production settings | yes | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Full IRIS suite | run by the orchestrator just before this pass, not repeated | All PASSED | PASS (reported) |
| Two named classes | `bash scripts/run_tests.sh ReplayRetryTest ServiceTest` | exit 0, 40 methods passed, 0 failed | PASS |
| Host tests | `python3 -I scripts/test_*.py` | 26, 48, 9, 13, 17 OK | PASS |
| Lot check | `bash scripts/check_lots.sh` | `CHECK-LOTS-OK cases=13` | PASS |
| OpenAPI keys | `scripts/check_openapi.py` | `OPENAPI-KEYS-OK cases=13` | PASS |
| Humidity board | `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` | `CHECK-HUMIDITY-OK` | PASS |
| Running code | classes exported from IRIS against `src/` | 31 compared, 0 differences | PASS |
| REST edges | missing and empty item, SQL text, non-basket id, POST, anonymous | 400, 400, 404, 404, 405, 401 | PASS |
| WR-10 sequence | rolled-back probe transactions | see table above | confirms WR-10 |

The verifier restarted, enabled, disabled or reconfigured no host, compiled no application class and modified no source file. The test run loaded the test classes; the class export used a temporary folder in the container, removed afterwards.

### Probe Execution

No `scripts/*/tests/probe-*.sh` exists or is declared.

### Test Quality Audit

| Tests | Requirement | Circular | Assertion level | Verdict |
|---|---|---|---|---|
| `LotServiceTest`, `LotApiTest`, `LotRuleTest` | LOT-01 to LOT-04 | No (key from the Python oracle) | value | OK. IN-10 and IN-13 remain |
| `ReplayRetryTest`, `ServiceTest` | LOT-03 | No | behavioral | OK. No test for a clock set back behind an unanswered hour (WR-10) |
| `test_lot_oracle.py`, `check_lots.sh` | EVAL-02 | No | value | OK |

Disabled tests: none seen. Circular patterns: none.

### Requirements Coverage

| Requirement | Source plans | Description | Status | Evidence |
|---|---|---|---|---|
| LOT-01 | 03, 04, 05, 07, 09, 12, 20 | `/lots/next` earliest-expiring, skipping expired and within 21 days | SATISFIED | truths 1, 17, 59 |
| LOT-02 | 04, 06, 07, 09, 12, 20 | `packable` lots used and baskets today | SATISFIED | truths 2, 19, 20, 59 |
| LOT-03 | 01 to 06, 08 to 27 | only good stock; lots in a zone with an open issue excluded | SATISFIED | truths 3, 16, 29, 59, 80 to 83. WR-10 concerns the completeness flag in live mode, not the exclusion of lots with an open issue |
| LOT-04 | 01, 05, 06, 07, 12, 13, 16, 18, 24, 27 | rules in service classes; parameterized SQL | SATISFIED | truths 4, 36, 59, 93 |
| EVAL-02 | 03, 04, 07, 09, 13, 18, 24, 27 | about 10 queries recorded before running, checked by independent SQL | SATISFIED | truths 5, 25, 37, 91 |

All five IDs appear in plan frontmatter, are mapped to Phase 4 in REQUIREMENTS.md and are accounted for. No orphaned requirement.

### Prohibitions

Prohibitions of plans 04-01 to 04-24 were resolved by the author in UAT (tests 3 to 7, 13 to 16, 18 to 21, 27 to 31). New since then:

| Plan | Tier | Prohibition (short) | Evidence seen |
|---|---|---|---|
| 25 | test | no threshold, duration or setting added or changed | no `Setup` file or SETTINGS line in the diff; `Status()`: 50, 60, 2, 2, 3600, CallInterval 2 |
| 25 | judgment | production not restarted by this plan | Event Log start lines; see human item |
| 26 | test | only the three BasketRisk hosts restarted; nothing else changed | containers not recreated (up since before the restart), `@@OTHER 0`, CallInterval 2; the rest from 04-NOTES |
| 27 | judgment | no Try it block edited | diff; see human item |
| 27 | judgment | no new figure | diff; see human item |

Test-tier items carry no wired check and stay flagged `unverified`.

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts (47 of 47). This is a text-coverage gate; it does not detect residual paths such as WR-10.

### Anti-Patterns Found

No `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` or `PLACEHOLDER` in the code, docs, scripts or data changed since 977b34b.

| Finding | Where | Verifier reading | Severity |
|---|---|---|---|
| WR-10 | `Service.cls` 155 | Reproduced, see above | Warning, author decision |
| IN-07 | live mode date | API uses `Today`, live samples use the UTC date | Info |
| IN-11 | `Service.cls` live restart block | Still present | Info |
| IN-14 | `Service.cls` `OnProcessInput` | Method length | Info |
| IN-16 | `docs/openapi.json` | The `complete` description does not mention a clock set back (by reading) | Info |
| IN-17 | `Service.cls` property comments | `LastLiveHour` and `LastHour` say "handed to the Process" but are set only on an answer | Info |
| IN-01 to IN-06, IN-10, IN-12, IN-13 | various | Not re-assessed | Info |

04-REVIEW-DISPOSITION.md shows 15 findings open of 28.

### Human Verification Required

1. **WR-10 rule** (truth 96). Recommendation: fix with a test before feature freeze; the error is on the unsafe side and the change adds no number. Accepting it as a limitation is defensible because three conditions must coincide in live mode.
2. **04-27 README read** (new). Recommendation: pass.
3. **04-24 README read** (UAT test 24, passed). Confirm with item 2.
4. **Humidity board read** (UAT test 25, passed). Confirm with item 2.
5. **Lot API read** (UAT test 26, passed). Carry the pass.
6. **Judgment prohibition 04-25**, production not restarted. Verifier: held.
7. **Judgment prohibition 04-27**, Try it outputs not edited. Verifier: held.
8. **Judgment prohibition 04-27**, no new figure. Verifier: held.
9. **Test-tier prohibitions** of plans 04-25 and 04-26. Recommendation: accept.

### Gaps Summary

No blocking gap. G-04-22 is closed as D-47 describes it and G-04-23 has its test. The review of this round found one residual path to a board that reads complete too early (WR-10), reproduced here with a simulated late processing; it is the only truth not counted and its rule is the author's. 04-UAT.md still lists G-04-22 and G-04-23 as failed; updating it is outside this report.

---

_Verified: 2026-12-05T12:40:00Z_
_Verifier: Claude (gsd-verifier)_
