---
phase: 04-lot-api
plan: 01
subsystem: humidity
tags: [iris, objectscript, sql, inlist, unittest, review-fix]

# Dependency graph
requires:
  - phase: 03-zones-and-impact
    provides: SC_Data.BasketRiskLotZone link (LotZone.Build), Exposure.ExposedLots, Impact.Baskets, Process.ZoneInputs preflight, review findings WR-03 and WR-05
provides:
  - "BasketRisk.Humidity.Exposure.CheckLinks(): shared link check (D-10, D-30); error with the lot count and scripts/setup_zones.sh when a soft lot with stock has no zone link"
  - "Process.ZoneInputs runs the link check before the reset and any step, so the Service keeps the hour and no state or issue changes"
  - "Exposure.ExposedLots and Impact.Baskets bind the whole soft list as one %INLIST parameter from SOFTPRODUCTS"
affects: [04-02, 04-03, 04-05, 04-06, lot-api, humidity-pipeline]

actuals:
  tokens: 3534
  tasks: 2
  commits: 3
plan_head_before: 6cf7439bd09931b8951579fda1438d76087f40c5
plan_head_after: 3fc01943233577ce05e6c66584755fb3c808745a

tech-stack:
  added: []
  patterns:
    - "List bound whole in SQL: column %INLIST ? with $listfromstring of the single-source Parameter"
    - "Tests that delete live rows do it inside tstart, keep results in locals, trollback in every path, assert after the rollback, and guard with OnAfterOneTest"

key-files:
  created: []
  modified:
    - src/BasketRisk/Humidity/Exposure.cls
    - src/BasketRisk/Humidity/Process.cls
    - src/BasketRisk/Humidity/Impact.cls
    - src/BasketRisk/Test/ZoneTest.cls
    - src/BasketRisk/Test/MissingReadingTest.cls
    - .planning/phases/03-zones-and-impact/03-REVIEW-DISPOSITION.md

key-decisions:
  - "Exposure.CheckLinks is the one lot to zone link check, global over soft lots with stock; the Process preflight calls it in ZoneInputs (not ZoneInputsFrom) and 04-05 reuses it for the 503"

patterns-established:
  - "A missing zone link of a soft lot with stock is an error, never 'no exposed soft lots'"

requirements-completed: [LOT-03, LOT-04]

coverage:
  - id: D1
    description: "A soft lot with stock and no zone link fails the check and the Process preflight with a message naming scripts/setup_zones.sh; a missing link of a non-soft lot does not"
    requirement: LOT-03
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/ZoneTest.cls#TestCheckLinksOk, TestMissingLinkFailsLoud, TestNonSoftLinkIgnored"
        status: pass
    human_judgment: false
  - id: D2
    description: "End to end through the Service cycle and the real Process, an unlinked soft lot keeps the hour and changes no ZoneState row and no humidity issue"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "src/BasketRisk/Test/MissingReadingTest.cls#TestMissingLinkKeepsHourAndState"
        status: pass
    human_judgment: false
  - id: D3
    description: "ExposedLots and Impact.Baskets bind the whole soft list with %INLIST; the zone chain still equals the answer key and SOFTPRODUCTS is unchanged"
    requirement: LOT-04
    verification:
      - kind: integration
        ref: "bash scripts/run_tests.sh ImpactTest LotZoneTest IssueTest ZoneTest"
        status: pass
      - kind: unit
        ref: "python3 -I scripts/test_zone_oracle.py"
        status: pass
    human_judgment: false
  - id: D4
    description: "WR-03 and WR-05 recorded as fixed by 04-01 in 03-REVIEW-DISPOSITION.md (open: 13)"
    verification:
      - kind: other
        ref: "grep -Ec '^\\| WR-0[35] \\| warning \\| fixed \\|' .planning/phases/03-zones-and-impact/03-REVIEW-DISPOSITION.md prints 2"
        status: pass
    human_judgment: false

duration: 4min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 01: Zone Link Preflight and Whole Soft List Summary

**An unlinked soft lot with stock now fails the humidity preflight loudly (shared `Exposure.CheckLinks`, WR-03), and the two five-placeholder queries bind the soft list whole with `%INLIST` (WR-05)**

## Performance

- **Duration:** about 4 min
- **Started:** 2026-12-03T18:09:59Z
- **Completed:** 2026-12-03T18:14:00Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- `Exposure.CheckLinks()` counts soft lots with quantity above 0 that have no `BasketRiskLotZone` row joined to an existing `BasketRiskZone`; the error carries the count and `scripts/setup_zones.sh`. A failed read is an error.
- `Process.ZoneInputs` calls it first. The end-to-end probe shows two cycles resending the first replay hour with Reset, cursor 0, and an unchanged ZoneState and humidity issue snapshot.
- `Exposure.ExposedLots` and `Impact.Baskets` use one `%INLIST ?` bound to `$listfromstring` of `SOFTPRODUCTS`. The parameter line is byte-identical and `zone_oracle.read_soft_items` still reads the five items.
- WR-03 and WR-05 recorded as fixed.

## Task Commits

1. **Task 1 (tracer, TDD): unlinked soft lot fails the preflight (WR-03)** - `f089d7d` (test, RED), `2e57f06` (fix, GREEN)
2. **Task 2 (TDD): bind the whole soft list, record dispositions (WR-05)** - `3fc0194` (fix)

**Plan metadata:** the `docs(04-01)` commit that adds this file.

## Verification Evidence

- Task 1 `ZoneTest MissingReadingTest`: `BasketRisk.Test.MissingReadingTest passed`, `BasketRisk.Test.ZoneTest passed`, `BasketRisk/Test passed`, `All PASSED`; compile `@@COMPILE-ERRORS=0`.
- Tracer feedback gate (interactive, end-of-phase, automated verify only): re-run passed, then expanded.
- Plan verification `ZoneTest MissingReadingTest ImpactTest LotZoneTest IssueTest`: `All PASSED`, 47 methods (ZoneTest 13, MissingReadingTest 2, ImpactTest 7, LotZoneTest 6, IssueTest 19).
- `python3 -I scripts/test_zone_oracle.py`: `Ran 17 tests`, `OK`.
- On the loaded data: `@@LINKS 1`. After the tests: `@@LINKCOUNT 120`.
- No five-placeholder IN list remains in `Exposure.cls` or `Impact.cls` (count 0).
- Production report after the tests: `@@COMPLETE 1`, DOCK open severity 3, RECEIVING open severity 3, STORAGE open severity 2, `@@OTHER 0`; the zone and issue lines equal the ones read before the plan.

## TDD record

IRIS `%UnitTest` output has no adapter in `tdd-red-evidence`, so RED was judged by reading the output; `workflow.tdd_mode` is false.

- **RED Task 1** (`f089d7d`): run with a temporary, uncommitted `CheckLinks` that returned `$$$OK`, so the tests reached their assertions instead of `<METHOD DOES NOT EXIST>`. `ZoneTest.TestMissingLinkFailsLoud` failed on the check, the preflight, the message and the handed-out inputs. `MissingReadingTest.TestMissingLinkKeepsHourAndState` failed because the Process accepted the inputs and got as far as the reset (refused only by the probe's non-existent target) and logged no zone inputs error. `TestCheckLinksOk` and `TestNonSoftLinkIgnored` passed at once: they are proof tests, not drivers. 120 links after the run.
- **Task 2** has no RED commit: the change preserves behaviour for the five items, the soft list is a compile-time parameter, and the plan lists no test file. The existing `ImpactTest`, `LotZoneTest`, `IssueTest` and `test_zone_oracle.py` are the regression proof.

## Files Created/Modified

- `src/BasketRisk/Humidity/Exposure.cls` - new `CheckLinks`; `ExposedLots` binds the soft list whole
- `src/BasketRisk/Humidity/Process.cls` - `ZoneInputs` runs the link check first; class doc updated
- `src/BasketRisk/Humidity/Impact.cls` - `Baskets` binds the soft list whole
- `src/BasketRisk/Test/ZoneTest.cls` - three link tests, `FirstLot` and `DeleteLink` helpers, rollback guard
- `src/BasketRisk/Test/MissingReadingTest.cls` - end-to-end missing link test, rollback guard, class doc covers D-30
- `.planning/phases/03-zones-and-impact/03-REVIEW-DISPOSITION.md` - WR-03 and WR-05 fixed

## Decisions Made

None beyond the plan. No threshold, soft list or other author decision changed.

## Deviations from Plan

No auto-fixed issues (Rules 1-3 not triggered).

Process notes:

- Task 1 has a `test(04-01)` RED commit before the `fix(04-01)` commit the plan names (TDD commit split, as in 03-07).
- A temporary stub was used for the RED run and reverted before the test commit.
- `MissingReadingTest` carries its own copy of the lot pick and link delete instead of calling `ZoneTest`: `run_tests.sh` loads only the named test classes.

**Total deviations:** 0 auto-fixed.
**Impact on plan:** none.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 04-05 can call `##class(BasketRisk.Humidity.Exposure).CheckLinks()` for its 503 (D-10).
- The classes are compiled, but the running humidity hosts were not restarted and no production setting was changed; the restart that loads the fixes belongs to 04-03. The replay is complete, so nothing advanced in between.
- 13 Phase 3 review findings stay open, WR-01 among them (04-02).

## Self-Check: PASSED

All six modified files and this summary exist; commits `f089d7d`, `2e57f06` and `3fc0194` are ancestors of HEAD. LOT-03 and LOT-04 are not yet marked complete in REQUIREMENTS.md: sibling plans declare them too (shared-ID gate).

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
