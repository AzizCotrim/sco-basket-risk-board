---
phase: 02-humidity-pipeline
plan: 09
subsystem: humidity-pipeline
tags: [objectscript, python-oracle, answer-key, sco-issue, gap-closure, G-02-2]

requires:
  - phase: 02-humidity-pipeline
    provides: Rule, ZoneState, Process.Step, Issue.Operation, answer key and oracle (02-04 .. 02-08)
provides:
  - Answer key with peak_rh, peak_hour, critical_episodes on every transition and final entry (oracle first, D-25)
  - Rule.Track (pure) that reproduces the key
  - ZoneState and Issue.Request carry PeakRh, PeakHour, CriticalEpisodes
  - The zone's one issue carries peakRh, peakHour, criticalEpisodes in issueData on open, raise, lower and close
affects: [02-10 live verification, Phase 3 ISS-03 (issueData budget)]

actuals:
  tokens: 6400        # chars/4 over the realized diff (25605 added and removed chars, key and tests included)
  tasks: 2
  commits: 5
plan_head_before: e66628db1aac0527e753cddc6a93a325ef9e99a3
plan_head_after: 223f7661476f54c701c4375c04607014050ea66e

tech-stack:
  added: []
  patterns:
    - "Oracle derives peak and episode count by look-back over the level series; IRIS uses running values (Track)"
    - "Peak values compared as $double(rh) because a saved %Double reloads as an IEEE double"

key-files:
  created: []
  modified:
    - scripts/humidity_oracle.py
    - data/humidity-expected.json
    - src/BasketRisk/Humidity/Rule.cls
    - src/BasketRisk/Test/RuleTest.cls
    - src/BasketRisk/Humidity/ZoneState.cls
    - src/BasketRisk/Issue/Request.cls
    - src/BasketRisk/Humidity/Process.cls
    - src/BasketRisk/Issue/Operation.cls
    - src/BasketRisk/Test/PipelineTest.cls

key-decisions:
  - "Peak window is critical-level hours only, episodes follow the rule level (author-confirmed A2, A4)"
  - "Tie keeps the earliest hour (planner choice stated in the plan); DOCK's first peak shows 2026-11-22T08:00, not 09:00"
  - "Process.Step passes $double(rh) to Rule.Track so the stored peak and a recomputed equal RH compare equal"

requirements-completed: []   # ISS-02 and HUM-04 are not marked here: requirements.ready-ids reports both blocked, and the live check in 02-10 must still prove them end to end

duration: 45min
completed: 2026-12-02
status: complete
---

# Phase 2 Plan 09: Peak RH and critical episode count on the zone's issue Summary

**Peak RH, its hour and the critical episode count come from an independent oracle key committed first, are tracked by a pure `Rule.Track`, and are written into the zone's one issueData on open, raise, lower and (merged in) before close.**

## Performance

- **Duration:** about 45 min
- **Completed:** 2026-12-02T20:11Z
- **Tasks:** 2 (both TDD, red then green)
- **Files modified:** 9

## Accomplishments

- Answer key extended by the oracle alone and committed alone before any `src/` change; every old field is byte-for-byte the same value (proved by stripping the new fields and comparing with the parent commit); `--check` prints `ORACLE-MATCH`.
- `Rule.Track` added below `Action`; `Evaluate`, `Action`, `Grace` untouched (0 removed lines), class still pure (0 SQL, globals, Ens references).
- Both Todays replay through Zones + Risk + Rule + Track and match every transition and final value of the key.
- The zone's one issue now shows peak RH, peak hour and count after every state change, the close writes the final values before closing, and a reopened issue keeps them. No new action, no hourly update, description text unchanged, IssueTest not edited.

## Oracle values (both Todays give the same final values)

| Zone | Final peak RH | Peak hour | Episodes |
|---|---|---|---|
| DOCK | 81.70036206796759 | 2026-11-26T17:00 | 2 |
| RECEIVING | 64.03151463742093 | 2026-11-26T17:00 | 1 |
| STORAGE | none (null) | "" | 0 |
| PICKING | none (null) | "" | 0 |

DOCK along the way (same in both runs): open 2026-11-21T03:00 no peak, 0; raise 11-21T20:00 61.3546 at 20:00, 1; lower 11-22T17:00 63.7553 at 2026-11-22T08:00 (tie with 09:00 and 10:00, earliest stays), 1; raise 11-25T20:00 still 63.7553 at 11-22T08:00, 2; lower 11-26T23:00 81.7004 at 11-26T17:00, 2. RECEIVING's first open and close carry no peak and 0. These agree with the planner's probe, so nothing was tuned or reported as a disagreement.

## Task Commits (in order)

1. **Key** `429d6f2` test(02-09): answer key with peak RH and critical episode count from the independent oracle (only `scripts/humidity_oracle.py` and `data/humidity-expected.json`)
2. **Red RuleTest** `49bb3a7` test(02-09): RuleTest checks peak RH, peak hour and critical episodes (red)
3. **Track (green)** `84fefa2` feat(02-09): Rule.Track keeps the zone's peak RH and critical episode count
4. **Red PipelineTest** `b7227a4` test(02-09): pipeline tests for peak RH and episode count reaching the issue (red)
5. **Implementation (green)** `223f766` feat(02-09): zone issue keeps peak RH and critical episode count on open, raise, lower and close

**Plan metadata:** committed after this file (docs commit).

## Red and green evidence

Red, RuleTest (before Track existed):
```
TestAnswerKeyReplay: ERROR #5002: <METHOD DOES NOT EXIST>TestAnswerKeyReplay+28^BasketRisk.Test.RuleTest.1 *Track,BasketRisk.Humidity.Rule
TestEpisodesCountEntries / TestGraceKeepIsOneEpisode / TestNoCriticalNoPeak /
TestPeakAndCountSurviveClose / TestPeakIgnoresAlertLevelHours: same <METHOD DOES NOT EXIST> *Track
```
Green, RuleTest after `bash scripts/compile.sh BasketRisk/Humidity/Rule.cls` (`@@COMPILE-ERRORS=0`): `TestAnswerKeyReplay passed`, `TestEpisodesCountEntries passed`, `TestGraceKeepIsOneEpisode passed`, `TestNoCriticalNoPeak passed`, `TestPeakAndCountSurviveClose passed`, `TestPeakIgnoresAlertLevelHours passed`, `All PASSED`, exit 0.

Red, PipelineTest (before the properties existed):
```
TestFreshStateHasNoPeak: <PROPERTY DOES NOT EXIST> *CriticalEpisodes,BasketRisk.Humidity.ZoneState
AssertEquals:after the open: criticalEpisodes (failed)
TestPeakAndEpisodesReachTheIssue: <PROPERTY DOES NOT EXIST> *PeakRh,BasketRisk.Humidity.ZoneState
TestRepeatedHourDoesNotCountTwice: <PROPERTY DOES NOT EXIST> *CriticalEpisodes,BasketRisk.Humidity.ZoneState
```
Green, full tree: `bash scripts/compile.sh` ended `Load finished successfully.` and `@@COMPILE-ERRORS=0`; `bash scripts/run_tests.sh` ended `All PASSED` (exit 0) with `BasketRisk.Test.IssueTest passed`, `PipelineTest passed`, `RiskTest passed`, `RuleTest passed`, `WeatherTest passed`, `ZoneTest passed`, including `TestPeakAndEpisodesReachTheIssue passed`, `TestRepeatedHourDoesNotCountTwice passed`, `TestFreshStateHasNoPeak passed`.

## Health gate (T-02-37)

Run three times (before the first IRIS command, before the full compile, after the compile); each time: container `healthy`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, and two `Report()` readings 60 s apart showed the replay advancing (`last` 2026-11-22T16:00 -> 18:00, then 22:00 -> 2026-11-23T00:00; after the compile the replay stood at 2026-11-23T03:00, still advancing, `@@OTHER 0`). No host, container or production setting was touched; nothing was enabled, disabled, restarted or reconfigured, and `SetSetting`, `SetSettings` and `Install` were not called.

Hot-load note for 02-10: the compile hot-loaded `ZoneState`, `Request`, `Process` and `Operation` into the running production. The live replay is at about 2026-11-23, so the DOCK issue was opened and raised with the old code: it has no `criticalEpisodes` yet, and DOCK's live ZoneState row has a count of 0 although its first episode happened before the hot load. Live values are therefore partial until 02-10 resets the replay (D-21); the expected state per T-02-37.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Equal RH compared as higher after a ZoneState reload, moving the tie's peak hour**
- **Found during:** Task 2 (first full-suite run: `after the second raise: peakHour`, `after the close: peakHour`, `the state keeps the peak hour after the close`, `after the reopen: peakHour` failed)
- **Issue:** `Risk.Rh` returns a decimal-typed number (61.01830273250973136) while a saved `%Double` reloads as the IEEE double (61.018302732509731356). The identical RH at the second critical episode therefore compared `>` the stored peak and replaced the earlier hour, contradicting the tie rule (earliest hour stays) and the answer key.
- **Fix:** `Process.Step` passes `$double(rh)` to `Rule.Track` (the exact value that is stored); `Rule.Track` itself is unchanged and stays pure and as specified. Confirmed in IRIS first: `$double(rh)` equals the reloaded `PeakRh`.
- **Files modified:** `src/BasketRisk/Humidity/Process.cls`
- **Verification:** full suite `All PASSED`; `TestPeakAndEpisodesReachTheIssue passed`.
- **Committed in:** `223f766` (part of the Task 2 commit)

**Total deviations:** 1 auto-fixed (Rule 1). **Impact:** necessary for correctness of the tie rule; no scope change, no new tunable.

## Issues Encountered

None besides the deviation above. The plan's baseline hash `481daa9` was not used in the acceptance checks; the equivalent checks were run against the pre-plan HEAD `e66628d` (0 removed lines in `Rule.cls`, `IssueTest.cls` unchanged).

## Acceptance check results

- Key commit `429d6f2` touches exactly `data/humidity-expected.json` and `scripts/humidity_oracle.py` and is an ancestor of the first `Rule.cls` commit `84fefa2`.
- Old key fields unchanged: stripping the three new fields from the new key equals the pre-plan key.
- `PEAK-KEY-OK` (three fields everywhere; final count equals the count of critical transitions; peak null exactly when the count is 0 and the hour empty exactly when the peak is null).
- `grep -c 'ClassMethod Track'` 1; removed lines in `Rule.cls` 0; purity grep 0; `critical_episodes` in RuleTest 2.
- IssueTest unchanged; description template count 1; Action VALUELIST count 1 (no new action); `%DeleteExtent` count 1; `PeakFields` 3; `Property CriticalEpisodes` in 2 files; `Rule).Track` 1; `criticalEpisodes` in Operation 3.

## Requirements

Not marked. `requirements.ready-ids` reported ISS-02 and HUM-04 as blocked, and the end-to-end proof on the running production and the Workbench belongs to 02-10. REQUIREMENTS.md already shows both as complete from earlier plans; this plan did not change that.

## Known Stubs

None.

## Threat Flags

None. The close path reads only the issue of our own uid (prefix plus validated zone id), parses issueData as data with `%FromJSON` inside try/catch, replaces unparsable text with a fresh object holding the zone, sets three keys, and refuses over 512 characters with Ok=0 so the Process retries (T-02-35, T-02-36).

## Self-Check: PASSED

- FOUND: `scripts/humidity_oracle.py`, `data/humidity-expected.json`, `src/BasketRisk/Humidity/Rule.cls`, `src/BasketRisk/Test/RuleTest.cls`, `src/BasketRisk/Humidity/ZoneState.cls`, `src/BasketRisk/Issue/Request.cls`, `src/BasketRisk/Humidity/Process.cls`, `src/BasketRisk/Issue/Operation.cls`, `src/BasketRisk/Test/PipelineTest.cls`
- FOUND commits: `429d6f2`, `49bb3a7`, `84fefa2`, `b7227a4`, `223f766`
