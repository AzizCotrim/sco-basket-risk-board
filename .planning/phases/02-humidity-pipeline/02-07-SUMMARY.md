---
phase: 02-humidity-pipeline
plan: 07
subsystem: humidity-production
tags: [objectscript, interoperability, production, business-service, business-process, zone-state, tracer]

requires:
  - phase: 02-humidity-pipeline
    provides: Rule and answer key (02-04), Operation and Issue messages (02-05), Weather reader and SSL config (02-06), Zones and Risk (02-02), compile/test/iris scripts (02-02)
provides:
  - BasketRisk.Humidity.Sample (Ens.Request: Hour, TempOut, DewPointOut, Reset, AsOf, Mode)
  - BasketRisk.Humidity.ZoneState (%Persistent, table BasketRisk_Humidity.ZoneState, unique index on ZoneId)
  - BasketRisk.Humidity.Process (OnRequest, Step, MarkApplied, ResetState; thresholds and durations as host settings)
  - BasketRisk.Humidity.Service (replay cursor, Today cut, reset flag, live polling, error handling)
  - BasketRisk.Setup.Production (Install, Apply, SetSetting, Enable, Status, Report)
  - BasketRisk.Test.PipelineTest (4 tests, offline chain on TESTZONE)
  - three hosts in SC.Core.BP.SCDefaultProduction, configured and DISABLED (PoolSize 1)
affects: [02-08 author approval, enabling, comparison with the answer key, check_humidity.sh]

plan_head_before: bde85fafd54659d2878a2273d58aca4c4c2a7424
plan_head_after: 7be493898b59a0c7ff2ed68898c6b330eb97baa5

actuals:
  tokens: 9887    # chars/4 over the 7 files written or changed (39547 chars); the estimate was 65000
  tasks: 2
  commits: 3      # measured: git rev-list --count bde85fa..7be4938 (task and fix commits; the metadata commit follows)

key-files:
  created:
    - src/BasketRisk/Humidity/Sample.cls
    - src/BasketRisk/Humidity/ZoneState.cls
    - src/BasketRisk/Humidity/Process.cls
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Setup/Production.cls
    - src/BasketRisk/Test/PipelineTest.cls
  modified:
    - scripts/run_tests.sh

key-decisions:
  - "The Process computes the action from the applied level, which MarkApplied moves only after the Operation answered Ok, so a failed call is re-sent on the next hour without any retry counter"
  - "Zone Since is kept on the row while the level is non-empty and cleared when it closes; a close request still carries the Since of the event it closes"
  - "Service in-memory state (cursor, reset flag, replay done, last live hour) is reset in OnInit, so a host restart restarts the replay and the first sample carries Reset"
  - "In live mode LastLiveCall moves only after a successful send or a skipped duplicate hour; a failed fetch or send leaves it so the next 30 s cycle retries"
  - "Install adds only missing settings and never touches Enabled or PoolSize of an existing item, so values the author edits in the Portal survive a second Install"
  - "Report prints @@REPORT-ERROR instead of stopping silently when a query fails"

requirements-completed: [HUM-02, HUM-04, HUM-05, ISS-01, ISS-02, ISS-04]

coverage:
  - id: C1
    description: "One recorded hour read over HTTP from weather-mock flows Weather -> Process.Step (Zones, Embedded Python Risk, Rule, ZoneState) -> Operation into one SCO issue, at the hour the answer key gives for DOCK's first 2026-12-11 transition, action open, level alert"
    requirement: ISS-01
    verification:
      - kind: unit
        ref: "bash scripts/run_tests.sh PipelineTest -> TestTracerWeatherToIssue passed"
        status: pass
    human_judgment: false
  - id: C2
    description: "Synthetic hours on TESTZONE give none, open, none, raise, lower, none, close on one issue; severity 2, 2, 3, 2, 2, 2 per the Operation parameters; the issue is closed at the end"
    requirement: ISS-02
    verification:
      - kind: unit
        ref: "PipelineTest TestSyntheticSequence passed"
        status: pass
    human_judgment: false
  - id: C3
    description: "A repeated or earlier hour changes nothing; an open that was not marked applied is sent again on the next hour"
    requirement: HUM-04
    verification:
      - kind: unit
        ref: "PipelineTest TestRepeatedHourIgnored, TestFailedApplyIsRetried passed"
        status: pass
    human_judgment: false
  - id: C4
    description: "Install adds the three hosts disabled with PoolSize 1 next to the 7 SCO items, saves the config store only, and is idempotent (two runs, 10 items, 3 matching @@ITEM lines)"
    requirement: ISS-01
    verification:
      - kind: manual
        ref: "Status printout below: @@ITEMS 10, three '@@ITEM ... enabled=0 pool=1', @@RUNNING 1, @@NEEDSUPDATE 0, @@SSL 1; the 7 SCO items still enabled with their original pool sizes; grep SaveToClass prints 0"
        status: pass
    human_judgment: false
  - id: C5
    description: "Today (2026-12-11), CallInterval 30, LivePollSeconds 3600, 50, 60, 2 and 2 are production host settings with exactly the decided defaults"
    requirement: HUM-05
    verification:
      - kind: manual
        ref: "Status printout: @@SETTING lines for the Service (Today, LivePollSeconds, SSLConfig, TargetConfigName, Adapter CallInterval) and the Process (the four thresholds and durations)"
        status: pass
    human_judgment: false
  - id: C6
    description: "The running Service (replay cursor, Today cut, reset flag, live polling) and its first cycle against the enabled production"
    requirement: HUM-01
    verification:
      - kind: deferred
        ref: "Needs the author's approval to enable the hosts; 02-08 enables them, reads the Service start log line and compares Report() with the answer key"
        status: pending
    human_judgment: false

status: complete
---

# Phase 2 Plan 07: Humidity Production Summary

**A recorded weather hour now flows Weather -> Process.Step (Zones, Embedded Python Risk, Rule, ZoneState) -> Operation into one SCO issue at the answer key's hour, proven offline on a test zone, and the Service, Process and Operation hosts sit in the running SCO production configured and disabled.**

## Accomplishments

- `BasketRisk.Humidity.Process` evaluates one sample per cycle. `Step` loads the zone row, ignores an hour that is not later than `LastHour`, computes RH with the Embedded Python `Risk.Rh`, runs `Rule.Evaluate` with the counters from and back into the row, and returns an `Issue.Request` only when `Rule.Action(AppliedLevel, desired)` is not empty. `MarkApplied` runs only on an Ok answer, so a failed Operation call is re-sent next hour (D-05).
- `BasketRisk.Humidity.ZoneState` holds one row per zone (streaks, level, applied level, last hour, last RH, since, issue uid) behind a unique `ZoneIdIdx` (D-22).
- `BasketRisk.Humidity.Service` implements the replay cursor with the Today cut, `Reset` on the first sample after a start, live polling once per `LivePollSeconds` without double-counting an hour, and error logging with an unchanged cursor on any failure (D-12, D-20, D-21, HUM-05). Its start log line carries `Weather.Describe()` and Today for 02-08 to read.
- `BasketRisk.Setup.Production.Install()` follows the manage-production flow read from the Workbench `production-ops.ts`: open the production, find or create each item with `Enabled` 0 and `PoolSize` 1, add only the missing settings, `%Save` (config store only), then `UpdateProduction` until nothing is pending. Nothing was enabled.
- `Status()` and `Report()` print the `@@` lines 02-08's `check_humidity.sh` parses.

## PipelineTest output

```
TestFailedApplyIsRetried passed
TestRepeatedHourIgnored passed
TestSyntheticSequence passed
TestTracerWeatherToIssue passed
BasketRisk.Test.PipelineTest passed
All PASSED
```

Full suite `bash scripts/run_tests.sh` (IssueTest, PipelineTest, RiskTest, RuleTest, WeatherTest, ZoneTest): exit 0, `All PASSED`. After the suite `SC_Data.Issue` held 0 rows and `BasketRisk_Humidity.ZoneState` 0 rows.

## Status printout (after two Install runs)

```
@@ITEMS 10
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=0 pool=1
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=0 pool=1
@@SETTING BasketRisk.Humidity.Process Host AlertThreshold=50
@@SETTING BasketRisk.Humidity.Process Host CriticalThreshold=60
@@SETTING BasketRisk.Humidity.Process Host ConsecutiveHours=2
@@SETTING BasketRisk.Humidity.Process Host HoursToClose=2
@@SETTING BasketRisk.Humidity.Process Host TargetConfigName=BasketRisk.Issue.Operation
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=0 pool=1
@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11
@@SETTING BasketRisk.Humidity.Service Host LivePollSeconds=3600
@@SETTING BasketRisk.Humidity.Service Host SSLConfig=BasketRisk.OpenMeteo
@@SETTING BasketRisk.Humidity.Service Host TargetConfigName=BasketRisk.Humidity.Process
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=30
@@RUNNING 1
@@NEEDSUPDATE 0
@@SSL 1
```

The 7 SCO items (Bulk Upload Process Job pool 2, the other six pool 1) were read back afterwards: all still enabled, pool sizes unchanged.

## Empty Report printout (nothing enabled, no humidity issue or zone state yet)

```
@@SOURCE -
@@COMPLETE 0
@@MAP alert=2 critical=3
@@OTHER 0
@@REPORT-END
```

The `@@ZONE` line was also checked once with a temporary TESTZONE row (`@@ZONE TESTZONE level=- applied=- ha=1 hc=0 hb=0 last=2030-01-01T00:00 rh=57.743 uid=-`), then the row was deleted. The `@@ISSUE`, `@@DUP` and `@@REQ` queries prepared and ran with no rows; their lines are first seen in 02-08.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `LEVEL` is a reserved SQL word in `Report()`**
- **Found during:** Task 2, first `Report()` run (stopped after `@@MAP`, no `@@REPORT-END`; `SQLCODE -12` on `SELECT ZoneId, Level ...`)
- **Issue:** `Level`, `Action` and `Hour` are unquoted column names in the ZoneState and Request queries; the first is reserved. The failure was also silent.
- **Fix:** quoted the three identifiers; `Report()` now wraps the work in `DoReport()` and prints `@@REPORT-ERROR <text>` when a query fails.
- **Files modified:** `src/BasketRisk/Setup/Production.cls`
- **Commit:** 7be4938 (found and fixed before the Task 2 commit)

**2. [Rule 3 - Blocking] `scripts/run_tests.sh` exited 1 on a passing suite**
- **Found during:** the full-suite run of Task 2 (output said `All PASSED`, exit code 1, "BasketRisk.Test.IssueTest not in the output (vacuous pass?)" for four classes that were in the output)
- **Issue:** `printf '%s\n' "$OUT" | grep -q X` under `set -o pipefail`: grep exits on an early match, printf dies of SIGPIPE, the pipeline reports failure. It only shows once the output is large enough, which this suite now is. The script is from 02-02.
- **Fix:** the three output checks use here-strings (`grep -q X <<<"$OUT"`). Not changed: `compile.sh` and `iris.sh`, whose `grep -q` checks either expect no match or match at the end of the output.
- **Files modified:** `scripts/run_tests.sh`
- **Commit:** 800cdfa

### Notes

- The plan lists 4 behaviors for the Service (cursor, Today cut, reset flag, live polling) but no offline test of it: it needs a running host to send requests, and the plan forbids enabling anything. Its running proof is 02-08's. It compiled with 0 errors and has no unit test; the logic is a thin timer around `Weather` and `Process`, which are tested.
- `Install()` also prints `INSTALL-OK` or `INSTALL-FAILED <text>` so a failure shows in the `iris.sh` output (a `do` call discards the status).

No checkpoint was hit and no auth gate.

## Requirements

`requirements.ready-ids` over the plan's seven IDs returned ready: HUM-02, HUM-04, HUM-05, ISS-01, ISS-02, ISS-04; `HUM-01` was not in the ready list and stays pending. Those six were marked complete as the tool directed. Caveat for the author: they are implemented and proven offline and by the Status printout, but no host has run yet. The running proof (`mode=replay` start log, order against the answer key, live mode) is 02-08, and 02-08 also lists all of them.

## Known Stubs

None.

## Threat Flags

None. The register's mitigations are in place: T-02-24 (`%Save` only, `grep -c SaveToClass` prints 0, `@@ITEMS 10`, PoolSize 1, disabled), T-02-25 (no `Enable` call anywhere in this plan, all three `enabled=0`), T-02-26 (ZoneState written only by `Step`, `MarkApplied`, `ResetState`; the test class contains no `ResetState` and deletes only the TESTZONE row by the unique index), T-02-27 (one log line per failed cycle, "replay complete" once), T-02-28 (start log line and `@@SOURCE`), T-02-SC (no install).

## Verification output

- `bash scripts/compile.sh` printed `@@COMPILE-ERRORS=0`.
- `bash scripts/run_tests.sh PipelineTest` exited 0 with `All PASSED`.
- Verify 1 of Task 2 printed `3`; verify 2 printed `4`; the full suite exited 0.
- Acceptance greps: `Index ZoneIdIdx On ZoneId [ Unique ]` 1; `SendRequestSync` in Process 2; `MarkApplied` in Process 3; `Method Test` in PipelineTest 4; `ResetState` in PipelineTest 0; `SaveToClass` 0; `PoolSize` in Production 4; `@@REPORT-END` 1; `@@SETTING ... Adapter CallInterval=30` and `Host Today=2026-12-11` present.

## Self-Check: PASSED

Files found: the six classes under `src/BasketRisk/` and `scripts/run_tests.sh`. Commits found in HEAD: 50be5ba, 800cdfa, 7be4938.
