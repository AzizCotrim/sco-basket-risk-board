---
phase: 02-humidity-pipeline
plan: 11
subsystem: humidity-pipeline
tags: [objectscript, ensemble, sync-timeout, production-update, gap-closure, G-02-3]

requires:
  - phase: 02-humidity-pipeline
    provides: Service, Process, Operation, Setup.Production (02-07 .. 02-09)
provides:
  - Service.SYNCTIMEOUT 30 and Service.Answered; Process.SYNCTIMEOUT 30 on the reset and every action call
  - Production.Apply as one UpdateProduction of 120 s with no retry (ApplyWith), @@APPLY-OK / @@APPLY-ERROR
  - Production.Enable saving the three flags without an update (EnableWith) and then one Apply
  - Production.SetSettings / PutSettings (several settings, one save, one Apply); SetSetting goes through it
  - Production.Jobs and Status lines @@JOB, @@JOBS-MISSING, @@NEEDSUPDATE-REASON
affects: [02-10 live verification (Task 3 uses Enable, SetSettings, Apply), Phase 3 operations]

actuals:
  tokens: 7000        # chars/4 over the realized diff (28139 added and removed chars, tests included)
  tasks: 3
  commits: 6
plan_head_before: f210bfe3bbc5fb2d3346f45ef580a4bcc4cbcaad
plan_head_after: d636646385bc3ebb174018975bed6eb48e9cf3d1

tech-stack:
  added: []
  patterns:
    - "SendRequestSync always with a timeout; an OK status without a response is turned into an error by Service.Answered"
    - "Director passed as a class name (ApplyWith, EnableWith) so a test double replaces Ens.Director"
    - "Application code that prints a marker during a test never prints the uppercase word run_tests.sh treats as a failure"

key-files:
  created:
    - src/BasketRisk/Test/ServiceTest.cls
    - src/BasketRisk/Test/ProductionTest.cls
  modified:
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Humidity/Process.cls
    - src/BasketRisk/Setup/Production.cls
    - README.md

key-decisions:
  - "SYNCTIMEOUT 30 and APPLYUPDATETIMEOUT 120 are the author's values from 02-NOTES.md; no other duration, retry or wait was introduced"
  - "Planner choice Q1: Enable keeps Ens.Director.EnableConfigItem but passes 0 as the third argument (no update of its own), so Ensemble's override handling, log and audit stay"
  - "SetSetting now accepts only target Host or Adapter (PutSettings validates), which is what every caller already used"

requirements-completed: []   # HUM-01 and ISS-01 are already checked in REQUIREMENTS.md from 02-08; requirements.mark-complete ISS-01 reported already_complete and HUM-01 is not pending. This plan changes no status; 02-10's live restart proof is still owed.

duration: 70min
completed: 2026-12-02
status: complete
---

# Phase 2 Plan 11: Sync timeouts, one 120 s production update, job visibility (gap G-02-3) Summary

**The Service and the Process wait at most 30 s on their sync calls, a production update is one call of 120 s that reports instead of retrying, Enable and several settings each end in that one update, and Status shows a host that is enabled without a job.**

## Performance

- **Duration:** about 70 min (the host health gates cost 60 s each)
- **Completed:** 2026-12-02T20:26Z
- **Tasks:** 3 (all TDD, red then green)
- **Files modified:** 6 (2 new test classes)

## Accomplishments

- Service call to the Process: `SendRequestSync(..., ..#SYNCTIMEOUT)`, then `..Answered(...)` before the unchanged failed-send branch. A missing answer (Ensemble returns OK without a response) is now an error, so the cursor, the reset flag and the live hour stay and the next cycle sends the same hour (D-20).
- Process calls to the Operation (reset and every action): same timeout, same `Answered` check (author answer Q2). A reset without an answer fails the sample; an action without an answer is logged and never marked applied, so `Step` sends it at the next hour (D-05). `if $$$ISOK(sc),$isobject(resp),resp.Ok {` is still the only path to `MarkApplied`.
- `Apply()` makes one `UpdateProduction(120,0)` call through `ApplyWith`, asks once whether a change is pending, and returns the Ensemble error text plus the pending reason instead of looping. It prints `@@APPLY-OK` or `@@APPLY-ERROR <text>`.
- `Enable(on)` saves the three flags through `EnableWith` (EnableConfigItem with doUpdate 0, order Operation, Process, Service or the reverse, first error stops and names the item) and then calls `Apply()` once. A save error prints `@@ENABLE-ERROR` and leaves the running production alone.
- `SetSettings(item, $lb($lb(target,name,value),...))` validates every element before any change (`PutSettings`), saves once and applies once; `SetSetting` keeps its signature and goes through it. README shows the batched call.
- `Status()` adds `@@JOB <item> enabled=<0|1> jobs=<n> status=<s> detail=<d> state=<t>` per BasketRisk item, `@@JOBS-MISSING <n>`, and `@@NEEDSUPDATE-REASON` when `@@NEEDSUPDATE` is 1. `@@ITEMS`, `@@ITEM`, `@@SETTING`, `@@RUNNING`, `@@NEEDSUPDATE`, `@@SSL` keep their exact format.

## Task Commits (in order)

1. `9a9c314` test(02-11): sync calls have a finite timeout and a missing answer is an error (red ServiceTest)
2. `a289170` fix(02-11): Service and Process wait at most 30 s on their sync calls and keep the hour or the action on no answer
3. `e67dd3b` test(02-11): one production update per change, reported not retried, for Enable and several settings (red ProductionTest)
4. `8576fa2` fix(02-11): one 120 s production update for Apply, Enable and several settings at once
5. `9ac3946` test(02-11): Status job count for an item without a job (red)
6. `d636646` feat(02-11): Status shows whether each BasketRisk host has a running job

`git rev-list --count f210bfe..HEAD` = 6 (measured from the ledger, no deletions in any commit).

## Red and green evidence

Red, ServiceTest (parameters and `Answered` did not exist): `TestSyncTimeoutIsFinite` assertions `the Service waits 30 s for the Process (failed)`, `the Process waits 30 s for the Operation (failed)`, `... above 0 ... (failed)`; `TestNoAnswerIsError failed`; `Some tests FAILED`.

Green after `bash scripts/compile.sh BasketRisk/Humidity/Service.cls BasketRisk/Humidity/Process.cls` (`@@COMPILE-ERRORS=0`): `TestNoAnswerIsError passed`, `TestAnswerPasses passed`, `TestErrorPassesThrough passed`, `TestSyncTimeoutIsFinite passed`, with `TestRepeatedHourIgnored`, `TestFailedApplyIsRetried`, `TestOpenTwiceKeepsOneIssue`, `TestCloseAbsentIsOk` passed; `All PASSED`, exit 0.

Red, ProductionTest: `<METHOD DOES NOT EXIST> ... *ApplyWith / *EnableWith / *PutSettings,BasketRisk.Setup.Production` on 7 tests, `TestApplyTimeoutAboveOneCycle failed`.

Green after `bash scripts/compile.sh BasketRisk/Setup/Production.cls` (0 errors): `TestApplyOneCallOnSuccess`, `TestApplyReportsJobNotStopped`, `TestApplyReportsStillPending`, `TestApplyTimeoutAboveOneCycle`, `TestEnableOrderWithoutUpdate`, `TestEnableStopsOnError`, `TestPutSettingsUpdatesAndAdds`, `TestPutSettingsRefusesBadInput` all `passed`, plus ServiceTest; `All PASSED`.

Red, Jobs: `TestJobsUnknownItemIsZero: <METHOD DOES NOT EXIST> *Jobs,BasketRisk.Setup.Production`.

Final, full tree: `bash scripts/compile.sh` printed `Load finished successfully.` and `@@COMPILE-ERRORS=0`; `bash scripts/run_tests.sh` exit 0, `All PASSED`, with `IssueTest`, `PipelineTest`, `ProductionTest`, `RiskTest`, `RuleTest`, `ServiceTest`, `WeatherTest`, `ZoneTest` each `passed` (`TestJobsUnknownItemIsZero passed`). The plan's five-name count over the full output is 5.

## Health gate readings (2026-12-02 UTC, replay mode, Today 2026-12-11)

Every reading: container `healthy`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, replay advancing two hours per minute (CallInterval 30 s), `@@COMPLETE 0`, DOCK `last` shown.

| Gate | Time | DOCK last, reading 1 -> reading 2 (60 s later) |
|---|---|---|
| Before the red ServiceTest and Task 1 | 20:12:56 | 2026-11-23T07:00 -> 09:00 |
| Before the Service and Process compile | 20:14:42 | 2026-11-23T10:00 -> 12:00 |
| After the Service and Process compile and the tests | 20:15:58 | 2026-11-23T13:00 -> 15:00 |
| Before the Production compile (Task 2) | 20:18:57 | 2026-11-23T19:00 -> 21:00 |
| Before the full compile (Task 3) | 20:20:46 | 2026-11-23T22:00 -> 2026-11-24T00:00 |
| After the Task 3 bug fix (see Deviations) | 20:22:17 | 2026-11-24T01:00 -> 03:00 |
| After the final full compile and suite | 20:24:02 | 2026-11-24T05:00 -> 07:00 |

Failure log counts (bound SQL on Ens_Util.Log): `humidity send failed` for the Service and `the next hour retries` for the Process were **0 and 0 before** the host compile (20:15:42) and **0 and 0 after** it (20:16:59), and 0 and 0 again at 20:25:03, so no live call took longer than 30 s.

Final Status read after the full compile (read only):

```
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Humidity.Process state=Alive
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=30
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=SystemSignal:1755 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

The Service is still job 1755: this plan restarted nothing. The plan's live Status count is 5, and 02-10's end-anchored `@@ITEM BasketRisk\..* enabled=1 pool=1$` pattern still matches 3 lines.

## Author answers Q1 to Q3 and where each is implemented

| Answer | Implemented in |
|---|---|
| Q1: Enable saves the flags of the three hosts and calls Apply once (one UpdateProduction, 120 s) | This plan, Task 2: `Production.EnableWith` + `Enable` ending in one `Apply()` |
| Q2: Process's SendRequestSync to the Operation gets the same 30 s timeout and the same error handling | This plan, Task 1: `Process.SYNCTIMEOUT` and `Service.Answered` on both calls |
| Q3: 02-10 Task 3 changes CallInterval and Today with one SetSettings call | `SetSettings` exists here (Task 2); the live call belongs to 02-10 Task 3 |

## Deviations from Plan

**1. [Rule 1 - Bug] `Jobs` read a property the result set does not have**
- **Found during:** Task 3, first full suite run
- **Issue:** `Jobs` tested `rs.%SQLCODE` on the `%Library.ProcedureContext` returned by a class query, which raises `<OBJECT DISPATCH> Property '%SQLCODE' ... must be MultiDimensional`. `TestJobsUnknownItemIsZero` failed. Because Production.cls was already compiled live, `Status()` also raised the same error in the 20:22:17 gate reading (the hosts were untouched).
- **Fix:** removed that line and kept the `$isobject(rs)` check and the `%Next(.sc)` status check (-1 on error).
- **Files modified:** `src/BasketRisk/Setup/Production.cls`
- **Commit:** `d636646` (the fix was made before the commit; the buggy version was never committed)
- **Gate handling:** for that one reading `@@RUNNING` and `@@NEEDSUPDATE` were read directly (`IsRunning()` = 1, `ProductionNeedsUpdate()` = 0) instead of through the broken Status, and the replay advanced 01:00 -> 03:00 and the container was healthy. The full compile then ran, Status worked, and the final gate (20:24:02) used Status again. No host was affected.

No other deviations. No Enable, SetSetting, SetSettings, Install, Apply or UpdateProduction was run on the running production, and nothing was restarted, disabled or reconfigured.

## Documented limits

These cannot be proven without provoking the deadlock in the live production.

- **L1:** a real `SendRequestSync` reaching its 30 s timeout, in the Service or in the Process. Only the IRISLIB source read (interfaces block) and the unit tests of `Answered` show that a missing answer becomes an error; no test sends to a target that never answers, because that would be a new config item or a stopped host in the running production, and `Process.OnRequest` only runs inside the production.
- **L2:** a stop request that reaches the Service during its first cycle (the lost-signal case of the diagnosis) now succeeds within 120 s. Only the bound 120 > 30 + 15 + 30 is tested (`TestApplyTimeoutAboveOneCycle`); Ensemble's job stop is not exercised.
- **L3:** the `ErrJobNotStopped` path of the real `Ens.Director` and the real `EnableConfigItem` without update. Both are unit-tested with a test double only; the real calls are first seen live in 02-10 Task 3 (`Enable(0)`, `Enable(1)`, `SetSettings` and `SetSetting` all end in `Apply`, which prints `@@APPLY-OK` or `@@APPLY-ERROR`) after the author approves at 02-10 Task 2.
- **L4:** the concurrent `Ens.ScheduleHandler` update seen in the diagnosis is unexplained and outside our code; one Apply call cannot prevent it, the timeouts only bound its effect.
- **L5:** a repeated first sample with Reset (a first sample that timed out and is sent again) is argued, not tested: tests must not call `Process.ResetState` on the live ZoneState extent. Hour index 0 alone cannot open an issue at ConsecutiveHours 2, and reset plus hour 0 twice ends in the same state as once.
- **L6:** `SetSettings` with two settings on the running production is not exercised by this plan; its one save and one Apply are proven by region-scoped source gates and the `PutSettings` unit tests, and it runs live first in 02-10 Task 3 step 3 (Q3).
- **L7:** the stop time of the Process when the Operation does not answer. One message makes at most one reset call plus one call per zone with an action, each now bounded by 30 s, so the worst case (reset plus four actions, all unanswered) holds the Process about 150 s, above the 120 s update timeout; a replay hour usually makes zero or one call. The 120 s bound the author set covers the Service cycle (75 s); no value was decided for this case and none is added here.

## Known Stubs

None.

## Threat Flags

None. No new endpoint, auth path, file access or trust boundary beyond the plan's threat model (T-02-43 to T-02-51).

## Notes for 02-10

- `Enable`, `SetSettings` and `SetSetting` now print `@@APPLY-OK` or `@@APPLY-ERROR <text>` (and `@@ENABLE-ERROR`, `@@SETTINGS-ERROR` when they fail before Apply); the 02-10 live step should read those lines because `scripts/iris.sh` drops the returned status.
- Status now has `@@JOB` and `@@JOBS-MISSING`, so the live step can prove that all three hosts have a job after the restart.
- `Enable` returns Ensemble's "already enabled/disabled" error when an item is already in the requested state (unchanged behaviour, but it now stops the call before the Apply).

## Self-Check: PASSED

- Files found: `src/BasketRisk/Test/ServiceTest.cls`, `src/BasketRisk/Test/ProductionTest.cls`, `src/BasketRisk/Humidity/Service.cls`, `src/BasketRisk/Humidity/Process.cls`, `src/BasketRisk/Setup/Production.cls`, `README.md`.
- Commits found in HEAD: `9a9c314`, `a289170`, `e67dd3b`, `8576fa2`, `9ac3946`, `d636646`.
