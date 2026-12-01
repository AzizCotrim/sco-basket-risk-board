---
phase: 02-humidity-pipeline
plan: 05
subsystem: issue
tags: [sco-issue, operation, objectscript, unit-test, tracer]

requires:
  - phase: 02-humidity-pipeline
    provides: compile/test scripts (02-02), severity mapping and LOT=today (02-03 / 02-NOTES.md), event rule (02-04)
provides:
  - BasketRisk.Issue.Request / Response (Ens messages: Action, ZoneId, Level, Rh, Hour, Since, AsOf -> Ok, Message, Uid)
  - BasketRisk.Issue.Api (the only class that names the SCO issue implementation: Get, Create, Update, Close, Delete, ListUids)
  - BasketRisk.Issue.Operation (OnMessage -> Apply: open, raise, lower, close, reset; CloseAndConfirm)
  - BasketRisk.Humidity.Exposure (MostExposedLot, the author's LOT=today rule)
  - BasketRisk.Test.IssueTest (13 tests against the live SCO, test uids BasketRisk-test-)
affects: [02-07 Process, 02-08 live check, Phase 3 lot-to-zone link, Phase 6 EVAL-01]

plan_head_before: d44e30f99282c566974779e1b09c543501becc40
plan_head_after: 129c908e044bc2edf487b30bd8fe8bc20fd9db27

actuals:
  tokens: 8660    # chars/4 over the 6 source files written (34638 chars)
  tasks: 2
  commits: 3      # measured: git rev-list --count d44e30f..129c908 (task commits only; the metadata commit follows)

key-files:
  created:
    - src/BasketRisk/Issue/Request.cls
    - src/BasketRisk/Issue/Response.cls
    - src/BasketRisk/Issue/Api.cls
    - src/BasketRisk/Issue/Operation.cls
    - src/BasketRisk/Humidity/Exposure.cls
    - src/BasketRisk/Test/IssueTest.cls
  modified: []

key-decisions:
  - "open, raise and lower share one Get-then-write path: absent -> create, not open -> reopen with the close data cleared, open -> partial update. A raise or lower on a closed or deleted issue therefore never leaves a stale or missing issue"
  - "Only LOT=today is implemented, because the author answered LOT=today; LOT=event and custom have no code"
  - "Api never wraps the full-replace call (D-06) and no other class names the SCO issue implementation"

requirements-completed: []

coverage:
  - id: C1
    description: "An open for a zone creates exactly one SCO issue with the D-07 fields, the 02-NOTES severity mapping and the author's lot; a second open keeps one issue"
    requirement: ISS-01
    verification:
      - kind: unit
        ref: "bash scripts/run_tests.sh IssueTest -> TestOpenCreatesOneIssue, TestOpenTwiceKeepsOneIssue, TestExposedLotRule passed"
        status: pass
    human_judgment: false
  - id: C2
    description: "raise and lower change severity, urgency, description and issueData of the same issue, never a second one"
    requirement: ISS-02
    verification:
      - kind: unit
        ref: "IssueTest TestRaiseLowerSameIssue: one row and one ID throughout, severity 2 -> 3 -> 2"
        status: pass
    human_judgment: false
  - id: C3
    description: "close reads the issue back and fails when it is still open; reopen clears the close data; a deleted uid is created again"
    requirement: ISS-04
    verification:
      - kind: unit
        ref: "IssueTest TestCloseReadsBack, TestCloseSilentFailureDetected (600 character comment), TestReopenClearsResolution, TestRecreateAfterDelete, TestCloseAbsentIsOk"
        status: pass
    human_judgment: false
  - id: C4
    description: "reset and every action are fenced: a bad prefix or zone id is refused and nothing is deleted outside the prefix"
    requirement: ISS-01
    verification:
      - kind: unit
        ref: "IssueTest TestResetOnlyPrefix (sentinel BasketRisk-test-sentinel survives), TestResetRefusesBadPrefix, TestBadZoneIdRefused, TestIncompleteRequestRefused"
        status: pass
    human_judgment: false

status: complete
---

# Phase 2 Plan 05: Issue Operation Summary

**One SCO issue per warehouse zone that opens, rises, lowers, closes (confirmed by read-back) and reopens in place, written by a single Operation through a single API wrapper and proven against the live SCO.**

## Accomplishments

- `BasketRisk.Issue.Api` is the only class that calls the SCO issue implementation. Each call builds fresh `%request`/`%response` stubs and reads `Get`/`Close` codes from the output argument (RESEARCH Pitfall 1).
- `BasketRisk.Issue.Operation.Apply` implements open, raise, lower, close and reset with the D-07 body (`uid`, `impactedObjectType` ProductInventory, `impactedObjectId`, severity, urgency, description at most 128, issueData at most 512, source, issueRegion, triggerType API) and nothing else. Severity and urgency are the author's mapping from 02-NOTES.md: alert 2 / 2, critical 3 / 3.
- The lot comes from `BasketRisk.Humidity.Exposure.MostExposedLot`, the author's LOT=today rule. At Today 2026-12-11 it selects `d9abe5f0-6cc5-4c2d-afac-3991f6893ea7` (PART003, expires 2026-12-14); at 2026-11-21 it selects `dfed08d5-0030-47df-8786-98d6baad9e6b`.
- `reset` refuses any prefix that does not start with `BasketRisk-` and end with a hyphen, lists uids with a bound `%STARTSWITH ?`, re-checks each uid and deletes only those.

## IssueTest output

```
TestBadZoneIdRefused passed          TestOpenCreatesOneIssue passed
TestCloseAbsentIsOk passed           TestOpenTwiceKeepsOneIssue passed
TestCloseReadsBack passed            TestRaiseLowerSameIssue passed
TestCloseSilentFailureDetected passed  TestRecreateAfterDelete passed
TestExposedLotRule passed            TestReopenClearsResolution passed
TestIncompleteRequestRefused passed  TestResetOnlyPrefix passed
                                     TestResetRefusesBadPrefix passed
BasketRisk.Test.IssueTest passed
All PASSED
```

After the run `SC_Data.Issue` holds 0 rows (no `BasketRisk-test` issue left; the table was empty before). The full suite `bash scripts/run_tests.sh` also printed `All PASSED`.

## Red run (Task 2, tdd)

The test commit `2f934fe` was run before the implementation: raise, lower, close, reopen and `CloseAndConfirm` failed (`action 'raise' is not supported`, `<METHOD DOES NOT EXIST> CloseAndConfirm`). The reset, zone and prefix guard tests already passed because Task 1 had implemented them. Implementation commit `129c908` turned all 13 green.

## Deviations from Plan

### Design choices inside the plan's scope

**1. [Design] raise and lower use the same Get-then-write path as open**
- **Plan said:** raise/lower send `Update` directly and fall back to `Create` on 404.
- **Done:** raise and lower call the same `Upsert` as open (read, then create / reopen / update), and `Update` still falls back to `Create` on a 404 race. This also covers a raise or lower that arrives for a closed issue, which a direct partial update would leave closed. All plan truths and tests hold. Cost: one extra read per raise or lower.
- **Files:** `src/BasketRisk/Issue/Operation.cls`; **Commit:** 129c908

**2. [Scope] Only LOT=today is coded**
- The plan text mentions LOT=event and a custom rule for the date; the author answered LOT=today, so no other branch exists (no invented rules).

No Rule 1-3 auto-fixes were needed. No checkpoint was hit, no auth gate.

## Requirements

`ISS-01`, `ISS-02` and `ISS-04` stay pending on purpose. This plan delivers the Operation and its proof; the Process that sends the state changes (02-07) and the enabled production (02-08) complete them end to end. `requirements.ready-ids` returned an empty ready list (all three blocked).

## Known Stubs

None.

## Threat Flags

None. The plan added no endpoint or auth path. The threat register mitigations are in place and tested: T-02-14 (prefix guard, sentinel and bad-prefix tests), T-02-15 (single wrapper, uids from a validated zone id), T-02-16 (bound SQL only), T-02-17 (comment cut to 199 characters, read-back, 600-character detection test), T-02-18 (description cut to 128, issueData checked at 512, zone id at 32).

## Verification output

- `bash scripts/compile.sh BasketRisk/Humidity/Exposure.cls BasketRisk/Issue` printed `@@COMPILE-ERRORS=0`; `bash scripts/compile.sh BasketRisk/Issue` after Task 2 printed `@@COMPILE-ERRORS=0`.
- `bash scripts/run_tests.sh IssueTest` exited 0 with `All PASSED` (3 tests after Task 1, 13 after Task 2).
- Acceptance greps: only `Issue/Api.cls` names the SCO issue implementation; `ProductInventory`, `%STARTSWITH ?`, `%Execute`, `ClassMethod Apply`, `ClassMethod CloseAndConfirm` present; `grep -c 'Method Test'` printed 13; the full-replace call name appears nowhere in `src/`.
- `@@TESTLEFT 0` for prefix `BasketRisk-test` after the run.

## Commits

- `bc7a09a` feat(02-05): open request becomes one SCO issue per zone
- `2f934fe` test(02-05): issue lifecycle cases for raise, lower, close, reopen and reset guards
- `129c908` feat(02-05): raise, lower, close with read-back and reopen for zone issues

## Self-Check: PASSED
