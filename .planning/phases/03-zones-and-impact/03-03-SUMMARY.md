---
phase: 03-zones-and-impact
plan: 03
subsystem: database
tags: [objectscript, sco-data-model, scmodel, custom-objects, bound-sql, csv-loader, D-12, D-13, D-14, D-16, D-17b, D-20]

requires:
  - phase: 03-zones-and-impact (plan 03-01)
    provides: data/zones.csv, scripts/gen_sensor_readings.py, the approved custom object definitions in 03-NOTES.md
  - phase: 02-humidity-pipeline
    provides: BasketRisk.Issue.Api, BasketRisk.Setup.Production.Out, scripts/iris.sh, compile.sh, run_tests.sh
provides:
  - SCO custom objects BasketRiskZone, BasketRiskSensorReading and BasketRiskLotZone (tables SC_Data.<objectName>)
  - SC_Data.BasketRiskZone with 4 rows and SC_Data.BasketRiskSensorReading with 2112 rows; BasketRiskLotZone empty
  - BasketRisk.Setup.DataModel (Definitions, ValidDescription, idempotent Install with read-back)
  - BasketRisk.Setup.ZoneData (Install, Clear, LoadZones, LoadReadings, Counts)
  - scripts/setup_zones.sh, one command that generates, copies, creates and loads
  - BasketRisk.Test.ZoneDataTest (7 methods)
affects: [03-05 lot zone link, 03-06 zone lookup, 03-07 zone issues, 03-08 verification, Phase 6 clean-clone bootstrap]

actuals:
  tokens: 10025       # chars/4 over the added lines of this plan's four code commits (40100 chars)
  tasks: 2
  commits: 4          # measured: git rev-list --count plan_head_before..plan_head_after
plan_head_before: 8f3bd04d1521831412881343841fa37ba9051268
plan_head_after: 028755a5a72a39acb341d842959f483451679b76

tech-stack:
  added: []
  patterns:
    - "SCO custom objects are created by script through scmodelAPI.impl with fresh %request/%response stubs, read first, stop at the first non-success"
    - "A CSV reload clears and loads in one transaction, fixed SQL with ? placeholders, errors name file and line"
    - "Exact descriptions are read from the generated class SC.Data.<objectName>, not from the scmodel read"

key-files:
  created:
    - src/BasketRisk/Setup/DataModel.cls
    - src/BasketRisk/Setup/ZoneData.cls
    - scripts/setup_zones.sh
    - src/BasketRisk/Test/ZoneDataTest.cls
  modified:
    - .planning/phases/03-zones-and-impact/03-NOTES.md

key-decisions:
  - "The direct scmodelAPI.impl create works from an IRIS session; the REST fallback was not used"
  - "Custom object tables are SC_Data.<objectName>; bound SQL INSERT and DELETE work, so the loader uses SQL (LOADER=sql)"
  - "CreateIssue accepts a BasketRiskZone row as impacted object, so the D-20 zone fallback is available to 03-07"
  - "The scmodel read answers '/' as a space and drops ';' in two descriptions; the generated classes hold the approved text, so nothing was recreated"

patterns-established:
  - "Setup classes report one @@NAME-OK or @@NAME-ERROR line; the shell script decides on those lines"

requirements-completed: [ZONE-01, ZONE-02]  # copied from the plan; REQUIREMENTS.md follows the shared-ID gate

coverage:
  - id: D1
    description: "The three approved custom objects exist in SCO with the approved attributes, types, required flags and class descriptions; a rerun creates nothing"
    requirement: ZONE-01
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ZoneDataTest#TestModelReadBack, #TestDescriptionsInCharset"
        status: pass
      - kind: other
        ref: "bash scripts/setup_zones.sh twice: second DATAMODEL line created=0 added=0"
        status: pass
    human_judgment: false
  - id: D2
    description: "How SCO shows the objects in the Workbench: the ER edges and the two descriptions the scmodel read alters"
    requirement: ZONE-01
    verification: []
    human_judgment: true
    rationale: "The Workbench page and ER diagram were not opened; only the API answers and the class dictionary were read"
  - id: D3
    description: "SC_Data.BasketRiskZone equals data/zones.csv (4 rows) and SC_Data.BasketRiskSensorReading equals data/sensor-readings.csv (2112 rows, 528 per zone, exact 2-decimal values)"
    requirement: ZONE-02
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ZoneDataTest#TestZonesEqualCsv, #TestReadingsEqualCsv, #TestNumericRoundTrip"
        status: pass
    human_judgment: false
  - id: D4
    description: "A rerun of the data setup gives the same rows and leaves ProductInventory (120), BOM (39) and SalesOrder unchanged"
    requirement: ZONE-02
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ZoneDataTest#TestReloadIsIdempotent"
        status: pass
      - kind: manual_procedural
        ref: "bad row at line 1000 of the container copy of sensor-readings.csv: @@ZONEDATA-ERROR naming file and line, 4 zones and 2112 readings kept"
        status: pass
    human_judgment: false
  - id: D5
    description: "A BasketRiskZone row is accepted as the impacted object of an issue (D-20, A4)"
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ZoneDataTest#TestZoneCanBeImpactedObject (create 201, delete 200)"
        status: pass
    human_judgment: false

duration: 8min
completed: 2026-12-03
status: complete
---

# Phase 3 Plan 03: Zone Data Model and Loader Summary

**Three approved SCO custom objects created by an idempotent ObjectScript script, with the 4 zones and 2112 hourly readings loaded by bound SQL and a zone row proven as an issue's impacted object**

## Performance

- **Duration:** about 8 min
- **Started:** 2026-12-03T10:34:30Z
- **Completed:** 2026-12-03T10:42Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments
- `BasketRiskZone`, `BasketRiskSensorReading` and `BasketRiskLotZone` exist in the SCO model. Before the one-way create, `Definitions()` was compared with the approved tables of 03-NOTES.md (3 objects, 14 attributes, descriptions included) and was equal. The first call succeeded.
- `bash scripts/setup_zones.sh` is the single setup command; a rerun creates nothing and reloads only the three BasketRisk tables, in one transaction.
- The open SCO facts of the phase (A1, A2, A3, A4, A6) are proven and recorded.

## Finding for the author: the scmodel read alters two descriptions

The generated classes hold every description exactly as approved. `GetObjectDefinitionByName` (the method behind the REST read) answers two of them changed:

| Where | Approved and stored in the class | Answered by the scmodel read |
|---|---|---|
| `BasketRiskZone` object description | `... Synthetic values from data/zones.csv` | `... Synthetic values from data zones.csv` |
| `BasketRiskZone.softLotSlots` | `... in the December peak; later lots go to the overflow zone` | `... in the December peak later lots go to the overflow zone` |

Names, types, required flags and the four `Foreign key to` descriptions read back unchanged. Nothing was recreated, reworded or deleted. The Workbench page was not opened, so what it shows for these two texts is not checked.

## Setup outputs

First run (creates):

```text
@@DATAMODEL-OK objects=3 created=3 added=0
@@ZONEDATA-OK zones=4 readings=0 lotzones=0
SETUP-ZONES-OK zones=4 readings=0 lotzones=0
```

Second run:

```text
@@DATAMODEL-OK objects=3 created=0 added=0
@@ZONEDATA-OK zones=4 readings=0 lotzones=0
SETUP-ZONES-OK zones=4 readings=0 lotzones=0
```

After Task 2, run twice in a row:

```text
@@DATAMODEL-OK objects=3 created=0 added=0
SETUP-ZONES-OK zones=4 readings=2112 lotzones=0
@@DATAMODEL-OK objects=3 created=0 added=0
SETUP-ZONES-OK zones=4 readings=2112 lotzones=0
```

The full IRIS output of the first, second and Task 2 runs is in 03-NOTES.md.

## Recorded facts (03-NOTES.md, "Data model creation (D-14)")

```text
DATAMODEL_PATH=direct
ZONE_TABLE=SC_Data.BasketRiskZone
LOADER=sql
ZONE_IMPACT_OBJECT=accepted
NUMERIC_SCALE_OK=1
```

Also read from SCO: each class extends `SC.Core.Data.CustomObjectBase`; SCO adds `uid` (String, required, maxLength 50), `recordCreatedTime` and `lastUpdatedTime`; custom `Numeric` attributes have scale 2.

## Production status

`BasketRisk.Setup.Production.Status` after the setup (read only, Apply never called): `@@JOBS-MISSING 0`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`.

## Task Commits

1. **Task 1 (tracer, TDD): data model, zone load, zone as impacted object** - `6b6bf52` (test, RED), `c64f97d` (feat, GREEN)
2. **Task 2 (TDD): sensor readings and idempotent reload** - `92c2239` (test, RED), `028755a` (feat, GREEN)

**Plan metadata:** the `docs(03-03)` commit that adds this file.

Tracer feedback gate: interactive, `end-of-phase`, automated verify only. The verify was re-run after the Task 1 commit and passed (`SETUP-ZONES-OK zones=4`, ZoneDataTest All PASSED) before Task 2 started.

## TDD record

IRIS `%UnitTest` output has no adapter in `tdd-red-evidence`, so RED was judged by reading the output (as in 03-02); `workflow.tdd_mode` is not set.

- **RED Task 1** (`6b6bf52`): weak. `TestDescriptionsInCharset` and `TestModelReadBack` failed with `<CLASS DOES NOT EXIST> BasketRisk.Setup.DataModel`, `TestZonesEqualCsv` with `Table 'SC_DATA.BASKETRISKZONE' not found`. These show absence, not a failed behaviour assertion. Only `TestZoneCanBeImpactedObject` failed on its assertion (`Unable to find BasketRiskZone with uid [RECEIVING]`).
- **GREEN Task 1** (`c64f97d`): 4 tests passed, after the two test corrections listed under Deviations.
- **RED Task 2** (`92c2239`): the three new tests failed on their assertions (readings absent: 0 rows instead of 2112, value not stored).
- **GREEN Task 2** (`028755a`): all 7 ZoneDataTest methods passed. The full suite (9 classes) also passed.
- **REFACTOR:** none.

## Files Created/Modified
- `src/BasketRisk/Setup/DataModel.cls` - approved definitions, SC-2647 character check, read-first create, read-back of names, types and required flags
- `src/BasketRisk/Setup/ZoneData.cls` - scoped delete and bound SQL load of zones and readings
- `scripts/setup_zones.sh` - generator, data copy, model, load, `SETUP-ZONES-OK` or `SETUP-ZONES-FAIL`
- `src/BasketRisk/Test/ZoneDataTest.cls` - charset, model read-back, rows equal the CSVs, numeric round trip, reload, zone as impacted object
- `.planning/phases/03-zones-and-impact/03-NOTES.md` - create path, facts, setup outputs

## Decisions Made
No author decision was taken or changed. The object definitions are the ones approved in 03-01. The four execution facts are in `key-decisions`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Zone query of the new test matched no row**
- **Found during:** Task 1
- **Issue:** `WHERE uid > ?` bound with an empty string, which SQL reads as NULL
- **Fix:** fixed SELECT ordered by uid, without the condition
- **Files modified:** src/BasketRisk/Test/ZoneDataTest.cls
- **Committed in:** `c64f97d`

**2. [Rule 1 - Bug] Description comparison used the altering scmodel read**
- **Found during:** Task 1
- **Issue:** `TestModelReadBack` failed on two descriptions that the scmodel read changes (see the finding above)
- **Fix:** descriptions are compared exactly with `%Dictionary.ClassDefinition` and `%Dictionary.PropertyDefinition` of `SC.Data.<objectName>`; names, types and required flags are still checked through the scmodel read
- **Files modified:** src/BasketRisk/Test/ZoneDataTest.cls
- **Committed in:** `c64f97d`

**3. [Rule 2 - Missing Critical] Reload wrapped in one transaction**
- **Found during:** Task 1
- **Issue:** a bad CSV row after the delete would leave the tables empty or half loaded
- **Fix:** `ZoneData.Install` runs delete and load in one transaction and rolls back on any error
- **Files modified:** src/BasketRisk/Setup/ZoneData.cls
- **Verification:** bad row at line 1000 refused, former rows kept
- **Committed in:** `c64f97d`, readings added in `028755a`

**4. TDD commit split:** each task has a `test(03-03)` RED commit before the `feat(03-03)` commit the plan names.

---

**Total deviations:** 3 auto-fixed (2 bugs in the new test, 1 missing safety), plus the commit split.
**Impact on plan:** no change to objects, thresholds or data. No scope creep.

## Issues Encountered
None beyond the items above.

## Known Stubs
None. `SC_Data.BasketRiskLotZone` is empty by design until 03-05 builds the lot links.

## Next Phase Readiness
- 03-05: `ZoneData.Install` deletes `SC_Data.BasketRiskLotZone` too, and `ZoneDataTest.TestReloadIsIdempotent` calls it. Once the lot link build exists, it has to run inside or after this reload, or a test run leaves the links empty.
- 03-06: `SC_Data.BasketRiskZone` and `SC_Data.BasketRiskSensorReading` are loaded; the zone temperature column is `zoneTempC`.
- 03-07: a `BasketRiskZone` row works as `impactedObjectType` / `impactedObjectId`.
- A fresh clone runs `bash scripts/compile.sh` and then `bash scripts/setup_zones.sh`. Creating the objects on an empty instance through the script as a whole was exercised once, here.

## User Setup Required

None - no external service configuration required.

---
*Phase: 03-zones-and-impact*
*Completed: 2026-12-03*

## Self-Check: PASSED

The six plan files exist and commits 6b6bf52, c64f97d, 92c2239 and 028755a are ancestors of HEAD. The final run of both tasks' verify commands passed.
