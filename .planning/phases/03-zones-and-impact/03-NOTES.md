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
