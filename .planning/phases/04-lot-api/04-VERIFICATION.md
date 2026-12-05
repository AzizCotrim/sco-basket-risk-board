---
phase: 04-lot-api
verified: 2026-12-05T16:46:07Z
status: human_needed
score: 110/110 must-haves verified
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
  - .planning/phases/04-lot-api/04-28-PLAN.md
  - .planning/phases/04-lot-api/04-28-SUMMARY.md
  - .planning/phases/04-lot-api/04-29-PLAN.md
  - .planning/phases/04-lot-api/04-29-SUMMARY.md
  - .planning/phases/04-lot-api/04-30-PLAN.md
  - .planning/phases/04-lot-api/04-30-SUMMARY.md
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
covered_digest: "v4:sha256:1aa8ece81dddbecb7588434fd410b1169902fd0163a2df2e5745611602ad1baa"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 48
  total: 48
  not_honored: []
re_verification:
  previous_status: human_needed
  previous_score: 95/96
  gaps_closed:
    - "G-04-32 / WR-10 (D-48): a live clock hour before the last hour sent, answered or not, is neither fetched, sent nor counted; it writes a warning naming the last sent hour and saves the board not complete. Truth 96 (uncertain before) is verified"
  gaps_remaining: []
  regressions: []
human_verification:
  - test: "04-30 human-check: read the changed 'A clock set back' bullet of the README Humidity board rule as Sam on a December Monday"
    expected: "You understand what the last sent hour is, why it can differ from lastHour, what the Event Log warning tells you and when the board turns complete again. Note while reading (review IN-19, reproduced by the verifier): the sentence 'The last sent hour is later than `lastHour` when its answer was lost or said a zone could not be evaluated' is not always true. After a Service restart in the same UTC hour with the first sample lost the two are equal; after a restart with the clock behind the stored hour the last sent hour is earlier. Verifier recommendation: correct that one sentence (the review proposes: 'The last sent hour can differ from `lastHour`, for example it is later when an answered run goes on and the next answer is lost or says a zone could not be evaluated.') and pass the rest, which matches the code; it is a text change with no new number and no restart, and judges read this README. Passing it as it is can be defended: the rule on what is sent and on complete is stated correctly, only the comparison with lastHour is too strong"
    why_human: "Usability judgment, and the README wording is the author's decision"
  - test: "Judgment prohibition 04-28: 'The running production is not restarted by this plan; a restart is the author's decision in 04-29'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (Service start lines in the Event Log at 15:15:15 and 16:26:12 UTC; 04-28 ran from 16:18:39 to 16:20:39, and at 16:19:24 the running job logged that it continued with the previous code). Recommendation: held"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-30: 'No README Try it output block is edited and no value is typed or adjusted by hand'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (the README diff since de7848a is the single 'A clock set back' line). Recommendation: held"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Acknowledge the test-tier prohibitions of plans 04-28 (no setting added or changed; review IN-16 and IN-17 not applied), 04-29 (only the three BasketRisk hosts disabled and enabled; no container, SCO host, setting or foreign issue changed) and 04-30 (no new figure in the README; openapi.json unchanged)"
    expected: "Accept the verifier evidence per item, or ask for a wired enforcement check. Recommendation: accept; the 'only the three hosts' and 'no SCO host touched' parts of 04-29 rest on the 04-NOTES record"
    why_human: "unverified-prohibition: none carries a wired check descriptor, so each is flagged fail-closed even where checks passed"
---

# Phase 4: Lot API Verification Report

**Phase Goal:** As Sam, I want to ask which lot to use next and how many baskets I can pack today, so that I ship good stock first.
**Verified:** 2026-12-05T16:46:07Z
**Status:** human_needed
**Re-verification:** Yes, after gap closure plans 04-28 to 04-30 (UAT gap G-04-32, D-48)

The previous report had no `gaps:` section; the gap comes from 04-UAT.md test 32. Truths 1 to 95 got a regression pass, truth 96 (uncertain before) a full check, truths 97 to 110 (plans 04-28 to 04-30) a full check.

## Verdict in short

The phase goal is achieved. Both endpoints answer on the running demo board (replay, the default) and agree with the answer key and independent SQL. WR-10 is closed in the code: the sequence the previous pass reproduced now ends the same way as the forward-clock control, and the two variants without a repository test (nothing answered yet; a later hour answered "not evaluated") behave as D-48 says. No blocking gap and no regression. What remains is for the author: the 04-30 README read, two judgment prohibitions and the test-tier acknowledgements. One README sentence is wrong in a restart edge case (review IN-19, reproduced).

## Note on MVP mode

`user-story.validate` returns false for the goal because it reads "As Sam, ..." instead of "As a ...". As in the earlier passes, the verification was not refused: role, capability and outcome are all present. To follow the rule strictly, run `/gsd-mvp-phase 4`.

## User Flow Coverage

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Sam asks which lot is next | The FEFO lot, its zone and any humidity flag | REST today, PART004: lot `d205327a`, STORAGE, alert flag, 4 skipped lots | pass |
| Sam asks how many baskets he can pack | Count, limiting components, sentence | REST today, PROD001 to PROD008: 0, 0, 126, 0, 1270, 980, 0, 0 | pass |
| Sam sees which lots each component uses | Lots and quantities | `CHECK-LOTS-OK cases=13` | pass |
| Sam knows whether the humidity holds are complete | `humidityBoard` in both answers | `complete: true`, `lastHour: 2026-11-26T17:00`; live clock rules covered by tests | pass |
| Outcome: "so that I ship good stock first" | Expired, expiring and held stock never counts | Lot check against independent SQL | pass |

## Goal Achievement

### Observable Truths

Truths 1 to 5 are the ROADMAP success criteria; 6 to 95 come from plans 04-01 to 04-27; 96 is the closing clause of UAT gap G-04-22; 97 to 110 come from plans 04-28 to 04-30. The UAT gap truth G-04-32 is restated by truths 97 and 98. "Full suite" means the orchestrator's run after the last code change (All PASSED), not repeated whole.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | SC1: `/lots/next` returns the earliest-expiring lot, skipping expired and expiring lots | VERIFIED | Lot check run today; `LotServiceTest` in the full suite |
| 2 | SC2: `packable` returns the lots used and the baskets that can be assembled today | VERIFIED | 8 baskets read through REST today; lot check |
| 3 | SC3: expired, expiring and humidity-held lots are not packable | VERIFIED | Lot check today; `LotServiceTest` in the full suite |
| 4 | SC4: service classes and REST agree; SQL characters are data | VERIFIED | `CHECK-LOTS-OK cases=13`; SQL-text item answers 404 today |
| 5 | SC5: about 10 lot queries written before running, equal to independent SQL | VERIFIED | 13 cases; key commits 4f1677a and 2d6ce3a, unchanged since |
| 6 | 04-01: unlinked soft lot fails the preflight and changes nothing | VERIFIED | Full suite |
| 7 | 04-01: soft list bound whole; Phase 3 WR-03 and WR-05 fixed | VERIFIED | Full suite; class unchanged |
| 8 | 04-02: refused or unanswered action is Pending 1; repeated hour re-emits only the unapplied action | VERIFIED | `ReplayRetryTest` passed in the verifier's run |
| 9 | 04-02, G-04-8: Pending 1 also when Step or MarkApplied fails | VERIFIED | `ReplayRetryTest` passed today |
| 10 | 04-02: the Service resends the stop hour until applied, then logs replay complete | VERIFIED | `ReplayRetryTest` passed today |
| 11 | 04-03: `ExpiryWindowDays` setting, default 21 | VERIFIED | `Status()` shows 21 |
| 12 | 04-03: hosts run the code; board in state A | VERIFIED | `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3`; 31 non-test classes in IRIS equal to `src/` (storage blocks ignored) |
| 13 | 04-04: stdlib oracle, approved cases and boundaries | VERIFIED | `test_lot_oracle.py` 48 OK today |
| 14 | 04-05: web application idempotent, password only, GET only | VERIFIED | POST 405, anonymous 401 today |
| 15 | 04-05: Today and window from settings, no URL override | VERIFIED | `Stock.cls` unchanged |
| 16 | 04-05: held soft lots flagged, not skipped; closing releases | VERIFIED | Full suite |
| 17 | 04-05: 400/404, id resolution, FEFO order | VERIFIED | REST edge requests today |
| 18 | 04-05: missing soft link 503; bad context or failed read 500 | VERIFIED | Full suite |
| 19 | 04-06: per-component rules, sums, ties, independence | VERIFIED | Full suite; lot check |
| 20 | 04-06: cases 8 to 13, release, errors never give a count | VERIFIED | Full suite |
| 21 | 04-07: `check_lots.sh` compares three ways and proves 401 | VERIFIED | Run today |
| 22 | 04-07: README "Lot API", `openapi.json`, notes | VERIFIED | `OPENAPI-KEYS-OK cases=13`; Try it blocks not edited |
| 23 | G-04-2: both endpoints expose the board state | VERIFIED | Field present in today's answers; windows see below |
| 24 | 04-09: oracle places humidityBoard in 200 bodies only, warns when incomplete | VERIFIED | Host tests today |
| 25 | 04-09: key regenerated by the oracle | VERIFIED | Last key commit 2d6ce3a |
| 26 | 04-09: `openapi.json` HumidityBoard in both responses | VERIFIED | `OPENAPI-KEYS-OK` |
| 27 | 04-10: board persisted per Service host, readable by the API | VERIFIED | Row `BasketRisk.Humidity.Service 1 2026-11-26T17:00` |
| 28 | 04-10: replay board complete only at replay complete with the last hour at the stop hour | VERIFIED | `ReplayRetryTest` passed today |
| 29 | D-42: live board complete only when nothing is pending and at least ConsecutiveHours samples were answered | VERIFIED | `ReplayRetryTest` passed today |
| 30 | 04-10: a start marks the board incomplete and keeps lastHour; the Reset sample waits for that save | VERIFIED | `ReplayRetryTest` passed today |
| 31 | 04-10: test probes write only their own row | VERIFIED | Snapshot assertions passed; no probe or TESTZONE row left |
| 32 | 04-11: author reply recorded, state A rebuilt | VERIFIED | 04-NOTES |
| 33 | 04-12: both endpoints carry humidityBoard, read per request | VERIFIED | `API/Lots.cls` unchanged; REST bodies today |
| 34 | 04-12: incomplete board appends the warning | VERIFIED | Full suite |
| 35 | 04-12: never evaluated board is false and null; invalid board is 500 | VERIFIED | Full suite |
| 36 | 04-12: rule stays in `BasketRisk.Lot`; full suite passes | VERIFIED | Unchanged; full suite |
| 37 | 04-13: `check_lots.sh` compares the board | VERIFIED | OK cases=13 |
| 38 | 04-13: README board rule, rebuild window and warning; WR-01 recorded fixed | VERIFIED | README and disposition read |
| 39 | D-43 (1): the count starts at every start, the Reset sample is the first counted, a repeated hour counts nothing | VERIFIED | `TestLiveRepeatedHourCountsOnce` and the start tests passed today |
| 40 | 04-14: ConsecutiveHours arrives as `HoursNeeded`; an invalid number never completes the board | VERIFIED | `Process.cls` unchanged; test class passed |
| 41 | 04-14, G-04-10: live cycle tests through seams | VERIFIED | `ReplayRetryTest` passed today |
| 42 | 04-14, 04-15, 04-19: probes write only the probe board row and the TESTZONE row | VERIFIED | Snapshot assertions passed |
| 43 | 04-15, WR-05: a not-evaluated answer is handled like a failed send | VERIFIED | Test class passed; verifier probe C |
| 44 | 04-15: an evaluated but unapplied action answers NotEvaluated 0 and keeps D-31 | VERIFIED | Test class passed |
| 45 | 04-15, WR-04: an unsaved board value is saved again at every cycle; only the Reset sample waits | VERIFIED | Test class passed |
| 46 | 04-16, WR-03: an answer is complete only when the reads before and after the issues agree | VERIFIED | Full suite (REST wiring by reading, IN-13) |
| 47 | 04-16: a failed or invalid second read answers 500 | VERIFIED | Full suite |
| 48 | 04-16: calls with their own board and no source keep it; the 13 key cases hold | VERIFIED | `CHECK-LOTS-OK cases=13` |
| 49 | D-43 (9): an abandoned live hour restarts the count; a retry of the same hour keeps it | VERIFIED | `TestLiveLostHourRestartsTheCount` passed today |
| 50 | D-44: a skipped hour restarts the count; a failed fetch alone changes nothing | VERIFIED | `TestLiveUnpolledHourRestartsTheCount` passed today |
| 51 | 04-14, 04-19: no new number or setting; replay rule unchanged | VERIFIED | SETTINGS line unchanged; replay branch not in the diff since e2bcfe7 |
| 52 | 04-19, IN-08: the Service header states the board rules once | VERIFIED | Header read (see IN-18 for two neighbouring sentences) |
| 53 | 04-17: author answered the restart checkpoint first | VERIFIED | 04-NOTES |
| 54 | 04-17: restart verified in state A | VERIFIED | 04-NOTES; superseded by later restarts (truth 103) |
| 55 | 04-18: suite and checks pass on the restarted production | VERIFIED | Suite and checks pass on the production restarted in 04-29 |
| 56 | 04-18: openapi `HumidityBoard.complete` states the replay, live, restart and two-read rules; version 1 | VERIFIED | File unchanged since the previous pass |
| 57 | 04-18: README "Humidity board" rule | VERIFIED | README read |
| 58 | 04-18: README outputs match a run; dispositions recorded | VERIFIED | No Try it block edited; today's PART004 and packable values unchanged |
| 59 | 04-20: a lot with a second zone link row makes both endpoints answer 500; a missing link stays 503 | VERIFIED | Full suite; `Stock.cls` unchanged |
| 60 | 04-20: with one link row per lot nothing changes; the extra row only lives in a rolled-back transaction | VERIFIED | `CHECK-LOTS-OK cases=13` |
| 61 | 04-20: the humidity pipeline is unchanged; its double count is a recorded known limitation | VERIFIED | `Exposure` and `Impact` not in the diff; README and 04-NOTES |
| 62 | 04-21, WR-07: a new clock hour is polled at once; LivePollSeconds only spaces repeated polls of the answered hour | VERIFIED | Test class passed. D-48 limits "new" to an hour not earlier than the last hour sent |
| 63 | 04-21: failed fetch, failed send and not-evaluated answer keep the last live hour; the next cycle polls again | VERIFIED | `TestLiveFailureIsRetriedAtTheNextCycle` passed today |
| 64 | 04-21: exactly one Event Log warning per count restart, none otherwise | VERIFIED | Test class passed |
| 65 | 04-21: no number or setting changed; header and setting doc state the rule | VERIFIED | `LivePollSeconds` default 3600 |
| 66 | 04-22, WR-06: an owed answered hour survives a failed send, with complete 0 | VERIFIED | Test class passed |
| 67 | 04-22: the carry applies in replay and to every not-complete save | VERIFIED | Test class passed |
| 68 | 04-22: a Service start drops any owed value | VERIFIED | `TestStartDropsAnOwedBoardValue` passed today |
| 69 | 04-22: no setting or number added; probes write only their own rows | VERIFIED | Diff; snapshot assertions |
| 70 | 04-23: the author answered before any production change | VERIFIED | 04-NOTES |
| 71 | 04-23: restarted hosts rebuilt state A | VERIFIED | 04-NOTES; superseded (truth 103) |
| 72 | 04-23: no setting changed; CallInterval 2 | VERIFIED | `Status()` today |
| 73 | 04-24: full suite, lot check and openapi check pass | VERIFIED | Full suite; both checks today |
| 74 | 04-24: README "Replay and live" states the live poll rule | VERIFIED | README read, with the pointer to the clock rule |
| 75 | 04-24: README Live bullet gives the rebuild time in UTC hours; skipped-hour bullet names the restart warning | VERIFIED | README read |
| 76 | 04-24: openapi names the skipped-hour causes in the README words; version 1 | VERIFIED | Superseded by truth 93; file unchanged |
| 77 | 04-24: the D-46 (5) limitation is in the README and 04-NOTES | VERIFIED | Both read in earlier passes; lines unchanged |
| 78 | 04-24: `VERIFIED-REVIEW-FIXES=1`; WR-02, WR-06, WR-07 recorded fixed | VERIFIED | Disposition read |
| 79 | 04-24: no new figure in the README; no Try it output changed | VERIFIED | Diff |
| 80 | 04-25, D-47: a live clock hour earlier than the last answered one sends and counts nothing, warns and saves the board not complete | VERIFIED | `TestLiveEarlierHourIsNotSent` passed today. The warning now names the last sent hour (D-48) |
| 81 | 04-25: the WR-08 sequence gives one send until a later hour, then a complete board | VERIFIED | `TestLiveEarlierHourIsNotSent` passed today |
| 82 | 04-25: a complete live board turns not complete under a clock set back; after a start the earlier hour is sent first, with Reset | VERIFIED | `TestLiveEarlierHourAfterACompleteBoard` passed today |
| 83 | 04-25, G-04-23: a Service start never writes the old owed hour | VERIFIED | `TestStartDropsAnOwedBoardValue` passed today |
| 84 | 04-25, WR-09: the poll gate keeps only the two conditions that can differ | VERIFIED | `Service.cls` line 164; `ReplayRetryTest` and `ServiceTest`: 41 methods passed |
| 85 | 04-25: no threshold, number or setting changed; probes write only their own rows | VERIFIED | Diff; snapshot assertions |
| 86 | 04-26: the author answered the restart checkpoint first | VERIFIED | 04-NOTES |
| 87 | 04-26: after the restart the board is state A and foreign issues unchanged | VERIFIED | Still true today after the 04-29 restart: `--other 0` check OK |
| 88 | 04-26: board row complete and hosts in new jobs | VERIFIED | 04-NOTES; superseded (truth 103) |
| 89 | 04-26: no setting changed; CallInterval 2 | VERIFIED | `Status()` today |
| 90 | 04-26: the "not now" branch changes nothing | VERIFIED | Does not apply: the author approved |
| 91 | 04-27: full suite, lot check and openapi check pass | VERIFIED | Full suite; both checks today |
| 92 | 04-27: the README states what a clock set back does in live mode | VERIFIED | Superseded by truth 107 |
| 93 | 04-27, IN-15: README and openapi name a weather answer without the hour; version 1 | VERIFIED | Both unchanged in this respect |
| 94 | 04-27: evidence recorded; WR-08, WR-09, IN-15 fixed | VERIFIED | 04-NOTES and disposition |
| 95 | 04-27: no new figure; no Try it block changed | VERIFIED | Diff |
| 96 | G-04-22 closing clause: "so a clock set back never turns the board complete or counts an hour twice" | VERIFIED | The WR-10 counterexample is gone: verifier probe A below; `TestLiveEarlierHourAfterALostSend` passed today |
| 97 | 04-28, D-48, G-04-32: a live clock hour earlier than the last live hour sent, answered or not, sends, fetches and counts nothing, writes one warning naming both and saves the board not complete | VERIFIED | `Service.cls` lines 156 to 161, before the poll gate and the fetch; `LastSentLiveHour` set at line 234 before the send. Repository test (lost send) and verifier probes A, B, C |
| 98 | 04-28: the review's sequence: three sends after the set back, count 0, lost hour sent again and counted 1 with the board not complete, complete at the next hour | VERIFIED | `TestLiveEarlierHourAfterALostSend` passed today; its assertions read; red lines before the fix in 04-28-SUMMARY, test commit 736f238 precedes fix 25503cd |
| 99 | 04-28: every hour D-47 refused is still refused; the two WR-08 tests pass with the same hours and the new term | VERIFIED | Both passed today; the diff changes only the warning words in them. `LastLiveHour` is set only after a send that first set `LastSentLiveHour` |
| 100 | 04-28: no threshold or setting added; header and `LastSentLiveHour` comment state the rule; IN-17 comments and openapi unchanged | VERIFIED | Diff; SETTINGS line unchanged; openapi sha256 `c5a3760e...847feb` |
| 101 | 04-29: the author answered the restart checkpoint, asked in Portuguese with a recommendation, before any change; recorded verbatim | VERIFIED | 04-NOTES `APPROVED_WR10_RESTART=yes` with question and reply |
| 102 | 04-29: after the restart the board is state A with foreign issues unchanged | VERIFIED | `CHECK-HUMIDITY-OK ... --other 0` run again today |
| 103 | 04-29: board row complete 1 at 17:00; Service and Process in new jobs; `VERIFIED-WR10-RESTART=1` | VERIFIED | Row `1 2026-11-26T17:00`; jobs 6960 and 6959 (before: 1062, 1061); Service start line 16:26:12.072, after the 16:19:58 compile |
| 104 | 04-29: no setting changed; CallInterval 2 | VERIFIED | `Status()` today |
| 105 | 04-29: the "not now" branch changes nothing | VERIFIED | Does not apply: the author approved |
| 106 | 04-30: full suite, lot check and openapi check pass on that production | VERIFIED | Full suite; `CHECK-LOTS-OK cases=13` and `OPENAPI-KEYS-OK cases=13` run today |
| 107 | 04-30: the README bullet states the D-48 rule with the warning's term: what the last sent hour is, why it can be later than lastHour, nothing sent, warning per cycle, board incomplete, until when | VERIFIED | README line 172 read against `Service.cls`; all parts present. One sentence says "is later" where it should say "can be" (IN-19, probes D and E), see human item 1 |
| 108 | 04-30: nothing else in the README changes; openapi unchanged | VERIFIED | `git diff e2bcfe7` shows one README line; sha256 unchanged |
| 109 | 04-30: evidence with `VERIFIED-WR10-FIXES=1`; WR-10 recorded fixed; other findings keep their disposition | VERIFIED | 04-NOTES line 1150; disposition read (the later review added WR-11 and IN-18 to IN-20 as open) |
| 110 | 04-30: no new threshold, duration, poll interval or KPI figure in the README | VERIFIED | The changed line holds no digit |

**Score:** 110/110 truths verified (0 present, behavior-unverified).

### WR-10 closure check (verifier probes, rolled back)

Run with the repository test doubles in rolled-back transactions. As before, the doubles' "lost" answer does not call the Process, so late processing of the timed-out sample was simulated by handing the same hour to the Process double. Dry weather at 13:00 and 14:00, humid from 16:00.

| Cycle | Backward step (A): sends / counted / board / zone | Forward control: sends / counted / board / zone |
|---|---|---|
| 14:00 | 2 / 2 / 1 / no level | 2 / 2 / 1 / no level |
| 16:00 unanswered, then evaluated late | 3 / 0 / 0 / 1 hour at alert | 3 / 0 / 0 / 1 hour at alert |
| clock set back to 15:00 | 3 / 0 / 0 / unchanged, 1 warning | not run |
| 16:00 again | 4 / 1 / **0** / unchanged | 4 / 1 / 0 / unchanged |
| 17:00 | 5 / 2 / 1 / critical, 2 hours | 5 / 2 / 1 / critical, 2 hours |

| Probe | Case | Result |
|---|---|---|
| B | First sample after a start (Reset) lost at 14:00, clock back to 13:00 | 13:00 refused with a warning; 14:00 sent again with Reset, count 1, board not complete |
| C | 16:00 answered "not evaluated", clock back to 15:00 | 15:00 refused with a warning; 16:00 sent again, count 1, board not complete; complete at 17:00 |
| D (IN-19) | Stored lastHour 14:00, restart, first sample at 14:00 lost | last sent hour 14:00 = lastHour 14:00 |
| E (IN-19) | Stored lastHour 16:00, restart with the clock at 13:00, sample lost | last sent hour 13:00, earlier than lastHour 16:00 |

All transactions ended at `$tlevel` 0. The snapshot of zone states, humidity issues and board rows was identical before and after, no probe row or TESTZONE row remained, and the production report read complete with no foreign issue.

### Windows where `complete: true` can coexist with a missing or old hold

Recorded decisions, not gaps: D-43 (6) (board saves keep failing), D-43 (8) (zone open before a live start), D-44 (weather fetches keep failing). Not covered by a decision: IN-11 (a sample that skipped an hour restarts the count in memory only, so the row keeps its value for at most 30 s while it is in flight). WR-10 is no longer on this list.

### Superseded plan checks

`verify.artifacts` and `verify.key-links` on plan 04-25 now report the pattern "is before the last answered hour" as missing. D-48, an author decision, replaced that text with "is before the last sent hour". This is an intended change, not a gap.

### Deferred Items

None. No open item is covered by a later phase of the roadmap.

### Advisory (New Scope, Unevidenced)

None. No new blocker was raised.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/BasketRisk/Humidity/Service.cls` | guard on the last hour sent and its warning | VERIFIED | Exists, substantive, running (IRIS copy equals `src/`) |
| `src/BasketRisk/Test/ReplayRetryTest.cls` | `TestLiveEarlierHourAfterALostSend`, two tests on the new term | VERIFIED | Run today |
| `README.md` | clock set back bullet on the last sent hour | VERIFIED | See IN-19 |
| `04-NOTES.md`, `04-REVIEW-DISPOSITION.md` | restart and fix evidence, WR-10 fixed | VERIFIED | Read |
| Artifacts of plans 04-01 to 04-27 | as declared | VERIFIED | `verify.artifacts` passes on all except the superseded 04-25 pattern |

### Key Link Verification

| From | To | Via | Status |
|---|---|---|---|
| `ReplayRetryTest.cls` | `Service.cls` | live cycles with a lost send and the hour moved back | WIRED |
| `Service.cls` | `BoardState.cls` | clock rule calls `SaveBoard("",0)` | WIRED |
| `04-NOTES.md` | `data/humidity-expected.json` | restart check | WIRED |
| `README.md` | `Service.cls` | same term, "last sent hour" | WIRED |
| `04-REVIEW-DISPOSITION.md` | `04-UAT.md` | G-04-32 on the WR-10 row | WIRED |

`verify.key-links`: all links of 04-28 to 04-30 verified. Four earlier links (04-06, 04-08, 04-10, 04-15) are not evaluated by the tool because their patterns are not valid RE2; checked by reading and tests in earlier passes.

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
| Full IRIS suite | run by the orchestrator after the last code change, not repeated | All PASSED | PASS (reported) |
| Two classes | `bash scripts/run_tests.sh ReplayRetryTest ServiceTest` | exit 0, 41 methods passed, 0 failed | PASS |
| Host tests | `python3 -B -I scripts/test_*.py` | 26, 48, 9, 13, 17 OK | PASS |
| Lot check | `bash scripts/check_lots.sh` | `CHECK-LOTS-OK cases=13` | PASS |
| OpenAPI keys | `scripts/check_openapi.py` | `OPENAPI-KEYS-OK cases=13` | PASS |
| Humidity board | `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` | `CHECK-HUMIDITY-OK` | PASS |
| Running code | classes read from IRIS over the Atelier REST API against `src/` | 31 compared, 0 differences | PASS |
| REST edges | missing and empty item, SQL text, non-basket id, POST, anonymous | 400, 400, 404, 404, 405, 401 | PASS |
| WR-10 and variants | rolled-back probes A to E | see tables above | PASS (A to C); D and E confirm IN-19 |

The verifier restarted, enabled, disabled or reconfigured no host, compiled no application class and modified no file other than this report. The test run loaded the test classes; the probes ran in rolled-back transactions.

### Probe Execution

No `scripts/*/tests/probe-*.sh` exists or is declared.

### Test Quality Audit

| Tests | Requirement | Circular | Assertion level | Verdict |
|---|---|---|---|---|
| `LotServiceTest`, `LotApiTest`, `LotRuleTest` | LOT-01 to LOT-04 | No (key from the Python oracle) | value | OK. IN-10 and IN-13 remain |
| `ReplayRetryTest`, `ServiceTest` | LOT-03 | No | behavioral | OK. No repository test for a set back before any answer or after a not-evaluated answer (IN-20); the verifier's probes B and C cover both today |
| `test_lot_oracle.py`, `check_lots.sh` | EVAL-02 | No | value | OK |

Disabled tests: none seen. Circular patterns: none.

### Requirements Coverage

| Requirement | Source plans | Description | Status | Evidence |
|---|---|---|---|---|
| LOT-01 | 03, 04, 05, 07, 09, 12, 20 | `/lots/next` earliest-expiring, skipping expired and within 21 days | SATISFIED | truths 1, 17, 59 |
| LOT-02 | 04, 06, 07, 09, 12, 20 | `packable` lots used and baskets today | SATISFIED | truths 2, 19, 20, 59 |
| LOT-03 | 01 to 06, 08 to 30 | only good stock; lots in a zone with an open issue excluded | SATISFIED | truths 3, 16, 29, 59, 80 to 83, 96 to 99 |
| LOT-04 | 01, 05, 06, 07, 12, 13, 16, 18, 24, 27, 30 | rules in service classes; parameterized SQL | SATISFIED | truths 4, 36, 59, 106 |
| EVAL-02 | 03, 04, 07, 09, 13, 18, 24, 27, 30 | about 10 queries recorded before running, checked by independent SQL | SATISFIED | truths 5, 25, 37, 106 |

All five IDs appear in plan frontmatter, are mapped to Phase 4 in REQUIREMENTS.md and are accounted for. No orphaned requirement.

### Prohibitions

Prohibitions of plans 04-01 to 04-27 were resolved by the author in UAT (tests 3 to 7, 13 to 16, 18 to 21, 27 to 31, 34 to 37). New since then:

| Plan | Tier | Prohibition (short) | Evidence seen |
|---|---|---|---|
| 28 | test | no threshold, duration or setting added or changed | no `Setup` change since de7848a; SETTINGS line unchanged; `Status()`: 50, 60, 2, 2, 3600, CallInterval 2 |
| 28 | test | IN-16 and IN-17 not applied | openapi sha256 unchanged; the two property comments unchanged |
| 28 | judgment | production not restarted by this plan | Event Log; see human item |
| 29 | test | only the three BasketRisk hosts restarted; nothing else changed | containers up since before the restart, `@@OTHER 0`, CallInterval 2; the rest from 04-NOTES |
| 30 | judgment | no Try it block edited | diff; see human item |
| 30 | test | no new figure; openapi unchanged | diff; sha256 |

Test-tier items carry no wired check and stay flagged `unverified`.

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts (48 of 48). This is a text-coverage gate.

### Anti-Patterns Found

No `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` or `PLACEHOLDER` in the code, docs, scripts or data changed since e2bcfe7.

| Finding | Where | Verifier reading | Severity |
|---|---|---|---|
| WR-11 | `Service.cls` 157 | `LastSentLiveHour'=""` cannot change the result (by reading); same shape as WR-09, which the author removed. No effect on behaviour. Author's disposition | Warning |
| IN-19 | `README.md` 172 | Confirmed by probes D and E; in human item 1 | Info |
| IN-18 | `Service.cls` header lines 10-11, 17-18 | Confirmed by reading: an hour later than the last answered but earlier than the last sent is not polled, and a failed send does move the last hour sent | Info |
| IN-20 | `ReplayRetryTest.cls` | Missing repository tests; behaviour checked by probes B and C | Info |
| IN-07 | live mode date | API uses `Today`, live samples use the UTC date | Info |
| IN-11 | `Service.cls` live restart block | Still present | Info |
| IN-14 | `Service.cls` `OnProcessInput` | Method length | Info |
| IN-16 | `docs/openapi.json` | `complete` description does not mention a clock set back; offered in UAT test 33, not requested | Info |
| IN-17 | `Service.cls` property comments | `LastLiveHour` and `LastHour` say "handed to the Process" but are set only on an answer | Info |
| IN-01 to IN-06, IN-10, IN-12, IN-13 | various | Not re-assessed | Info |

04-REVIEW-DISPOSITION.md shows 18 findings open of 32.

### Human Verification Required

1. **04-30 README read** (new). Recommendation: correct the one "is later than `lastHour`" sentence (IN-19) and pass the rest.
2. **Judgment prohibition 04-28**, production not restarted. Verifier: held.
3. **Judgment prohibition 04-30**, Try it outputs not edited. Verifier: held.
4. **Test-tier prohibitions** of plans 04-28, 04-29 and 04-30. Recommendation: accept.

The README and Lot API reads of UAT tests 24 to 26 and 33 were passed. Only the bullet in item 1 changed since.

### Gaps Summary

No gap. G-04-32 is closed as D-48 describes it, with a repository test and verifier probes. The status is `human_needed` only because of the items above. The running container is in replay mode, so the live guard was not exercised on the running production; its evidence is the live cycle tests and probes. 04-UAT.md still lists G-04-32 as failed; updating it is outside this report.

---

_Verified: 2026-12-05T16:46:07Z_
_Verifier: Claude (gsd-verifier)_
