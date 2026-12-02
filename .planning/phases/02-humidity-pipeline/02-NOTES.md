# Phase 2 notes

Facts and decisions that plans 02-04, 02-05 and 02-08 read. Written by plan 02-03.

## Severity direction (D-01)

Run date: 2026-12-01. Command: `bash scripts/check_severity_bands.sh` (creates four throwaway issues `BasketRisk-check-sev-{1,2,3,5}` through `SC.Core.API.Data.IssueApiImpl.CreateIssue`, reads each from the Workbench read model `GET http://localhost:3000/api/issues/<uid>`, deletes them by exact uid, counts what is left). Exit code 0. Output:

```
@@CREATED BasketRisk-check-sev-1 isobject=0 status=201
@@CREATED BasketRisk-check-sev-2 isobject=0 status=201
@@CREATED BasketRisk-check-sev-3 isobject=0 status=201
@@CREATED BasketRisk-check-sev-5 isobject=0 status=201
@@BAND uid=BasketRisk-check-sev-1 severity=Low urgency=Low
@@BAND uid=BasketRisk-check-sev-2 severity=Medium urgency=Medium
@@BAND uid=BasketRisk-check-sev-3 severity=High urgency=High
@@BAND uid=BasketRisk-check-sev-5 severity=High urgency=High
@@LEFT 0
@@SEVERITY-MAP direction=higher-is-worse alert=2 critical=3 urgency-alert=2 urgency-critical=3
```

`SC_Data.Issue` held 0 rows before the first run and 0 rows after the last one; no issue outside the `BasketRisk-check-` prefix was touched.

Resulting mapping for the humidity issues:

| Level | severity | urgency | Workbench shows |
|---|---|---|---|
| alert (RH >= 50%) | 2 | 2 | Medium |
| critical (RH >= 60%) | 3 | 3 | High |

A higher number is worse in the Workbench (1 Low, 2 Medium, 3 High, 5 High), so the KPI skill wording "1 = most critical" does not match what the Workbench shows.

```
SEVERITY_ALERT=2
SEVERITY_CRITICAL=3
URGENCY_ALERT=2
URGENCY_CRITICAL=3
```

## Author decisions (open questions 1 and 2)

Date: 2026-12-01. The author answered the Task 2 decision checkpoint of plan 02-03 through the orchestrator's question dialog. Reply, verbatim:

- Rule A: "A-keep (Recomendado)"
- Rule B: "B-today (Recomendado)"

```
GRACE=keep
LOT=today
```

- **GRACE=keep** (open question 1): while RH is below the alert threshold but fewer than "hours to close" (2) hours have passed, the issue keeps its current level until the close. 02-04 implements this in `BasketRisk.Humidity.Rule` and in the oracle `scripts/humidity_oracle.py` (answer key `data/humidity-expected.json`, transition table as in RESEARCH: DOCK 10, RECEIVING 6, STORAGE 2, PICKING 0 at default settings); the rule never lowers a level during the close wait.
- **LOT=today** (open question 2): the impacted object of every zone's issue is the earliest-expiring soft-list lot (PART001, PART003, PART004, PART005, PART006) with quantity above 0 and `expirationDate` on or after the Today setting; same lot for every zone. 02-05 implements this in `BasketRisk.Humidity.Exposure`; Phase 3 replaces it with the zone-to-lot link. Expected lot for the dataset at the default Today 2026-12-11, for 02-05's test to assert: `d9abe5f0-6cc5-4c2d-afac-3991f6893ea7` (PART003, 1690 units, expires 2026-12-14).

## Status of the other open items

- Close time: 2 hours below the alert threshold, as an own setting "hours to close" (D-08, author's answer 2026-12-01). The STATE.md blocker "time below the limit is still to be defined" is outdated.
- Replay pace and live pace: `CallInterval` 30 s by default for the replay, live 1 h through its own setting (D-21). Zone inputs: the D-14 table, read through `BasketRisk.Humidity.Zones` (no new decision needed).
- Coordinates (D-16, adjusted): `SC_Data.Location.latitude` and `longitude` are empty, so the coordinates are read from the `coordinates` column of the Active Warehouse row with bound SQL (RESEARCH Pitfall 2).
- All issues closed at the default Today: at Today 2026-12-11 every humidity issue of the replay is closed (RESEARCH Open Question 3). To raise at the Phase 3 discuss.
- Weather file: D-18 commits `data/weather-replay.json`, while brief section 3 item 8 says the own dataset is generated and not versioned. The author may want to confirm that the weather file is the exception.

## Author approval: enable the BasketRisk hosts (02-08 Task 2)

APPROVED_ENABLE_HOSTS=yes

On 2026-12-01 the author (Aziz) answered "Approved" to the checkpoint "Aprovo habilitar os 3 hosts BasketRisk (Service, Process, Operation) na produção do SCO e rodar a verificação em execução (Task 3)?", given in the orchestrator session's question dialog. The three hosts BasketRisk.Humidity.Service, BasketRisk.Humidity.Process and BasketRisk.Issue.Operation may be enabled and Task 3 may run.

## Phase 2 verification

Run on 2026-12-01 (local time -03:00) on the running production SC.Core.BP.SCDefaultProduction, after the author's approval above. Evidence is the raw output of `scripts/check_humidity.sh` and `BasketRisk.Setup.Production.Report()/Status()`.

Baseline before enabling: `@@SOURCE -`, `@@OTHER 0`, no zones, no issues. N0=0.

Enabled with `Enable(1)`: the three hosts `enabled=1 pool=1`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`. Then CallInterval 1 and Today 2026-11-26 (HUM-05 cut).

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-11-26
CHECK-HUMIDITY-OK today=2026-11-26 transitions=16 issues=3
```

Then Today 2026-12-11 (default):

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11
CHECK-HUMIDITY-OK today=2026-12-11 transitions=18 issues=3
```

Both checks ran with `--other 0`, so the count of issues that are not ours stayed at N0=0. CallInterval was then restored to 30.

Live mode (`BASKETRISK_WEATHER_URL=https://api.open-meteo.com bash scripts/weather_up.sh`, `WEATHER-UP-OK mode=live hours=48`), read at 2026-12-02T00:xx UTC with no API key:

```
@@SOURCE BasketRisk weather source: mode=live host=api.open-meteo.com today=2026-12-11
@@ZONE DOCK level=- applied=- ha=0 hc=0 hb=1 last=2026-12-02T00:00 rh=33.970 uid=-
@@ZONE PICKING level=- applied=- ha=0 hc=0 hb=1 last=2026-12-02T00:00 rh=39.950 uid=-
@@ZONE RECEIVING level=- applied=- ha=0 hc=0 hb=1 last=2026-12-02T00:00 rh=37.110 uid=-
@@ZONE STORAGE level=- applied=- ha=0 hc=0 hb=1 last=2026-12-02T00:00 rh=38.566 uid=-
@@OTHER 0
```

Back to replay (`bash scripts/weather_up.sh`, `WEATHER-UP-OK mode=replay hours=528`):

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11
@@ZONE DOCK level=- applied=- ha=0 hc=0 hb=1 last=2026-11-20T00:00 rh=46.936 uid=-
@@ZONE PICKING level=- applied=- ha=0 hc=0 hb=1 last=2026-11-20T00:00 rh=41.522 uid=-
@@ZONE RECEIVING level=- applied=- ha=0 hc=0 hb=1 last=2026-11-20T00:00 rh=45.261 uid=-
@@ZONE STORAGE level=- applied=- ha=0 hc=0 hb=1 last=2026-11-20T00:00 rh=42.536 uid=-
@@OTHER 0
```

The container's `BASKETRISK_WEATHER_URL` is empty again. Final Status (hosts stay enabled in replay mode at the decided settings, D-21):

```
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=30
@@RUNNING 1
@@NEEDSUPDATE 0
```

Not done in this run: the human check in the Workbench (http://localhost:3000, Issue Management, filter source BasketRisk-humidity) with Today 2026-11-26. The script compared the read model only. The restart after each container recreate reset the replay, so right now the issues are the replay's first hours (none yet); the author can set Today 2026-11-26 and CallInterval 1 to look at the page.

VERIFIED-LIVE=1
VERIFIED-REPLAY=1

## Author decision: critical episodes stay visible (UAT gap G-02-2)

CRITICAL_PEAK_IN_ISSUE=yes
CRITICAL_EPISODE_COUNTER=on-the-issue

On 2026-12-02, after seeing the Workbench, the author said that a zone that reached critical must stay visible and that repeated critical episodes, even short ones, must be investigable. The author chose: keep the peak in the issue (maximum RH and its hour) and a counter of critical episodes on the same issue. An episode starts when the zone enters critical and ends when it leaves critical; entering critical again is a new episode. One issue per zone is unchanged (ISS-01, ISS-02). No hold period was chosen: the level still lowers from critical to alert as before (GRACE=keep). Peak and counter are not tunables the planner may invent beyond this.

### Confirmed assumptions for G-02-2 (author, 2026-12-02)

- A1: peak and counter live only in issueData (peakRh, peakHour, criticalEpisodes); the list description does not change.
- A2: the peak is computed over CRITICAL-level hours only (the maximum RH while the zone is at critical level, with its hour). A zone that never reached critical has no peak. This replaces the plan's earlier "alert or critical hours".
- A4: an episode is counted on the rule level (2 consecutive hours at or above the critical threshold); a single hour at or above 60% is not an episode.
- A3 and A5 were not questioned and stay as in the plan: the issue is rewritten only on state changes; only the replay reset clears the values, a close does not.

## Author decision: deadlock prevention (debug session humidity-replay-not-advancing)

SYNC_TIMEOUT_SECONDS=30
APPLY_UPDATE_TIMEOUT_SECONDS=120

On 2026-12-02 the author chose, after the read-only diagnosis (.planning/debug/humidity-replay-not-advancing.md): the Service's SendRequestSync gets a 30 s timeout (on timeout the existing error branch logs it and keeps the cursor, D-20); Production.Apply() makes ONE UpdateProduction call with a 120 s timeout and no retry loop (it must stay above CallInterval 30 + weather HTTP 15 + sync 30 = 75 s); several settings must be changeable with one save and one Apply so the Service restarts once; Status() must show whether each item has a running job. The stuck production was recovered by the author-approved Option A (single UpdateProduction(60,0)); the replay resumed without reset.

### Confirmed answers Q1-Q3 for plan 02-11 (author, 2026-12-02)

- Q1: Enable() saves the flags of the three hosts and calls Apply once (one UpdateProduction, 120 s).
- Q2: Process.OnRequest's SendRequestSync to the Operation gets the same 30 s timeout (SYNC_TIMEOUT_SECONDS=30), with the same error handling as the Service.
- Q3: plan 02-10 Task 3 changes CallInterval and Today with one SetSettings call, so the Service restarts once.

## Author approval: restart the BasketRisk hosts (02-10 Task 2)

APPROVED_RESTART_HOSTS=yes

On 2026-12-02 the author (Aziz) answered "Approved" to the checkpoint "Aprovo reiniciar os 3 hosts BasketRisk e rodar os dois replays rápidos de verificação (Task 3 do 02-10)?", given in the orchestrator session's question dialog. Only the three hosts BasketRisk.Humidity.Service, BasketRisk.Humidity.Process and BasketRisk.Issue.Operation may be restarted (Enable 0 then 1, one SetSettings call, then SetSetting), and the two fast replays may run. No container recreate. Any @@APPLY-ERROR, @@ENABLE-ERROR or @@SETTINGS-ERROR stops the plan without a retry.

## Gap G-02-2 verification

Run on 2026-12-02, 20:33 to 20:47 UTC, on the running production SC.Core.BP.SCDefaultProduction, by plan 02-10 Task 3, after the author's approval recorded above (commit 9171e4a).

Health gate before the restart (20:33 to 20:34 UTC): container `healthy`; Status `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, three hosts `enabled=1 pool=1` with one job each; two Report readings 65 s apart showed the replay advancing (`last=2026-11-24T23:00` at 20:33:07, `last=2026-11-25T01:00` at 20:34:12, `@@COMPLETE 0`).

Author's Task 2 answer, verbatim: "Approved" to "Aprovo reiniciar os 3 hosts BasketRisk e rodar os dois replays rápidos de verificação (Task 3 do 02-10)?" (recorded in the section "Author approval: restart the BasketRisk hosts (02-10 Task 2)").

N0 = 0 (`@@OTHER 0` before the restart).

Restart, `Enable(0)` then `Enable(1)`, then Status (one `@@APPLY-OK` each):

```
@@APPLY-OK
@@APPLY-OK
@@JOB BasketRisk.Issue.Operation enabled=1 jobs=1 status=dequeuing detail=BasketRisk.Issue.Operation state=Alive
@@JOB BasketRisk.Humidity.Process enabled=1 jobs=1 status=running detail=BasketRisk.Humidity.Process state=Alive
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=dequeuing detail=_SyncCall:11893 state=Alive
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

One `SetSettings("BasketRisk.Humidity.Service", $lb($lb("Adapter","CallInterval",1),$lb("Host","Today","2026-11-26")))` call, then Status:

```
@@APPLY-OK
@@SETTING BasketRisk.Humidity.Service Host Today=2026-11-26
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=1
@@JOB BasketRisk.Humidity.Service enabled=1 jobs=1 status=running detail=_SyncCall:11907 state=Alive
@@JOBS-MISSING 0
@@NEEDSUPDATE 0
```

Within 120 s the replay was back at the start and advancing (`last=2026-11-20T03:00`, then `2026-11-20T22:00` 21 s later).

`bash scripts/check_humidity.sh --today 2026-11-26 --wait 600 --other 0`:

```
CHECK-HUMIDITY-OK today=2026-11-26 transitions=16 issues=3
```

`@@ISSUE` lines right after it (DOCK open at alert after two critical episodes, RECEIVING open at alert after one, STORAGE closed and never critical):

```
@@ISSUE BasketRisk-humidity-DOCK region=DOCK status=open severity=2 urgency=2 source=BasketRisk-humidity lot=dfed08d5-0030-47df-8786-98d6baad9e6b peak=81.7 peakh=2026-11-26T17:00Z ce=2
@@ISSUE BasketRisk-humidity-RECEIVING region=RECEIVING status=open severity=2 urgency=2 source=BasketRisk-humidity lot=dfed08d5-0030-47df-8786-98d6baad9e6b peak=64.0 peakh=2026-11-26T17:00Z ce=1
@@ISSUE BasketRisk-humidity-STORAGE region=STORAGE status=closed severity=2 urgency=2 source=BasketRisk-humidity lot=dfed08d5-0030-47df-8786-98d6baad9e6b peak=- peakh=- ce=0
```

`SetSetting("BasketRisk.Humidity.Service","Today","2026-12-11")` printed one `@@APPLY-OK`. Then `bash scripts/check_humidity.sh --today 2026-12-11 --wait 1200 --other 0`:

```
CHECK-HUMIDITY-OK today=2026-12-11 transitions=18 issues=3
```

`@@ISSUE` lines right after it (`@@COMPLETE 1`, all closed, still with peak and count):

```
@@ISSUE BasketRisk-humidity-DOCK region=DOCK status=closed severity=2 urgency=2 source=BasketRisk-humidity lot=d9abe5f0-6cc5-4c2d-afac-3991f6893ea7 peak=81.7 peakh=2026-11-26T17:00Z ce=2
@@ISSUE BasketRisk-humidity-RECEIVING region=RECEIVING status=closed severity=2 urgency=2 source=BasketRisk-humidity lot=d9abe5f0-6cc5-4c2d-afac-3991f6893ea7 peak=64.0 peakh=2026-11-26T17:00Z ce=1
@@ISSUE BasketRisk-humidity-STORAGE region=STORAGE status=closed severity=2 urgency=2 source=BasketRisk-humidity lot=d9abe5f0-6cc5-4c2d-afac-3991f6893ea7 peak=- peakh=- ce=0
```

Both checks ran with `--other 0`, so the count of issues that are not ours stayed at N0 = 0. The lot differs between the two runs because the impacted lot depends on Today (LOT=today).

`SetSetting("BasketRisk.Humidity.Service","CallInterval",30,"Adapter")` printed one `@@APPLY-OK` (the Service restarted and the replay started again from 2026-11-20 at the normal pace; Today stays 2026-12-11). Final Status:

```
@@ITEM BasketRisk.Issue.Operation class=BasketRisk.Issue.Operation enabled=1 pool=1
@@ITEM BasketRisk.Humidity.Process class=BasketRisk.Humidity.Process enabled=1 pool=1
@@ITEM BasketRisk.Humidity.Service class=BasketRisk.Humidity.Service enabled=1 pool=1
@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=30
@@JOBS-MISSING 0
@@RUNNING 1
@@NEEDSUPDATE 0
```

Not done in this run: the human look at the DETAILS pane in the Workbench (plan 02-10 Task 3 human-check), left to the author at the end of the phase.

VERIFIED-G-02-2=1

## Author acceptance of documented limits (02-11 L1, L2, L7)

ACCEPTED_LIMITS=L1,L2,L7

On 2026-12-02 the author accepted limits L1, L2 and L7 of plan 02-11 as documented, without a controlled fault injection: L1 and L2 (no real SendRequestSync has reached its 30 s timeout; the stop arriving during the first cycle is only argued from the Ensemble source and the arithmetic bound) and L7 (while the Operation does not answer, the Process can hold about 150 s, above the 120 s update timeout; no value decided, risk accepted). L3-L6 stay as classified by the verifier. The Workbench DETAILS-pane check of the DOCK issue remains a human item for when the replay reaches the events.
