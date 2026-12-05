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

## Author decision: board restart (G-04-2)

Date: 2026-12-03.

Question (04-11 Task 1), asked by the orchestrator in Portuguese with AskUserQuestion, verbatim:

> Plano 04-11: posso reiniciar os três hosts BasketRisk (Enable 0, depois Enable 1) para o Service de umidade rodar o código do 04-10 e gravar o estado do board? As issues BasketRisk-humidity- são apagadas e reconstruídas (cerca de 5,5 min com CallInterval 2, board parcial no Workbench nesse intervalo). Nenhuma configuração muda, nenhum container é recriado, nenhum host do SCO é tocado. Com "Agora não", os planos 04-12 e 04-13 esperam e o gap G-04-2 continua aberto.

Reply (the selected label, verbatim):

> Reiniciar, manter 2 (Recommended)

Option text, verbatim:

> Reinicia agora, CallInterval continua 2, e depois verifica o state A e o BoardState completo em 2026-11-26T17:00.

In the terms of the plan this is "approved":

APPROVED_BOARD_RESTART=yes

## Board restart verification (G-04-2)

Date: 2026-12-03 (local; the times below are UTC, 2026-12-04). Restart at 00:14:30 UTC; replay
complete at 00:19:57 UTC (Event Log of the Service).

Precondition (04-10 complete), checked read-only before the restart; `compile.sh` and `run_tests.sh`
were not run again, because a precondition check must not write to the instance:

- `db57f78` and `49beecd` are in HEAD; `src/`, `scripts/` and `data/` are unchanged since `49beecd`,
  the commit on which 04-10-SUMMARY.md records `@@COMPILE-ERRORS=0` and `All PASSED` for
  ReplayRetryTest, ServiceTest, MissingReadingTest and PipelineTest.
- IRIS holds compiled `BasketRisk.Humidity.BoardState` and `BasketRisk.Humidity.Service` (with
  `BoardIncomplete`); their exported text equals `src/` apart from blank lines and the generated
  storage block of BoardState.
- `BasketRisk_Humidity.BoardState` had 0 rows.

Health gate, read at 00:14:30 UTC, right before the restart: container `sco-ce-setup-sco-1` healthy,
`sco-ce-setup-weather-mock-1` running, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@COMPLETE 1`.

N0 (`@@OTHER` before the restart): 0.

Restart: `Enable(0)`, `Enable(1)`, `Status()` in one session, once. No `@@ENABLE-ERROR`, no
`@@APPLY-ERROR`.

```
@@APPLY-OK
@@APPLY-OK
@@ITEMS 10
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@SETTING BasketRisk.Issue.Operation Host OrderWindowDays=7
@@SETTING BasketRisk.Issue.Operation Host ExpiryWindowDays=21
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Process Host AlertThreshold=50
@@SETTING BasketRisk.Humidity.Process Host CriticalThreshold=60
@@SETTING BasketRisk.Humidity.Process Host ConsecutiveHours=2
@@SETTING BasketRisk.Humidity.Process Host HoursToClose=2
@@SETTING BasketRisk.Humidity.Process Host TargetConfigName=BasketRisk.Issue.Operation
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=running detail=_SyncCall:7786 state=Alive
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11
@@SETTING BasketRisk.Humidity.Service Host LivePollSeconds=3600
@@SETTING BasketRisk.Humidity.Service Host SSLConfig=BasketRisk.OpenMeteo
@@SETTING BasketRisk.Humidity.Service Host TargetConfigName=BasketRisk.Humidity.Process
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
@@SETTING BasketRisk.Humidity.Service Host ReplayUntil=2026-11-26T17:00
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=_SyncCall:7787 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
@@SSL 1
```

Board check, `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0`
(exit 0):

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

Board row of `BasketRisk.Humidity.Service`, read by bound SQL on `BasketRisk_Humidity.BoardState`
(Complete, LastHour):

```
@@BOARDROW 1 2026-11-26T17:00
```

CallInterval after the check, from `Status()` (`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`):

```
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

Report after the check, read at 00:20:12 UTC (`@@COMPLETE 1`, `@@OTHER 0`, no `@@DUP`; no PICKING
issue): DOCK and RECEIVING open critical, STORAGE open alert, the same three issue lines as in
"Restart verification". Event Log of the BasketRisk hosts since 00:14:00 UTC: 5 information entries,
no error, warning or alert.

VERIFIED-BOARD-RESTART=1

## Humidity board verification (G-04-2)

Date: 2026-12-03 (local; 2026-12-04 UTC). Plan 04-13, on the running board (state A, replay complete
at 2026-11-26T17:00, persisted board complete). No host was restarted, enabled or disabled and no
setting was changed.

`bash scripts/check_lots.sh` (exit 0):

```
CHECK-LOTS-OK cases=13
```

Precondition stop (exit 2), `bash scripts/check_lots.sh --key <copy of the key with states.A.board.complete=false>`:

```
CHECK-LOTS-PRECONDITION the humidity board is not the key's state A board: it is @@LOT-BOARD complete=1 lastHour=2026-11-26T17:00, the key needs @@LOT-BOARD complete=0 lastHour=2026-11-26T17:00
```

Mutation run (exit 1), `bash scripts/check_lots.sh --key <copy of the key with humidityBoard.lastHour of case 1 set to 2026-11-26T16:00>`:

```
CHECK-LOTS-FAIL
DIFF oracle key LOT-ORACLE-MATCH key.cases[0].body.humidityBoard.lastHour: '2026-11-26T16:00' in the file, '2026-11-26T17:00' recomputed
DIFF 1 service.body.humidityBoard.lastHour 2026-11-26T16:00 2026-11-26T17:00
DIFF 1 rest.body.humidityBoard.lastHour 2026-11-26T16:00 2026-11-26T17:00
```

`python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json` (exit 0):

```
OPENAPI-KEYS-OK cases=13
```

Full suite, the run of plan 04-12 (04-12-SUMMARY.md; not run again here, `src/`, `data/` and `docs/`
are unchanged since its last code commit `73711f8`): `bash scripts/run_tests.sh`, exit 0, 159 test
methods passed.

```
    BasketRisk.Test.ImpactTest passed
    BasketRisk.Test.IssueTest passed
    BasketRisk.Test.LotApiTest passed
    BasketRisk.Test.LotRuleTest passed
    BasketRisk.Test.LotServiceTest passed
    BasketRisk.Test.LotZoneTest passed
    BasketRisk.Test.MissingReadingTest passed
    BasketRisk.Test.PipelineTest passed
    BasketRisk.Test.ProductionTest passed
    BasketRisk.Test.ReplayRetryTest passed
    BasketRisk.Test.RiskTest passed
    BasketRisk.Test.RuleTest passed
    BasketRisk.Test.ServiceTest passed
    BasketRisk.Test.WeatherTest passed
    BasketRisk.Test.ZoneDataTest passed
    BasketRisk.Test.ZoneTest passed
  BasketRisk/Test passed
All PASSED
```

The README commands of "Lot API" (Try it and Check) were run from the README text, their output was
pasted by script, and a second run printed exactly the outputs shown there.

VERIFIED-HUMIDITY-BOARD=1

## Author decision: restart for the board rule (G-04-9)

Date: 2026-12-04 (local; 2026-12-05 UTC).

Question (04-17 Task 1), asked by the orchestrator in Portuguese with an interactive question. The
executor received it from the orchestrator as this summary, not as the verbatim text: may the three
BasketRisk hosts be restarted now (Enable 0, then Enable 1) so that production runs the 04-14, 04-15
and 04-19 code; only `BasketRisk-humidity-` issues are deleted and rebuilt in about 5.5 min; the
board is partial and the lot answers say `complete: false` meanwhile; CallInterval stays 2; no
container is recreated and no SCO host is touched. The other option was "Agora não".

Reply (the selected label, verbatim):

> Reiniciar agora (Recommended)

In the terms of the plan this is "restart" / "approved":

APPROVED_RULE_RESTART=yes

Jobs of the Service and the Process before the restart, read by the job line (`Ens.Job` query
`Enumerate`) at 2026-12-05T01:21:18Z, after the 04-19 compile (2026-12-05T01:10:46Z) and before any
production change:

PRE-RESTART-JOB BasketRisk.Humidity.Process 1055
PRE-RESTART-JOB BasketRisk.Humidity.Service 1056

## Restart verification for the board rule (G-04-9)

Date: 2026-12-04 (local; the times below are UTC, 2026-12-05). Restart at 01:21:32 UTC; replay
complete at 01:27:00 UTC (Event Log of the Service).

Precondition (04-19 complete), checked read-only before the restart, as in 04-11; `compile.sh` and
`run_tests.sh` were not run again, because a precondition check must not write to the instance:

- `44e5c06`, `9c71753`, `c18eaad`, `c34e36f` and `ba618b7` are in HEAD; `src/`, `scripts/` and
  `data/` are unchanged since `ba618b7`. 04-19-SUMMARY.md records `@@COMPILE-ERRORS=0`, finished at
  2026-12-05T01:10:46Z, and `All PASSED` for ReplayRetryTest, ServiceTest, MissingReadingTest and
  PipelineTest (42 methods).
- The text of the 12 `BasketRisk.Humidity` classes held by IRIS equals `src/` apart from blank
  lines, trailing spaces and the generated storage blocks (BoardState, Process, Sample,
  SampleResponse, ZoneState). `%Dictionary.CompiledClass.TimeChanged` of Service, Process and
  SampleResponse reads `67909,4246.05` (2026-12-05 01:10:46).

Health gate, read at 01:21:07 UTC: container `sco-ce-setup-sco-1` healthy,
`sco-ce-setup-weather-mock-1` running, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`,
`@@COMPLETE 1`.

N0 (`@@OTHER` before the restart): 0.

Before the restart the board row read `1 2026-11-26T17:00` and the newest Service source line was of
2026-12-04 23:22:41.112, earlier than the 04-19 compile.

Restart: `Enable(0)`, `Enable(1)`, `Status()` in one session, once. No `@@ENABLE-ERROR`, no
`@@APPLY-ERROR`.

```
@@APPLY-OK
@@APPLY-OK
@@ITEMS 10
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@SETTING BasketRisk.Issue.Operation Host OrderWindowDays=7
@@SETTING BasketRisk.Issue.Operation Host ExpiryWindowDays=21
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Process Host AlertThreshold=50
@@SETTING BasketRisk.Humidity.Process Host CriticalThreshold=60
@@SETTING BasketRisk.Humidity.Process Host ConsecutiveHours=2
@@SETTING BasketRisk.Humidity.Process Host HoursToClose=2
@@SETTING BasketRisk.Humidity.Process Host TargetConfigName=BasketRisk.Issue.Operation
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=running detail=_SyncCall:12344 state=Alive
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11
@@SETTING BasketRisk.Humidity.Service Host LivePollSeconds=3600
@@SETTING BasketRisk.Humidity.Service Host SSLConfig=BasketRisk.OpenMeteo
@@SETTING BasketRisk.Humidity.Service Host TargetConfigName=BasketRisk.Humidity.Process
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
@@SETTING BasketRisk.Humidity.Service Host ReplayUntil=2026-11-26T17:00
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=_SyncCall:12345 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
@@SSL 1
```

During the rebuild, read at 01:24:43 UTC, the board row was incomplete: `@@BOARDROW 0 2026-11-23T22:00`.

Board check, `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0`
(exit 0):

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

Jobs before (read at 01:21:18 UTC) and after (read at 01:27:15 UTC) the restart. The job gate of the
plan printed `2`: both hosts run in a job other than the one recorded before the restart.

```
PRE-RESTART-JOB BasketRisk.Humidity.Process 1055
PRE-RESTART-JOB BasketRisk.Humidity.Service 1056
@@HOSTJOB BasketRisk.Humidity.Process 12344
@@HOSTJOB BasketRisk.Humidity.Service 12345
```

Board row of `BasketRisk.Humidity.Service`, read by bound SQL on `BasketRisk_Humidity.BoardState`
(Complete, LastHour):

```
@@BOARDROW 1 2026-11-26T17:00
```

CallInterval after the check, from `Status()` (`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`):

```
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

Newest "BasketRisk weather source:" line of `BasketRisk.Humidity.Service`, bound SQL on
`Ens_Util.Log`: logged 2026-12-05 01:21:33.254, after the 04-19 compile (2026-12-05 01:10:46).

```
BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
```

Report after the check (`@@COMPLETE 1`, `@@OTHER 0`, no `@@DUP`; no PICKING issue): DOCK and
RECEIVING open critical, STORAGE open alert, the same three issue lines as in "Restart
verification". Event Log of the BasketRisk hosts since 01:21:30 UTC: 5 information entries, no error,
warning or alert.

VERIFIED-RULE-RESTART=1

## Board rule verification (G-04-9, G-04-10)

Date: 2026-12-04 (local; the times below are UTC, 2026-12-05). Run on the production restarted in
04-17 (VERIFIED-RULE-RESTART=1, "Restart verification for the board rule (G-04-9)" above), with the
replay complete at 2026-11-26T17:00. No host was restarted, enabled or disabled and no setting was
changed. `docs/openapi.json` held the new `HumidityBoard.complete` description (commit `50a4add`).

Full suite, `bash scripts/run_tests.sh` (exit 0, output ended 01:30:49): 16 classes, 176 methods
passed, no method failed.

```
    BasketRisk.Test.ImpactTest passed
    BasketRisk.Test.IssueTest passed
    BasketRisk.Test.LotApiTest passed
    BasketRisk.Test.LotRuleTest passed
    BasketRisk.Test.LotServiceTest passed
    BasketRisk.Test.LotZoneTest passed
    BasketRisk.Test.MissingReadingTest passed
    BasketRisk.Test.PipelineTest passed
    BasketRisk.Test.ProductionTest passed
    BasketRisk.Test.ReplayRetryTest passed
    BasketRisk.Test.RiskTest passed
    BasketRisk.Test.RuleTest passed
    BasketRisk.Test.ServiceTest passed
    BasketRisk.Test.WeatherTest passed
    BasketRisk.Test.ZoneDataTest passed
    BasketRisk.Test.ZoneTest passed
  BasketRisk/Test passed
All PASSED
```

`bash scripts/check_lots.sh` (exit 0) and
`python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json` (exit 0):

```
CHECK-LOTS-OK cases=13
OPENAPI-KEYS-OK cases=13
```

The tracer gate ran the three commands a second time after commit `50a4add`: `All PASSED` with 16
classes and 176 methods, and both check lines again.

Test lines of the methods added by 04-14, 04-15, 04-16 and 04-19, from the first full suite run:

```
04-14 TestLiveFailedFetchChangesNothing passed
04-14 TestLiveFirstSampleAfterStart passed
04-14 TestLivePendingAndLostSend passed
04-14 TestLiveRepeatedHourCountsOnce passed
04-14 TestLiveRestartStartsTheCountAgain passed
04-14 TestCompleteAfter passed
04-15 TestFailedCompletionSaveIsRetried passed
04-15 TestFailedLiveSaveIsRetried passed
04-15 TestLiveNotEvaluatedResetIsSentAgain passed
04-15 TestLostStepHourIsSentAgain passed
04-16 TestBadSecondBoard passed
04-16 TestBoardReadTwiceNext passed
04-16 TestBoardReadTwicePackable passed
04-19 TestLiveFailedFetchHourRestartsTheCount passed
04-19 TestLiveLostHourRestartsTheCount passed
04-19 TestLiveNotEvaluatedHourRestartsTheCount passed
04-19 TestLiveUnpolledHourRestartsTheCount passed
04-19 TestHourAfter passed
```

The four README "Try it" commands were run on the same production; each output equals the block
already in the README, so no block changed.

After the second suite run, read only: `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`,
`@@COMPLETE 1`, `@@OTHER 0`, the three humidity issues open (DOCK and RECEIVING critical, STORAGE
alert), `@@BOARDROW 1 2026-11-26T17:00`, `CallInterval=2`, and no Event Log row from the BasketRisk
hosts after 2026-12-05 01:27:30.

The live board rule was not exercised on the running production, which stays in replay mode; its
evidence is the live cycle tests above.

VERIFIED-BOARD-RULE=1

## Author decision: restart for the review fixes (G-04-17)

Date: 2026-12-05.

Question (04-23 Task 1), asked by the orchestrator in Portuguese with an interactive question,
verbatim:

> Plano 04-23: posso reiniciar agora os três hosts BasketRisk (Enable 0, depois Enable 1) para o Service de umidade rodar o código dos planos 04-21 e 04-22? Durante ~5,5 min o board fica parcial (complete: false); os issues BasketRisk-humidity- são apagados e reconstruídos; nenhuma configuração muda (CallInterval continua 2).

Reply (the option the author selected, verbatim, with its description):

> Reiniciar agora (Recommended)
>
> A produção passa a rodar o código commitado antes de o 04-24 documentar e registrar as evidências. Corresponde a "approved" no plano.

In the terms of the plan this is "restart" / "approved":

APPROVED_REVIEW_RESTART=yes

Jobs of the Service and the Process before the restart, read by the job line (`Ens.Job` query
`Enumerate`) at 2026-12-05T11:15:23Z, after the 04-22 compile (2026-12-05T11:09:21Z, 04-22-SUMMARY.md)
and before any production change:

PRE-REVIEW-RESTART-JOB BasketRisk.Humidity.Process 1058
PRE-REVIEW-RESTART-JOB BasketRisk.Humidity.Service 1059

## Restart verification for the review fixes (G-04-17)

Date: 2026-12-05 (UTC). Restart at 11:15:30 UTC; replay complete at 11:21:00 UTC (Event Log of the
Service).

Precondition (04-22 complete), checked read-only before the restart, as in 04-11 and 04-17;
`compile.sh` and `run_tests.sh` were not run again, because a precondition check must not write to
the instance:

- `391f11c`, `5054d10`, `171a19f`, `eef5e63`, `7758348`, `0b1791a` and `08ab0ea` are in HEAD;
  `src/`, `scripts/` and `data/` are unchanged since `08ab0ea`. 04-22-SUMMARY.md records
  `@@COMPILE-ERRORS=0`, finished at 2026-12-05T11:09:21Z, and `All PASSED` for ReplayRetryTest,
  ServiceTest, MissingReadingTest and PipelineTest (48 methods). The orchestrator then compiled the
  whole tree again from the same committed sources (0 errors).
- The text of `BasketRisk.Humidity.Service`, `Process` and `BoardState` held by IRIS equals `src/`
  apart from blank lines, trailing spaces and the generated storage blocks (Process, BoardState).
  `%Dictionary.CompiledClass.TimeChanged` of Service, Process and SampleResponse reads
  2026-12-05 11:10:33.

Health gate, read at 11:15:01 UTC (`Status()`, `Report()`) and again for the containers right before
the restart: container `sco-ce-setup-sco-1` healthy, `sco-ce-setup-weather-mock-1` running,
`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, `@@COMPLETE 1`.

N0 (`@@OTHER` before the restart): 0.

Before the restart (read at 11:15:23 UTC) the board row read `1 2026-11-26T17:00` and the newest
Service source line was of 2026-12-05 10:54:49.653, earlier than the 04-22 compile.

Restart: `Enable(0)`, `Enable(1)`, `Status()` in one session, once. No `@@ENABLE-ERROR`, no
`@@APPLY-ERROR`.

```
@@APPLY-OK
@@APPLY-OK
@@ITEMS 10
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@SETTING BasketRisk.Issue.Operation Host OrderWindowDays=7
@@SETTING BasketRisk.Issue.Operation Host ExpiryWindowDays=21
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Process Host AlertThreshold=50
@@SETTING BasketRisk.Humidity.Process Host CriticalThreshold=60
@@SETTING BasketRisk.Humidity.Process Host ConsecutiveHours=2
@@SETTING BasketRisk.Humidity.Process Host HoursToClose=2
@@SETTING BasketRisk.Humidity.Process Host TargetConfigName=BasketRisk.Issue.Operation
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=dequeuing detail=_SyncCall:3854 state=Alive
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11
@@SETTING BasketRisk.Humidity.Service Host LivePollSeconds=3600
@@SETTING BasketRisk.Humidity.Service Host SSLConfig=BasketRisk.OpenMeteo
@@SETTING BasketRisk.Humidity.Service Host TargetConfigName=BasketRisk.Humidity.Process
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
@@SETTING BasketRisk.Humidity.Service Host ReplayUntil=2026-11-26T17:00
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=_SyncCall:3855 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
@@SSL 1
```

During the rebuild, read at 11:18:40 UTC, the board row was incomplete:
`@@BOARDROW 0 2026-11-23T22:00`.

Board check, `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0`
(exit 0, finished by 11:21:07 UTC):

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

Jobs before (read at 11:15:23 UTC) and after (read at 11:21:16 UTC) the restart. The job gate of the
plan printed `2`: both hosts run in a job other than the one recorded before the restart. The lines
read after the restart carry the prefix `AFTER-RESTART`, so that a new run of the gate, which reads
this file too, can count only the live `@@HOSTJOB` output.

```
PRE-REVIEW-RESTART-JOB BasketRisk.Humidity.Process 1058
PRE-REVIEW-RESTART-JOB BasketRisk.Humidity.Service 1059
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Process 3854
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Service 3855
```

Board row of `BasketRisk.Humidity.Service`, read by bound SQL on `BasketRisk_Humidity.BoardState`
(Complete, LastHour):

```
@@BOARDROW 1 2026-11-26T17:00
```

CallInterval after the check, from `Status()` (`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`):

```
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

Newest "BasketRisk weather source:" line of `BasketRisk.Humidity.Service`, bound SQL on
`Ens_Util.Log`: logged 2026-12-05 11:15:30.671, after the 04-22 compile (2026-12-05 11:09:21).

```
BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
```

Report after the check (`@@COMPLETE 1`, `@@OTHER 0`, no `@@DUP`; no PICKING issue): DOCK and
RECEIVING open critical, STORAGE open alert. Event Log of the BasketRisk hosts since 11:15:29 UTC:
5 information entries, no error, warning or alert.

The running container is in replay mode, so the live poll rule and the live count restart warning of
04-21 and the owed hour carry of 04-22 (which acts only after a failed board save) were not exercised
on the running production; their evidence is the ReplayRetryTest methods of 04-21 and 04-22.

VERIFIED-REVIEW-RESTART=1

## Review fixes verification (G-04-17)

Date: 2026-12-05 (UTC). Run on the production restarted in 04-23, with the replay complete at
2026-11-26T17:00. No host was restarted, enabled or disabled and no setting was changed. The README
and `docs/openapi.json` held the new text (commit `5817a98` for the second run).

Restart line of 04-23:

```
VERIFIED-REVIEW-RESTART=1
```

Full suite, `bash scripts/run_tests.sh` (exit 0, 11:23:54 to 11:24:18 UTC): 16 classes, 184 methods
passed, no method failed.

```
    BasketRisk.Test.ImpactTest passed
    BasketRisk.Test.IssueTest passed
    BasketRisk.Test.LotApiTest passed
    BasketRisk.Test.LotRuleTest passed
    BasketRisk.Test.LotServiceTest passed
    BasketRisk.Test.LotZoneTest passed
    BasketRisk.Test.MissingReadingTest passed
    BasketRisk.Test.PipelineTest passed
    BasketRisk.Test.ProductionTest passed
    BasketRisk.Test.ReplayRetryTest passed
    BasketRisk.Test.RiskTest passed
    BasketRisk.Test.RuleTest passed
    BasketRisk.Test.ServiceTest passed
    BasketRisk.Test.WeatherTest passed
    BasketRisk.Test.ZoneDataTest passed
    BasketRisk.Test.ZoneTest passed
  BasketRisk/Test passed
All PASSED
```

`bash scripts/check_lots.sh` (exit 0) and
`python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json` (exit 0):

```
CHECK-LOTS-OK cases=13
OPENAPI-KEYS-OK cases=13
```

The tracer gate ran the three commands a second time after commit `5817a98`: `All PASSED` with 16
classes and 184 methods, and both check lines again (suite ended 11:25:01 UTC).

Test lines of the methods added by 04-20, 04-21 and 04-22, as in their summaries and seen again in
the first full suite run above:

```
04-20 TestDuplicateZoneLink passed
04-20 TestSecondZoneLink passed
04-21 TestLiveNewHourIsPolledAtOnce passed
04-21 TestLiveFailureIsRetriedAtTheNextCycle passed
04-21 TestLiveCountRestartIsLogged passed
04-21 TestLiveTwoRestartReasonsLogOneLine passed
04-22 TestOwedHourSurvivesALostLiveSend passed
04-22 TestOwedHourSurvivesALostReplaySend passed
```

After the second suite run, read only: `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`,
`@@COMPLETE 1`, `@@OTHER 0`, the three humidity issues open (DOCK and RECEIVING critical, STORAGE
alert) and `CallInterval=2`.

KNOWN LIMITATION (D-46 (5)): the humidity pipeline is not changed, so a duplicate zone link row of a soft lot still inflates its zone's humidity issue, and a lot linked to two zones appears in both issues, while the Lot API answers 500 for that lot.

The running container is in replay mode, so the live poll rule and the live count restart warning
were not exercised on the running production; their evidence is the ReplayRetryTest methods above.

VERIFIED-REVIEW-FIXES=1

## Author decision: restart for the clock fix (G-04-22)

Date: 2026-12-05.

Question (04-26 Task 1), asked by the orchestrator in Portuguese with an interactive question,
verbatim:

> Plano 04-26: posso reiniciar agora os três hosts BasketRisk (Enable 0 e depois Enable 1) para o Service de umidade rodar o código do 04-25? O restart apaga só os issues BasketRisk-humidity- e os reconstrói em cerca de 5,5 minutos; nesse intervalo o quadro fica incompleto. Nenhuma configuração muda (CallInterval continua 2). Recomendo reiniciar: assim o 04-27 documenta e verifica o código que está de fato rodando.

Reply (the option the author selected in the question dialog, verbatim):

> Reiniciar agora (Recommended)

In the terms of the plan this is "restart" / "approved":

APPROVED_CLOCK_RESTART=yes

Jobs of the Service and the Process before the restart, read by the job line (`Ens.Job` query
`Enumerate`) at 2026-12-05T12:19:18Z, after the 04-25 compile (2026-12-05T12:14:22Z, 04-25-SUMMARY.md)
and before any production change:

PRE-CLOCK-RESTART-JOB BasketRisk.Humidity.Process 3854
PRE-CLOCK-RESTART-JOB BasketRisk.Humidity.Service 3855

## Restart verification for the clock fix (G-04-22)

Date: 2026-12-05 (UTC). Restart at 12:19:36 UTC; replay complete at 12:25:04 UTC (Event Log of the
Service).

Precondition (04-25 complete), checked read-only before the restart; `compile.sh` and `run_tests.sh`
were not run again, because a precondition check must not write to the instance: 04-25-SUMMARY.md
records `@@COMPILE-ERRORS=0`, finished at 2026-12-05T12:14:22Z, and the run of ReplayRetryTest,
ServiceTest, MissingReadingTest and PipelineTest as passed (51 methods); `git status --short src/`
printed nothing. `%Dictionary.CompiledClass.TimeChanged` of `BasketRisk.Humidity.Service` read
2026-12-05 12:14:22.

Health gate, read at 12:19:11 UTC (`Status()`, `Report()`) and again for the containers right before
the restart: container `sco-ce-setup-sco-1` healthy, `sco-ce-setup-weather-mock-1` running,
`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, `@@COMPLETE 1`.

N0 (`@@OTHER` before the restart): 0.

Before the restart (read at 12:19:18 UTC) the board row read `1 2026-11-26T17:00` and the newest
Service source line was of 2026-12-05 11:15:30.671, earlier than the 04-25 compile.

Restart: `Enable(0)`, `Enable(1)`, `Status()` in one session, once. No `@@ENABLE-ERROR`, no
`@@APPLY-ERROR`.

```
@@APPLY-OK
@@APPLY-OK
@@ITEMS 10
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@SETTING BasketRisk.Issue.Operation Host OrderWindowDays=7
@@SETTING BasketRisk.Issue.Operation Host ExpiryWindowDays=21
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Process Host AlertThreshold=50
@@SETTING BasketRisk.Humidity.Process Host CriticalThreshold=60
@@SETTING BasketRisk.Humidity.Process Host ConsecutiveHours=2
@@SETTING BasketRisk.Humidity.Process Host HoursToClose=2
@@SETTING BasketRisk.Humidity.Process Host TargetConfigName=BasketRisk.Issue.Operation
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=running detail=BasketRisk.Humidity.Process state=Alive
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11
@@SETTING BasketRisk.Humidity.Service Host LivePollSeconds=3600
@@SETTING BasketRisk.Humidity.Service Host SSLConfig=BasketRisk.OpenMeteo
@@SETTING BasketRisk.Humidity.Service Host TargetConfigName=BasketRisk.Humidity.Process
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
@@SETTING BasketRisk.Humidity.Service Host ReplayUntil=2026-11-26T17:00
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=_SyncCall:10303 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
@@SSL 1
```

During the rebuild, read at 12:19:42 UTC, the board row was incomplete:
`@@BOARDROW 0 2026-11-20T02:00`.

Board check, `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0`
(exit 0, finished by 12:25:10 UTC):

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

Jobs before (read at 12:19:18 UTC) and after (read at 12:25:21 UTC) the restart. The job gate of the
plan printed `2`: both hosts run in a job other than the one recorded before the restart. The lines
read after the restart carry the prefix `AFTER-RESTART`, so that a new run of the gate, which reads
this file too, can count only the live `@@HOSTJOB` output.

```
PRE-CLOCK-RESTART-JOB BasketRisk.Humidity.Process 3854
PRE-CLOCK-RESTART-JOB BasketRisk.Humidity.Service 3855
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Process 10302
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Service 10303
```

Board row of `BasketRisk.Humidity.Service`, read by bound SQL on `BasketRisk_Humidity.BoardState`
(Complete, LastHour):

```
@@BOARDROW 1 2026-11-26T17:00
```

CallInterval after the check, from `Status()` (`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`):

```
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

Newest "BasketRisk weather source:" line of `BasketRisk.Humidity.Service`, bound SQL on
`Ens_Util.Log`: logged 2026-12-05 12:19:37.082, after the 04-25 compile (2026-12-05 12:14:22).

```
BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
```

Report after the check (`@@COMPLETE 1`, `@@OTHER 0`, no `@@DUP`): DOCK and RECEIVING open critical,
STORAGE open alert. Event Log of the BasketRisk hosts since 12:19:35 UTC: 5 information entries, no
error, warning or alert.

The running container is in replay mode, so the live clock rule of D-47 (WR-08) was not exercised on
the running production and the reduced poll gate (WR-09) acts only in live mode; their evidence is
the ReplayRetryTest methods of 04-25.

VERIFIED-CLOCK-RESTART=1

## Clock fix verification (G-04-22, G-04-23)

Date: 2026-12-05 (UTC). Run on the production restarted in 04-26, with the replay complete at
2026-11-26T17:00. No host was restarted, enabled or disabled and no setting was changed. The README
and `docs/openapi.json` held the new text (committed as `8dea26c`).

Restart line of 04-26:

```
VERIFIED-CLOCK-RESTART=1
```

Full suite, `bash scripts/run_tests.sh` (exit 0, 12:27:42 to 12:28:05 UTC): 16 classes, 187 methods
passed, no method failed.

```
    BasketRisk.Test.ImpactTest passed
    BasketRisk.Test.IssueTest passed
    BasketRisk.Test.LotApiTest passed
    BasketRisk.Test.LotRuleTest passed
    BasketRisk.Test.LotServiceTest passed
    BasketRisk.Test.LotZoneTest passed
    BasketRisk.Test.MissingReadingTest passed
    BasketRisk.Test.PipelineTest passed
    BasketRisk.Test.ProductionTest passed
    BasketRisk.Test.ReplayRetryTest passed
    BasketRisk.Test.RiskTest passed
    BasketRisk.Test.RuleTest passed
    BasketRisk.Test.ServiceTest passed
    BasketRisk.Test.WeatherTest passed
    BasketRisk.Test.ZoneDataTest passed
    BasketRisk.Test.ZoneTest passed
  BasketRisk/Test passed
All PASSED
```

`bash scripts/check_lots.sh` (exit 0) and
`python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json` (exit 0):

```
CHECK-LOTS-OK cases=13
OPENAPI-KEYS-OK cases=13
```

The tracer gate ran the three commands a second time after commit `8dea26c`: `All PASSED` with 16
classes and 187 methods, and both check lines again (suite ended 12:28:53 UTC).

Test lines of the methods added by 04-25, from the first full suite run above:

```
TestLiveEarlierHourIsNotSent passed
TestLiveEarlierHourAfterACompleteBoard passed
TestStartDropsAnOwedBoardValue passed
```

Red line of TestLiveEarlierHourIsNotSent before the fix (commit `6592fe9`, Service unchanged), from
04-25-SUMMARY.md:

```
TestLiveEarlierHourIsNotSent failed
```

G-04-23 mutation run (not committed: the `OnInit` line that clears `BoardOwed`, `OwedHour` and
`OwedComplete` deleted), failing lines from 04-25-SUMMARY.md:

```
after the start no hour is owed (failed)
after the start no complete flag is owed (failed)
after the start, the stored lastHour stays: lastHour (failed)
the old owed hour is not written: lastHour (failed)
TestStartDropsAnOwedBoardValue failed
```

After the second suite run, read only: `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`,
`@@COMPLETE 1`, `@@OTHER 0`, the three humidity issues open (DOCK and RECEIVING critical, STORAGE
alert), the board row complete 1 at `2026-11-26T17:00` and `CallInterval=2`.

The running container is in replay mode, so the clock rule of D-47 (WR-08) was not exercised on the
running production; its evidence is the live cycle tests of 04-25.

VERIFIED-CLOCK-FIXES=1

## Author decision: restart for the sent hour fix (G-04-32)

Date: 2026-12-05.

Question (04-29 Task 1), asked by the orchestrator in Portuguese with an interactive question,
verbatim:

> Plano 04-29: posso reiniciar agora os três hosts BasketRisk (Enable 0 e depois Enable 1) para o Service de umidade rodar o código do 04-28? Nele, em modo live, uma hora do relógio anterior à última hora enviada, respondida ou não, não é enviada nem contada, e o aviso no Event Log passa a citar a última hora enviada. O container está em modo replay, então o quadro de demonstração e as duas respostas da API ficam iguais com qualquer resposta. O restart apaga só os issues BasketRisk-humidity- e os reconstrói em cerca de 5,5 minutos; nesse intervalo o quadro fica incompleto e o summary do packable mostra o aviso. Nenhuma configuração muda (CallInterval continua 2), nenhum container é recriado e nenhum host do SCO é tocado. Recomendo reiniciar agora: assim o 04-30 documenta e verifica o código que está de fato rodando, como nas rodadas anteriores, e o custo são só esses minutos de quadro incompleto.

Reply (the option the author selected in the question dialog, verbatim):

> Reiniciar agora (Recomendado)

In the terms of the plan this is "restart" / "approved":

APPROVED_WR10_RESTART=yes

Jobs of the Service and the Process before the restart, read by the job line (`Ens.Job` query
`Enumerate`) at 2026-12-05T16:26:01Z, after the 04-28 compile (2026-12-05T16:19:58Z, 04-28-SUMMARY.md)
and before any production change:

PRE-WR10-RESTART-JOB BasketRisk.Humidity.Process 1061
PRE-WR10-RESTART-JOB BasketRisk.Humidity.Service 1062

## Restart verification for the sent hour fix (G-04-32)

Date: 2026-12-05 (UTC). Restart at 16:26:11 UTC; replay complete at 16:31:39 UTC (Event Log of the
Service: `BasketRisk replay complete at 2026-11-26T17:00`).

Precondition (04-28 complete), checked read-only before the restart; `compile.sh` and `run_tests.sh`
were not run again, because a precondition check must not write to the instance: 04-28-SUMMARY.md
records `@@COMPILE-ERRORS=0`, last compile of Service code 2026-12-05T16:19:58Z, and the run of
ReplayRetryTest, ServiceTest, MissingReadingTest and PipelineTest as passed (exit 0);
`git status --short src/` printed nothing. `%Dictionary.CompiledClass.TimeChanged` of
`BasketRisk.Humidity.Service` read 2026-12-05 16:19:58.

Health gate, read at 16:25:55 UTC (`Status()`, `Report()`) and again for the containers right before
the restart: container `sco-ce-setup-sco-1` healthy, `sco-ce-setup-weather-mock-1` running,
`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, `@@COMPLETE 1`.

N0 (`@@OTHER` before the restart): 0.

Before the restart (read at 16:26:01 UTC) the board row read `1 2026-11-26T17:00` and the newest
Service source line was of 2026-12-05 15:15:15.852, earlier than the 04-28 compile.

Restart: `Enable(0)`, `Enable(1)`, `Status()` in one session, once. No `@@ENABLE-ERROR`, no
`@@APPLY-ERROR`.

```
@@APPLY-OK
@@APPLY-OK
@@ITEMS 10
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@SETTING BasketRisk.Issue.Operation Host OrderWindowDays=7
@@SETTING BasketRisk.Issue.Operation Host ExpiryWindowDays=21
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=running detail=BasketRisk.Issue.Operation state=Alive
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Process Host AlertThreshold=50
@@SETTING BasketRisk.Humidity.Process Host CriticalThreshold=60
@@SETTING BasketRisk.Humidity.Process Host ConsecutiveHours=2
@@SETTING BasketRisk.Humidity.Process Host HoursToClose=2
@@SETTING BasketRisk.Humidity.Process Host TargetConfigName=BasketRisk.Issue.Operation
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=running detail=_SyncCall:6959 state=Alive
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11
@@SETTING BasketRisk.Humidity.Service Host LivePollSeconds=3600
@@SETTING BasketRisk.Humidity.Service Host SSLConfig=BasketRisk.OpenMeteo
@@SETTING BasketRisk.Humidity.Service Host TargetConfigName=BasketRisk.Humidity.Process
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
@@SETTING BasketRisk.Humidity.Service Host ReplayUntil=2026-11-26T17:00
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=_SyncCall:6960 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
@@SSL 1
```

During the rebuild, read at 16:26:12 UTC, the board row was incomplete:
`@@BOARDROW 0 2026-11-20T00:00`.

Board check, `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0`
(exit 0, 16:26:16 to 16:31:45 UTC):

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

Jobs before (read at 16:26:01 UTC) and after (read at 16:31:59 UTC) the restart. The job gate of the
plan printed `2`: both hosts run in a job other than the one recorded before the restart. The lines
read after the restart carry the prefix `AFTER-RESTART`, so that a new run of the gate, which reads
this file too, can count only the live `@@HOSTJOB` output.

```
PRE-WR10-RESTART-JOB BasketRisk.Humidity.Process 1061
PRE-WR10-RESTART-JOB BasketRisk.Humidity.Service 1062
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Process 6959
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Service 6960
```

Board row of `BasketRisk.Humidity.Service`, read by bound SQL on `BasketRisk_Humidity.BoardState`
(Complete, LastHour):

```
@@BOARDROW 1 2026-11-26T17:00
```

CallInterval after the check, from `Status()` (`@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`):

```
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

Newest "BasketRisk weather source:" line of `BasketRisk.Humidity.Service`, bound SQL on
`Ens_Util.Log`: logged 2026-12-05 16:26:12.072, after the 04-28 compile (2026-12-05 16:19:58).

```
BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
```

Report after the check (`@@COMPLETE 1`, `@@OTHER 0`, no `@@DUP`): DOCK and RECEIVING open critical,
STORAGE open alert. Event Log of the BasketRisk hosts since 16:26:10 UTC: 5 information entries, no
error, warning or alert.

The running container is in replay mode, so the clock set back guard of D-48 (WR-10) was not
exercised on the running production; its evidence is the live cycle tests of 04-28.

VERIFIED-WR10-RESTART=1

## Sent hour fix verification (G-04-32)

Date: 2026-12-05 (UTC). Run on the production restarted in 04-29, with the replay complete at
2026-11-26T17:00. No host was restarted, enabled or disabled and no setting was changed. The README
"A clock set back" bullet held the new text (committed as `eeb05c0`); `docs/openapi.json` is
unchanged.

Restart line of 04-29:

```
VERIFIED-WR10-RESTART=1
```

Full suite, `bash scripts/run_tests.sh` (exit 0, 16:34:53 to 16:35:16 UTC): 16 classes, 188 methods
passed, no method failed.

```
    BasketRisk.Test.ImpactTest passed
    BasketRisk.Test.IssueTest passed
    BasketRisk.Test.LotApiTest passed
    BasketRisk.Test.LotRuleTest passed
    BasketRisk.Test.LotServiceTest passed
    BasketRisk.Test.LotZoneTest passed
    BasketRisk.Test.MissingReadingTest passed
    BasketRisk.Test.PipelineTest passed
    BasketRisk.Test.ProductionTest passed
    BasketRisk.Test.ReplayRetryTest passed
    BasketRisk.Test.RiskTest passed
    BasketRisk.Test.RuleTest passed
    BasketRisk.Test.ServiceTest passed
    BasketRisk.Test.WeatherTest passed
    BasketRisk.Test.ZoneDataTest passed
    BasketRisk.Test.ZoneTest passed
  BasketRisk/Test passed
All PASSED
```

`bash scripts/check_lots.sh` (exit 0) and
`python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json` (exit 0):

```
CHECK-LOTS-OK cases=13
OPENAPI-KEYS-OK cases=13
```

One sentence of the bullet was reworded between that run and commit `eeb05c0` (no code or test
changed). The tracer gate ran the three commands a second time after the commit: `All PASSED` with 16
classes and 188 methods (16:35:40 to 16:36:03 UTC), and both check lines again.

Test lines of the clock set back tests, from the first full suite run above:

```
TestLiveEarlierHourAfterACompleteBoard passed
TestLiveEarlierHourAfterALostSend passed
TestLiveEarlierHourIsNotSent passed
```

Red lines of TestLiveEarlierHourAfterALostSend before the fix (commit `736f238`, Service unchanged),
from 04-28-SUMMARY.md:

```
AssertEquals:the earlier hour is not polled (failed)
AssertEquals:the earlier hour is not sent (failed)
AssertEquals:the earlier hour is not counted (failed)
AssertEquals:the last answered hour does not change (failed)
AssertEquals:the last sent hour does not move back (failed)
AssertEquals:the lost hour is not replaced by the earlier one (failed)
AssertEquals:the clock set back: lastHour (failed)
AssertEquals:one warning names the clock hour and the last sent hour (failed)
AssertEquals:the lost hour is sent again (failed)
AssertEquals:the fourth send is hour 4 (failed)
AssertEquals:hour 4: the first new answered sample (failed)
AssertEquals:hour 4, one new sample of two: complete (failed)
AssertEquals:hour 5: five sends (failed)
AssertEquals:hour 5: two new samples are counted (failed)
AssertEquals:send 4 (failed)
AssertEquals:send 5 (failed)
AssertEquals:the clock warning is logged once (failed)
TestLiveEarlierHourAfterALostSend failed
```

After the second suite run, read only: `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`,
`@@COMPLETE 1`, `@@OTHER 0`, no `@@DUP`, DOCK and RECEIVING critical and STORAGE alert, the board row
complete 1 at `2026-11-26T17:00`, `CallInterval=2`, and the Process and the Service still in the jobs
6959 and 6960 of the 04-29 restart.

The running container is in replay mode, so the clock set back guard of D-48 (WR-10) was not
exercised on the running production; its evidence is the live cycle tests of 04-28.

VERIFIED-WR10-FIXES=1
