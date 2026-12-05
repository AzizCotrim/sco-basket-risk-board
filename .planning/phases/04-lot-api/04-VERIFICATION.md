---
phase: 04-lot-api
verified: 2026-12-05T11:36:45Z
status: human_needed
score: 77/79 must-haves verified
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
covered_digest: "v4:sha256:205ae618cd2b8fd9e8b9dfbc6e4781c5ace3f1078347a9ccfaf6e64c65a3bee2"
behavior_unverified: 1
overrides_applied: 0
decision_coverage:
  honored: 46
  total: 46
  not_honored: []
re_verification:
  previous_status: human_needed
  previous_score: 58/58
  gaps_closed:
    - "G-04-17 / WR-02: a lot with a second zone link row is refused by both lot endpoints (D-45, D-46 (5))"
    - "G-04-17 / WR-06: an owed answered hour is carried into a newer not-complete board save (D-45, D-46 (6))"
    - "G-04-17 / WR-07: on a forward-moving clock a new live hour is polled at once, LivePollSeconds only spaces repeated polls of the answered hour, one Event Log warning per count restart (D-45, D-46 (1) to (4))"
  gaps_remaining: []
  regressions:
    - "WR-08: a live clock set back to an earlier hour now passes the poll gate, is sent and is counted (the previous gate blocked it). Reproduced. Truth 39 moved from VERIFIED to UNCERTAIN, author decision requested"
behavior_unverified_items:
  - truth: "04-22: a Service start still drops any owed board value (D-21, D-41 (2))"
    test: "Put BoardOwed 1 with an owed hour on a Service probe, call OnInit, then read BoardOwed and the board row"
    expected: "BoardOwed 0, the row complete 0 with its stored lastHour unchanged; the old owed hour is never written"
    why_human: "Cleanup invariant that no test in the repository exercises. The verifier observed it holding in a rolled-back probe transaction; the author chooses a test or an override"
human_verification:
  - test: "Decide WR-08. In live mode, answer hour H right after a start, set the clock back to H-1, then forward to H again"
    expected: "The author states the rule for a live hour earlier than the last answered one. Today: board complete 1 after H-1 although the zones evaluated one hour only, and H is counted a second time. Verifier recommendation: fix with a test before feature freeze (12-14), for example by neither sending nor counting an earlier hour (the review's proposal, no new number), because the error is on the unsafe side (soft lots can read as good with complete true). WR-09 sits on the same line"
    why_human: "D-45 says the Service polls when the clock hour differs; D-43 (1) says a sample counts once and D-42 ties complete to answered samples. No decision covers a clock that moves back. The verifier does not choose the rule"
  - test: "04-22: a Service start drops any owed board value (present, behavior not exercised by a repository test)"
    expected: "Add one test, or accept by override. Verifier recommendation: add the test (the author chose a test over an override in UAT tests 8 and 10); a rolled-back probe run today showed owed 0, board 0, lastHour kept"
    why_human: "No pre-existing test exercises the cleanup; presence of the assignment in OnInit is not behavioral evidence"
  - test: "04-24 human-check: Read the new live poll paragraph in \"Replay and live\" and the Live and \"A live hour with no sample\" bullets of the Humidity board rule as Sam on a December Monday: confirm you understand when a live board turns complete after a start and what the Event Log warning tells you."
    expected: "The new text is clear enough to act on. Note while reading: the two named causes of a skipped hour leave out a weather answer without the current hour (review IN-15)"
    why_human: "Usability judgment"
  - test: "04-13 and 04-18 human-check (UAT test 11): read the \"Humidity board\" rule and the Try it outputs as Sam on a December Monday and confirm you would understand from humidityBoard and the summary when the numbers are complete and when to check again before shipping, in replay and in live mode"
    expected: "Passed in UAT test 11 on 2026-12-04. Two bullets changed since (04-24), so it can be confirmed together with the 04-24 read"
    why_human: "Usability judgment"
  - test: "04-07 and 04-18 human-check (UAT test 12): read the README \"Lot API\" section as Sam, run the first curl command and confirm the answer names the lot to use, its zone and the humidity flag in a way you would act on; confirm the packable example and its summary sentence read clearly"
    expected: "Passed in UAT test 12 on 2026-12-04. The Try it outputs are unchanged and 5 of 5 command blocks reproduce today"
    why_human: "Usability judgment"
  - test: "Judgment prohibition 04-20: 'No row of SC_Data.BasketRiskLotZone stays changed: the second link row lives only inside a rolled-back transaction'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (120 rows, 120 distinct lots, 0 rows with a BasketRisk-test uid, before and after the verifier's own run of LotServiceTest)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition, stated in 04-20, 04-21 and 04-22: 'The running production is not restarted by this plan; a restart is the author's decision in 04-23'"
    expected: "Resolve as held or violated, per plan. Non-authoritative verifier verdict: held (Service start lines in the Event Log at 10:54:49 UTC, the container start before 04-20 began at 10:57:09, and at 11:15:30, the approved restart of 04-23; none in between)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-24: 'No README Try it output block is edited and no value is typed or adjusted by hand'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (the diff since 25c290e touches no Try it block; 5 of 5 command blocks reproduce the printed output today)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-24: 'No new threshold, duration, poll interval or KPI figure appears in the README; nothing about LivePollSeconds above 3600 is added (not decided)'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (the new sentences use only ConsecutiveHours, its default 2 and LivePollSeconds by name)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Acknowledge the 4 test-tier prohibitions of plans 04-20, 04-21, 04-22 and 04-23 listed in the report section 'Prohibitions'"
    expected: "Accept the verifier evidence per item, or ask for a wired enforcement check"
    why_human: "unverified-prohibition: none carries a wired check descriptor, so each is flagged fail-closed even where checks passed"
---

# Phase 4: Lot API Verification Report

**Phase Goal:** As Sam, I want to ask which lot to use next and how many baskets I can pack today, so that I ship good stock first.
**Verified:** 2026-12-05T11:36:45Z
**Status:** human_needed
**Re-verification:** Yes, after gap closure plans 04-20 to 04-24 (UAT gap G-04-17)

The previous report had no `gaps:` section; the gap comes from 04-UAT.md test 17. Truths 1 to 58 got a regression pass, truths 59 to 79 (plans 04-20 to 04-24) a full check.

## Verdict in short

The phase goal is achieved on the running demo board (replay, the default). Both endpoints answer, agree with the answer key and independent SQL, and the three review warnings of G-04-17 are fixed with passing tests. No blocking gap. Two truths are not counted: one UNCERTAIN (WR-08, a live clock that moves back, reproduced, needs an author rule) and one present but behavior-unverified (a Service start drops the owed board value).

## Note on MVP mode

`user-story.validate` rejects the goal because it reads "As Sam, ..." instead of "As a ...". As in the earlier passes, the verification was not refused: role, capability and outcome are all present. To follow the rule strictly, run `/gsd-mvp-phase 4`.

## User Flow Coverage

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Sam asks which lot is next | The FEFO lot, its zone and any humidity flag | `CHECK-LOTS-OK cases=13`; README Try it command reproduces PART004 | pass |
| Sam asks how many baskets he can pack | Count, limiting components, sentence | REST today: 0, 0, 126, 0, 1270, 980, 0, 0 (PROD001 to PROD008), same as the independent recomputation of the previous pass | pass |
| Sam sees which lots each component uses | Lots and quantities | Key bodies matched by service classes and REST | pass |
| Sam knows whether the humidity holds are complete | `humidityBoard` in both answers | `complete: true`, `lastHour: 2026-11-26T17:00` in replay. Live mode has the open WR-08 case | pass (replay), see truth 39 (live) |
| Outcome: "so that I ship good stock first" | Expired, expiring and held stock never counts; untrustworthy links refused | Lot check against independent SQL; duplicate link row now refused | pass |

## Goal Achievement

### Observable Truths

Truths 1 to 5 are the ROADMAP success criteria; 6 to 58 come from plans 04-01 to 04-19; 59 to 79 from plans 04-20 to 04-24.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | SC1: `/lots/next` returns the earliest-expiring lot, skipping expired and expiring lots | VERIFIED | Lot check three ways; `LotServiceTest` passed today |
| 2 | SC2: `packable` returns the lots used and the baskets that can be assembled today | VERIFIED | 8 baskets read today; lot check |
| 3 | SC3: expired, expiring and humidity-held lots are not packable | VERIFIED | Lot check, `LotServiceTest` |
| 4 | SC4: service classes and REST agree; SQL characters are data | VERIFIED | `CHECK-LOTS-OK cases=13`; SQL-text item answers 404 |
| 5 | SC5: about 10 lot queries written before running, equal to independent SQL | VERIFIED | 13 cases; key unchanged since 2d6ce3a |
| 6 | 04-01: unlinked soft lot fails the preflight and changes nothing | VERIFIED | Full suite (orchestrator run); 120 links |
| 7 | 04-01: soft list bound whole; Phase 3 WR-03 and WR-05 fixed | VERIFIED | Full suite; class unchanged |
| 8 | 04-02: refused or unanswered action is Pending 1; repeated hour re-emits only the unapplied action | VERIFIED | Full suite |
| 9 | 04-02, G-04-8: Pending 1 also when Step or MarkApplied fails | VERIFIED | `ReplayRetryTest` passed today |
| 10 | 04-02: the Service resends the stop hour until applied, then logs replay complete | VERIFIED | `ReplayRetryTest` passed today |
| 11 | 04-03: `ExpiryWindowDays` setting, default 21 | VERIFIED | `Status()` shows 21 |
| 12 | 04-03: hosts run the code; board in state A | VERIFIED | `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3`; 47 classes in IRIS equal to `src/` (storage blocks ignored) |
| 13 | 04-04: stdlib oracle, approved cases and boundaries | VERIFIED | `test_lot_oracle.py` 48 OK |
| 14 | 04-05: web application idempotent, password only, GET only | VERIFIED | POST 405, anonymous 401; full suite |
| 15 | 04-05: Today and window from settings, no URL override | VERIFIED | `Stock.Context` unchanged |
| 16 | 04-05: held soft lots flagged, not skipped; closing releases | VERIFIED | `LotServiceTest` passed |
| 17 | 04-05: 400/404, id resolution, FEFO order | VERIFIED | REST edge requests today |
| 18 | 04-05: missing soft link 503; bad context or failed read 500 | VERIFIED | `LotServiceTest` passed |
| 19 | 04-06: per-component rules, sums, ties, independence | VERIFIED | `LotServiceTest` passed; lot check |
| 20 | 04-06: cases 8 to 13, release, errors never give a count | VERIFIED | `LotServiceTest` passed |
| 21 | 04-07: `check_lots.sh` compares three ways and proves 401 | VERIFIED | Run today |
| 22 | 04-07: README "Lot API", `openapi.json`, notes | VERIFIED | 5 of 5 Try it blocks reproduce; `OPENAPI-KEYS-OK cases=13` |
| 23 | G-04-2: both endpoints expose the board state, so an incomplete board is not read silently as free stock | VERIFIED | Field and warning work. Windows: see "Windows" below |
| 24 | 04-09: oracle places humidityBoard in 200 bodies only, warns when incomplete | VERIFIED | Host tests |
| 25 | 04-09: key regenerated by the oracle | VERIFIED | Last commit of the key 2d6ce3a |
| 26 | 04-09: `openapi.json` HumidityBoard in both responses | VERIFIED | `OPENAPI-KEYS-OK` |
| 27 | 04-10: board persisted per Service host, readable by the API | VERIFIED | Row `BasketRisk.Humidity.Service 1 2026-11-26T17:00` |
| 28 | 04-10: replay board complete only at replay complete with the last hour at the stop hour | VERIFIED | `ReplayRetryTest` passed today |
| 29 | D-42: live board complete only when nothing is pending and at least ConsecutiveHours samples were answered | VERIFIED | `TestLiveFirstSampleAfterStart`, `TestLivePendingAndLostSend` passed today |
| 30 | 04-10: a start marks the board incomplete and keeps lastHour; the Reset sample waits for that save | VERIFIED | `TestOnInitMarksIncomplete`, `TestResetWaitsForTheBoard` passed |
| 31 | 04-10: test probes write only their own row | VERIFIED | State snapshot identical before and after today's runs |
| 32 | 04-11: author reply recorded, state A rebuilt | VERIFIED | 04-NOTES |
| 33 | 04-12: both endpoints carry humidityBoard, read per request | VERIFIED | `API/Lots.cls`; REST bodies today |
| 34 | 04-12: incomplete board appends the warning | VERIFIED | `LotServiceTest` passed |
| 35 | 04-12: never evaluated board is false and null; invalid board is 500 | VERIFIED | `LotServiceTest` passed |
| 36 | 04-12: rule stays in `BasketRisk.Lot`; full suite passes | VERIFIED | `API/Lots.cls` holds no query; orchestrator suite All PASSED |
| 37 | 04-13: `check_lots.sh` compares the board | VERIFIED | OK cases=13 |
| 38 | 04-13: README board rule, rebuild window and warning; WR-01 recorded fixed | VERIFIED | README and disposition read |
| 39 | 04-14, D-43 (1): the count starts at every start, the Reset sample is the first counted, a repeated hour counts nothing | UNCERTAIN (WARNING) | Holds on a forward-moving clock (`TestLiveRepeatedHourCountsOnce`, `TestLiveRestartStartsTheCountAgain` passed). Counterexample reproduced with a clock moved back: H, H-1, H gives counted 3 (WR-08). Author decision requested |
| 40 | 04-14: ConsecutiveHours arrives as `HoursNeeded`; an invalid number never completes the board | VERIFIED | `Process.cls`; `ReplayRetryTest` passed |
| 41 | 04-14, G-04-10: live cycle tests through seams | VERIFIED | All `TestLive*` passed today |
| 42 | 04-14, 04-15, 04-19: probes write only the probe board row and the TESTZONE row | VERIFIED | Snapshot assertions passed |
| 43 | 04-15, WR-05: a not-evaluated answer is handled like a failed send | VERIFIED | `TestLostStepHourIsSentAgain`, `TestLiveNotEvaluatedResetIsSentAgain` passed |
| 44 | 04-15: an evaluated but unapplied action answers NotEvaluated 0 and keeps D-31 | VERIFIED | `ReplayRetryTest` passed |
| 45 | 04-15, WR-04: an unsaved board value is saved again at every cycle; only the Reset sample waits | VERIFIED | `TestFailedCompletionSaveIsRetried`, `TestFailedLiveSaveIsRetried` passed |
| 46 | 04-16, WR-03: an answer is complete only when the reads before and after the issues agree | VERIFIED | `TestBoardReadTwiceNext`, `TestBoardReadTwicePackable` passed (REST wiring by reading, IN-13) |
| 47 | 04-16: a failed or invalid second read answers 500 | VERIFIED | `LotServiceTest` passed |
| 48 | 04-16: calls with their own board and no source keep it; the 13 key cases hold | VERIFIED | `CHECK-LOTS-OK cases=13` |
| 49 | 04-19, D-43 (9): an abandoned live hour restarts the count; a retry of the same hour keeps it | VERIFIED | `TestLiveLostHourRestartsTheCount`, `TestLiveNotEvaluatedHourRestartsTheCount` passed |
| 50 | 04-19, D-44: a skipped hour restarts the count; a failed fetch alone changes nothing | VERIFIED | `TestLiveUnpolledHourRestartsTheCount`, `TestLiveFailedFetchHourRestartsTheCount`, `TestLiveFailedFetchChangesNothing` passed |
| 51 | 04-14, 04-19: no new number or setting; replay rule unchanged | VERIFIED | No SETTINGS line and no `Setup` file changed since 25c290e |
| 52 | 04-19, IN-08: the Service header states the board rules once | VERIFIED | Header read; the stale live sentence of IN-12 is gone |
| 53 | 04-17: author answered the restart checkpoint first | VERIFIED | 04-NOTES |
| 54 | 04-17: restart verified in state A | VERIFIED | 04-NOTES; superseded by the 04-23 restart |
| 55 | 04-18: suite and checks pass on the restarted production | VERIFIED | Checks pass again today |
| 56 | 04-18: openapi `HumidityBoard.complete` states the replay, live, restart and two-read rules; version 1 | VERIFIED | Read; cause wording updated by 04-24 |
| 57 | 04-18: README "Humidity board" rule | VERIFIED | Read; two bullets updated by 04-24 |
| 58 | 04-18: README outputs match a run; dispositions recorded | VERIFIED | 5 of 5 blocks reproduce |
| 59 | 04-20: a lot with a second zone link row (same or other zone) makes both endpoints answer 500; every lot with stock; a missing link stays 503 | VERIFIED | `Stock.cls` line 220; `TestDuplicateZoneLink`, `TestSecondZoneLink`, `TestLinkIncomplete`, `TestPackableLinkIncomplete` passed today |
| 60 | 04-20: with one link row per lot nothing changes; the extra row only lives in a rolled-back transaction | VERIFIED | 120/120 links, no test uid; `CHECK-LOTS-OK cases=13` |
| 61 | 04-20: the humidity pipeline is unchanged; its double count is a recorded known limitation | VERIFIED | `Exposure`/`Impact` not in the diff; README "One link row per lot"; 04-NOTES `KNOWN LIMITATION (D-46 (5))` |
| 62 | 04-21, WR-07: a new clock hour is polled at once; LivePollSeconds only spaces repeated polls of the answered hour, which send and count nothing | VERIFIED | `TestLiveNewHourIsPolledAtOnce` passed (LivePollSeconds 3600) |
| 63 | 04-21: failed fetch, failed send and not-evaluated answer keep the last live hour; the next cycle polls again | VERIFIED | `TestLiveFailureIsRetriedAtTheNextCycle`, `TestLiveNotEvaluatedResetIsSentAgain` passed |
| 64 | 04-21: exactly one Event Log warning per count restart, none otherwise | VERIFIED | `TestLiveCountRestartIsLogged`, `TestLiveTwoRestartReasonsLogOneLine` passed; the log call sits only in the live restart block |
| 65 | 04-21: no number or setting changed; header and setting doc state the rule | VERIFIED | Diff read; `LivePollSeconds` default 3600 |
| 66 | 04-22, WR-06: an owed answered hour survives a failed send, with complete 0 | VERIFIED | `TestOwedHourSurvivesALostLiveSend` passed |
| 67 | 04-22: the carry applies in replay and to every not-complete save; the replay turns complete only when declared complete | VERIFIED | `TestOwedHourSurvivesALostReplaySend`, `TestFailedSendMarksIncomplete` passed; one shared line in `SaveBoard` (line 304) |
| 68 | 04-22: a Service start still drops any owed value | PRESENT_BEHAVIOR_UNVERIFIED | `OnInit` line 128 clears it before saving. No repository test starts a Service with a value owed. Rolled-back probe by the verifier: owed 0, board 0, lastHour kept |
| 69 | 04-22: no setting or number added; probes write only their own rows | VERIFIED | Diff; snapshot identical |
| 70 | 04-23: the author answered before any production change; reply recorded verbatim | VERIFIED | 04-NOTES `APPROVED_REVIEW_RESTART=yes` (the "not now" branch does not apply) |
| 71 | 04-23: restarted hosts rebuilt state A, board complete at 17:00, new jobs | VERIFIED | Jobs 3854 and 3855 read today (before: 1058, 1059); Service start line 11:15:30; `CHECK-HUMIDITY-OK`; `VERIFIED-REVIEW-RESTART=1` |
| 72 | 04-23: no setting changed; CallInterval 2 | VERIFIED | `Status()` today |
| 73 | 04-24: full suite, lot check and openapi check pass | VERIFIED | Orchestrator suite All PASSED; `CHECK-LOTS-OK` and `OPENAPI-KEYS-OK` run today |
| 74 | 04-24: README "Replay and live" states the live poll rule | VERIFIED | README read |
| 75 | 04-24: README Live bullet gives the rebuild time in UTC hours; skipped-hour bullet names the restart warning | VERIFIED | README read |
| 76 | 04-24: openapi names the two causes in the README words; version 1 | VERIFIED | Diff of one description line |
| 77 | 04-24: the D-46 (5) limitation is in the README and 04-NOTES | VERIFIED | Both read |
| 78 | 04-24: `VERIFIED-REVIEW-FIXES=1`; WR-02, WR-06, WR-07 recorded fixed | VERIFIED | Files read; the new review added WR-08, WR-09, IN-14, IN-15 as open |
| 79 | 04-24: no new figure in the README; no Try it output changed | VERIFIED | Diff; 5 of 5 blocks reproduce |

**Score:** 77/79 truths verified (1 present, behavior-unverified; 1 uncertain).

### WR-08 assessment (clock moved back in live mode)

Reproduced in a rolled-back probe transaction, `LivePollSeconds` at its default 3600:

| Cycle | Clock hour | Counted | Board complete | lastHour | Zone last hour | Zone level |
|---|---|---|---|---|---|---|
| 1 (reset) | 14:00 | 1 | 0 | 14:00 | 14:00 | none |
| 2 | 13:00 | 2 | 1 | 13:00 | 14:00 | none |
| 3 | 14:00 | 3 | 1 | 14:00 | 14:00 | none |
| control, forward: 14:00 then 15:00 | 15:00 | 2 | 1 | 15:00 | 15:00 | critical |

So the board reads `complete: true` after the zones evaluated one hour only, while the same weather on a forward clock opens the zone.

| Question | Reading |
|---|---|
| Does a ROADMAP success criterion fail? | No. SC3 is about open issues; SC1 to SC5 hold |
| Do the 04-21 must-haves fail? | No. They and D-45, D-46 (2) and (3) say the Service polls and sends when the clock hour differs from the last one answered; the code does that |
| Is any earlier promise touched? | Yes. D-43 (1) "a sample counts once" and truth 39 (hour 14 counts twice); the intent of D-42 and G-04-9 (never complete while holds may be missing); D-41 (2) (`lastHour` moves backwards) |
| Is it a regression? | Yes. The gate of 25c290e stayed closed for a negative elapsed time (by reading) |
| Does it break the phase goal? | Not on the default replay board. It needs live mode (opt-in, D-19), a host clock set back across an hour boundary, and, to be unsafe, a count still below `ConsecutiveHours` (just after a start or a count restart) |
| Severity | WARNING, not blocker: narrow trigger, no roadmap criterion fails, and which rule wins is undecided. It has deterministic evidence, so the author may well rank it higher |

No rule is chosen here. The decision is the first human item.

### Windows where `complete: true` can coexist with a missing or old hold

Recorded decisions, not gaps: D-43 (6) (board saves keep failing), D-43 (8) (zone open before a live start), D-44 (weather fetches keep failing). Not covered by a decision: WR-08 above, and IN-11 (a sample that skipped an hour restarts the count in memory only, so the row keeps its value for at most 30 s while it is in flight).

### Deferred Items

None. No open item is covered by a later phase of the roadmap.

### Advisory (New Scope, Unevidenced)

None. No new blocker was raised.

### Required Artifacts

`verify.artifacts` on the 24 plans: all passed. The changed code (`Service`, `Stock`, `RetryServiceProbe`, the new tests) was read: substantive and wired.

### Key Link Verification

`verify.key-links`: every link verified except four (04-06, 04-08, 04-10, 04-15) that the tool did not evaluate because their patterns are not valid RE2; checked by reading and by passing tests in the earlier passes, and their files were re-exercised today: WIRED. All links of 04-20 to 04-24 verified.

### Data-Flow Trace (Level 4)

| Data | Source | Real data | Status |
|---|---|---|---|
| Lots, quantities, expiry | `SC_Data.ProductInventory` joined to `BasketRiskLotZone`, now one row per lot enforced | yes | FLOWING |
| Basket components | `SC_Data.BOM`, `SC_Data.Product` | yes | FLOWING |
| Holds | `SC_Data.Issue` | yes | FLOWING |
| humidityBoard | `BasketRisk_Humidity.BoardState`, written by the running Service, read twice per request | yes | FLOWING |
| Today and window | production settings | yes | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Full IRIS suite | run by the orchestrator just before this pass, not repeated | All PASSED | PASS (reported) |
| Two named classes | `bash scripts/run_tests.sh ReplayRetryTest LotServiceTest` | exit 0, All PASSED | PASS |
| Host tests | `python3 -I scripts/test_*.py` | 26, 48, 9, 13, 17 OK | PASS |
| Lot check | `bash scripts/check_lots.sh` | `CHECK-LOTS-OK cases=13` | PASS |
| OpenAPI keys | `scripts/check_openapi.py` | `OPENAPI-KEYS-OK cases=13` | PASS |
| Humidity board | `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` | `CHECK-HUMIDITY-OK` | PASS |
| README Try it | 5 command blocks rerun | 5 of 5 identical | PASS |
| REST edges | missing and empty item, lower case, SQL text, non-basket id, POST, anonymous | 400, 400, 200, 404, 404, 405, 401 | PASS |
| Backward live clock | rolled-back probe transaction | see WR-08 table | confirms WR-08 |
| Start with an owed value | rolled-back probe transaction | owed 0, board 0, lastHour kept | observed (truth 68) |

The production report, status, board rows, zone states, issues and link counts were identical before and after the test run and the two probes. No host was restarted, enabled, disabled or reconfigured, nothing was compiled and no source file was modified.

### Probe Execution

No `scripts/*/tests/probe-*.sh` exists or is declared.

### Test Quality Audit

| Tests | Requirement | Circular | Assertion level | Verdict |
|---|---|---|---|---|
| `LotServiceTest`, `LotApiTest`, `LotRuleTest` | LOT-01 to LOT-04 | No (key from the Python oracle) | value | OK. IN-10 and IN-13 remain |
| `ReplayRetryTest`, `ServiceTest` | LOT-03 | No | behavioral | OK for a forward clock. No backward-clock test (WR-08); no start-with-owed-value test (truth 68) |
| `test_lot_oracle.py`, `check_lots.sh` | EVAL-02 | No | value | OK |

Disabled tests: none. Circular patterns: none.

### Requirements Coverage

| Requirement | Source plans | Description | Status | Evidence |
|---|---|---|---|---|
| LOT-01 | 03, 04, 05, 07, 09, 12, 20 | `/lots/next` earliest-expiring, skipping expired and within 21 days | SATISFIED | truths 1, 17, 59 |
| LOT-02 | 04, 06, 07, 09, 12, 20 | `packable` lots used and baskets today | SATISFIED | truths 2, 19, 20, 59 |
| LOT-03 | 01 to 06, 08 to 24 | only good stock; lots in a zone with an open issue excluded | SATISFIED | truths 3, 16, 29, 59, 62 to 67. WR-08 concerns the completeness flag in live mode, not the exclusion of lots with an open issue |
| LOT-04 | 01, 05, 06, 07, 12, 13, 16, 18, 24 | rules in service classes; parameterized SQL | SATISFIED | truths 4, 36, 59 |
| EVAL-02 | 03, 04, 07, 09, 13, 18, 24 | about 10 queries recorded before running, checked by independent SQL | SATISFIED | truths 5, 25, 37, 73 |

All five IDs appear in plan frontmatter, are mapped to Phase 4 in REQUIREMENTS.md and are accounted for. No orphaned requirement.

### Prohibitions

Prohibitions of plans 04-01 to 04-19 were resolved by the author in UAT tests 3 to 7, 13 to 16 and 18 to 21. New since then, test tier, flagged `unverified` fail-closed (no wired check descriptor):

| Plan | Prohibition (short) | Evidence seen |
|---|---|---|
| 20 | key, oracle and `check_lots.sh` not edited | `git diff --quiet 68e94d1` on the three files exits 0 |
| 21 | no setting added or changed; nothing about LivePollSeconds above 3600 | diff since 25c290e; settings read today (50, 60, 2, 2, 3600, CallInterval 2) |
| 22 | no setting added or changed | same |
| 23 | only the three BasketRisk hosts restarted; no setting or foreign issue changed | 04-NOTES record; `@@OTHER 0`, CallInterval 2 (limited evidence) |

The judgment-tier items of 04-20, 04-21, 04-22 and 04-24 are in `human_verification`.

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts (46 of 46). This is a text-coverage gate; it does not detect the D-43 (1) against D-45 conflict of WR-08.

### Anti-Patterns Found

No `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` or `PLACEHOLDER` and no disabled test in the files changed since 25c290e.

| Finding | Where | Verifier reading | Severity |
|---|---|---|---|
| WR-08 | `Service.cls` 153 | Reproduced, see above | Warning, author decision |
| WR-09 | `Service.cls` 153 | `LastLiveCall'=""` cannot differ from the first condition (by reading) | Warning (necessity) |
| IN-11 | `Service.cls` live restart block | Still present | Info |
| IN-13 | `API/Lots.cls` | Still present: no test fails if REST stops passing the board source | Info |
| IN-15 | `README.md`, `docs/openapi.json` | By reading `Service.cls`, a weather answer without the current hour is a third path to an hour with no sample; the text names two | Info |
| IN-12 | disposition ledger | The quoted stale sentence is gone; the row stays open for the author | Info |
| IN-07 | live mode date | API uses `Today`, live samples use the UTC date | Info |
| IN-01 to IN-06, IN-10, IN-14 | various | Not re-assessed beyond the review text | Info |

04-REVIEW-DISPOSITION.md shows 15 findings open (2 warnings, 13 info).

### Human Verification Required

1. **WR-08 rule.** State what a live hour earlier than the last answered one must do. Recommendation: fix with a test before feature freeze; the error is on the unsafe side and the change adds no number.
2. **Start drops the owed value** (truth 68). Recommendation: add the test.
3. **04-24 README read** (new).
4. **Humidity board read** (UAT test 11, passed; two bullets changed since).
5. **Lot API read** (UAT test 12, passed).
6. **Judgment prohibition 04-20**, no link row stays changed.
7. **Judgment prohibition 04-20, 04-21, 04-22**, production not restarted.
8. **Judgment prohibition 04-24**, Try it outputs not edited.
9. **Judgment prohibition 04-24**, no new figure in the README.
10. **Four test-tier prohibitions** of plans 04-20 to 04-23.

### Gaps Summary

No blocking gap. G-04-17 is closed as D-45 and D-46 describe it: the duplicate zone link is refused, the owed hour survives a lost send, and a new live hour is polled at once with one warning per count restart. The new live gate opened a case the decisions do not cover (a clock that moves back), which makes truth 39 uncertain; one cleanup clause of 04-22 has no repository test. The rest belongs to the author: README reads and flagged prohibitions.

---

_Verified: 2026-12-05T11:36:45Z_
_Verifier: Claude (gsd-verifier)_
