# Phase 3 notes

## Cycle preview (F1)

Run date: 2026-12-03, `python3 -I scripts/preview_cycle.py` (plan 03-01, Task 1). Temperatures are
rounded to 2 decimals, as in `data/sensor-readings.csv`. Rule settings and dew points come from
`data/humidity-expected.json` and `data/weather-replay.json`.

```text
PREVIEW warmest=0 storage_issues=1 max_rh=DOCK:84.51,RECEIVING:65.35,STORAGE:51.13,PICKING:44.66 dock_transitions=14 best_hour=2026-11-26T16:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=1 storage_issues=1 max_rh=DOCK:87.19,RECEIVING:66.62,STORAGE:51.61,PICKING:44.83 dock_transitions=14 best_hour=2026-11-26T16:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=2 storage_issues=1 max_rh=DOCK:89.57,RECEIVING:67.74,STORAGE:52.04,PICKING:45.00 dock_transitions=14 best_hour=2026-11-26T16:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=3 storage_issues=1 max_rh=DOCK:91.47,RECEIVING:68.62,STORAGE:52.37,PICKING:45.11 dock_transitions=13 best_hour=2026-11-26T16:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=4 storage_issues=1 max_rh=DOCK:92.68,RECEIVING:69.20,STORAGE:52.57,PICKING:45.16 dock_transitions=13 best_hour=2026-11-26T16:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=5 storage_issues=1 max_rh=DOCK:93.11,RECEIVING:69.38,STORAGE:52.63,PICKING:45.19 dock_transitions=16 best_hour=2026-11-26T16:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=6 storage_issues=1 max_rh=DOCK:92.68,RECEIVING:69.20,STORAGE:52.57,PICKING:45.16 dock_transitions=16 best_hour=2026-11-26T16:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=7 storage_issues=1 max_rh=DOCK:91.47,RECEIVING:68.62,STORAGE:52.37,PICKING:45.11 dock_transitions=18 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=8 storage_issues=1 max_rh=DOCK:89.57,RECEIVING:67.74,STORAGE:52.04,PICKING:45.00 dock_transitions=20 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=9 storage_issues=1 max_rh=DOCK:87.19,RECEIVING:66.62,STORAGE:51.61,PICKING:44.83 dock_transitions=20 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=10 storage_issues=1 max_rh=DOCK:84.51,RECEIVING:65.35,STORAGE:51.13,PICKING:44.66 dock_transitions=20 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=11 storage_issues=1 max_rh=DOCK:81.85,RECEIVING:64.05,STORAGE:50.62,PICKING:44.50 dock_transitions=20 best_hour=2026-11-26T18:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=12 storage_issues=1 max_rh=DOCK:79.13,RECEIVING:62.75,STORAGE:50.11,PICKING:44.33 dock_transitions=18 best_hour=2026-11-26T18:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=13 storage_issues=0 max_rh=DOCK:76.59,RECEIVING:61.55,STORAGE:49.64,PICKING:44.17 dock_transitions=18 best_hour=2026-11-26T18:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:-,PICKING:-
PREVIEW warmest=14 storage_issues=0 max_rh=DOCK:74.60,RECEIVING:60.55,STORAGE:49.24,PICKING:44.00 dock_transitions=20 best_hour=2026-11-26T18:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:-,PICKING:-
PREVIEW warmest=15 storage_issues=0 max_rh=DOCK:73.35,RECEIVING:59.78,STORAGE:48.93,PICKING:43.90 dock_transitions=20 best_hour=2026-11-21T22:00 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
PREVIEW warmest=16 storage_issues=0 max_rh=DOCK:72.16,RECEIVING:59.29,STORAGE:48.75,PICKING:43.84 dock_transitions=16 best_hour=2026-11-21T22:00 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
PREVIEW warmest=17 storage_issues=0 max_rh=DOCK:71.84,RECEIVING:59.14,STORAGE:48.69,PICKING:43.81 dock_transitions=14 best_hour=2026-11-22T00:00 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
PREVIEW warmest=18 storage_issues=0 max_rh=DOCK:72.16,RECEIVING:59.29,STORAGE:48.75,PICKING:43.84 dock_transitions=8 best_hour=2026-11-22T00:00 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
PREVIEW warmest=19 storage_issues=0 max_rh=DOCK:73.09,RECEIVING:59.78,STORAGE:48.93,PICKING:43.90 dock_transitions=8 best_hour=2026-11-22T01:00 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
PREVIEW warmest=20 storage_issues=0 max_rh=DOCK:74.60,RECEIVING:60.55,STORAGE:49.24,PICKING:44.00 dock_transitions=10 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:-,PICKING:-
PREVIEW warmest=21 storage_issues=0 max_rh=DOCK:76.59,RECEIVING:61.55,STORAGE:49.64,PICKING:44.17 dock_transitions=10 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:-,PICKING:-
PREVIEW warmest=22 storage_issues=1 max_rh=DOCK:79.00,RECEIVING:62.74,STORAGE:50.11,PICKING:44.33 dock_transitions=12 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW warmest=23 storage_issues=1 max_rh=DOCK:81.70,RECEIVING:64.03,STORAGE:50.62,PICKING:44.50 dock_transitions=14 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
PREVIEW-CONST storage_issues=1 max_rh=DOCK:81.70,RECEIVING:64.03,STORAGE:50.62,PICKING:44.50 dock_transitions=10 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
```

## Author decisions (F1, D-13, D-02)

Date: 2026-12-03 (plan 03-01, Task 2 checkpoint).

The orchestrator presented the three decisions to the author in Portuguese, stated that B is one-way
(the SCO scmodel API is create-only, so fixing a name or type later means wiping
`sco-ce-setup/external/dur`), and made this explicit suggestion:

> "A: 23, B: approve, C: approve"

What the suggestion meant:

- A: the warmest hour is 23 UTC (18h local).
- B: create the three objects as in the interfaces block of `03-01-PLAN.md`, with `lotRank` and
  `placement` as REQUIRED. This differs from `03-RESEARCH.md`, which suggested them as optional.
- C: keep the D-02 item to zone table.

The author's reply, verbatim:

> "vou seguir sua sugestao"

(Portuguese for "I will follow your suggestion".)

Effective answers:

WARMEST_HOUR_UTC=23
DATA_MODEL=approved
ITEM_ZONES=approved

`data/item-zones.csv` is unchanged.

## Approved data model (D-12, D-13)

SCO adds the `uid` primary key to every object itself, so `uid` is not listed as an attribute.
Every description below is exact and inside the SC-2647 character set.

### BasketRiskZone

Object description: `Warehouse zone of the Basket Risk Board humidity model. Synthetic values from data/zones.csv`

uid value: the zone id.

| Attribute | Type | Required | Description |
|---|---|---|---|
| `zoneName` | String | yes | `Display name of the zone` |
| `zoneTempC` | Numeric | yes | `Constant zone temperature in degrees C. Daily mean of the sensor readings and the value used in live mode` |
| `tdBaseC` | Numeric | yes | `Base dew point of the zone in degrees C` |
| `draftFactor` | Numeric | yes | `Share of outside air that reaches the zone, from 0 to 1. Higher is more exposed` |
| `exposureRank` | Integer | yes | `Exposure rank, 1 is the most exposed zone` |
| `softLotSlots` | Integer | no | `Lots per soft item that fit in this zone in the December peak; later lots go to the overflow zone` |
| `overflowZone` | String | no | `Zone id that takes the soft lots beyond the slots of this zone` |

MODEL_OBJECT=BasketRiskZone
MODEL_ATTR=BasketRiskZone.zoneName:String:1
MODEL_ATTR=BasketRiskZone.zoneTempC:Numeric:1
MODEL_ATTR=BasketRiskZone.tdBaseC:Numeric:1
MODEL_ATTR=BasketRiskZone.draftFactor:Numeric:1
MODEL_ATTR=BasketRiskZone.exposureRank:Integer:1
MODEL_ATTR=BasketRiskZone.softLotSlots:Integer:0
MODEL_ATTR=BasketRiskZone.overflowZone:String:0

### BasketRiskSensorReading

Object description: `Synthetic hourly temperature reading of a warehouse zone, made by the project sensor generator`

uid value: the zone id, a hyphen and the hour without separators (for example `DOCK-20261121T03`).

| Attribute | Type | Required | Description |
|---|---|---|---|
| `zoneId` | String | yes | `Zone of the reading. Foreign key to BasketRiskZone` |
| `hourUtc` | String | yes | `Hour of the reading in UTC, written like the weather replay hour` |
| `tempC` | Numeric | yes | `Zone air temperature in degrees C at that hour` |

MODEL_OBJECT=BasketRiskSensorReading
MODEL_ATTR=BasketRiskSensorReading.zoneId:String:1
MODEL_ATTR=BasketRiskSensorReading.hourUtc:String:1
MODEL_ATTR=BasketRiskSensorReading.tempC:Numeric:1

### BasketRiskLotZone

Object description: `Link from an inventory lot to the warehouse zone that holds it, computed by the setup from the loaded lots`

uid value: the lot uid.

| Attribute | Type | Required | Description |
|---|---|---|---|
| `lotId` | String | yes | `Lot in the zone. Foreign key to ProductInventory` |
| `zoneId` | String | yes | `Zone that holds the lot. Foreign key to BasketRiskZone` |
| `lotRank` | Integer | yes | `Rank of the lot among the lots of its item, by expiration date then uid` |
| `placement` | String | yes | `normal, or overflow when the home zone of a soft item has no slot left` |

MODEL_OBJECT=BasketRiskLotZone
MODEL_ATTR=BasketRiskLotZone.lotId:String:1
MODEL_ATTR=BasketRiskLotZone.zoneId:String:1
MODEL_ATTR=BasketRiskLotZone.lotRank:Integer:1
MODEL_ATTR=BasketRiskLotZone.placement:String:1

## Data model creation (D-14)

Date: 2026-12-03 (plan 03-03, Task 1). The three approved objects were created by
`BasketRisk.Setup.DataModel.Install` with direct `scmodelAPI.impl.CreateCustomObject` calls from an
IRIS session with fresh `%request`/`%response` stubs. Before the first create, `Definitions()` was
compared with the approved tables above (3 objects, 14 attributes, descriptions included): equal.
The REST fallback was not used.

First `bash scripts/setup_zones.sh` (creates the objects):

```text
SENSOR-READINGS rows=2112 zones=4 warmest=23 out=/home/aziz/projects/sco-basket-risk-board/data/sensor-readings.csv

Node: sco, Instance: IRIS

SC>

@@DATAMODEL-OK objects=3 created=3 added=0

SC>

@@ZONEDATA-OK zones=4 readings=0 lotzones=0

SC>

@@IRIS-END

SC>
SETUP-ZONES-OK zones=4 readings=0 lotzones=0
```

Second run (nothing created or added):

```text
SENSOR-READINGS rows=2112 zones=4 warmest=23 out=/home/aziz/projects/sco-basket-risk-board/data/sensor-readings.csv

Node: sco, Instance: IRIS

SC>

@@DATAMODEL-OK objects=3 created=0 added=0

SC>

@@ZONEDATA-OK zones=4 readings=0 lotzones=0

SC>

@@IRIS-END

SC>
SETUP-ZONES-OK zones=4 readings=0 lotzones=0
```

DATAMODEL_PATH=direct
ZONE_TABLE=SC_Data.BasketRiskZone
LOADER=sql
ZONE_IMPACT_OBJECT=accepted

Facts read back from SCO:

- Each object is the class `SC.Data.<objectName>` (superclass `SC.Core.Data.CustomObjectBase`) with
  the SQL table `SC_Data.<objectName>` (A3). Bound SQL `INSERT` and `DELETE` work on it (A6).
- SCO adds `uid` (String, required, maxLength 50), `recordCreatedTime` and `lastUpdatedTime`. Every
  custom `Numeric` attribute has scale 2 (A2).
- `CreateIssue` accepts `impactedObjectType` `BasketRiskZone` with `impactedObjectId` `RECEIVING`
  (create 201, delete 200; the test issue is gone afterwards) (A4, D-20).
- The generated classes hold all object and attribute descriptions exactly as approved. The scmodel
  read (`GetObjectDefinitionByName`, the same method the REST route calls) answers two of them
  changed: the BasketRiskZone object description reads `data zones.csv` instead of
  `data/zones.csv`, and `softLotSlots` reads `December peak later lots` instead of
  `December peak; later lots`. The two `Foreign key to` descriptions of BasketRiskSensorReading and
  the two of BasketRiskLotZone read back unchanged. `ZoneDataTest` compares descriptions with the
  class dictionary.

Production status after the setup (`BasketRisk.Setup.Production.Status`, read only, Apply not
called):

```text
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

Setup with the sensor readings (plan 03-03, Task 2):

```text
SENSOR-READINGS rows=2112 zones=4 warmest=23 out=/home/aziz/projects/sco-basket-risk-board/data/sensor-readings.csv

Node: sco, Instance: IRIS

SC>

@@DATAMODEL-OK objects=3 created=0 added=0

SC>

@@ZONEDATA-OK zones=4 readings=2112 lotzones=0

SC>

@@IRIS-END

SC>
SETUP-ZONES-OK zones=4 readings=2112 lotzones=0
```

NUMERIC_SCALE_OK=1

All 2112 temperatures of `data/sensor-readings.csv` read back as the same number
(`ZoneDataTest.TestNumericRoundTrip`). Two reloads gave the same zone and reading rows and left
ProductInventory (120), BOM (39) and SalesOrder with their counts. A bad row put into the container
copy of the readings (line 1000) was refused with its file and line, and the former 4 zones and 2112
readings stayed.

## Replay until candidates (D-26)

Date: 2026-12-03 (plan 03-08, Task 1). No default is chosen here; the hour is the author's decision.

```bash
python3 -I scripts/humidity_oracle.py --weather data/weather-replay.json --zones data/zones.csv \
    --readings data/sensor-readings.csv --grace "$(sed -n 's/^GRACE=//p' .planning/phases/02-humidity-pipeline/02-NOTES.md | head -n 1)" \
    --run 2026-12-11 --best-hours 10
```

Ranking: most open zone issues first, then most critical ones, then the earliest hour.

```text
BEST rank=1 hour=2026-11-26T17:00 open=3 critical=2 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
BEST rank=2 hour=2026-11-26T18:00 open=3 critical=2 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
BEST rank=3 hour=2026-11-26T15:00 open=2 critical=2 levels=DOCK:critical,RECEIVING:critical,STORAGE:-,PICKING:-
BEST rank=4 hour=2026-11-26T16:00 open=2 critical=2 levels=DOCK:critical,RECEIVING:critical,STORAGE:-,PICKING:-
BEST rank=5 hour=2026-11-21T15:00 open=2 critical=1 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
BEST rank=6 hour=2026-11-21T16:00 open=2 critical=1 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
BEST rank=7 hour=2026-11-22T06:00 open=2 critical=1 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
BEST rank=8 hour=2026-11-22T07:00 open=2 critical=1 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
BEST rank=9 hour=2026-11-22T08:00 open=2 critical=1 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
BEST rank=10 hour=2026-11-22T09:00 open=2 critical=1 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
```

Headlines of the open zone issues at ranks 1 to 3. Lots, baskets and orders are the zone key's
(`data/zone-expected.json`, Today 2026-12-11, 7-day window). The RH is that of the zone's last level
change up to the hour (the issue is written only then), recomputed with the same oracle with
`--run 2026-12-11@<hour>` into a scratch file; the committed key was not touched.

| Rank, hour | Zone | Level | Headline |
|---|---|---|---|
| 1 and 2, 2026-11-26T17:00 and 18:00 | DOCK | critical | `DOCK 62.4% critical: 15 lots, 5 baskets, 29 orders` |
| | RECEIVING | critical | `RECEIVING 61.6% critical: no exposed soft lots` |
| | STORAGE | alert | `STORAGE 50.6% alert: 23 lots, 5 baskets, 29 orders` |
| 3, 2026-11-26T15:00 | DOCK | critical | `DOCK 62.4% critical: 15 lots, 5 baskets, 29 orders` |
| | RECEIVING | critical | `RECEIVING 61.6% critical: no exposed soft lots` |

At ranks 5 and 6 the open issues are `DOCK 60.9% critical: 15 lots, 5 baskets, 29 orders` and
`RECEIVING 51.5% alert: no exposed soft lots`; at ranks 7 to 10 they are
`DOCK 64.5% critical: 15 lots, 5 baskets, 29 orders` and `RECEIVING 50.3% alert: no exposed soft lots`.

### Peak on a still-open issue (found while listing the candidates)

The issue is rewritten only on a level change (Phase 2 A3, kept by D-21 and D-24), so the peak stored
on an open issue is the one of that last change. Check (i) of `check_humidity.sh` compares every
issue with the zone's peak at the end of the run. Both agree for the two runs of the committed key,
but not at every candidate hour:

| Hour (rank) | Issue peak against zone peak |
|---|---|
| 2026-11-26T17:00 (1), 18:00 (2) | DOCK 72.3 (11-22T10) against 81.7 (11-26T17); RECEIVING 61.6 (11-26T15) against 64.0 (11-26T17) |
| 2026-11-26T15:00 (3) | DOCK 72.3 against 77.1 (11-26T15) |
| 2026-11-26T16:00 (4) | DOCK 72.3 against 81.4 (11-26T16); RECEIVING 61.6 against 63.8 (11-26T16) |
| 2026-11-21T15:00 (5), 16:00 (6), 2026-11-22T06:00 (7) | equal |
| 2026-11-22T07:00 (8), 08:00 (9), 09:00 (10) | DOCK 64.5 (11-22T06) against 67.7, 69.9, 71.4 |
| 2026-11-26T23:00 and 2026-12-11T23:00 (committed runs) | equal |

Episode counts agree at every listed hour. A simulation on a scratch copy of the check, with the
2026-11-26T17:00 run and issues carrying the peak of their last level change, ends with
`CHECK-HUMIDITY-FAIL` and four `DIFF issue` lines (peak and peakh of DOCK and RECEIVING); the same
simulation at 2026-11-22T06:00 ends with `CHECK-HUMIDITY-OK`. Nothing was changed for this: what
a still-open issue should show, and what the check should expect of it, is the author's decision.

## Author decision: replay until (D-26)

Date: 2026-12-03 (plan 03-08, Task 2 checkpoint).

The checkpoint was presented to the author in Portuguese. It listed the stale peak on a still-open
issue with options A, B and C, the candidate hours, and the production steps that need approval with
their consequences: on each restart the `BasketRisk-humidity-*` issues are deleted and recreated by
the replay and ZoneState is cleared (the presentation said that 2 such closed issues existed); other
issues, the 7 SCO hosts and the thresholds stay untouched; if Enable or Apply errors, the plan stops
and the decision returns to the author.

The orchestrator made this explicit suggestion: "11-26T17:00 com A", stated its cost (the board shows
the DOCK peak 72.3 while the real peak of the zone was 81.7), and gave as the matching example reply:

> `REPLAY_UNTIL=2026-11-26T17:00, PICO=A, approved`

The author's reply, verbatim:

> "pode seguir a sua sugestao"

(Portuguese for "you may follow your suggestion".)

The orchestrator read it as `REPLAY_UNTIL=2026-11-26T17:00, PICO=A, approved` (production steps 0 to 9
as listed) and told the author this reading before dispatching the executor.

REPLAY_UNTIL=2026-11-26T17:00
PICO=A
APPROVED_PRODUCTION_RUN=yes

What PICO=A means: the product stays as it is (D-21, D-24 and A3 unchanged). A still-open issue shows
the peak and the critical episode count as of its last level change. Check (i) of
`check_humidity.sh` therefore expects, for each open issue only, the peak and the episode count of the
zone's last transition in the answer key; closed issues, requests, zone state and the key itself are
compared as before. This is a change to the check written in the plan, approved by the author with
option A.

Read before any change (2026-12-03, read only): the 2 `BasketRisk-humidity-*` issues present are
DOCK and RECEIVING and both are open at this moment (the replay had reached 2026-11-25T20:00), not
closed as the presentation said. The approved restart deletes them in either state. `@@OTHER 0`.

## Production run, stopped after Install (2026-12-03)

Plan 03-08, Task 3. The run stopped at step 6 and no replay check was run. This is not the Phase 3
verification.

Done before the production change:

- Approved hour written as default (commit `389d08d`); key run `(2026-12-11, 2026-11-26T17:00)` added,
  `ORACLE-MATCH`, committed alone (`965ec5f`); the two earlier runs of the key are unchanged.
- Check (i) changed for PICO=A, failing host test first (`cc14e2b`), then the check (`e113154`).
- Health gate 2026-12-03T11:29:52Z: container healthy, weather-mock listed, `@@RUNNING 1`,
  `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`.
- `SETUP-ZONES-OK zones=4 readings=2112 lotzones=120`; `@@COMPILE-ERRORS=0`; full IRIS suite
  `All PASSED` (11 classes, 107 methods); host tests OK (26, 9, 13 and 17).
- Baseline 2026-12-03T11:30:34Z: N0 = `@@OTHER 0`.

`Install()` at 2026-12-03T11:30:42Z printed `@@APPLY-OK` and `INSTALL-OK`, and Status showed
`@@SETTING BasketRisk.Humidity.Service Host ReplayUntil=2026-11-26T17:00`, `@@JOBS-MISSING 0`,
`@@RUNNING 1`, `@@NEEDSUPDATE 0`. The expected line
`@@SETTING BasketRisk.Issue.Operation Host OrderWindowDays=7` is missing: the saved Operation item has
no settings at all. `Enable(0)`, `Enable(1)` and steps 7 to 9 were not run.

Cause (a defect of `BasketRisk.Setup.Production.DoInstall`): it reuses one variable `item` for the
three hosts and saves the production only after the loop. A setting added to an item that already
exists is lost when the variable moves to the next item, so only the last item (the Service) keeps its
new setting. Reproduced in memory, without any save: with the Operation item still referenced its
settings count is 1 after `AddSetting`; after the variable was moved to the Service item the same
count reads 0. Newly inserted items keep their settings (the Process settings of the first install are
there), so the defect shows on an upgrade of an existing install.

Effect now: none on behaviour. The Operation uses its compiled default `OrderWindowDays` 7, the
author's value.

Production as left (read 2026-12-03T11:31:32Z): container healthy; the three hosts enabled with a job
each; CallInterval 30; Today 2026-12-11; ReplayUntil 2026-11-26T17:00. The Apply of `Install()`
restarted the Service (and the Operation), so the replay was reset: the 2 earlier
`BasketRisk-humidity-*` issues are deleted, ZoneState was cleared and the replay runs again from
2026-11-20 at 30 s per hour (162 hours, about 81 minutes). `@@OTHER 0`.

Waiting for the author: how to get `OrderWindowDays` saved and continue. The README step that clears
`ReplayUntil` with an empty value (Check section) is still unproven; step 7 would prove it.

## Author decision: DoInstall fix after the stopped run

Date: 2026-12-03 (plan 03-08, Task 3 checkpoint after `Install()`).

The checkpoint was presented to the author in Portuguese with three options. Option A: fix
`DoInstall` with an IRIS test first (without saving the production), compile, run the full suite, run
`Install()` once more (one Apply that should add only `OrderWindowDays=7`), then N0,
`Enable(0)`/`Enable(1)` and steps 7 to 9. The other options were B and C. The author was also told that
the extra Apply and the approved restarts delete the humidity issues and clear ZoneState again, and was
told a correction: the 2 issues that existed before the first production change had been open, not
closed.

The author's reply, verbatim:

> "A, approved"

APPROVED_DOINSTALL_FIX=A

Read before any change (2026-12-03T11:41:40Z, read only): container healthy, weather-mock listed,
`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, `@@OTHER 0`. Compared with `Defaults()`, the one
setting missing from the saved production is `BasketRisk.Issue.Operation Host OrderWindowDays`.

## Phase 3 verification

Date: 2026-12-03 (plan 03-08, Task 3, resumed at step 6 with the author's "A, approved"). All times UTC.

### Install fix before the run

- Failing IRIS test first (commit `92f4a96`): `ProductionTest.TestAddDefaultsKeepsSettingsOnExistingItems`
  opens the saved production, adds a probe default in memory and never saves. Against the loop moved to
  `AddDefaults` without held references it failed for all three existing items. The saved production
  was read afterwards: no probe setting, Operation still without settings.
- Fix (commit `94a2161`): `AddDefaults` returns a reference to every item and `DoInstall` keeps them
  until `%Save`.
- Full compile `@@COMPILE-ERRORS=0`; full IRIS suite `All PASSED` (11 classes, 108 methods); host
  tests OK (26, 9, 13 and 17).
- Before the fix, steps 4 and 5 had already run (see "Production run, stopped after Install").

### Health gate and baseline

Gate at 2026-12-03T11:43:38Z: `docker inspect` printed `healthy`, `docker ps` listed
`sco-ce-setup-weather-mock-1`, and Status showed:

```text
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Humidity.Process state=Alive
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=SystemSignal:9687 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

### Install, second run (2026-12-03T11:43:44Z)

```text
@@APPLY-OK
INSTALL-OK
```

```text
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Humidity.Process state=Alive
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=SystemSignal:9687 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

The only difference between the `@@SETTING` lines before and after is
`@@SETTING BasketRisk.Issue.Operation Host OrderWindowDays=7`. This Apply did not restart the Service:
the replay went on (the Service logged no new start line and the zones advanced to 2026-11-21T02:00).

Baseline read at 2026-12-03T11:43:45Z, N0:

```text
@@OTHER 0
```

### Restart of the three BasketRisk hosts

`Enable(0)` at 2026-12-03T11:43:50Z:

```text
@@APPLY-OK
@@JOB BasketRisk.Issue.Operation enabled=0 jobs=0 status=- detail=- state=-
@@JOB BasketRisk.Humidity.Process enabled=0 jobs=0 status=- detail=- state=-
@@JOB BasketRisk.Humidity.Service enabled=0 jobs=0 status=- detail=- state=-
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

`Enable(1)` at 2026-12-03T11:43:54Z:

```text
@@APPLY-OK
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Humidity.Process state=Alive
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=SystemSignal:10952 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

### Full replay to the end of Today

`SetSettings` with CallInterval 1 and an empty ReplayUntil at 2026-12-03T11:44:00Z. The empty value was accepted: the
Service started with `until=-`, so the README step that clears `ReplayUntil` is proven and the README
did not change.

```text
@@APPLY-OK
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Humidity.Process state=Alive
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=SystemSignal:10973 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=-
```

`bash scripts/check_humidity.sh --today 2026-12-11 --wait 1500 --other 0`, 2026-12-03T11:44:04Z to 2026-12-03T11:53:10Z:

```text
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=-
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-12-11T23:00 transitions=24 issues=3 impact=3
```

Issues at the end of that replay:

```text
@@ISSUE BasketRisk-humidity-DOCK region=DOCK status=closed severity=2 urgency=2 source=BasketRisk-humidity lot=7c6c1fec-05e8-4c04-864c-c1be8d6d942e peak=81.7 peakh=2026-11-26T17:00Z ce=3 lots=15 units=11563 orders=29 more=2 dlen=47 jlen=492
@@ISSUE BasketRisk-humidity-RECEIVING region=RECEIVING status=closed severity=2 urgency=2 source=BasketRisk-humidity lot=RECEIVING peak=64.0 peakh=2026-11-26T17:00Z ce=1 lots=0 units=0 orders=0 more=0 dlen=43 jlen=229
@@ISSUE BasketRisk-humidity-STORAGE region=STORAGE status=closed severity=2 urgency=2 source=BasketRisk-humidity lot=d9abe5f0-6cc5-4c2d-afac-3991f6893ea7 peak=- peakh=- ce=0 lots=23 units=24309 orders=29 more=0 dlen=50 jlen=504
@@OTHER 0
```

### Demo state: replay until the approved hour

`SetSetting` ReplayUntil `2026-11-26T17:00` at 2026-12-03T11:53:21Z:

```text
@@APPLY-OK
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Humidity.Process state=Alive
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=SystemSignal:12352 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

`bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0`,
2026-12-03T11:53:25Z to 2026-12-03T11:56:14Z:

```text
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

One Report at 2026-12-03T11:56:17Z, saved while the board held that state:

```text
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
@@ZONE DOCK level=critical applied=critical ha=24 hc=13 hb=0 last=2026-11-26T17:00 rh=81.700 uid=BasketRisk-humidity-DOCK peak=81.700 peakh=2026-11-26T17:00 ce=3
@@ZONE PICKING level=- applied=- ha=0 hc=0 hb=162 last=2026-11-26T17:00 rh=44.496 uid=- peak=- peakh=- ce=0
@@ZONE RECEIVING level=critical applied=critical ha=23 hc=4 hb=0 last=2026-11-26T17:00 rh=64.032 uid=BasketRisk-humidity-RECEIVING peak=64.032 peakh=2026-11-26T17:00 ce=1
@@ZONE STORAGE level=alert applied=alert ha=2 hc=0 hb=0 last=2026-11-26T17:00 rh=50.616 uid=BasketRisk-humidity-STORAGE peak=- peakh=- ce=0
@@ISSUE BasketRisk-humidity-DOCK region=DOCK status=open severity=3 urgency=3 source=BasketRisk-humidity lot=7c6c1fec-05e8-4c04-864c-c1be8d6d942e peak=72.3 peakh=2026-11-22T10:00Z ce=3 lots=15 units=11563 orders=29 more=2 dlen=50 jlen=495
@@ISSUE BasketRisk-humidity-RECEIVING region=RECEIVING status=open severity=3 urgency=3 source=BasketRisk-humidity lot=RECEIVING peak=61.6 peakh=2026-11-26T15:00Z ce=1 lots=0 units=0 orders=0 more=0 dlen=46 jlen=234
@@ISSUE BasketRisk-humidity-STORAGE region=STORAGE status=open severity=2 urgency=2 source=BasketRisk-humidity lot=d9abe5f0-6cc5-4c2d-afac-3991f6893ea7 peak=- peakh=- ce=0 lots=23 units=24309 orders=29 more=0 dlen=50 jlen=504
@@OTHER 0
```

As decided with PICO=A, the open DOCK and RECEIVING issues show the peak of their last level change
(72.3 and 61.6) while the zones' peaks at the end of the run are 81.7 and 64.0. `more=2` on DOCK: two
store rows did not fit in `issueData`.

### Pace restored and production as left

`SetSetting` CallInterval 30 at 2026-12-03T11:56:24Z, then Status:

```text
@@APPLY-OK
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@SETTING BasketRisk.Issue.Operation Host OrderWindowDays=7
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Process Host AlertThreshold=50
@@SETTING BasketRisk.Humidity.Process Host CriticalThreshold=60
@@SETTING BasketRisk.Humidity.Process Host ConsecutiveHours=2
@@SETTING BasketRisk.Humidity.Process Host HoursToClose=2
@@SETTING BasketRisk.Humidity.Process Host TargetConfigName=BasketRisk.Issue.Operation
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Humidity.Process state=Alive
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11
@@SETTING BasketRisk.Humidity.Service Host LivePollSeconds=3600
@@SETTING BasketRisk.Humidity.Service Host SSLConfig=BasketRisk.OpenMeteo
@@SETTING BasketRisk.Humidity.Service Host TargetConfigName=BasketRisk.Humidity.Process
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=30
@@SETTING BasketRisk.Humidity.Service Host ReplayUntil=2026-11-26T17:00
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=SystemSignal:12814 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

Read at 2026-12-03T11:56:25Z: container healthy, `@@OTHER 0`. This last Apply restarted the Service, so the replay was
reset once more: the humidity issues of the demo state are deleted and are recreated while the replay
runs again from 2026-11-20 at 30 s per hour (162 hours, about 81 minutes). The board holds the demo
state again from about 13:18 on 2026-12-03, when Report shows `@@COMPLETE 1`.

Event log of the BasketRisk hosts from 11:30 to this read: no error and no alert; one warning at
11:43:12, "Service Class BasketRisk.Humidity.Service has been recompiled", from the compile that
preceded the restarts.

Still open: the author's look at the Workbench (Issue Management and Data Model).

VERIFIED-PHASE-3=1
