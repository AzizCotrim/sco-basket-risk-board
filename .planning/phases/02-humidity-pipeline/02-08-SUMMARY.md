---
phase: 02-humidity-pipeline
plan: 08
subsystem: humidity-verification
tags: [verification, production, answer-key, live-mode, readme]

requires:
  - phase: 02-humidity-pipeline
    provides: three disabled hosts and Report()/Status() (02-07), answer key (02-04), weather source and weather_up.sh (02-01), scripts/iris.sh (02-02)
provides:
  - scripts/check_humidity.sh (running production compared with data/humidity-expected.json)
  - README section "Humidity pipeline" (start, settings, replay/live switch, check, declarations)
  - "## Phase 2 verification" in 02-NOTES.md (run evidence, VERIFIED-LIVE=1, VERIFIED-REPLAY=1)
  - the three BasketRisk hosts enabled in the running production, replay mode, CallInterval 30, Today 2026-12-11
affects: [phase 3 (issues get the lots, baskets, orders list), phase 6 (README, evaluation)]

plan_head_before: 8445b057311e1c8c075795f1e48b32ad09af3015
plan_head_after: 9209519c4cedebc57a5d5d6417964f22daaf446a

actuals:
  tokens: 3600    # chars/4 over the 3 files written or changed (about 14.5k chars); the estimate was 50000
  tasks: 3
  commits: 4      # measured: git rev-list --count 8445b05..9209519. Two are this plan's task commits (5d5d703, 9209519); 66fa1f6 (author approval record) and 7377c9c (gitignore of local Claude settings) were made by the orchestrator/author in between. The docs commit follows.

key-files:
  created:
    - scripts/check_humidity.sh
  modified:
    - README.md
    - .planning/phases/02-humidity-pipeline/02-NOTES.md

key-decisions:
  - "check_humidity.sh treats an issue region that the key does not expect as a mismatch, and reads only the @@ lines of Report(), so a terminal prompt in front of a line cannot hide a result"
  - "With --wait the check is ready only when every key zone reached the run's last hour and two consecutive reports show the same request list"

requirements-completed: [HUM-01, HUM-02, HUM-03, HUM-04, HUM-05, ISS-01, ISS-02, ISS-04]

coverage:
  - id: C1
    description: "With BASKETRISK_WEATHER_URL unset, the running production replayed to Today 2026-11-26 and its requests, zone state and one issue per zone equal the answer key; issues that are not ours stayed at 0"
    requirement: HUM-01
    verification:
      - kind: manual
        ref: "bash scripts/check_humidity.sh --today 2026-11-26 --wait 600 --other 0 -> CHECK-HUMIDITY-OK today=2026-11-26 transitions=16 issues=3"
        status: pass
    human_judgment: false
  - id: C2
    description: "Same at the default Today 2026-12-11: 18 requests in order, every zone at the last hour, DOCK, RECEIVING and STORAGE closed, no PICKING issue, no duplicate region"
    requirement: ISS-02
    verification:
      - kind: manual
        ref: "bash scripts/check_humidity.sh --today 2026-12-11 --wait 1200 --other 0 -> CHECK-HUMIDITY-OK today=2026-12-11 transitions=18 issues=3"
        status: pass
    human_judgment: false
  - id: C3
    description: "Today is a setting that cuts the replay (HUM-05) and the alert/critical/close transitions follow the decided thresholds (HUM-04, ISS-04), seen through the two Today values above"
    requirement: HUM-05
    verification:
      - kind: manual
        ref: "the two CHECK-HUMIDITY-OK lines with different last hours (2026-11-26T23:00 and 2026-12-11T23:00)"
        status: pass
    human_judgment: false
  - id: C4
    description: "Live Open-Meteo is read with no key through the environment variable, and unsetting it returns to replay from 2026-11-20"
    requirement: HUM-02
    verification:
      - kind: manual
        ref: "live: @@SOURCE mode=live host=api.open-meteo.com, every @@ZONE last=2026-12-02T00:00 (current UTC hour); back: @@SOURCE mode=replay host=weather-mock, every @@ZONE last=2026-11-20T00:00; container BASKETRISK_WEATHER_URL empty"
        status: pass
    human_judgment: false
  - id: C5
    description: "The three hosts are enabled only after the author's approval, and the phase ends enabled in replay mode at CallInterval 30 and Today 2026-12-11"
    requirement: ISS-01
    verification:
      - kind: manual
        ref: "approval recorded in commit 66fa1f6; plan verify count = 5 (three enabled=1 pool=1 lines, CallInterval=30, replay source); @@OTHER 0 before and after"
        status: pass
    human_judgment: false
  - id: C6
    description: "The issues look right in the SCO Workbench (D-01): one issue per zone with an event, severity band, description naming zone and RH, nothing else changed"
    requirement: ISS-01
    verification:
      - kind: manual
        ref: "not done: the plan's human-check (Workbench page at http://localhost:3000) was not run; the read model was checked by script only"
        status: pending
    human_judgment: true

status: complete
---

# Phase 2 Plan 08: Humidity Verification Summary

**The running SCO production, with the author's approval, replayed the recorded weather to Today 2026-11-26 and 2026-12-11 and produced exactly the issues the answer key gives; live Open-Meteo was read once with no key and switched back, and the three hosts stay enabled in replay mode.**

## Accomplishments

- `scripts/check_humidity.sh --today D [--wait S] [--other N]` compares `Report()` with `runs[D]` of `data/humidity-expected.json`: request list in order, per-zone last hour and level, one issue per zone with the key's status and severity, no duplicate or unexpected region, count of issues that are not ours, replay source. It prints `CHECK-HUMIDITY-OK` only after the full comparison.
- The README section `## Humidity pipeline` documents start, settings table, the restart rule, the live switch and back, the check command, and the declarations: replay is Open-Meteo archive weather of 2025-11-20..2025-12-11 with dates moved to 2026, zone values synthetic and provisional, live opt-in and not deterministic, Open-Meteo free non-commercial use with no key. The "To stop everything" command includes `-f docker-compose.basketrisk.yml`.
- N0 (issues that are not ours) was 0 before enabling and `--other 0` held in both replay checks.

## Failing direction (before any host ran)

```
bash scripts/check_humidity.sh --today 2026-12-11    (exit 1)
@@SOURCE -
CHECK-HUMIDITY-FAIL today=2026-12-11
DIFF requests: got 0, expected 18
DIFF zone DOCK: no @@ZONE line  (x4 zones)
DIFF issue DOCK: 0 issues, expected exactly 1  (DOCK, RECEIVING, STORAGE)
DIFF source is not replay: -
```

Unknown Today (`2026-01-01`) and a missing `--today` exit 2. The success path was also exercised against a stub `iris.sh` built from the key before the real run.

## Run evidence

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-11-26
CHECK-HUMIDITY-OK today=2026-11-26 transitions=16 issues=3

@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11
CHECK-HUMIDITY-OK today=2026-12-11 transitions=18 issues=3
```

Live (`WEATHER-UP-OK mode=live hours=48`):

```
@@SOURCE BasketRisk weather source: mode=live host=api.open-meteo.com today=2026-12-11
@@ZONE DOCK ... last=2026-12-02T00:00 rh=33.970
@@ZONE PICKING ... last=2026-12-02T00:00 rh=39.950
@@ZONE RECEIVING ... last=2026-12-02T00:00 rh=37.110
@@ZONE STORAGE ... last=2026-12-02T00:00 rh=38.566
```

Back to replay (`WEATHER-UP-OK mode=replay hours=528`):

```
@@SOURCE BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11
@@ZONE DOCK|PICKING|RECEIVING|STORAGE ... last=2026-11-20T00:00
```

Final Status: `@@ITEM BasketRisk.Issue.Operation|Process|Service ... enabled=1 pool=1`, `@@SETTING BasketRisk.Humidity.Service Host Today=2026-12-11`, `@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=30`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`. The plan's verify count prints 5. Full lines are in 02-NOTES.md "## Phase 2 verification".

## Deviations from Plan

None in the code. Process notes:

- Task 3 could not start until the author's approval was recorded in the repo (commit 66fa1f6) and Bash permissions were granted; a first attempt was denied by the permission system and was not worked around. No host was enabled before the approval.
- `commits: 4` includes two commits that are not this plan's task commits (66fa1f6, 7377c9c).

## Open items

- The Workbench human-check (C6, D-01) was not run. A CallInterval 1 / Today 2026-11-26 run followed by a look at http://localhost:3000 Issue Management (source BasketRisk-humidity) remains for the author. Right now the replay has just restarted at 2026-11-20, so the Workbench shows no humidity issues until the replay advances (at 30 s per hour, DOCK's first issue, at 2026-11-21T03:00, appears after about 14 minutes).
- Recorded in 02-NOTES.md: at the default Today every humidity issue is closed (Phase 3 discuss).

## Known Stubs

None.

## Threat Flags

None. The live switch used the `BasketRisk.OpenMeteo` TLS config with peer verification; live mode was used once and the phase ends in replay mode.

## Self-Check: PASSED

Found: scripts/check_humidity.sh, commits 5d5d703, 66fa1f6, 9209519.
