---
phase: 03-zones-and-impact
plan: 05
subsystem: database
tags: [objectscript, bound-sql, lot-zone, overflow-rule, impact-chain, bom, sales-orders, unittest, D-03, D-05, D-18, D-19, D-22, D-24, D-28]

requires:
  - phase: 03-zones-and-impact (plan 03-03)
    provides: SCO custom objects BasketRiskZone and BasketRiskLotZone, BasketRisk.Setup.ZoneData, scripts/setup_zones.sh
  - phase: 03-zones-and-impact (plan 03-04)
    provides: data/zone-expected.json written by scripts/zone_oracle.py before this code
provides:
  - BasketRisk.Setup.LotZone.Build, which writes one SC_Data.BasketRiskLotZone row for each of the 120 lots
  - BasketRisk.Humidity.Exposure.ExposedLots(zoneId, refDate, .lots)
  - BasketRisk.Humidity.Impact.Chain(zoneId, today, windowDays, .chain)
  - The zone data reload (ZoneData.Install, setup_zones.sh) ends with the lot links built
  - BasketRisk.Test.LotZoneTest (6 methods) and BasketRisk.Test.ImpactTest (7 methods)
  - README section "Zones and impact"
affects: [03-06 zone lookup, 03-07 issue headline and issueData, 03-08 verification, Phase 4 Lot API, Phase 5 briefing, Phase 6 clean-clone bootstrap]

actuals:
  tokens: 10042       # chars/4 over the added lines of the five code and README commits (40169 chars)
  tasks: 3
  commits: 5          # measured: git rev-list --count plan_head_before..plan_head_after
plan_head_before: 07e65d1f4415f523b615085eed0fb23bf7fc5c9a
plan_head_after: 444faba84c68da0f4e734b495ccbfbc7442c453e

tech-stack:
  added: []
  patterns:
    - "The impact rules live in one service class that returns the full uncut chain; callers only summarize it"
    - "A query loop is followed by an SQLCODE check, so a result cut off by a fetch error is an error"
    - "The zone data reload and the lot link build share one transaction"

key-files:
  created:
    - src/BasketRisk/Setup/LotZone.cls
    - src/BasketRisk/Humidity/Impact.cls
    - src/BasketRisk/Test/ImpactTest.cls
    - src/BasketRisk/Test/LotZoneTest.cls
  modified:
    - src/BasketRisk/Humidity/Exposure.cls
    - src/BasketRisk/Setup/ZoneData.cls
    - scripts/setup_zones.sh
    - README.md

key-decisions:
  - "Executor choice, not an author rule: LotZone.Build refuses a lot without expirationDate, as the zone oracle does; the current data has none"
  - "Impact.Chain returns the stored zone uid and takes a window of 1 to 999 days; a zone lists every basket that uses an exposed item, also with 0 affected orders (03-04 reading)"
  - "The CSV reader methods Open, Fields and BadLine of Setup.ZoneData are public so Setup.LotZone reuses them"

patterns-established:
  - "Chain arrays are already in display order: baskets by affected orders then id, orders by uid, stores by earliest date then id"

requirements-completed: [ZONE-03, ZONE-04, ISS-03]  # copied from the plan; REQUIREMENTS.md follows the shared-ID gate

coverage:
  - id: D1
    description: "Every one of the 120 lots has exactly one BasketRiskLotZone row; zone, rank and placement equal the key (DOCK 15, RECEIVING 45, STORAGE 30, PICKING 30)"
    requirement: ZONE-03
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh LotZoneTest#TestEveryLotLinkedOnce, #TestRowsEqualKey, #TestCountsPerZone, #TestZeroQuantityLotsHaveZone, #TestBuildIsIdempotent"
        status: pass
    human_judgment: false
  - id: D2
    description: "Only lots of the five soft items, with stock and not expired at Today, are exposed"
    requirement: ZONE-04
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ImpactTest#TestSoftOnly, #TestDockChainMatchesKey"
        status: pass
    human_judgment: false
  - id: D3
    description: "Impact.Chain equals the key for the four zones at Today 2026-12-11; the DOCK order count equals an independent COUNT(DISTINCT) SQL; totals are distinct; bad input is refused"
    requirement: ISS-03
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ImpactTest#TestChainMatchesKeyAllZones, #TestOrderCountIndependentSql, #TestTotalIsDistinct, #TestWindowDays, #TestInputErrors"
        status: pass
    human_judgment: false
  - id: D4
    description: "One setup command loads zones, readings and the 120 lot links and repeats identically; a refused item table keeps the former rows"
    requirement: ZONE-03
    verification:
      - kind: other
        ref: "bash scripts/setup_zones.sh twice: SETUP-ZONES-OK zones=4 readings=2112 lotzones=120 both times"
        status: pass
      - kind: integration
        ref: "scripts/run_tests.sh LotZoneTest#TestReloadBuildsLinks"
        status: pass
      - kind: manual_procedural
        ref: "container copy of item-zones.csv without PART012: @@LOTZONE-ERROR naming the item, 4 zones, 2112 readings and 120 links kept"
        status: pass
    human_judgment: false
  - id: D5
    description: "README section Zones and impact: overflow rule, exposure, order window with overdue orders, setup command, synthetic data"
    requirement: ZONE-03
    verification:
      - kind: other
        ref: "grep of README.md: section heading, 'for lack of space', 'setup_zones.sh', 'overdue'"
        status: pass
    human_judgment: true
    rationale: "The grep proves presence only; whether the text is clear to a judge needs a reader"

duration: 4min
completed: 2026-12-03
status: complete
---

# Phase 3 Plan 05: Lot Zones and Impact Chain Summary

**The 120 loaded lots are linked to their zones by the setup, and `BasketRisk.Humidity.Impact.Chain` returns exposed lots, baskets, open orders and stores per zone, equal to the answer key written beforehand (DOCK: 15 lots, 11563 units, 5 baskets, 29 orders, 9 stores).**

## Performance

- **Duration:** about 4 min from the recorded start, context reading not included
- **Started:** 2026-12-03T10:53:18Z
- **Completed:** 2026-12-03T10:57Z (code and verification)
- **Tasks:** 3
- **Files modified:** 8

## Accomplishments

- `BasketRisk.Setup.LotZone.Build` ranks each item's lots by expiration date then uid and applies the overflow rule with `softLotSlots` and `overflowZone` read from `BasketRiskZone`. The soft list is read from `Exposure.SOFTPRODUCTS` only.
- `Exposure.ExposedLots` lists a zone's exposed soft lots. `MostExposedLot` is unchanged.
- `Impact.Chain` holds the order rules with bound SQL. A zone without exposed lots gives an empty chain.
- `ZoneData.Install` rebuilds the links inside the reload transaction, so running `ZoneDataTest` no longer leaves them empty.

## Setup and test outputs

```text
@@LOTZONE-OK lots=120 DOCK=15 RECEIVING=45 STORAGE=30 PICKING=30
@@ZONEDATA-OK zones=4 readings=2112 lotzones=120
SETUP-ZONES-OK zones=4 readings=2112 lotzones=120
```

`bash scripts/run_tests.sh ZoneDataTest LotZoneTest ImpactTest`: All PASSED (ZoneDataTest 7, LotZoneTest 6, ImpactTest 7 methods).

## Full suite and expected red window

`bash scripts/run_tests.sh` (all 11 classes) after the last code commit. Only the two methods that 03-06 closes are red, with the same counts as in 03-04:

| Test method | Failed assertions |
|---|---|
| `BasketRisk.Test.RuleTest:TestAnswerKeyReplay` | 290 |
| `BasketRisk.Test.PipelineTest:TestTracerWeatherToIssue` | 1 |

Host tests (`test_zone_oracle`, `test_sensor_readings`, `test_check_humidity`, `test_weather_data`): OK. After the suite the tables hold 4 zones, 2112 readings and 120 links.

Production status (read only, Apply never called): `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`.

## Task Commits

1. **Task 1 (tracer, TDD): DOCK chain end to end** - `42b27f8` (test, RED), `77fa4eb` (feat, GREEN)
2. **Task 2 (TDD): setup hook and full tests** - `d1f7403` (test, RED), `e54af6e` (feat, GREEN)
3. **Task 3: README section** - `444faba` (docs)

**Plan metadata:** the `docs(03-05)` commit that adds this file.

Tracer feedback gate (interactive, `end-of-phase`, automated verify only): after `77fa4eb` the Task 1 compile, `LotZone.Build` and `ImpactTest` ran again and passed. Tracer verified end-to-end, then Task 2.

## TDD record

IRIS `%UnitTest` output has no adapter in `tdd-red-evidence`, so RED was judged by reading the output (as in 03-02 and 03-03); `workflow.tdd_mode` is not set.

- **RED Task 1** (`42b27f8`): `TestDockChainMatchesKey` ran and failed on its five planned count assertions (no lot links), then stopped on `<METHOD DOES NOT EXIST>` for `ExposedLots`.
- **GREEN Task 1** (`77fa4eb`): passed.
- **RED Task 2** (`d1f7403`): `LotZoneTest.TestReloadBuildsLinks` failed on its assertion (0 links after the reload); `TestRowsEqualKey` and `TestZeroQuantityLotsHaveZone` failed because of the emptied table. The six new `ImpactTest` methods passed at once: Task 1 had already built the chain for any zone, so they are proof tests (D-28), not drivers of new behaviour.
- **GREEN Task 2** (`e54af6e`): all 20 methods of the three classes passed.
- **REFACTOR:** none.

## Files Created/Modified

- `src/BasketRisk/Setup/LotZone.cls` - rank, overflow placement, rewrite of `BasketRiskLotZone`, `@@LOTZONE-OK`
- `src/BasketRisk/Humidity/Impact.cls` - the chain of a zone
- `src/BasketRisk/Humidity/Exposure.cls` - `ExposedLots`
- `src/BasketRisk/Setup/ZoneData.cls` - calls `LotZone.Build`; CSV reader methods made public
- `scripts/setup_zones.sh` - requires `@@LOTZONE-OK`
- `src/BasketRisk/Test/LotZoneTest.cls`, `src/BasketRisk/Test/ImpactTest.cls` - key comparison, independent SQL, edges
- `README.md` - section "Zones and impact"

## Decisions Made

No threshold, window, zone value, soft item or placement was chosen or changed. The implementation choices are in `key-decisions`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] LotZone.Build refuses more bad input and is one transaction**
- **Found during:** Task 1
- **Issue:** the plan names a missing item and an overflow zone that is not a zone. A repeated item, an unknown zone in the item table, a lot without expiration date, empty zone or lot tables, or a zone with only one of `softLotSlots` and `overflowZone` would also give wrong or partial links.
- **Fix:** each is an error; delete and inserts run in one transaction
- **Files modified:** src/BasketRisk/Setup/LotZone.cls
- **Committed in:** `77fa4eb`

**2. [Rule 2 - Missing Critical] Query loops check SQLCODE after the last row**
- **Found during:** Task 1
- **Fix:** a fetch error is returned as an error status instead of a shorter result
- **Files modified:** src/BasketRisk/Setup/LotZone.cls, src/BasketRisk/Humidity/Exposure.cls, src/BasketRisk/Humidity/Impact.cls
- **Committed in:** `77fa4eb`

**3. [Rule 3 - Blocking] CSV reader of ZoneData made public**
- **Found during:** Task 1
- **Issue:** `Open`, `Fields` and `BadLine` were private, so LotZone could not reuse them
- **Fix:** removed `[ Private ]`; `ZoneData.cls` therefore changed already in Task 1
- **Committed in:** `77fa4eb`

**4. TDD commit split:** each of Tasks 1 and 2 has a `test(03-05)` RED commit before the `feat(03-05)` commit the plan names.

**Total deviations:** 3 auto-fixed (2 missing checks, 1 blocking) and the commit split. **Impact:** no change of scope or rules.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Known Stubs

None.

## Next Phase Readiness

- 03-06: unchanged scope; `Zones.cls` is still the hard-coded table. The red window above is its to close.
- 03-07: `Impact.Chain` gives everything for the headline and `issueData`; the first element of `ExposedLots` (`chain.firstLot`) is the impacted lot, `""` when the zone has none. The README describes the chain but not yet its appearance in an issue.
- The links are static (D-05): after reloading CrunchCo lots, `bash scripts/setup_zones.sh` must run again, and every inventory item needs a row in `data/item-zones.csv`.

---
*Phase: 03-zones-and-impact*
*Completed: 2026-12-03*

## Self-Check: PASSED

The eight plan files exist and commits 42b27f8, 77fa4eb, d1f7403, e54af6e and 444faba are ancestors of HEAD.
