---
phase: "04"
slug: "lot-api"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-03"
---

# Phase 04 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution. Source: 04-RESEARCH.md, "Validation Architecture".

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| Framework | `%UnitTest` (IRIS) for classes; stdlib `unittest` for host scripts |
| Config file | none; `scripts/run_tests.sh` sets `^UnitTestRoot` and copies `data/` to `/tmp/basketrisk-data/` |
| Quick run command | `bash scripts/compile.sh && bash scripts/run_tests.sh LotRuleTest LotServiceTest LotApiTest` |
| Full suite command | `bash scripts/compile.sh && bash scripts/run_tests.sh && for t in scripts/test_*.py; do python3 -I "$t" || exit 1; done && bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 && bash scripts/check_lots.sh` |
| Estimated runtime | about 2 to 3 minutes with the replay complete |

Baseline: 03-08-SUMMARY reports 11 classes and 108 methods passing; the repo now has 12 test classes and 109 `Method Test` lines (`MissingReadingTest` came later). The full suite was not run during research.

---

## Sampling Rate

- **Per task commit:** compile plus the touched test classes.
- **Per wave merge:** all `%UnitTest` classes and host tests (only while the replay is complete).
- **Phase gate:** full suite green, `CHECK-HUMIDITY-OK`, `CHECK-LOTS-OK` before `/gsd-verify-work`.
- **Max feedback latency:** 180 seconds

---

## Verification Map (by requirement; task IDs live in the PLAN.md files)

| Req | Behavior | Test Type | Automated Command | File Exists | Status |
|-----|----------|-----------|-------------------|-------------|--------|
| LOT-01 | boundaries days -1, 0, 20, 21; FEFO with uid tie | unit (pure) | `bash scripts/run_tests.sh LotRuleTest` | yes | ✅ green |
| LOT-01 | cases 1 to 5 against the key; zero-quantity lots omitted | unit + SQL | `bash scripts/run_tests.sh LotServiceTest` | yes | ✅ green |
| LOT-02 | cases 8 to 12; used lot quantities add up to `packable * quantityPerBasket`; `summary` | unit | `bash scripts/run_tests.sh LotServiceTest` | yes | ✅ green |
| LOT-03 | hold by test issue; closed test issue releases; non-soft not held; missing link is the 503 kind; unreadable or invalid input never "good" | unit | `bash scripts/run_tests.sh LotServiceTest` | yes | ✅ green |
| LOT-04 | SQL-character text, lower case, trailing space, over-long id; 400/404/503 mapping; UrlMap has only GET routes | unit | `bash scripts/run_tests.sh LotApiTest` | yes | ✅ green |
| LOT-04 | web application setup runs twice with one application and password-only auth | unit | `bash scripts/run_tests.sh LotApiTest` | yes | ✅ green |
| LOT-01/02 | service equals REST equals key (state A), 401 without credentials | smoke/e2e | `bash scripts/check_lots.sh` | yes | ✅ green |
| EVAL-02 | oracle rules on synthetic dumps | host unit | `python3 -I scripts/test_lot_oracle.py` | yes | ✅ green |
| EVAL-02 | committed key equals a fresh dump; independent SQL | check | `bash scripts/check_lots.sh` | yes | ✅ green |
| WR-03 | missing link fails `ZoneInputs`; no state or issue change | unit (tx rollback) | `bash scripts/run_tests.sh ZoneTest MissingReadingTest` | yes | ✅ green |
| WR-01 | repeated hour re-emits only unapplied; Service resends the last hour until applied | unit with probes | `bash scripts/run_tests.sh PipelineTest ReplayRetryTest ServiceTest` | yes | ✅ green |
| WR-05 | chain still equals the zone key | unit | `bash scripts/run_tests.sh ImpactTest LotZoneTest` | yes | ✅ green |
| WR-01/03 | replay on the restarted production still equals the humidity key | e2e | `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900` | yes | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

### Gap closure: plans 04-08 to 04-13 (UAT gaps G-04-8 and G-04-2, D-38 to D-41)

Added 2026-12-03 with the gap-closure plans. Re-audited after execution (see the approval line below); 04-11-01 was a human checkpoint, answered by the author. The full gate of each task, with its expected count and failing direction, is the `<verify>` block of its PLAN.md. No Wave 0 file is needed: every new test is written by the task that gates on it.

| Task ID | Plan | Wave | Req / gap | Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-----------|----------|-----------|-------------------|-------------|--------|
| 04-08-01 | 04-08 | 1 | LOT-03, G-04-8 | a failed Step answers Pending 1 with an OK status, sends nothing, logs the zone error, changes no real state (D-31) | unit with probe | `bash scripts/compile.sh BasketRisk/TestSupport && bash scripts/run_tests.sh ReplayRetryTest` | ReplayRetryTest yes; StepErrorProbe written by the task | ✅ green |
| 04-08-02 | 04-08 | 1 | LOT-03, G-04-8 | a failed MarkApplied after an Ok answer answers Pending 1 with nothing applied; the next answer resends and clears Pending (D-31) | unit with probe | `bash scripts/run_tests.sh ReplayRetryTest PipelineTest` | MarkErrorProbe written by the task | ✅ green |
| 04-09-01 | 04-09 | 1 | EVAL-02, G-04-2 | oracle: humidityBoard after expiryWindowDays in both 200 bodies, summary warning after one space, error bodies unchanged (D-38 to D-40, D-41 (5) to (7)) | host unit | `python3 -I scripts/test_lot_oracle.py` | yes | ✅ green |
| 04-09-02 | 04-09 | 1 | EVAL-02, G-04-2 | key regenerated by the oracle: LOT-ORACLE-MATCH, 10 boards, 13 cases, nothing else changed against b80f702 | check | `python3 -I scripts/lot_oracle.py key --dump build/lot-dump.tsv ... --check data/lot-expected.json` | yes | ✅ green |
| 04-09-03 | 04-09 | 1 | LOT-01, LOT-02, G-04-2 | HumidityBoard schema in both responses; all 13 key bodies match the contract (D-41 (9)) | check | `python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json` | yes | ✅ green |
| 04-10-01 | 04-10 | 2 | LOT-03, G-04-2 | the Service persists the board: 0, 0, 1 at the stop hour through real cycles; the real row is untouched (D-38, D-41 (1) to (4)) | unit with probes | `bash scripts/compile.sh BasketRisk/Humidity && bash scripts/compile.sh BasketRisk/TestSupport && bash scripts/run_tests.sh ReplayRetryTest` | BoardState written by the task | ✅ green |
| 04-10-02 | 04-10 | 2 | LOT-03, G-04-2 | the Reset waits for the board save; OnInit and a failed send mark it incomplete; a replay without the stop hour stays incomplete; CompleteAfter | unit with probes + pure | `bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` | yes | ✅ green |
| 04-11-01 | 04-11 | 3 | LOT-03, G-04-2 | the author decides the restart of the BasketRisk hosts | checkpoint | none: author reply (Manual-Only below) | n/a | ✅ green |
| 04-11-02 | 04-11 | 3 | LOT-03, G-04-2 | approved: board row `1 2026-11-26T17:00` by bound SQL, CHECK-HUMIDITY-OK, CallInterval 2; not now: deferral recorded | e2e | `bash scripts/iris.sh` with the bound SELECT on `BasketRisk_Humidity.BoardState`, then `Production.Status()` | yes | ✅ green |
| 04-12-01 | 04-12 | 4 | LOT-01 to LOT-04, G-04-2 | REST answers equal key cases 1 and 8 with humidityBoard; PrintContext prints the complete board (D-41 (8) for a bad board) | smoke/e2e | `bash scripts/compile.sh BasketRisk/Lot && bash scripts/compile.sh BasketRisk/API`, REST comparison, `bash scripts/iris.sh 'do ##class(BasketRisk.Lot.Stock).PrintContext()'` | yes | ✅ green |
| 04-12-02 | 04-12 | 4 | LOT-01 to LOT-04, G-04-2 | incomplete, never evaluated and invalid boards; summary warning; full suite | unit | `bash scripts/run_tests.sh LotRuleTest LotServiceTest LotApiTest`, then `bash scripts/run_tests.sh` | yes | ✅ green |
| 04-13-01 | 04-13 | 5 | EVAL-02, G-04-2 | check_lots.sh compares the board; stops on a board that is not state A; DIFF 1 for a changed case board | smoke/e2e + mutation | `bash scripts/check_lots.sh` and two `--key` copy runs | yes | ✅ green |
| 04-13-02 | 04-13 | 5 | LOT-03, LOT-04, G-04-2 | README rule with the warning and real outputs; VERIFIED-HUMIDITY-BOARD=1; WR-01 fixed in the disposition | doc check | grep and python gates on README.md, 04-NOTES.md, 04-REVIEW-DISPOSITION.md (04-13-PLAN.md task 2) | yes | ✅ green |

### Gap closure: plans 04-14 to 04-19 (UAT gaps G-04-9 and G-04-10, D-42 to D-44)

Added 2026-12-04 with the gap-closure plans; re-audited after execution (see the approval line below). 04-17-01 is a human checkpoint (the author decides the restart). The full gate of each task, with its expected count and failing direction, is the `<verify>` block of its PLAN.md. No Wave 0 file is needed: every new test is written by the task that gates on it.

| Task ID | Plan | Wave | Req / gap | Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-----------|----------|-----------|-------------------|-------------|--------|
| 04-14-01 | 04-14 | 1 | LOT-03, G-04-9, G-04-10 | live board counts answered samples since the reset; the first live sample after a start stays incomplete, the second completes it (D-42, D-43 (1), (2)) | unit with probes (live Service cycles) | `bash scripts/compile.sh BasketRisk/Humidity && bash scripts/compile.sh BasketRisk/TestSupport && bash scripts/run_tests.sh ReplayRetryTest` (TestLiveFirstSampleAfterStart) | ReplayRetryTest yes; live seams written by the task | ✅ green |
| 04-14-02 | 04-14 | 1 | LOT-03, G-04-10 | live edge cycles: action pending, lost send, repeated hour, failed fetch, restart; CompleteAfter cases (D-43 (1), (2), (4)) | unit with probes + pure | `bash scripts/run_tests.sh ReplayRetryTest ServiceTest`, then `bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` | yes | ✅ green |
| 04-15-01 | 04-15 | 2 | LOT-03, G-04-9 | a failed Step answers NotEvaluated; the replay sends the hour again and opens the zone before turning complete (WR-05, D-43 (5)) | unit with probes | `bash scripts/compile.sh BasketRisk/Humidity && bash scripts/compile.sh BasketRisk/TestSupport && bash scripts/run_tests.sh ReplayRetryTest` (TestLostStepHourIsSentAgain) | ReplayRetryTest yes; ProcessClass seam written by the task | ✅ green |
| 04-15-02 | 04-15 | 2 | LOT-03, G-04-9 | an unsaved board value is saved again at the start of every cycle; the Reset still waits for its save (WR-04, D-43 (6), D-41 (4)) | unit with probes | `bash scripts/run_tests.sh ReplayRetryTest ServiceTest` (TestFailedCompletionSaveIsRetried, TestFailedLiveSaveIsRetried, TestResetWaitsForTheBoard) | yes | ✅ green |
| 04-15-03 | 04-15 | 2 | LOT-03, G-04-9 | a live not-evaluated sample is resent with Reset and not counted (D-43 (1), (5)); whole compile; humidity regression | unit with probes (live Service cycles) | `bash scripts/run_tests.sh ReplayRetryTest` (TestLiveNotEvaluatedResetIsSentAgain), `bash scripts/compile.sh`, `bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` | yes | ✅ green |
| 04-16-01 | 04-16 | 1 | LOT-03, LOT-04, G-04-9 | /lots/next reads the board before and after the holds; complete only when both reads agree (WR-03, D-43 (7)) | unit (tx rollback) | `bash scripts/compile.sh BasketRisk/Lot && bash scripts/compile.sh BasketRisk/API && bash scripts/run_tests.sh LotServiceTest` (TestBoardReadTwiceNext) | yes | ✅ green |
| 04-16-02 | 04-16 | 1 | LOT-03, LOT-04, G-04-9 | packable reads the board twice; PrintContext uses the same rule; an invalid second read is a 500; the lot check still passes (D-43 (7), D-41 (8)) | unit + smoke/e2e | `bash scripts/run_tests.sh LotServiceTest LotApiTest LotRuleTest`, then `bash scripts/check_lots.sh` | yes | ✅ green |
| 04-19-01 | 04-19 | 3 | LOT-03, G-04-9 | a lost or not-evaluated live hour followed by a later hour restarts the count, with the count already at ConsecutiveHours; a same-hour retry still counts (D-43 (9)) | unit with probes (live Service cycles) | `bash scripts/compile.sh BasketRisk/Humidity && bash scripts/run_tests.sh ReplayRetryTest` (TestLiveLostHourRestartsTheCount, TestLiveNotEvaluatedHourRestartsTheCount, TestLivePendingAndLostSend, TestLiveNotEvaluatedResetIsSentAgain) | yes | ✅ green |
| 04-19-02 | 04-19 | 3 | LOT-03, G-04-9 | a live sample that skips an hour (failed fetches or no poll) restarts the count, with the count already at ConsecutiveHours; a failed fetch alone changes nothing; HourAfter cases (D-44, D-43 (4)) | unit with probes + pure | `bash scripts/run_tests.sh ReplayRetryTest ServiceTest` (TestLiveFailedFetchHourRestartsTheCount, TestLiveUnpolledHourRestartsTheCount, TestHourAfter, TestLiveFailedFetchChangesNothing) | yes | ✅ green |
| 04-19-03 | 04-19 | 3 | LOT-03, G-04-9 | Service header states D-41 to D-44 once (IN-08); whole compile; humidity regression | doc check + unit | header grep gates (04-19-PLAN.md task 3), `bash scripts/compile.sh`, `bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` | yes | ✅ green |
| 04-17-01 | 04-17 | 4 | LOT-03, G-04-9 | the author decides the restart of the BasketRisk hosts on the 04-14, 04-15 and 04-19 code | checkpoint | none: author reply (Manual-Only below) | n/a | ✅ green |
| 04-17-02 | 04-17 | 4 | LOT-03, G-04-9 | approved: new jobs for the Service and the Process against the jobs recorded after the 04-19 compile, CHECK-HUMIDITY-OK, board row `1 2026-11-26T17:00`, CallInterval 2; not now: deferral recorded | e2e | `bash scripts/iris.sh` with the `Ens.Job` Enumerate job line and the bound SELECT on `BasketRisk_Humidity.BoardState`, then `Production.Status()` (04-17-PLAN.md task 2) | yes | ✅ green |
| 04-18-01 | 04-18 | 5 | LOT-03, LOT-04, EVAL-02, G-04-9, G-04-10 | full suite, lot check and openapi check on the restarted production; openapi states D-42, D-43 (7), (9) and D-44 | unit + smoke/e2e + check | `bash scripts/run_tests.sh`, `bash scripts/check_lots.sh`, `python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json` | yes | ✅ green |
| 04-18-02 | 04-18 | 5 | LOT-03, LOT-04, G-04-9, G-04-10 | README rule with D-42, D-43 (9) and D-44 and real outputs; VERIFIED-BOARD-RULE=1; six findings fixed, open 9 | doc check | grep and python gates on README.md, 04-NOTES.md, 04-REVIEW-DISPOSITION.md (04-18-PLAN.md task 2) | yes | ✅ green |
| 04-20-01 | 04-20 | 1 | LOT-01, LOT-02, LOT-03, G-04-17 | a second zone link row of a lot in the same zone is refused: next and packable answer 500 (WR-02, D-46 (5)) | unit (tx rollback) | `bash scripts/run_tests.sh LotServiceTest` | yes | ✅ green |
| 04-20-02 | 04-20 | 1 | LOT-01, LOT-02, LOT-03, G-04-17 | a soft lot linked to two zones is refused; the 13 key cases are unchanged | unit + smoke/e2e | `bash scripts/run_tests.sh LotServiceTest LotApiTest`, `bash scripts/check_lots.sh` | yes | ✅ green |
| 04-21-01 | 04-21 | 2 | LOT-03, G-04-17 | a new live clock hour is polled at once; LivePollSeconds only spaces repeated polls of the answered hour (WR-07 A) | unit (live Service cycle probes) | `bash scripts/run_tests.sh ReplayRetryTest` | yes | ✅ green |
| 04-21-02 | 04-21 | 2 | LOT-03, G-04-17 | one Event Log warning per live count restart (D-45, D-46 (4)) | unit + compile | `bash scripts/compile.sh`, `bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` | yes | ✅ green |
| 04-22-01 | 04-22 | 3 | LOT-03, G-04-17 | a failed live save followed by a lost send keeps the answered hour owed (WR-06) | unit (probes) | `bash scripts/run_tests.sh ReplayRetryTest` | yes | ✅ green |
| 04-22-02 | 04-22 | 3 | LOT-03, G-04-17 | the replay path keeps the owed hour too; whole compile and humidity regression | unit + compile | `bash scripts/compile.sh`, `bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` | yes | ✅ green |
| 04-23-01 | 04-23 | 4 | LOT-03, G-04-17 | the author decides the restart of the BasketRisk hosts on the 04-21 and 04-22 code | checkpoint | none: author reply (Manual-Only below) | n/a | ✅ green |
| 04-23-02 | 04-23 | 4 | LOT-03, G-04-17 | approved: new jobs for the Service and the Process, board row `1 2026-11-26T17:00`, CallInterval 2 | smoke/e2e | job gate, board row gate and `Status()` gate (04-23-PLAN.md task 2) | yes | ✅ green |
| 04-24-01 | 04-24 | 5 | LOT-01, LOT-02, LOT-03, G-04-17 | full suite, lot check and openapi check on the restarted production; README states the live poll rule | unit + smoke/e2e + check | `bash scripts/run_tests.sh`, `bash scripts/check_lots.sh`, `python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json` | yes | ✅ green |
| 04-24-02 | 04-24 | 5 | LOT-03, G-04-17 | VERIFIED-REVIEW-FIXES=1 and the three dispositions fixed | doc check | grep and python gates on 04-NOTES.md and 04-REVIEW-DISPOSITION.md (04-24-PLAN.md task 2) | yes | ✅ green |

### Gap closure: plans 04-28 to 04-30 (UAT gap G-04-32, D-48)

Added 2026-12-05 after execution. 04-29-01 is a human checkpoint (the author decides the restart). The full gate of each task is the `<verify>` block of its PLAN.md.

| Task ID | Plan | Wave | Req / gap | Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-----------|----------|-----------|-------------------|-------------|--------|
| 04-28-01 | 04-28 | 1 | LOT-03, G-04-32 | a live clock set back to an hour before a lost later send is neither polled, sent nor counted; the board stays incomplete (D-48) | unit with probes (live Service cycles) | `bash scripts/run_tests.sh ReplayRetryTest` (TestLiveEarlierHourAfterALostSend) | yes | ✅ green |
| 04-28-02 | 04-28 | 1 | LOT-03, G-04-32 | Service header and `LastSentLiveHour` comment state the rule; whole compile; humidity regression | doc check + unit | `bash scripts/compile.sh`, `bash scripts/run_tests.sh ReplayRetryTest ServiceTest MissingReadingTest PipelineTest` | yes | ✅ green |
| 04-29-01 | 04-29 | 2 | LOT-03, G-04-32 | the author decides the restart of the BasketRisk hosts | checkpoint | none: author reply (Manual-Only below) | n/a | ✅ green |
| 04-29-02 | 04-29 | 2 | LOT-03, G-04-32 | approved: new jobs for the Service and the Process, CHECK-HUMIDITY-OK, board row `1 2026-11-26T17:00`, CallInterval 2 | e2e | job gate, board row gate and `Status()` gate (04-29-PLAN.md task 2) | yes | ✅ green |
| 04-30-01 | 04-30 | 3 | LOT-03, LOT-04, EVAL-02, G-04-32 | full suite, lot check and openapi check; README "A clock set back" bullet names the last sent hour | unit + smoke/e2e + check | `bash scripts/run_tests.sh`, `bash scripts/check_lots.sh`, `python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json` | yes | ✅ green |
| 04-30-02 | 04-30 | 3 | LOT-03, G-04-32 | VERIFIED-WR10-FIXES=1 and the WR-10 disposition fixed | doc check | grep gates on 04-NOTES.md and 04-REVIEW-DISPOSITION.md (04-30-PLAN.md task 2) | yes | ✅ green |

### Gap closure: plan 04-31 (UAT gap G-04-38, review IN-19)

Added 2026-12-05 after execution. Text only: no code, script, data, web or openapi file changed and nothing ran against IRIS, so the last full suite run (04-30) still applies. The full gate of each task is the `<verify>` block of 04-31-PLAN.md.

| Task ID | Plan | Wave | Req / gap | Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-----------|----------|-----------|-------------------|-------------|--------|
| 04-31-01 | 04-31 | 1 | LOT-03, G-04-38 | the README "A clock set back" bullet carries the review's IN-19 sentence and nothing else in the README changes | doc check | exact-text python gate against 866c7cc, openapi sha256 and unchanged-tree gates (04-31-PLAN.md task 1) | yes | ✅ green |
| 04-31-02 | 04-31 | 1 | LOT-03, G-04-38 | IN-19 disposition fixed, open 17, total 32 | doc check | python and grep gates on 04-REVIEW-DISPOSITION.md (04-31-PLAN.md task 2) | yes | ✅ green |

### Gap closure: plan 04-32 (UAT gaps G-04-43 and G-04-44, review WR-12 and IN-21)

Added 2026-12-05 after execution. Text only: no code, script, data, web or openapi file changed and nothing ran against IRIS, so the last full suite run (04-30) still applies. The full gate of each task is the `<verify>` and `<acceptance_criteria>` blocks of 04-32-PLAN.md; all of them were run again by the orchestrator and gave their expected values.

| Task ID | Plan | Wave | Req / gap | Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-----------|----------|-----------|-------------------|-------------|--------|
| 04-32-01 | 04-32 | 1 | LOT-03, G-04-43 | the README "Humidity board" rule has the review's "A Service that is not running" sub-bullet in its place and nothing else in the README changes | doc check | exact-text python gate against 5fc77ce, line and position gates (04-32-PLAN.md task 1) | yes | ✅ green |
| 04-32-02 | 04-32 | 1 | EVAL-02, G-04-44 | the README "Check" paragraph dates the answer key as the git history shows | doc check | exact-text python gate, HISTORY-OK and KEY-SAME-WITHOUT-BOARD gates, key sha256 (04-32-PLAN.md task 2) | yes | ✅ green |
| 04-32-03 | 04-32 | 1 | LOT-03, EVAL-02 | WR-12 and IN-21 dispositions fixed, open 17, total 34 | doc check | python and grep gates on 04-REVIEW-DISPOSITION.md (04-32-PLAN.md task 3) | yes | ✅ green |

### Gap closure: plan 04-33 (UAT gap G-04-46, review WR-13)

Added 2026-12-05 after execution. Text only: no code, script, data, web or openapi file changed and nothing ran against IRIS, so the last full suite run (04-30) still applies. The full gate of each task is the `<verify>` and `<acceptance_criteria>` blocks of 04-33-PLAN.md; the `<automated>` commands were run again by the orchestrator and gave their expected values.

| Task ID | Plan | Wave | Requirement | Behavior | Test Type | Automated Command | File Exists | Status |
|---|---|---|---|---|---|---|---|---|
| 04-33-01 | 04-33 | 1 | LOT-03, G-04-46 | the README "A Service that is not running" sub-bullet carries the review's WR-13 text and nothing else in the README changes | doc check | exact-text python gate against 3934396, line and old-advice gates (04-33-PLAN.md task 1) | yes | ✅ green |
| 04-33-02 | 04-33 | 1 | LOT-03, G-04-46 | WR-13 disposition fixed, open 17, total 35 | doc check | python and grep gates on 04-REVIEW-DISPOSITION.md (04-33-PLAN.md task 2) | yes | ✅ green |

---

## Wave 0 Requirements

- [x] `scripts/lot_oracle.py`, `scripts/test_lot_oracle.py`, `data/lot-expected.json` (after the three fixes, before lot code)
- [x] `src/BasketRisk/Test/LotRuleTest.cls`, `LotServiceTest.cls`, `LotApiTest.cls`
- [x] `src/BasketRisk/TestSupport/` probes for WR-01
- [x] `scripts/check_lots.sh`

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Restart of the humidity hosts after WR-01/WR-03 and rebuild of the demo board | LOT-03 | A restart replays the demo and removes the issues until it finishes; the author chooses when | Author approves at a checkpoint, then `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900` |
| Restart of the BasketRisk hosts on the board code (04-11 task 1) | LOT-03 | Same rebuild window; the author chooses when | Author answers the 04-11 checkpoint; then `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other N0` and the board row gate of 04-11 task 2 |
| README "Humidity board" rule read as Sam (04-13 task 2) | LOT-03 | Clarity is a judgment | Read the rule and the Try it outputs; confirm `humidityBoard` and the summary say when the numbers are complete and when to check again before shipping |
| A failed `BoardState.Read` answers 500 (04-12, D-41 (8)) | LOT-03 | No test forces the read to fail; only the invalid-value path is tested | Read the error path in `BasketRisk.Lot.Stock` |
| Restart of the BasketRisk hosts on the board rule code (04-17 task 1) | LOT-03 | Same rebuild window; the author chooses when | Author answers the 04-17 checkpoint; then the job gate, `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other N0` and the board row gate of 04-17 task 2 |
| README "Humidity board" and "Lot API" read as Sam (04-18 task 2, UAT tests 11 and 12) | LOT-03, LOT-04 | Clarity is a judgment | Read the rewritten rule and the Try it outputs in replay and live terms; run the first curl command and confirm the answer names the lot, its zone and the humidity flag |
| Restart of the BasketRisk hosts on the review fixes (04-23 task 1) | LOT-03 | Same rebuild window; the author chooses when | Author answers the 04-23 checkpoint; then the job gate, board row gate and `check_humidity.sh` of 04-23 task 2 |
| README "Replay and live" and the live items of the Humidity board rule read as Sam (04-24) | LOT-03 | Clarity is a judgment | Confirm it says when a live board turns complete after a start and what the Event Log warning means |
| Restart of the BasketRisk hosts on the sent hour fix (04-29 task 1) | LOT-03 | Same rebuild window; the author chooses when | Author answers the 04-29 checkpoint; then the job gate, board row gate and `check_humidity.sh` of 04-29 task 2 |
| README "A clock set back" bullet read as Sam (04-30 task 2) | LOT-03 | Clarity is a judgment; asked in UAT test 38, where the author chose to correct the IN-19 sentence (plan 04-31) | Confirm it says what the last sent hour is, why it can be later than `lastHour`, what the Event Log warning names and when the board turns complete again |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 180s
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** validated 2026-12-03 (full IRIS suite, host tests, CHECK-LOTS-OK and CHECK-HUMIDITY-OK green after plan 04-07; quick command 4 s); re-validated after gap closure plans 04-08 to 04-13 (full suite command exit 0, CHECK-HUMIDITY-OK, CHECK-LOTS-OK cases=13, OPENAPI-KEYS-OK cases=13); re-validated 2026-12-04 after gap closure plans 04-14 to 04-19 (all %UnitTest classes, the five host test scripts, CHECK-HUMIDITY-OK, CHECK-LOTS-OK cases=13, OPENAPI-KEYS-OK cases=13); re-validated 2026-12-05 after gap closure plans 04-20 to 04-24 (full %UnitTest run All PASSED, CHECK-LOTS-OK cases=13, OPENAPI-KEYS-OK cases=13); re-validated after gap closure plans 04-28 to 04-30 (2026-12-05: full IRIS suite 188 methods passed, CHECK-LOTS-OK cases=13, OPENAPI-KEYS-OK cases=13, as recorded by 04-30); re-validated 2026-12-05 after gap closure plan 04-31 (documentation gates green; no code change, IRIS suite not rerun); re-validated 2026-12-05 after gap closure plan 04-32 (text only: all 04-32 document gates green; the IRIS suite was not run again); re-validated 2026-12-05 after gap closure plan 04-33 (text only: the 04-33 document gates green; the IRIS suite was not run again)

## Validation Audit 2026-12-03

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
