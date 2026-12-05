---
phase: "04"
slug: "lot-api"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-03"
---

# Phase 04 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| unit tests → live SC_Data in namespace SC | tests delete a real BasketRiskLotZone row inside a transaction on the shared database |
| test process → running humidity production | the running Process can read the uncommitted deletion |
| Service → Process → Operation (production) | the retry loop can call SCO repeatedly |
| test doubles → ZoneState and SC_Data.Issue | the doubles run real Process code in the test process |
| executor → running SCO production | install, host restart and the replay delete and recreate the humidity issues |
| author → executor | the approval and CallInterval arrive as free text |
| live SC_Data → host oracle | raw rows cross from IRIS into a host script through scripts/iris.sh |
| answer key → every later lot test | the key is the judge of the lot code |
| HTTP client → web gateway → IRIS web application | untrusted query text and path segments enter here |
| BasketRisk.API.Lots → BasketRisk.Lot services → SC_Data | input reaches SQL only as bound values |
| unit tests → SC_Data.Issue and BasketRiskLotZone | tests create test issues and delete a link inside a transaction |
| HTTP client → `/baskets/:id/packable` | the untrusted path segment enters here |
| BasketRisk.Lot.Packable → SC_Data.BOM, ProductInventory, BasketRiskLotZone, Issue | input reaches SQL only as bound values |
| unit tests → SC_Data.Issue and BasketRiskLotZone | test issues under test prefixes; a link deleted inside a rolled-back transaction |
| check_lots.sh → IRIS terminal | key values become ObjectScript string literals |
| check_lots.sh → web gateway | credentials sent over local HTTP |
| executor → running production | the optional CallInterval change restarts the replay |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation (evidence) | Status |
|---|---|---|---|---|---|---|
| T-04-01 | Tampering | ZoneTest / MissingReadingTest link deletion | high | mitigate | ZoneTest.cls and MissingReadingTest.cls: tstart/trollback and OnAfterOneTest guard; @@LINKCOUNT 120 after the run (04-01-SUMMARY) | closed |
| T-04-02 | Denial of Service | running Process reading the uncommitted deletion | low | mitigate | procedural: replay complete during the tests; production report unchanged afterwards (04-01-SUMMARY) | closed |
| T-04-03 | Tampering | soft-list query binding | low | mitigate | %INLIST ? in Humidity/Exposure.cls and Humidity/Impact.cls | closed |
| T-04-04 | Denial of Service | Service end-of-replay resend | low | accept | accepted (AR-04-01) | closed |
| T-04-05 | Tampering | RetryProcessProbe reset and answers | high | mitigate | RetryProcessProbe.ResetState deletes TESTZONE only and SendRequestSync is replaced; ReplayRetryTest compares its own Snapshot before and after | closed |
| T-04-06 | Denial of Service | production update during restart | high | mitigate | 04-NOTES.md: health gate, three @@APPLY-OK, VERIFIED-RESTART=1 | closed |
| T-04-07 | Tampering | other issues in SCO during the replay | high | mitigate | Operation UIDPREFIX BasketRisk-humidity-; @@OTHER 0 before and after (04-NOTES.md) | closed |
| T-04-08 | Repudiation | approval and evidence | medium | mitigate | 04-NOTES.md: reply recorded with APPROVED_RESTART=yes and CALL_INTERVAL_AFTER=keep-2 | closed |
| T-04-09 | Tampering | data/lot-expected.json | high | mitigate | stdlib oracle; key committed alone in 4f1677a before any file under src/BasketRisk/Lot or API | closed |
| T-04-10 | Information Disclosure | build/lot-dump.tsv | low | accept | accepted (AR-04-02) | closed |
| T-04-11 | Tampering | `item` query text into SQL | high | mitigate | bound ? parameters in Lot/Stock.cls; key case 6 over REST (check_lots.sh) | closed |
| T-04-12 | Denial of Service | over-long `item` | medium | mitigate | Lot/Stock.cls MAXIDLENGTH 128 checked before the query; 129-character test in LotServiceTest | closed |
| T-04-13 | Information Disclosure | error bodies | medium | mitigate | API/Lots.cls: try/catch per route, fixed 500 body, Record() to the application error log | closed |
| T-04-14 | Spoofing | anonymous access | high | mitigate | Setup/WebApp.cls AutheEnabled 32; 401 check in scripts/check_lots.sh | closed |
| T-04-15 | Elevation of Privilege | web application roles | high | mitigate | Setup/WebApp.cls: conditional MatchRoles only; Ensure refuses a differing application | closed |
| T-04-16 | Tampering | stock reported good when state is unknown | high | mitigate | CheckLinks 503, %Prepare and %SQLCODE checks in Lot/*.cls; TestLinkIncomplete, TestBadContext | closed |
| T-04-17 | Tampering | tests altering the demo board | medium | mitigate | BasketRisk-test-lots- prefixes in LotServiceTest/LotApiTest; link deletion in rolled-back transaction | closed |
| T-04-18 | Spoofing | dev default superuser/SYS in commands | medium | accept | accepted (AR-04-03) | closed |
| T-04-19 | Tampering | basket path segment into SQL | high | mitigate | Lot/Packable.cls: length check then bound ?; SQL-character id answers the 404 basket body (04-06-SUMMARY) | closed |
| T-04-20 | Tampering | basket count when state is unknown | high | mitigate | Lot/Packable.cls CheckLinks and %SQLCODE checks; TestPackableLinkIncomplete, TestPackableBadBom, TestPackableReplyMapping | closed |
| T-04-21 | Tampering | key values into ObjectScript lines | medium | mitigate | scripts/check_lots.sh: control characters refused, quoted literals, bound SQL values | closed |
| T-04-22 | Repudiation | a vacuous pass of the check | high | mitigate | CHECK-LOTS-OK cases=13 and the CHECK-LOTS-FAIL mutation run recorded in 04-NOTES.md | closed |
| T-04-23 | Denial of Service | account lockout and the demo board | medium | mitigate | wrong-credential check uses a nonexistent user; CallInterval unchanged (keep-2) | closed |
| T-04-24 | Information Disclosure | credentials in README and scripts | low | accept | accepted (AR-04-04) | closed |
| T-04-25 | Tampering | StepErrorProbe, MarkErrorProbe and their tests | high | mitigate | both extend RetryProcessProbe (TESTZONE only, scripted Operation); ReplayRetryTest Snapshot and Clean | closed |
| T-04-26 | Repudiation | data/lot-expected.json with the board | high | mitigate | key regenerated by lot_oracle.py and committed alone in 2d6ce3a before 6eb2b74 (IRIS lot code); structural guard in 04-09-SUMMARY | closed |
| T-04-27 | Tampering | docs/openapi.json versus the API | low | mitigate | check_openapi.py: OPENAPI-KEYS-OK cases=13 | closed |
| T-04-28 | Tampering | Service board writes | high | mitigate | Humidity/Service.cls MarkIncomplete, MarkEvaluated, CompleteAfter, ReplayStop; TestResetWaitsForTheBoard | closed |
| T-04-29 | Tampering | test probes and the real board row | medium | mitigate | ReplayRetryTest PROBEHOST BasketRisk.TestSupport.Probe; Snapshot reads every other BoardState row | closed |
| T-04-30 | Denial of Service | demo board during the 04-11 rebuild | medium | mitigate | author checkpoint answered before the restart; APPROVED_BOARD_RESTART=yes and VERIFIED-BOARD-RESTART=1 (04-NOTES.md) | closed |
| T-04-31 | Tampering | Stock.Context and the board arguments | high | mitigate | Lot/Stock.cls returns the BoardState.Read error; ValidBoard in Next.cls and Packable.cls; TestBadBoard | closed |
| T-04-32 | Information Disclosure | humidityBoard.lastHour | low | accept | accepted (AR-04-05) | closed |
| T-04-33 | Elevation of Privilege | rules in the REST layer | low | mitigate | no %SQL in API/Lots.cls; the board rule lives in BasketRisk.Lot | closed |
| T-04-34 | Repudiation | a vacuous pass of the board check | high | mitigate | precondition and DIFF 1 copy runs and VERIFIED-HUMIDITY-BOARD=1 (04-NOTES.md) | closed |
| T-04-35 | Tampering | board values into ObjectScript lines | medium | mitigate | scripts/check_lots.sh passes them through quoted(); bound SQL value | closed |
| T-04-36 | Information Disclosure | credentials in README and script | low | accept | accepted (AR-04-06) | closed |
| T-04-SC | Tampering | package installs | high | mitigate | no package installed in any plan; new Python scripts import only the standard library and repo scripts | closed |
| T-04-37 | Tampering | live board write after an answered sample | high | mitigate | TestLiveFirstSampleAfterStart and TestCompleteAfter in the full run of 2026-12-04 (All PASSED); HoursNeeded read in Humidity/Service.cls | closed |
| T-04-38 | Tampering | test probes and the real board row | medium | mitigate | live tests of ReplayRetryTest compare Snapshot before and after; full run All PASSED; real board row verified afterwards by check_lots.sh | closed |
| T-04-39 | Tampering | replay and live board after a failed Step | high | mitigate | TestLostStepHourIsSentAgain and TestLiveNotEvaluatedResetIsSentAgain (04-15-SUMMARY, full run All PASSED) | closed |
| T-04-40 | Repudiation | a board save that fails silently | high | mitigate | SaveBoard and PayBoard in Humidity/Service.cls; TestFailedCompletionSaveIsRetried and TestFailedLiveSaveIsRetried pass; residual risk of D-43 (6) as stated by the author | closed |
| T-04-41 | Tampering | humidityBoard of an answer built across a restart | high | mitigate | Stock.HoldsAndBoard called by Lot/Next.cls and Lot/Packable.cls; TestBoardReadTwiceNext and TestBoardReadTwicePackable pass | closed |
| T-04-42 | Information Disclosure | an invalid or failed second read | medium | mitigate | TestBadSecondBoard passes (fixed 500 body) | closed |
| T-04-43 | Denial of Service | demo board during the rebuild | medium | mitigate | author checkpoint answered; 04-NOTES.md APPROVED_RULE_RESTART=yes and VERIFIED-RULE-RESTART=1 (04-17-SUMMARY) | closed |
| T-04-44 | Repudiation | README rule that promises more than the code does | high | mitigate | README rule and openapi updated (04-18-SUMMARY); the human read as Sam stays as UAT tests 11 and 12 | closed |
| T-04-45 | Repudiation | dispositions recorded without the work | medium | mitigate | 04-NOTES.md VERIFIED-BOARD-RULE=1; 04-REVIEW-DISPOSITION.md (04-18-SUMMARY) | closed |
| T-04-46 | Tampering | live board after a passed-over hour | high | mitigate | TestLiveLostHourRestartsTheCount, TestLiveNotEvaluatedHourRestartsTheCount, TestLiveFailedFetchHourRestartsTheCount and TestLiveUnpolledHourRestartsTheCount pass | closed |
| T-04-47 | Tampering | live board during a weather fetch outage | medium | accept | accepted: author decision D-44 (AR-04-07) | closed |
| T-04-48 | Repudiation | Service header that misstates the rules | low | mitigate | Service header rewritten, header gates of 04-19 task 3 (04-19-SUMMARY) | closed |
| T-04-49 | Tampering | Stock.ItemLots with a second link row | high | mitigate | Lot/Stock.cls:220 returns an error for a lot seen twice; TestDuplicateZoneLink and TestSecondZoneLink in LotServiceTest.cls | closed |
| T-04-50 | Information Disclosure | 500 body for the refused lot | low | mitigate | API/Lots.cls answers the generic internal body; Lots.Record logs the error text (04-20-SUMMARY) | closed |
| T-04-51 | Tampering | test rows in the link table | medium | mitigate | LotServiceTest.cls inserts inside a rolled-back transaction; OnAfterOneTest guard; 120 rows for 120 lots after the run (04-20-SUMMARY) | closed |
| T-04-52 | Denial of Service | live poll schedule that skips hours | medium | mitigate | Humidity/Service.cls:153 gate passes when the clock hour differs; TestLiveNewHourIsPolledAtOnce | closed |
| T-04-53 | Denial of Service | weather source load during an outage | low | accept | AR-04-08 | closed |
| T-04-54 | Repudiation | count restart without a trace | medium | mitigate | one $$$LOGWARNING at Humidity/Service.cls:227; TestLiveCountRestartIsLogged and TestLiveTwoRestartReasonsLogOneLine | closed |
| T-04-55 | Repudiation | lastHour after intermittent board save failures | medium | mitigate | SaveBoard carries the owed evaluated hour; TestOwedHourSurvivesALostLiveSend and TestOwedHourSurvivesALostReplaySend | closed |
| T-04-56 | Tampering | complete flag of the carried value | high | mitigate | the carried value has complete 0; asserted by both TestOwedHourSurvives tests (04-22-SUMMARY) | closed |
| T-04-57 | Denial of Service | demo board during the rebuild | medium | mitigate | 04-NOTES.md APPROVED_REVIEW_RESTART=yes after the blocking checkpoint; VERIFIED-REVIEW-RESTART=1 with CHECK-HUMIDITY-OK and @@OTHER 0 | closed |
| T-04-58 | Repudiation | README rule that promises more than the code does | medium | mitigate | 04-24 grep gates and VERIFIED-REVIEW-FIXES=1 in 04-NOTES.md; the human read of the README stays a phase check | closed |
| T-04-59 | Repudiation | dispositions recorded without the work | medium | mitigate | VERIFIED-REVIEW-FIXES=1 recorded after the full suite, lot check and openapi check (04-24-SUMMARY) | closed |
| T-04-60 | Tampering | live board complete flag after a clock set back | high | mitigate | TestLiveEarlierHourIsNotSent, TestLiveEarlierHourAfterACompleteBoard (04-25; the guard compares with the last sent hour since D-48) | closed |
| T-04-61 | Repudiation | clock set back without a trace | medium | mitigate | Event Log warning at Service.cls guard; the WR-08 tests count the rows | closed |
| T-04-62 | Denial of Service | Event Log volume while the clock stays behind | low | accept | accepted: AR-04-09 | closed |
| T-04-63 | Tampering | owed board value across a Service start | medium | mitigate | TestStartDropsAnOwedBoardValue (04-25) | closed |
| T-04-64 | Denial of Service | demo board during the rebuild | medium | mitigate | author checkpoint, VERIFIED-CLOCK-RESTART=1 in 04-NOTES.md | closed |
| T-04-65 | Repudiation | README rule that promises more than the code does | medium | mitigate | 04-27 gates, VERIFIED-CLOCK-FIXES=1; the human read of the README stays a phase check | closed |
| T-04-66 | Repudiation | dispositions recorded without the work | medium | mitigate | VERIFIED-CLOCK-FIXES=1 in 04-NOTES.md (04-27) | closed |
| T-04-67 | Tampering | live board complete flag after a lost later send and a clock set back | high | mitigate | guard compares with LastSentLiveHour in Service.cls; TestLiveEarlierHourAfterALostSend (failed before the fix, passed after) | closed |
| T-04-68 | Repudiation | clock set back after a lost send without a trace | medium | mitigate | warning "is before the last sent hour" in Service.cls; counted by the tests | closed |
| T-04-69 | Denial of Service | Event Log volume while the clock stays behind the last hour sent | low | accept | accepted: AR-04-10 | closed |
| T-04-70 | Denial of Service | demo board during the rebuild | medium | mitigate | author checkpoint APPROVED_WR10_RESTART=yes, CHECK-HUMIDITY-OK, VERIFIED-WR10-RESTART=1 in 04-NOTES.md | closed |
| T-04-71 | Repudiation | README rule that names another hour than the warning, or promises more than the code does | medium | mitigate | README bullet names the last sent hour, VERIFIED-WR10-FIXES=1; the human read of the bullet stays a phase check | closed |
| T-04-72 | Repudiation | disposition recorded without the work | medium | mitigate | VERIFIED-WR10-FIXES=1 and the WR-10 row of 04-REVIEW-DISPOSITION.md | closed |
| T-04-73 | Repudiation | README sentence that claims more than the code holds, or an edit beyond the one sentence the author approved | low | mitigate | README equals 866c7cc with only the IN-19 sentence replaced (README-ONLY-IN19, rerun by the orchestrator); openapi sha256 and src, scripts, data, web, docs unchanged | closed |
| T-04-74 | Repudiation | disposition recorded without the change, or other findings rewritten | low | mitigate | IN-19 row fixed citing G-04-38, open 17, total 32, 32 rows in 04-REVIEW-DISPOSITION.md | closed |
| T-04-75 | Repudiation | README Humidity board rule that lets `complete: true` read as "humidity is being watched" while the Service is stopped, or an edit beyond the approved line | low | mitigate | README equals 5fc77ce with only the WR-12 sub-bullet and the IN-21 sentence changed (README-ONLY-WR12-IN21, rerun by the orchestrator); openapi sha256 and src, scripts, data, web, docs unchanged | closed |
| T-04-76 | Repudiation | README Check paragraph that claims more or less history than `git log` shows | low | mitigate | IN-21 review text word for word; HISTORY-OK and KEY-SAME-WITHOUT-BOARD gates and the key sha256, rerun by the orchestrator | closed |
| T-04-77 | Repudiation | disposition recorded without the change, or other findings rewritten | low | mitigate | WR-12 and IN-21 rows fixed citing G-04-43 and G-04-44, open 17, total 34, 34 rows in 04-REVIEW-DISPOSITION.md | closed |
| T-04-78 | Repudiation | README sub-bullet whose advice cannot tell a stopped Service in replay, or an edit beyond the one line the author approved | low | mitigate | README equals 3934396 with only the WR-13 sub-bullet replaced (README-ONLY-WR13, rerun by the orchestrator); old lastHour advice gone; openapi sha256 and src, scripts, data, web, docs unchanged | closed |
| T-04-79 | Repudiation | disposition recorded without the change, or other findings rewritten | low | mitigate | WR-13 row fixed citing G-04-46 and plan 04-33, open 17, total 35; IN-07 still open | closed |

*Verification depth: ASVS level 1 (grep of the code and the recorded plan evidence); no auditor agent was needed because the register was written at plan time and no threat is open.*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---|---|---|---|---|
| AR-04-01 | T-04-04 | At most one resend per CallInterval, only zones whose action is unapplied are re-emitted, and each send waits at most SYNCTIMEOUT 30 s; failures stay visible in the Event Log | plan disposition (accept) | 2026-12-03 |
| AR-04-02 | T-04-10 | Synthetic contest data only; build/ is gitignored | plan disposition (accept) | 2026-12-03 |
| AR-04-03 | T-04-18 | Documented local dev default only (CLAUDE.md); Phase 6 creates the read-only demo user (D-22, DEMO-01) | plan disposition (accept) | 2026-12-03 |
| AR-04-04 | T-04-24 | Only the documented local dev default superuser and SYS (CLAUDE.md); env variables override it; the password is never printed; Phase 6 adds the read-only demo user | plan disposition (accept) | 2026-12-03 |
| AR-04-05 | T-04-32 | The last evaluated simulated hour is not sensitive; the API stays password protected and read only (D-21, D-22) | plan disposition (accept) | 2026-12-03 |
| AR-04-06 | T-04-36 | Unchanged from AR-04-04: only the documented local dev default, overridable, never printed | plan disposition (accept) | 2026-12-03 |
| AR-04-07 | T-04-47 | A failed weather fetch changes nothing, so the live board keeps its last saved value until the next sample sent; stated in the README and the openapi description | author decision D-44 | 2026-12-04 |
| AR-04-08 | T-04-53 | A failed fetch or send is retried at the next adapter cycle while the clock hour differs; the source is called once per CallInterval during an outage, as before | plan disposition (accept), author D-46 (1) | 2026-12-04 |
| AR-04-09 | T-04-62 | One warning per adapter cycle, as the review's fix writes it and like the per-cycle error of a failed fetch (Phase 2 D-20) or a failed board save (D-43 (6)); it stops once the clock passes the last answered hour or the host restarts | plan disposition (accept) | 2026-12-05 |
| AR-04-10 | T-04-69 | One warning per adapter cycle, as D-47 already writes it; the window can be longer than under D-47 only by the hours between the last answered and the last sent hour, and it ends when the clock reaches the last hour sent or the host restarts | plan disposition (accept) | 2026-12-05 |

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---|---|---|---|
| 2026-12-03 | 25 | 25 | 0 | execute-phase orchestrator (L1) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-03

## Security Audit 2026-12-04

| Metric | Count |
|---|---|
| Threats found | 37 |
| Closed | 37 |
| Open | 0 |

## Security Audit 2026-12-05

| Metric | Count |
|---|---|
| Threats found | 49 |
| Closed | 49 |
| Open | 0 |

## Security Audit 2026-12-05

| Metric | Count |
|---|---|
| Threats found | 60 |
| Closed | 60 |
| Open | 0 |

## Security Audit 2026-12-05

| Metric | Count |
|---|---|
| Threats found | 73 |
| Closed | 73 |
| Open | 0 |

## Security Audit 2026-12-05

| Metric | Count |
|---|---|
| Threats found | 75 |
| Closed | 75 |
| Open | 0 |

## Security Audit 2026-12-05

| Metric | Count |
|---|---|
| Threats found | 78 |
| Closed | 78 |
| Open | 0 |

## Security Audit 2026-12-05

| Metric | Count |
|---|---|
| Threats found | 80 |
| Closed | 80 |
| Open | 0 |
