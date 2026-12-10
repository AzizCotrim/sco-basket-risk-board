---
phase: quick-261210-qjg
plan: 01
subsystem: testing
tags: [objectscript, unittest, review-wr-05, guard]
requires: []
provides:
  - "LotServiceTest refuse-to-run guard (ReplayState, ReplayGuard, TestReplayGuard)"
  - "WR-05 marked fixed in 04-REVIEW-DISPOSITION.md"
affects: [src/BasketRisk/Test/LotServiceTest.cls]
key-files:
  modified:
    - src/BasketRisk/Test/LotServiceTest.cls
    - .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md
decisions:
  - "WR-05 is mitigated by a read-only refuse-to-run guard in the test (author option c), not a private table copy"
metrics:
  tasks: 2
  files: 2
status: complete
commits: 2
plan_head_before: 260bff1b001b5933871474d9855b6ded0c324408
plan_head_after: b4251e1dcd30a06791f1a33782f14a02147229ab
actuals:
  tasks: 2
  commits: 2
completed: 2026-12-10
---

# Quick 261210-qjg: WR-05 LotServiceTest refuse-to-run guard Summary

`LotServiceTest.OnBeforeAllTests` now reads the production and the humidity board first, and fails the whole class before `Clean` or any live row change when the humidity Service is enabled in the running SCO production and its board is not complete.

## Outcome

The guard **allowed** the run: live state was `serviceOn=1 complete=1` (board complete), so no refusal occurred. Nothing was stopped, enabled, disabled or reconfigured.

## Commits

- Task 1: `4e93247` test(04): WR-05 LotServiceTest refuses to run while the humidity replay advances (only `src/BasketRisk/Test/LotServiceTest.cls`)
- Task 2: `b4251e1` docs(04): mark WR-05 fixed in the review disposition (only `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md`)

## Evidence

- CHECK-LOTS BEFORE: `CHECK-LOTS-OK cases=13`
- CHECK-LOTS AFTER: `CHECK-LOTS-OK cases=13`
- Compile (whole tree): `@@COMPILE-ERRORS=0`
- `bash scripts/run_tests.sh LotServiceTest LotApiTest LotRuleTest ZoneTest`: exit code 0, `All PASSED`; `BasketRisk.Test.LotApiTest passed`, `BasketRisk.Test.LotRuleTest passed`, `BasketRisk.Test.LotServiceTest passed` (including `TestReplayGuard passed`), `BasketRisk.Test.ZoneTest passed`; zero FAILED lines.
- Read-only probe:
  - `@@GUARD-STATE ok=1 serviceOn=1 complete=1`
  - `@@GUARD-REFUSAL ERROR #5001: LotServiceTest refused to run (review WR-05): the humidity Service BasketRisk.Humidity.Service is enabled in the running SCO production and its humidity board is not complete, so the replay is still advancing and the humidity Process could read the live SC_Data.BasketRiskLotZone, SC_Data.ProductInventory and SC_Data.BOM rows that these tests change inside their transactions. Wait until the humidity board is complete (Event Log line 'BasketRisk replay complete', BasketRisk_Humidity.BoardState Complete=1) or disable the Service, then run the class again. Nothing was changed: the guard only reads the production and the board.`
- Grep gates: ReplayGuard=1, ReplayState=1, TestReplayGuard=1, first call in OnBeforeAllTests is the guard (1), director/production-changing calls=0, `%Save(` count=1 (unchanged), existing `$$$Assert` count outside TestReplayGuard=210, removed non-comment lines vs 260bff1=0.
- Disposition: diff is 3 insertions + 3 deletions; `open:` was 21 as expected, now 20 (equals the number of open entries); `total: 37` unchanged.

## Deviations from Plan

None - plan executed exactly as written.

## Known Stubs

None.

## Threat Flags

None.

## Self-Check: PASSED

- FOUND: src/BasketRisk/Test/LotServiceTest.cls (ReplayGuard, ReplayState, TestReplayGuard)
- FOUND: commits 4e93247, b4251e1 on HEAD
