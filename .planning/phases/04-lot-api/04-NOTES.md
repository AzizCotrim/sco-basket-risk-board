# Phase 4 notes

## Author decision: restart (Phase 4)

Date: 2026-12-03.

Question (04-03 Task 2): may the executor restart the three BasketRisk hosts now to load the 04-01
to 04-03 code, and which CallInterval should the Service keep afterwards? The orchestrator asked the
author in Portuguese with AskUserQuestion and relayed the answer to the executor.

Reply (the selected label, verbatim):

> Reiniciar, manter 2 (Recommended)

The option was presented as: restart the three BasketRisk hosts now and keep CallInterval 2. In the
terms of the plan this is "approved, CALL_INTERVAL_AFTER=keep-2":

APPROVED_RESTART=yes
CALL_INTERVAL_AFTER=keep-2

## Restart verification

Date: 2026-12-03. Restart at 18:39:31 UTC; replay complete at 18:44:58 UTC (Event Log of the Service).

Before the restart, with the replay complete, on the 04-01 to 04-04 code:

- `bash scripts/compile.sh` (whole tree): `@@COMPILE-ERRORS=0`
- `bash scripts/run_tests.sh` (13 classes, 120 methods passed, 0 failed): `All PASSED`. Classes:
  ImpactTest, IssueTest, LotZoneTest, MissingReadingTest, PipelineTest, ProductionTest,
  ReplayRetryTest, RiskTest, RuleTest, ServiceTest, WeatherTest, ZoneDataTest, ZoneTest.
- `python3 -I scripts/test_*.py`: test_check_humidity.py `Ran 26 tests` `OK`, test_lot_oracle.py
  `Ran 41 tests` `OK`, test_sensor_readings.py `Ran 9 tests` `OK`, test_weather_data.py
  `Ran 13 tests` `OK`, test_zone_oracle.py `Ran 17 tests` `OK`.

Health gate, read at 18:39:26 UTC, right before the restart: container `sco-ce-setup-sco-1` healthy,
`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@COMPLETE 1`, `sco-ce-setup-weather-mock-1` running.

N0 (`@@OTHER` before the restart): 0.

Restart: `Install()`, `Enable(0)`, `Enable(1)`, `Status()` in one session. The first `@@APPLY-OK`
below belongs to `Install()`, the next two to the two `Enable` calls. No `@@ENABLE-ERROR`, no
`@@APPLY-ERROR`.

```
@@APPLY-OK
INSTALL-OK
@@APPLY-OK
@@APPLY-OK
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=running detail=BasketRisk.Humidity.Process state=Alive
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=_SyncCall:14498 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
@@SETTING BasketRisk.Issue.Operation Host OrderWindowDays=7
@@SETTING BasketRisk.Issue.Operation Host ExpiryWindowDays=21
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

CallInterval stays at 2 (CALL_INTERVAL_AFTER=keep-2).

Board check, `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0`:

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

Report after the check, read at 18:45:06 UTC (`@@COMPLETE 1`, `@@OTHER 0`, no `@@DUP`; no PICKING
issue):

```
@@ISSUE BasketRisk-humidity-DOCK region=DOCK status=open severity=3 urgency=3 source=BasketRisk-humidity lot=7c6c1fec-05e8-4c04-864c-c1be8d6d942e peak=72.3 peakh=2026-11-22T10:00Z ce=3 lots=15 units=11563 orders=29 more=2 dlen=50 jlen=495
@@ISSUE BasketRisk-humidity-RECEIVING region=RECEIVING status=open severity=3 urgency=3 source=BasketRisk-humidity lot=RECEIVING peak=61.6 peakh=2026-11-26T15:00Z ce=1 lots=0 units=0 orders=0 more=0 dlen=46 jlen=234
@@ISSUE BasketRisk-humidity-STORAGE region=STORAGE status=open severity=2 urgency=2 source=BasketRisk-humidity lot=d9abe5f0-6cc5-4c2d-afac-3991f6893ea7 peak=- peakh=- ce=0 lots=23 units=24309 orders=29 more=0 dlen=50 jlen=504
```

Event Log of the BasketRisk hosts since 18:39:00 UTC: 6 information entries, no error, warning or
alert.

VERIFIED-RESTART=1

## Lot API verification

Date: 2026-12-03, on the running board (state A, replay complete at 2026-11-26T17:00, Today
2026-12-11, ExpiryWindowDays 21). Plan 04-07.

`bash scripts/check_lots.sh` (exit 0):

```
CHECK-LOTS-OK cases=13
```

Mutation run, `bash scripts/check_lots.sh --key <copy of the key with case 8 packable=1>` (exit 1):

```
CHECK-LOTS-FAIL
DIFF oracle key LOT-ORACLE-MATCH key.cases[7].body.packable: 1 in the file, 0 recomputed
DIFF 8 service.body.packable 1 0
DIFF 8 rest.body.packable 1 0
DIFF 8 sql.packable 1 0
```

Precondition stops (exit 2), from copies of the key: an extra PICKING hold in state A printed
`CHECK-LOTS-PRECONDITION the board is not in state A: ...`; a key without cases printed
`CHECK-LOTS-PRECONDITION the key ... has no case`.

Authentication, both endpoints (`/lots/next?item=PART004` and `/baskets/PROD002/packable`):

- no credentials: 401
- user `basketrisk-no-such-user`: 401

`bash scripts/run_tests.sh LotRuleTest LotServiceTest LotApiTest` (exit 0; 27 methods, 322
assertions passed, 0 failed):

```
    BasketRisk.Test.LotApiTest passed
    BasketRisk.Test.LotRuleTest passed
    BasketRisk.Test.LotServiceTest passed
All PASSED
```

The `check_lots.sh` run quoted in the README was made after these tests. The README commands of
"Lot API" were run again from the README text and printed exactly the outputs shown there.

VERIFIED-LOT-API=1

CallInterval: the author's choice of 04-03 is `CALL_INTERVAL_AFTER=keep-2`, so no setting was changed
and no host restarted. `Status()` shows `CallInterval=2`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`.

CALL-INTERVAL-UNCHANGED=2
