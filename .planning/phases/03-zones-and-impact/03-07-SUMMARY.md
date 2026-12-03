---
phase: 03-zones-and-impact
plan: 07
subsystem: api
tags: [objectscript, interoperability, sco-issue, impact-chain, issueData-budget, production-setting, unittest, D-19, D-20, D-21, D-22, D-23, D-24]

requires:
  - phase: 03-zones-and-impact (plan 03-03)
    provides: BasketRiskZone rows, CreateIssue accepting a BasketRiskZone row as impacted object
  - phase: 03-zones-and-impact (plan 03-04)
    provides: data/zone-expected.json written by scripts/zone_oracle.py before this code
  - phase: 03-zones-and-impact (plan 03-05)
    provides: BasketRisk.Humidity.Impact.Chain and BasketRisk.Humidity.Exposure.ExposedLots
  - phase: 03-zones-and-impact (plan 03-06)
    provides: Process and tests on hourly zone temperatures, full suite green
provides:
  - BasketRisk.Issue.Operation headline description and issueData (Texts, Fit, MergedData) rebuilt from Impact.Chain on every open, raise, lower and reopen
  - Impacted object of a new issue per zone, the zone's BasketRiskZone row when it has no exposed soft lot
  - Operation setting OrderWindowDays (default 7), also in Setup.Production.Defaults
  - Exposure.MostExposedLot per zone through ExposedLots
  - IssueTest on DOCK and RECEIVING with expected values from the zone key; PipelineTest issue on ISSUEZONE
affects: [03-08 Production.Report and check_humidity impact check, host restart and Install of OrderWindowDays, README settings, Phase 4 Lot API, Phase 5 briefing]

actuals:
  tokens: 9343        # chars/4 over the added and removed lines of the four commits (37370 chars)
  tasks: 2
  commits: 4          # measured: git rev-list --count plan_head_before..plan_head_after
plan_head_before: ccbc6e9c0cc4070b5adf17292eb5a5f66a245592
plan_head_after: c0c2ff3b10a5a412beafa4f286cad19e82aca41e

tech-stack:
  added: []
  patterns:
    - "A size-limited SCO field is built as a dynamic object and fitted by removing whole rows, counted in more; the JSON text is never cut"
    - "Business rules stay in the chain service; the Operation only summarizes the chain"

key-files:
  created: []
  modified:
    - src/BasketRisk/Issue/Operation.cls
    - src/BasketRisk/Humidity/Exposure.cls
    - src/BasketRisk/Setup/Production.cls
    - src/BasketRisk/Test/IssueTest.cls
    - src/BasketRisk/Test/PipelineTest.cls

key-decisions:
  - "Issue text comes from one Impact.Chain call per open, raise, lower or reopen; Fit sheds stores from the end, then baskets, and is used before create, update and close"
  - "As the plan states D-20, only a new issue gets the impacted object; an updated or reopened issue keeps the one it was created with"
  - "Apply takes the order window as a fifth argument without default; open, raise and lower refuse a window outside 1 to 999 days before any SCO call"

patterns-established:
  - "Tests that need a real zone write under the test uid prefix on DOCK or RECEIVING and keep the zone state on TESTZONE"

requirements-completed: [ISS-03, ZONE-04]  # copied from the plan; REQUIREMENTS.md follows the shared-ID gate

coverage:
  - id: D1
    description: "An issue's headline and issueData carry the zone's lots, baskets, orders and stores of the zone key, rewritten on open, raise, lower and reopen and kept on close"
    requirement: ISS-03
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh IssueTest#TestImpactDataFromKey, #TestRaiseLowerSameIssue, #TestReopenClearsResolution, #TestCloseReadsBack, #TestOpenTwiceKeepsOneIssue"
        status: pass
      - kind: integration
        ref: "scripts/run_tests.sh PipelineTest#TestPeakAndEpisodesReachTheIssue, #TestTracerWeatherToIssue"
        status: pass
    human_judgment: false
  - id: D2
    description: "A new issue points at the zone's earliest-expiring exposed soft lot, or at the BasketRiskZone row with 'no exposed soft lots'; MostExposedLot follows the zone"
    requirement: ZONE-04
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh IssueTest#TestOpenCreatesOneIssue, #TestEmptyZoneUsesZoneObject, #TestExposedLotRule"
        status: pass
    human_judgment: false
  - id: D3
    description: "description stays within 128 and issueData within 512 characters on the edge cases, and a long issueData does not block the close"
    requirement: ISS-03
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh IssueTest#TestFitStaysUnder512, #TestDescriptionLimit, #TestCloseWithLongIssueData"
        status: pass
    human_judgment: false
  - id: D4
    description: "Order window is the Operation setting OrderWindowDays, default 7; a bad window is refused"
    requirement: ISS-03
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh IssueTest#TestBadWindowRefused"
        status: pass
      - kind: other
        ref: "grep of Operation.cls (OrderWindowDays:Basic) and Production.cls (\"OrderWindowDays\",\"7\")"
        status: pass
    human_judgment: false
  - id: D5
    description: "The running production writes the new issue text"
    requirement: ISS-03
    verification: []
    human_judgment: true
    rationale: "No zone changed state between the first compile of the Operation and the end of this plan; plan 03-08 restarts the hosts and checks it"

duration: 4min
completed: 2026-12-03
status: complete
---

# Phase 3 Plan 07: Impact on the Humidity Issue Summary

**Each humidity issue now has a headline with the lots, baskets and orders at risk, a basket and store summary that always fits SCO's 512 characters (also on close), and points at the zone's most exposed lot or at the zone itself.**

## Performance

- **Duration:** about 4 min from the recorded start, context reading not included
- **Started:** 2026-12-03T11:06:55Z
- **Completed:** 2026-12-03T11:11Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- `Operation.Upsert` calls `Impact.Chain(zone, AsOf, OrderWindowDays)` once and builds the D-23 headline and the D-22 `issueData` from it.
- `Fit` counts the whole serialized object, removes the last store row, then the last basket row, adds each to `more`, and never removes a header key. `Texts` and `MergedData` both use it, which closes RESEARCH Pitfall 5.
- A new issue points at `chain.firstLot` (`ProductInventory`), or at the zone's `BasketRiskZone` row when the zone has no exposed soft lot.
- `Exposure.MostExposedLot` returns the first lot of `ExposedLots` for the zone. The Operation no longer calls it.

## DOCK sample

Written by `Impact.Chain("DOCK","2026-12-11",7)` and `Operation.Texts` (read-only call with the input of `TestImpactDataFromKey`: alert, RH 55.21, hour 2026-11-21T03:00). Description, 47 characters:

```text
DOCK 55.2% alert: 15 lots, 5 baskets, 29 orders
```

`issueData`, 501 characters, nothing left out:

```json
{"zone":"DOCK","level":"alert","rh":55.2,"since":"2026-11-21T03:00Z","hour":"2026-11-21T03:00Z","criticalEpisodes":0,"lots":15,"units":11563,"orders":29,"baskets":[["PROD007",13],["PROD008",12],["PROD002",10],["PROD004",8],["PROD001",7]],"stores":[["CUST007",3,"2026-12-10"],["CUST009",7,"2026-12-10"],["CUST001",2,"2026-12-11"],["CUST003",4,"2026-12-13"],["CUST005",3,"2026-12-13"],["CUST004",3,"2026-12-14"],["CUST010",4,"2026-12-14"],["CUST006",1,"2026-12-15"],["CUST008",2,"2026-12-15"]],"more":0}
```

With a critical level and a peak (RH 84.51, two episodes) the same chain gives `DOCK 84.5% critical: 15 lots, 5 baskets, 29 orders` and 495 characters: all five baskets, seven stores, `more` 2 (CUST006 and CUST008 left out). So on the real data a DOCK issue with a peak does not list every store.

DOCK first lot: `7c6c1fec-05e8-4c04-864c-c1be8d6d942e`.

## Test results

| Run | Result |
|---|---|
| `run_tests.sh IssueTest PipelineTest ProductionTest` (Task 1, and again as the tracer gate) | All PASSED |
| `run_tests.sh` (full suite) after the Task 2 code | All PASSED, 11 classes, 107 methods, 0 failed |
| Host tests `python3 -I -m unittest discover -s scripts -p 'test_*.py'` | 54 OK |

After the suite the tables hold 4 zones, 2112 readings and 120 lot links. Every acceptance grep of both tasks gave the expected count.

## Production status

Apply, Enable, Install and UpdateProduction were never called by this plan's commands. After the last compile, tests and commit: `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, the three BasketRisk jobs alive. No error, warning or alert entry in `Ens_Util.Log` after the position read before the first compile (ID 598).

The replay moved from hour 2026-11-24T02:00 to 09:00 during the plan without a zone state change, so the running Operation received nothing: whether its job already runs the new code is not proven. The two replay issues present (both closed) still have the Phase 2 text and the former single lot. `OrderWindowDays` is not in the saved configuration yet (03-08 runs Install); a new instance of the class takes the default 7.

## Task Commits

1. **Task 1 (tracer, TDD): chain to headline, issueData and impacted object** - `7f56a50` (test, RED), `abb9ad9` (feat, GREEN)
2. **Task 2 (TDD): budget edges, long close, lot rule per zone** - `458bd6a` (test, RED), `c0c2ff3` (feat, GREEN)

**Plan metadata:** the `docs(03-07)` commit that adds this file.

Tracer feedback gate (interactive, `end-of-phase`, automated verify only): after `abb9ad9` the Task 1 compile and the three test classes ran again and passed. Tracer verified end-to-end, then Task 2.

## TDD record

IRIS `%UnitTest` output has no adapter in `tdd-red-evidence`, so RED was judged by reading the output; `workflow.tdd_mode` is not set.

- **RED Task 1** (`7f56a50`): run with a temporary, uncommitted change that only added an ignored fifth parameter to `Apply`, so the tests would reach their assertions instead of `<PARAMETER>`. `IssueTest` failed on the headline, the impacted lot, the missing impact keys, the zone object and the window refusals. `PipelineTest` passed (only the issue zone moved).
- **GREEN Task 1** (`abb9ad9`): the three classes passed.
- **RED Task 2** (`458bd6a`): `TestCloseWithLongIssueData` failed on "close Ok: issueData would be longer than 512 characters" and `TestExposedLotRule` on the DOCK lot and on RECEIVING and PICKING. `TestFitStaysUnder512`, `TestDescriptionLimit` and the new `PipelineTest` assertions passed at once: Task 1 had built that behaviour, so they are proof tests and not drivers.
- **GREEN Task 2** (`c0c2ff3`): full suite passed.
- **REFACTOR:** none.

## Files Created/Modified

- `src/BasketRisk/Issue/Operation.cls` - setting `OrderWindowDays`, `Texts` from the chain, `Counted`, `Pairs`, `Fit`, `DropLast`, `MergedData` through `Fit`, zone fallback in `CreateNew`
- `src/BasketRisk/Humidity/Exposure.cls` - `MostExposedLot` through `ExposedLots`, class comment
- `src/BasketRisk/Setup/Production.cls` - `Defaults` of the Operation: `OrderWindowDays` 7
- `src/BasketRisk/Test/IssueTest.cls` - real zones, expected values from the zone key, six new methods
- `src/BasketRisk/Test/PipelineTest.cls` - `ISSUEZONE`, window from the key, impact keys

## Decisions Made

No threshold, window, zone value, soft item or KPI definition was chosen or changed. The 7-day window is D-19; the field contents and shedding order are D-22 and the plan. See `key-decisions`.

## Deviations from Plan

### Auto-fixed Issues

None.

### Other differences

**1. TDD commit split:** each task has a `test(03-07)` RED commit before the `feat(03-07)` commit the plan names.

**2. Temporary stub for RED Task 1:** described in the TDD record; reverted before the test commit.

**3. Assertions beyond the plan:** the raise test overwrites description and `issueData` before the lower to show a fresh chain (D-21); the close and reopen tests check the impact keys against the zone key; `TestFitStaysUnder512` also covers many baskets, a header that cannot fit, and that no more rows than needed are left out. `TestResetRefusesBadPrefix` now uses `EMPTYZONE`, so the refusal can only come from the prefix.

`scripts/weather_up.sh` was not run: the weather-mock container was already up.

**Total deviations:** 0 auto-fixed. **Impact:** no change of scope or rules.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Known Stubs

None.

## Next Phase Readiness

- 03-08: restart the three BasketRisk hosts and run Install after the author's approval, then check the issue fields on the running production. `more` is above 0 on a real DOCK issue with a peak, so the check must accept that.
- 03-08 (README): the README does not yet describe the headline, the impact summary in `issueData` or `OrderWindowDays`.
- The impacted object is set when the issue is created. An issue that is reopened later keeps it, even if that lot is no longer the zone's first exposed lot at a new Today; the replay reset deletes the issues, so a restarted replay creates them anew.

---
*Phase: 03-zones-and-impact*
*Completed: 2026-12-03*

## Self-Check: PASSED

The five source files and this summary exist; commits `7f56a50`, `abb9ad9`, `458bd6a` and `c0c2ff3` are ancestors of HEAD. No file under `data/` or `scripts/` changed in this plan.
