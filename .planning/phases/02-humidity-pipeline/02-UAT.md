---
status: complete
phase: 02-humidity-pipeline
source: 02-01-SUMMARY.md, 02-02-SUMMARY.md, 02-03-SUMMARY.md, 02-04-SUMMARY.md, 02-05-SUMMARY.md, 02-06-SUMMARY.md, 02-07-SUMMARY.md, 02-08-SUMMARY.md
started: 2026-12-02T00:52:16Z
updated: 2026-12-02T22:00:00Z
---

## Current Test
<!-- OVERWRITE each test - shows where we are -->

[testing complete]

## Tests

### 1. Author decisions recorded as decided
expected: GRACE=keep, LOT=today (lot d9abe5f0-..., PART003), alert 2/2, critical 3/3, close time 2 hours, as the author answered on 2026-12-01
result: pass

### 2. Issues look right in the SCO Workbench (D-01)
expected: In http://localhost:3000, Issue Management, source BasketRisk-humidity, there is one issue per zone with an event (DOCK and RECEIVING open, STORAGE closed, PICKING absent), with a description naming the zone and the RH. Nothing else changed.
result: issue
reported: "se da critico em algum momento, tem que ficar pelo menos para mostrar por um tempo, mesmo que seja por um breve periodo de tempo, porque se ficar critico varias vezes mesmo que por um curto periodo de tempo, isso deveria ser investigado pela empresa"
severity: major
observed: Layout matches (DOCK Open Medium, RECEIVING Open Medium, STORAGE Closed, PICKING none, 0 issues that are not ours, descriptions name zone and RH). But DOCK was critical at RH 63.8% on 2026-11-22T09:00 and is shown only as alert at 51.1% at the end of the replay: the critical state is overwritten when the issue is lowered, so nothing shows that it happened.

### 3. Production state: hosts enabled in replay mode
expected: The three BasketRisk hosts are enabled, source mode=replay host=weather-mock, CallInterval 30, Today 2026-12-11, BASKETRISK_WEATHER_URL empty, issues that are not ours = 0
result: pass
source: automated
reverified: Status() and Report() read just now (enabled=1 pool=1, mode=replay host=weather-mock today=2026-12-11, CallInterval=30, @@OTHER 0, container variable empty)

### 4. Weather recording and mock
expected: 528 UTC hours 2026-11-20..2026-12-11, served by weather-mock; host unit tests pass
result: pass
source: automated
reverified: python3 -I scripts/test_weather_data.py, 13 tests OK

### 5. Answer key before the rule (D-25)
expected: the answer key was committed before any IRIS rule code
result: pass
source: automated
reverified: git history, d8e43de (answer key) precedes bbc92cb (Rule.cls)

### 6. Replay matches the answer key on the running production
expected: CHECK-HUMIDITY-OK for Today 2026-11-26 (16 transitions) and 2026-12-11 (18 transitions), 3 issues, 0 issues that are not ours
result: pass
source: recorded-evidence
evidence: commit 9209519 and 02-NOTES.md, run by the 02-08 executor; not re-run now (needs hours of replay or a settings change)

### 7. Live Open-Meteo without a key, and back to replay
expected: BASKETRISK_WEATHER_URL=https://api.open-meteo.com gives mode=live, 48 hours, no key; unsetting it returns to replay from 2026-11-20
result: pass
source: recorded-evidence
evidence: 02-NOTES.md VERIFIED-LIVE=1 VERIFIED-REPLAY=1; the return to replay was seen again just now, the live switch was not re-run

### 8. Unit suites (Risk, Zones, Rule, Weather, Issue, Pipeline)
expected: compile.sh with 0 errors and run_tests.sh All PASSED
result: pass
source: recorded-evidence
evidence: 02-VERIFICATION.md, run independently by the verifier on 2026-12-01

### 9. DETAILS pane shows the peak and the critical episodes (G-02-2)
expected: In the Workbench, Issue Management, source BasketRisk-humidity, open the DOCK issue and its DETAILS pane: peakRh 81.7, peakHour 2026-11-26T17:00Z, criticalEpisodes 2 (once the replay is past 2026-11-26T23:00). RECEIVING: peakRh 64.0, peakHour 2026-11-26T17:00Z, criticalEpisodes 1. STORAGE: criticalEpisodes 0 and no peakRh or peakHour. The same final values hold at Today 2026-12-11.
result: pass
observed: Author saw the DOCK issue in the Workbench DETAILS pane at 2026-11-26T23:00 with peakRh 81.7, peakHour 2026-11-26T17:00Z, criticalEpisodes 2 (fast replay, one SetSettings call). Earlier screens showed the peak 63.8 and criticalEpisodes 1 surviving the close, and criticalEpisodes 2 on the reopened issue.

## Summary

total: 9
passed: 8
issues: 1
pending: 0
skipped: 0
blocked: 0

## Gaps

- gap_id: G-02-2
  truth: "A zone that reached critical stays visibly critical for a while after it drops, and repeated critical episodes, even short ones, stay visible so the company can investigate them"
  status: resolved
  resolved_by: 02-10-PLAN.md
  resolved_at: 2026-12-02
  reason: "User reported: se da critico em algum momento, tem que ficar pelo menos para mostrar por um tempo, mesmo que seja por um breve periodo de tempo, porque se ficar critico varias vezes mesmo que por um curto periodo de tempo, isso deveria ser investigado pela empresa"
  severity: major
  test: 2
  artifacts: []
  missing:
    - "Per the author's decision (2026-12-02): the zone issue keeps the peak (maximum RH and its hour) and a counter of critical episodes, in the same issue. An episode starts when the zone enters critical and ends when it leaves critical; leaving and entering again is a new episode. No hold period was chosen: the issue still lowers critical to alert as the rule says."
  author_decision: "mechanism = keep the peak in the issue; repetition = counter on the issue itself (no new issue per episode, ISS-01/ISS-02 unchanged)"

- gap_id: G-02-3
  truth: "Changing production settings never leaves the humidity Service stuck on a synchronous wait; Apply makes one update and the Service cannot wait forever"
  status: resolved
  resolved_by: 02-11-PLAN.md
  resolved_at: 2026-12-02
  accepted_limits: L1, L2, L7 (author, 2026-12-02)
  reason: "Debug session humidity-replay-not-advancing (2026-12-02, diagnose only): Service job 1755 was blocked forever in SendRequestSync without a timeout (Service.cls line 114) on msg 1957, queued to BasketRisk.Humidity.Process 5 ms after the Process job had been stopped by the UpdateProduction retry loop in BasketRisk.Setup.Production.Apply() and never restarted; Ensemble's queueRequestSync ignores the stop request, so every further stop failed with ErrJobNotStopped and the production stayed @@NEEDSUPDATE 1 with no Process or Operation job. Trigger: two back-to-back SetSetting calls restarted the Service twice within milliseconds; the stop that arrived during its first cycle was lost and the stop timeouts (10, 20, 30 s) were not longer than CallInterval 30 s, while a concurrent Ens.ScheduleHandler update raced the retry loop. The author recovered it with one UpdateProduction(60,0); the replay resumed without reset."
  severity: major
  test: "debug humidity-replay-not-advancing"
  artifacts:
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Setup/Production.cls
  missing:
    - "Per the author's decision (2026-12-02, 02-NOTES.md 'Author decision: deadlock prevention'): the Service's SendRequestSync waits at most 30 s (SYNC_TIMEOUT_SECONDS=30) and a call with no answer goes through the existing error branch, which keeps the cursor (D-20)"
    - "Production.Apply() makes one UpdateProduction call with a 120 s timeout (APPLY_UPDATE_TIMEOUT_SECONDS=120), no retry loop, and reports the Ensemble error (ErrJobNotStopped) instead of retrying; 120 s must stay above CallInterval 30 + weather HTTP 15 + sync 30 = 75 s"
    - "Several settings can be changed with one save and one Apply, so the Service restarts once"
    - "Status() shows whether each BasketRisk item has a running job"
  author_decision: "SYNC_TIMEOUT_SECONDS=30, APPLY_UPDATE_TIMEOUT_SECONDS=120, single update without retry, batched settings, job visibility in Status (02-NOTES.md, 2026-12-02)"
