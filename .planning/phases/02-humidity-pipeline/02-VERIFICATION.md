---
phase: 02-humidity-pipeline
verified: 2026-12-02T22:30:00Z
status: passed
score: 8/8 must-haves verified (7 verified, 1 accepted by the author with documented limits)
covered_files:
  - .planning/phases/02-humidity-pipeline/02-01-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-01-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-02-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-02-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-03-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-03-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-04-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-04-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-05-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-05-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-06-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-06-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-07-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-07-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-08-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-08-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-09-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-09-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-10-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-10-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-11-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-11-SUMMARY.md
  - data/humidity-expected.json
  - data/weather-replay.json
  - scripts/check_humidity.sh
  - scripts/humidity_oracle.py
  - scripts/test_check_humidity.py
  - src/BasketRisk/Humidity/Exposure.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Humidity/Risk.cls
  - src/BasketRisk/Humidity/Rule.cls
  - src/BasketRisk/Humidity/Sample.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Humidity/Weather.cls
  - src/BasketRisk/Humidity/ZoneState.cls
  - src/BasketRisk/Humidity/Zones.cls
  - src/BasketRisk/Issue/Api.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Issue/Request.cls
  - src/BasketRisk/Issue/Response.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Setup/SSL.cls
covered_digest: "v4:sha256:7d5b58dcac8c5a90e2010bce9aecdb71660a12b5de5335baecca7d0d312cd0eb"
behavior_unverified: 0 # truth 8 was present-but-behavior-unverified; the author accepted it on 2026-12-02 (override below), so it is carried as PASSED (override)
overrides_applied: 1
overrides:
  - must_have: "G-02-3b: the Service and the Process can no longer wait forever on a synchronous call, and a stop request that reaches the Service during its first cycle now succeeds within the 120 s update (finite sync timeout reaching 30 s in a live deadlock)"
    reason: "Author accepted limits L1, L2 and L7 of 02-11-SUMMARY as documented, without a controlled fault injection (02-NOTES.md, ACCEPTED_LIMITS=L1,L2,L7): no real SendRequestSync has reached its 30 s timeout (L1), the stop during the first cycle is argued from the Ensemble source and the arithmetic bound (L2), and the Process can hold about 150 s above the 120 s update timeout while the Operation does not answer (L7, no value decided, risk accepted)"
    accepted_by: "author (Aziz Cotrim)"
    accepted_at: "2026-12-02"
re_verification:
  previous_status: human_needed
  previous_score: 7/8
  gaps_closed:
    - "Human item: Workbench DETAILS pane of the DOCK issue (UAT test 9, pass)"
    - "Human item: author decision on truth 8 and limits L1, L2, L7 (accepted, 02-NOTES.md)"
  gaps_remaining: []
  regressions: []
deferred:
  - truth: "A real SendRequestSync reaching its 30 s timeout in a live deadlock (L1), a stop arriving during the Service's first cycle succeeding within 120 s (L2)"
    addressed_in: "accepted by the author, not scheduled in a later phase"
    evidence: "02-NOTES.md ACCEPTED_LIMITS=L1,L2,L7 (2026-12-02)"
  - truth: "Process hold of about 150 s in the worst case (reset plus four unanswered actions, 30 s each) kept below the 120 s update timeout (L7)"
    addressed_in: "accepted by the author, not scheduled in a later phase"
    evidence: "02-NOTES.md ACCEPTED_LIMITS=L1,L2,L7; no value decided, risk accepted"
---

# Phase 2: Humidity Pipeline Verification Report

**Phase Goal:** As Sam, I want one SCO issue per warehouse zone that turns critical when humidity stays high, so that I see problem zones early.
**Verified:** 2026-12-02T22:30:00Z
**Status:** passed
**Re-verification:** Yes, final pass. The previous report (2026-12-02T20:55Z) had status `human_needed` with no `gaps:` block and exactly two human items: the Workbench DETAILS pane check and the author decision on truth 8 and limits L1, L2, L7. Both are now resolved (UAT test 9 pass; `ACCEPTED_LIMITS=L1,L2,L7` in 02-NOTES.md). I re-ran the read-only checks to confirm nothing regressed; no implementation file changed since the previous report (the fingerprint `covered_digest` is identical).

## Verdict

Status `passed`. No failed truth, no blocker, no debt marker. Both earlier human items are closed:

1. **Workbench DETAILS pane (UAT test 9, `pass`).** The author saw the DOCK issue in the Workbench DETAILS pane with peakRh 81.7, peakHour 2026-11-26T17:00Z and criticalEpisodes 2, and earlier screens showed the peak 63.8 and count 1 surviving the close and count 2 on the reopened issue. These match the answer key I re-derived (`ORACLE-MATCH`). UAT is `status: complete`, 8 passed and the one issue (G-02-2) resolved.
2. **Truth 8 (finite sync timeout reaching 30 s in a live deadlock).** I did NOT prove it by test or live event, and it is still true that no real `SendRequestSync` has ever reached its 30 s timeout. I am not calling it failed and I am not calling it verified by evidence: it is **accepted by the author** with the documented limits L1, L2 and L7 (02-NOTES.md, `ACCEPTED_LIMITS=L1,L2,L7`, 2026-12-02, no fault injection). Per the Step 3b override rule it is carried as PASSED (override). The limits are listed as accepted items below; they are risks the author owns, not hidden ones.

What stays open and is NOT covered by the author's acceptance: L4 (the concurrent `Ens.ScheduleHandler` update seen on 2026-12-02, unexplained, outside our code) and the L3 and L5 classifications (accepted risk, argued sound). These are not must-have truths; they are carried as advisories.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | SC1: no env var, recorded hourly weather, alert at RH >= 50 for 2 consecutive hours, critical at >= 60, duration adjustable | VERIFIED | Regression. `RuleTest` (AnswerKeyReplay, BoundaryInclusive, HoursAdjustable, ThresholdsAreArguments, HoursToCloseAdjustable) and `WeatherTest` passed in my run; `python3 -I scripts/test_weather_data.py` 13 tests OK; oracle `--check` printed `ORACLE-MATCH`. Container variable is empty (read just now) and `Report()` shows `mode=replay host=weather-mock today=2026-12-11`. |
| 2 | SC2: env var makes the Service read live Open-Meteo with no key; unsetting returns to replay | VERIFIED (recorded evidence) | Code path unchanged by the gap plans (`Weather.cls` not in the 08c461a..HEAD diff). Live switch and return recorded in 02-NOTES.md (`mode=live host=api.open-meteo.com`, 48 hours, then `mode=replay hours=528`). I did NOT re-run it: it needs a container recreate. The return to replay is seen live now. |
| 3 | SC3: RH from `BasketRisk.Humidity.Risk` in Embedded Python, deterministic | VERIFIED | `RiskTest` passed (Vectors, Invariants, Deterministic, ZoneSanity); `Process.Step` calls `Risk.Rh`; compile 0 errors. |
| 4 | SC4: exactly one SCO issue per at-risk zone, severity rises in the same issue, closes when the zone normalises | VERIFIED | `IssueTest` against real SCO (OpenTwiceKeepsOneIssue, RaiseLowerSameIssue, CloseReadsBack, ReopenClearsResolution, ...) and `PipelineTest.TestPeakAndEpisodesReachTheIssue` (asserts one row for the uid after open, raise, lower, close and reopen) passed. `Report()` has no `@@DUP`. Recorded live runs: `CHECK-HUMIDITY-OK ... issues=3` for both Todays with `--other 0`. |
| 5 | SC5: Today defaults to 2026-12-11, configurable, the pipeline evaluates relative to it | VERIFIED | `WeatherTest` passed (ReplayIndexToday, TodayBeforeStart, TodayAfterEnd, ValidToday); live `Status()` shows `Today=2026-12-11`; the two recorded replays used Today 2026-11-26 and 2026-12-11. |
| 6 | G-02-2: the zone issue keeps the peak RH over critical-level hours only, its hour, and a count of critical episodes in issueData; survives lower, close and reopen; one issue per zone intact | VERIFIED | See "G-02-2 evidence" below. |
| 7 | G-02-3a: Apply is one `UpdateProduction(120, 0)` with no retry loop and reports the Ensemble error; Enable and several settings batch into one update; Status shows a job line per item | VERIFIED (unit and recorded live; real error path recorded only) | See "G-02-3 evidence" below. |
| 8 | G-02-3b: the Service waits at most 30 s on its sync call (and the Process on the Operation); no call can wait forever; a stop reaching the Service in its first cycle now succeeds | PASSED (override), accepted by the author | Code present and wired (all three `SendRequestSync` calls carry `SYNCTIMEOUT`), behavior never exercised by a test or a live event. Override: author accepted limits L1, L2, L7 as documented, no fault injection, 2026-12-02 (02-NOTES.md `ACCEPTED_LIMITS=L1,L2,L7`). Not proven; accepted. |

**Score:** 8/8 truths: 7 verified by evidence, 1 (truth 8) PASSED (override) by author acceptance of limits L1, L2, L7. Behavior-unverified count: 0 after the override (was 1 before the author decision).

### G-02-2 evidence

| Requirement of the author's decision | Where it lives | Status |
|---|---|---|
| Peak RH is the maximum over CRITICAL-level hours only, with its hour (A2); a zone that never reached critical has no peak | `Rule.Track` (`quit:new'="critical"`; peak moves when `peakHour=""` or `rh>peakRh`, earlier hour kept on a tie). `RuleTest` TestNoCriticalNoPeak and TestPeakIgnoresAlertLevelHours passed. | VERIFIED |
| Episode on the rule level (A4): starts when new is critical and old is not, ends when the level leaves critical, kept-critical close wait is the same episode; one hour at or above 60% is not an episode | `Track` (`if old'="critical" set episodes+1`). `RuleTest` TestEpisodesCountEntries and TestGraceKeepIsOneEpisode passed. | VERIFIED |
| Counter and peak live only in issueData (A1), list description unchanged | `Operation.PeakFields` sets `criticalEpisodes` always, `peakRh` (one decimal) and `peakHour` (with Z) only when a peak exists; `Texts` still builds description from zone and RH only. | VERIFIED |
| Survives lower, close and reopen | `Operation.DoClose` merges the final peak and count into issueData with `Update` before closing (`MergedData`, other keys kept, 512 char guard fails loudly); `ZoneState` keeps the three values across a close (only `ResetState` clears them, A5). `PipelineTest.TestPeakAndEpisodesReachTheIssue` asserts peak 61.0 at hour 3 and count 1 after raise and lower, count 2 after the second raise, still 61.0/2 after the close (issue closed, `zone level rh since hour` keys kept) and after the reopen, all against real SCO with `BasketRisk-test-` uids. | VERIFIED |
| One issue per zone (ISS-01, ISS-02) unchanged | Same test asserts one row for the uid after the reopen; no `@@DUP` in the live Report. | VERIFIED |
| Answer key committed before the src changes (D-25) | `git log`: `429d6f2` (key and oracle only, 2 files, 17:05:24) precedes `49bb3a7` (red RuleTest), `84fefa2` (Rule.Track, 17:07:25) and `223f766` (Operation). The oracle derives peak and episodes by look-back over the level series and shares no code with `Rule`. | VERIFIED |
| Key re-derived independently | `python3 -I scripts/humidity_oracle.py --weather data/weather-replay.json --grace keep --today 2026-11-26 --today 2026-12-11 --check data/humidity-expected.json`: `ORACLE-MATCH`, episodes DOCK 2, RECEIVING 1, STORAGE 0, PICKING 0; key final DOCK at Today 2026-11-26: peak 81.70 at 2026-11-26T17:00, 2 episodes. `RuleTest.TestAnswerKeyReplay` (which now compares Track against the key) passed. | VERIFIED |
| Production check can fail | `check_humidity.sh` checks (g) requests, (h) zones, (i) issues for peak, peakh, ce; `python3 -I scripts/test_check_humidity.py` 10 tests OK (each wrong value proven to fail). | VERIFIED |
| Live on the running production | 02-NOTES.md "Gap G-02-2 verification": `CHECK-HUMIDITY-OK` for both Todays after the author-approved restart; `@@ISSUE` lines for DOCK `peak=81.7 peakh=2026-11-26T17:00Z ce=2`, RECEIVING `64.0 ... ce=1`, STORAGE `peak=- peakh=- ce=0`, and the closed 12-11 issues keep the same values. These match the key I re-derived. | RECORDED EVIDENCE, not re-run (needs a restart and about 20 minutes of replay) |

Observation, not a gap: issueData is rewritten only on state changes (A3, planner choice, not separately confirmed by the author). While a zone sits at critical, an open issue shows the peak as of its last state change (for example DOCK 11-25T20:00 to 11-26T23:00 shows the earlier 63.8, not the running 81.7) until it is lowered or closed. After the lower or close the peak is correct, which is what the decision asked for ("stays visible"). Worth a sentence to the author, because a Monday-morning Sam looking at a still-critical zone sees a stale peak.

### G-02-3 evidence

| Author decision | Where it lives | Status |
|---|---|---|
| SYNC_TIMEOUT_SECONDS=30 on the Service | `Service.SYNCTIMEOUT = 30`; `SendRequestSync(..TargetConfigName,sample,.resp,..#SYNCTIMEOUT)` (Service.cls line 122); `Answered` turns an OK status with no response into an error naming target and seconds; the existing failed-send branch logs and keeps cursor, reset flag and live hour (D-20). | present and wired |
| Same 30 s on the Process to the Operation (Q2) | `Process.SYNCTIMEOUT = 30`; both calls (reset, line 53; action, line 73) pass it and go through `Answered`; `MarkApplied` only on `resp.Ok`. `grep` over `src/` (outside Test) finds exactly three `SendRequestSync` calls and all three carry the timeout. | present and wired |
| Apply: ONE `UpdateProduction`, 120 s, no retry, reports ErrJobNotStopped | `Production.APPLYUPDATETIMEOUT = 120`; `Apply` calls `ApplyWith`, which makes a single `UpdateProduction(120,0)`, asks once whether a change is pending, and returns the update error text plus the pending reason. No loop. The only `UpdateProduction` in `src/` (outside Test) is that line. `ProductionTest` TestApplyOneCallOnSuccess, TestApplyReportsJobNotStopped, TestApplyReportsStillPending (director test double) passed. | VERIFIED |
| 120 s above CallInterval 30 + HTTP 15 + sync 30 = 75 s | `TestApplyTimeoutAboveOneCycle` passed (also against the saved CallInterval). | VERIFIED |
| Enable and several settings batched | `Enable` = `EnableWith` (`EnableConfigItem(name, on, 0)` for the three hosts, order Operation, Process, Service and the reverse, stop at first error) then one `Apply`; `SetSettings` validates all, `PutSettings`, one `%Save`, one `Apply`; `SetSetting` delegates to it. `TestEnableOrderWithoutUpdate`, `TestEnableStopsOnError`, `TestPutSettingsUpdatesAndAdds`, `TestPutSettingsRefusesBadInput` passed. | VERIFIED |
| Status shows a running-job line per item | `Production.Jobs` (Ens.Job:Enumerate) and `@@JOB`, `@@JOBS-MISSING`, `@@NEEDSUPDATE-REASON` in `Status()`; `TestJobsUnknownItemIsZero` passed; I read `Status()` live: three `@@JOB ... jobs=1 ... state=Alive`, `@@JOBS-MISSING 0`, `@@NEEDSUPDATE 0`. | VERIFIED (read by me) |
| Real Enable and SetSettings path | 02-NOTES.md "Gap G-02-2 verification": `Enable(0)`, `Enable(1)`, one `SetSettings` (CallInterval 1 + Today) and two `SetSetting` calls each printed a single `@@APPLY-OK`, three jobs after each, `@@JOBS-MISSING 0`, the replay restarted without a deadlock. | RECORDED EVIDENCE (the one real restart sequence the author approved); the ErrJobNotStopped path itself has still never occurred live |

Why G-02-3b is carried as an author-accepted override and not as VERIFIED (it was PRESENT_BEHAVIOR_UNVERIFIED in the previous report): the invariant is "a blocked call ends after 30 s and the production can always be updated". The tests assert the constant (`TestSyncTimeoutIsFinite` checks `SYNCTIMEOUT = 30`, which proves a value, not a wait) and the pure `Answered` mapping. I read the Ensemble `queueRequestSync` source in the container: when the timed `DeQueue` reports a timeout it quits with an OK status and no response, which is exactly what `Answered` converts to an error, so the design is sound. But no test blocks a call, and no live event reached 30 s (the 02-11 health gates show zero `humidity send failed` and zero `the next hour retries` log lines). A caveat from the same source: `queueRequestSync` is a `While 1` loop that re-enters `DeQueue` with the full timeout after a wake-up that carried no message, so the 30 s is per wait, not a hard wall-clock ceiling, if a non-message signal (for example a stop) arrives. Not proven either way. The author has accepted this (L1, L2, L7) on 2026-12-02; it remains unproven, by decision.

### Documented limits of 02-11 (L1 to L7), honestly classified

| Limit | Meaning | My classification |
|---|---|---|
| L1 | A real SendRequestSync reaching its 30 s timeout was never exercised | ACCEPTED by the author (2026-12-02). Drives truth 8. |
| L2 | The lost-stop-signal case (stop during the Service's first cycle) now succeeding within 120 s is argued from a bound, not exercised | ACCEPTED by the author (2026-12-02). Part of truth 8. |
| L3 | The real `ErrJobNotStopped` and `EnableConfigItem` error paths are covered only by a test double; the success path of the real calls was seen live in 02-10 | Partly closed by recorded live success; the error path stays untested. Accepted risk. |
| L4 | The concurrent `Ens.ScheduleHandler` update seen in the debug session is unexplained and outside our code | Open risk, NOT in the author's accepted list (`L1,L2,L7`). One Apply cannot prevent it; the timeouts only bound its effect. Carried as advisory, not a must-have. |
| L5 | A repeated first sample with Reset after a timeout is argued, not tested | Argued sound (reset plus hour 0 twice ends in the same state). Low risk. |
| L6 | `SetSettings` with two settings on the running production | Closed by recorded live evidence in 02-10 Task 3 (one `@@APPLY-OK` for the CallInterval + Today pair). |
| L7 | Worst case the Process holds about 150 s (reset plus four unanswered actions, 30 s each) which is above the 120 s update timeout | ACCEPTED by the author (2026-12-02): no value decided, none invented, risk accepted. A replay hour usually makes zero or one call. |

### Required Artifacts

| Artifact | Status | Details |
|---|---|---|
| `src/BasketRisk/Humidity/{Service,Process,Risk,Rule,Zones,Exposure,Weather,ZoneState,Sample}.cls` | VERIFIED | Present, substantive, compiled with 0 errors in my run, wired Service to Process to Operation. |
| `src/BasketRisk/Issue/{Operation,Api,Request,Response}.cls` | VERIFIED | `Request` carries PeakRh, PeakHour, CriticalEpisodes; `Operation` writes them on open, raise, lower and before close. |
| `src/BasketRisk/Setup/{Production,SSL}.cls` | VERIFIED | Single-update Apply, batched Enable and SetSettings, Status jobs, Report with peak fields; used live by me read-only. |
| `data/humidity-expected.json`, `scripts/humidity_oracle.py` | VERIFIED | Key carries peak_rh, peak_hour, critical_episodes; `ORACLE-MATCH`. |
| `scripts/check_humidity.sh`, `scripts/test_check_humidity.py` | VERIFIED | Checks (g), (h), (i) and `--report`; 10 host tests OK. |
| `src/BasketRisk/Test/{Issue,Pipeline,Production,Risk,Rule,Service,Weather,Zone}Test.cls` | VERIFIED | Eight classes ran, all passed. |

### Key Link Verification

| From | To | Via | Status |
|---|---|---|---|
| Service | Process | `SendRequestSync(...,SYNCTIMEOUT)` then `Answered` | WIRED |
| Process | Rule.Track | `Step` passes `$double(rh)`, old and new level, running peak and episodes; saves ZoneState | WIRED |
| Process | Operation | `Issue.Request` with PeakRh, PeakHour, CriticalEpisodes; `MarkApplied` only on `resp.Ok` | WIRED |
| Operation | SCO issue | `Texts`/`PeakFields` into issueData on create and update; `MergedData` plus `Api.Update` before `CloseAndConfirm` | WIRED |
| Report | issueData and ZoneState | `PeakTail`, `IssuePeakTail` (parsed as data in try/catch) | WIRED |
| check_humidity.sh | answer key | peak_diffs for requests, zones, issues | WIRED |
| Production.Enable/SetSettings/SetSetting | Apply | each ends in exactly one `Apply()` | WIRED |

### Data-Flow Trace (Level 4)

| Value | Source | Real data | Status |
|---|---|---|---|
| issueData peakRh, peakHour, criticalEpisodes | `ZoneState` (Rule.Track on Risk.Rh of recorded weather) to `Issue.Request` to `SC_Data.Issue.issueData` | Yes: live `@@ISSUE` lines in 02-NOTES.md match the independently derived key | FLOWING (recorded) |
| `@@JOB` lines | `Ens.Job:Enumerate` | Yes: I read three live jobs | FLOWING |

### Behavioral Spot-Checks and Test Execution (final re-run by me, 2026-12-02 ~22:20 to 22:30 UTC)

| Check | Command | Result | Status |
|---|---|---|---|
| Compile all classes | `bash scripts/compile.sh` | `Load finished successfully.`, `@@COMPILE-ERRORS=0`, exit 0 | PASS |
| IRIS unit tests | `bash scripts/run_tests.sh` | Eight classes (Issue, Pipeline, Production, Risk, Rule, Service, Weather, Zone) each `passed`, `All PASSED`, no `FAILED`, exit 0 | PASS |
| Weather host tests | `python3 -I scripts/test_weather_data.py` | 13 tests OK | PASS |
| Check script host tests | `python3 -I scripts/test_check_humidity.py` | 10 tests OK | PASS |
| Oracle vs key | `python3 -I scripts/humidity_oracle.py ... --check data/humidity-expected.json` | `ORACLE-MATCH` | PASS |
| Production state, read only | `Status()` and `Report()` | Final re-run: enabled=1 pool=1 and one live job (state=Alive) on each of the three hosts, `@@JOBS-MISSING 0`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `Today=2026-12-11`, `CallInterval=30`, `mode=replay host=weather-mock today=2026-12-11`, `@@OTHER 0`, no `@@DUP`, `@@MAP alert=2 critical=3`, replay restarted and advancing (all zones `last=2026-11-20T03:00`, no issues yet, consistent with the SetSettings restore that ended `@@APPLY-OK`); `BASKETRISK_WEATHER_URL` empty in the container | PASS |
| Fingerprint / regression | `verification.fingerprint` over the same implementation files | `covered_digest` identical to the previous report (`v4:sha256:7d5b58dc...`): no implementation file changed | PASS |
| Debt markers and sync calls | grep `TBD|FIXME|XXX|TODO|HACK` over `src`, `scripts`, answer key; grep `SendRequestSync` | no markers; exactly three calls (Process 53, 73; Service 122), each with `..#SYNCTIMEOUT` | PASS |

Did the tests disturb the live replay? I judged before running them that they should not (same reasoning as the previous pass), and I read Status() and Report() after: three alive jobs, `@@NEEDSUPDATE 0`, `@@OTHER 0`, replay advancing. The tests use the zone id `TESTZONE`, the prefix `BasketRisk-test-humidity-` (the Operation refuses any other prefix, and `IssueTest` proves it), a test double for the director, and never call `Enable`, `SetSettings`, `Apply`, `Install` or `ResetState`. `compile.sh` recompiled the host classes with unchanged source. Before and after, the Service job was the same (`SystemSignal:13703`), the Process and Operation jobs stayed alive, `@@NEEDSUPDATE 0`, `@@OTHER 0`, and the replay kept advancing. Nothing was restarted.

### What I did NOT re-run, and why

- `check_humidity.sh` against the live production: forbidden and pointless now, the replay is at 2026-11-20T06:00. The production-vs-key result for G-02-2 is recorded evidence from 02-10 Task 3 (02-NOTES.md, commits 9cc2a7c, 9171e4a for the approval), corroborated by my own re-derivation of the key, the passing pipeline tests against real SCO and `test_check_humidity.py`.
- The live Open-Meteo switch and return to replay: recorded evidence only.
- The 02-10 restart sequence (`Enable(0)`, `Enable(1)`, `SetSettings`, `SetSetting`) and the two fast replays: recorded evidence only; they restart hosts.
- Any real timeout of a sync call: never exercised anywhere (L1).

### Prohibitions and decisions honored

| Check | Result |
|---|---|
| Nothing under `sco-ce-setup/`, `sco-workbench/`, `dataset/` changed | `git diff` of `dataset/` since the first commit is empty; `sco-ce-setup/` and `sco-workbench/` are untracked clones with no tracked-file modification (`git status` of both shows only untracked runtime and data folders, `webgateway` logs); nothing in this phase's commits touches them. |
| GRACE=keep, LOT=today, severity map 2/2 and 3/3, close time 2 h, zone values D-14 | Unchanged by the gap plans (Rule GRACE parameter, Exposure, Operation severity parameters not in the diff except the peak additions); `RuleTest`, `IssueTest`, `ZoneTest` passed. |
| G-02-2 A1, A2, A4 and "no hold period was chosen, level still lowers" | Honored (see G-02-2 evidence). The level still lowers from critical to alert as the rule says; no hold was added. |
| SYNC_TIMEOUT_SECONDS=30, APPLY_UPDATE_TIMEOUT_SECONDS=120, single update, no retry, batching, Status jobs, Q1 to Q3 | Honored in code (see G-02-3 evidence); Q3 (one SetSettings for CallInterval and Today) honored in the recorded 02-10 run. |
| Nothing invented | No new thresholds, durations or tunables; L7 explicitly left undecided and flagged for the author. |
| Restart only with the author's approval | `APPROVED_RESTART_HOSTS=yes` recorded in 02-NOTES.md and commit 9171e4a before 02-10 Task 3. |
| No Enable, SetSetting, SetSettings, Install, Apply, UpdateProduction by me; no container or host restart; no edit except this file | Confirmed. |

### Probe Execution

No `probe-*.sh` scripts are declared by this phase. Not applicable.

### Requirements Coverage

| Requirement | Status | Evidence |
|---|---|---|
| HUM-01 | SATISFIED | Truth 1; also 02-11 (sync timeout, wired; behavior of the timeout itself unverified, truth 8) |
| HUM-02 | SATISFIED (recorded live run) | Truth 2 |
| HUM-03 | SATISFIED | Truth 3 |
| HUM-04 | SATISFIED | Truths 1 and 6 (peak and episodes on the rule level) |
| HUM-05 | SATISFIED | Truth 5 |
| ISS-01 | SATISFIED | Truth 4; 02-11 plan also claims it |
| ISS-02 | SATISFIED | Truths 4 and 6 (same issue through lower, close, reopen) |
| ISS-04 | SATISFIED | Truth 4 (2 h close, author decision). Note: REQUIREMENTS.md line 36 still reads "value to be defined by the author"; the value was decided, the wording is stale. |

No orphaned Phase 2 requirement: REQUIREMENTS.md maps exactly HUM-01..05, ISS-01, ISS-02, ISS-04 to Phase 2 and the plans claim them. ISS-03 belongs to Phase 3.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---|---|---|---|
| (none) | | `TBD`, `FIXME`, `XXX`, `TODO`, `HACK`, placeholder grep over the phase's src and scripts | none | no debt markers |

### Advisory (carried, none blocking)

| # | Finding | Category | Why advisory |
|---|---|---|---|
| 1 | Peak shown on a still-open critical issue is the value as of the last state change (A3) | design | Matches the plan, not contradicted by the author; flag it so it is a conscious choice |
| 2 | `02-VALIDATION.md` still lists `python3 -I -m unittest scripts/test_weather_data.py`, which fails under `-I`; the script form passes | docs | Stale command, no code defect (carried from the 12-01 report) |
| 3 | `REQUIREMENTS.md` ISS-04 wording is stale (see above) | docs | No code impact |
| 4 | L4: the concurrent `Ens.ScheduleHandler` update is unexplained and was not part of the author's acceptance | reliability | Outside our code; not a must-have truth; worth keeping in mind before the live demo |

### Human Verification Required

None outstanding. Both items from the previous report are resolved:

- Workbench DETAILS pane of the DOCK issue: done by the author, UAT test 9 `pass` (peakRh 81.7, peakHour 2026-11-26T17:00Z, criticalEpisodes 2).
- Author decision on truth 8 and limits L1 to L7: recorded in 02-NOTES.md as `ACCEPTED_LIMITS=L1,L2,L7` (L3 to L6 stay as classified by the verifier above).

### Accepted Items (author, 2026-12-02)

| # | Item | Accepted by | Consequence |
|---|---|---|---|
| L1 | No real `SendRequestSync` has reached its 30 s timeout | author | Truth 8 carried as PASSED (override); the bounded wait is present and wired, never exercised |
| L2 | A stop arriving during the Service's first cycle succeeding within 120 s is argued, not exercised | author | same |
| L7 | Process can hold about 150 s (above the 120 s update timeout) while the Operation does not answer; no value decided | author | risk accepted; no tunable invented |

Not accepted, still open as advisory: L4 (unexplained concurrent `Ens.ScheduleHandler` update, outside our code). L3 (real `ErrJobNotStopped` path covered only by a test double) and L5 (repeated first sample argued sound) stay as classified: accepted risk and low risk.

### Gaps Summary

No gaps. G-02-2 is closed, independently corroborated, and now confirmed by the author in the Workbench DETAILS pane. G-02-3 is closed for everything that can be checked without provoking the failure; the promise that a sync call can never block forever is wired but unproven by any test or event, and the author accepted that explicitly (L1, L2, L7). The status is `passed` on that basis: the phase goal holds in the code and on the running production, with the stated, owned limits.

---

_Verified: 2026-12-02T22:30:00Z_
_Verifier: Claude (gsd-verifier)_
