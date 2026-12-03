---
phase: 03-zones-and-impact
plan: 04
subsystem: testing
tags: [python, stdlib, answer-key, oracle, impact-chain, humidity, replay-until, D-11, D-27, D-28]

requires:
  - phase: 03-zones-and-impact
    provides: "03-01: data/zones.csv, data/item-zones.csv, scripts/gen_sensor_readings.py; 03-02: the (Today, replay until) clock and the Service source line with until="
  - phase: 02-humidity-pipeline
    provides: scripts/humidity_oracle.py rule functions, scripts/check_humidity.sh, GRACE=keep
provides:
  - scripts/zone_oracle.py (dump and key, ZONE-ORACLE-MATCH) with 17 host tests
  - data/zone-expected.json, the zone of all 120 lots and the impact per zone at Today 2026-12-11 with a 7-day window
  - scripts/humidity_oracle.py on data/zones.csv and the hourly sensor readings, runs by (today, until), --best-hours
  - data/humidity-expected.json regenerated with the runs 2026-12-11T23:00 and 2026-11-26T23:00
  - scripts/check_humidity.sh --until, with 15 host tests over every key run
affects: [03-05 LotZoneTest and ImpactTest, 03-06 RuleTest and PipelineTest, 03-07 IssueTest, 03-08 check_humidity on the running production and the ReplayUntil checkpoint]

actuals:
  tokens: 25021       # chars/4 over the added and removed lines of the plan's commits (100085 chars; 13863 without the two data/ keys)
  tasks: 3
  commits: 5          # measured with rev-list from plan_head_before
plan_head_before: 82b095497aead7acaa5e5ddbf50f8df0a2032a94
plan_head_after: f8578da27e5b95ad088bb7fbdcb8a84f1063ff94

tech-stack:
  added: []
  patterns:
    - "Answer keys come from stdlib Python on raw rows or versioned data files, written and committed before the IRIS code they judge"
    - "A run of the humidity key is identified by (today, until)"
    - "SC_Data.SalesOrder.orderStatus is stored as Open, Closed, FullShip, PartialShip; SQL equality ignores case, other code must too"

key-files:
  created:
    - scripts/zone_oracle.py
    - scripts/test_zone_oracle.py
    - data/zone-expected.json
  modified:
    - scripts/humidity_oracle.py
    - data/humidity-expected.json
    - scripts/check_humidity.sh
    - scripts/test_check_humidity.py

key-decisions:
  - "The zone oracle compares orderStatus without case, as SQL does with the stored value Open (400 orders); the literal OPEN of the plan is the collated form"
  - "Executor reading, not an author decision: a zone lists every basket whose BOM uses an exposed item, also with 0 affected orders (does not occur on the current data)"
  - "check_humidity.sh accepts until=- in the source line when the selected run ends at 23:00 of Today; with --until a source line without any until token fails"

patterns-established:
  - "The dump subcommand prints a final SQLCODE per query, so a query that stops halfway cannot produce a key"

requirements-completed: [ZONE-02, ZONE-03, ZONE-04, ISS-03]  # copied from the plan; shared IDs are marked in REQUIREMENTS.md only when the last declaring plan finishes

coverage:
  - id: D1
    description: "Zone and impact oracle with host tests for the slot rule and ties, zero quantity, expiry, window edges, status, distinct totals, soft items only and refused inputs"
    requirement: ZONE-03
    verification:
      - kind: unit
        ref: "python3 -I scripts/test_zone_oracle.py (17 tests OK)"
        status: pass
    human_judgment: false
  - id: D2
    description: "data/zone-expected.json reproduces the verified facts for the approved item table and matches a recomputation from the dump"
    requirement: ISS-03
    verification:
      - kind: other
        ref: "zone_oracle.py key ... --check data/zone-expected.json (ZONE-ORACLE-MATCH); 03-04-PLAN.md ZONE-KEY-FACTS-OK and SOFT-OK; separate SQL count orders=29 stores=9"
        status: pass
    human_judgment: false
  - id: D3
    description: "Humidity key regenerated from data/zones.csv and the 2112 sensor readings with the runs (2026-12-11, 2026-12-11T23:00) and (2026-12-11, 2026-11-26T23:00), plus the best-hours listing"
    requirement: ZONE-02
    verification:
      - kind: other
        ref: "humidity_oracle.py ... --check data/humidity-expected.json (ORACLE-MATCH); KEY-READINGS-OK; --best-hours 5 prints 5 BEST lines"
        status: pass
    human_judgment: false
  - id: D4
    description: "check_humidity.sh selects a run by Today and until and requires the matching until in the Service source line"
    requirement: ISS-03
    verification:
      - kind: unit
        ref: "python3 -I scripts/test_check_humidity.py (15 tests OK)"
        status: pass
    human_judgment: false

duration: 7min
completed: 2026-12-03
status: complete
---

# Phase 3 Plan 04: Zone, Impact and Humidity Answer Keys Summary

**Two independent Python answer keys written before the IRIS code: the zone of all 120 lots with 29 open orders and 9 stores at risk from the DOCK, and the humidity key regenerated on hourly zone temperatures with runs keyed by (today, replay until), which check_humidity.sh now selects.**

## Performance

- **Duration:** about 7 min
- **Started:** 2026-12-03T10:42:10Z
- **Completed:** 2026-12-03T10:49:16Z (code and verification)
- **Tasks:** 3
- **Files modified:** 7

## Accomplishments

- `scripts/zone_oracle.py` reads a raw dump (LOT 120, BOM 39, ORDER 3620, LINE 7161) and does every join and filter in Python.
- `data/zone-expected.json` holds the lot link (DOCK 15, RECEIVING 45, STORAGE 30, PICKING 30) and the per-zone impact. The zero-quantity lot `3a96c0df-e41a-4aa3-a82c-c1aac5ea5f48` is rank 5 in STORAGE and not exposed.
- The humidity oracle takes zone numbers from `data/zones.csv` and temperatures from `data/sensor-readings.csv`; a missing reading stops it, naming zone and hour.
- `check_humidity.sh --until` selects the run and checks the Service source line.

## Zone oracle output

```text
lot zones DOCK=15 RECEIVING=45 STORAGE=30 PICKING=30
run today=2026-12-11 window_days=7 window_end=2026-12-18 00:00:00
zone=DOCK lots=15 units=11563 baskets=5 orders=29 stores=9
zone=RECEIVING lots=0 units=0 baskets=0 orders=0 stores=0
zone=STORAGE lots=23 units=24309 baskets=5 orders=29 stores=9
zone=PICKING lots=0 units=0 baskets=0 orders=0 stores=0
```

DOCK: first lot `7c6c1fec-05e8-4c04-864c-c1be8d6d942e`; baskets PROD007 13, PROD008 12, PROD002 10, PROD004 8, PROD001 7; CUST007 (3) and CUST009 (7) earliest 2026-12-10. STORAGE: first lot `d9abe5f0-6cc5-4c2d-afac-3991f6893ea7`. All the facts of the plan's interfaces block reproduce.

## Humidity key

```text
run today=2026-12-11 until=2026-12-11T23:00 hours=528 transitions=24 open=- episodes=DOCK:3,RECEIVING:1,STORAGE:0,PICKING:0
run today=2026-12-11 until=2026-11-26T23:00 hours=168 transitions=22 open=DOCK,RECEIVING episodes=DOCK:3,RECEIVING:1,STORAGE:0,PICKING:0
```

STORAGE opens at alert at 2026-11-26T17:00 (RH 50.616) and closes at 19:00. The first DOCK transition is an open at alert at 2026-11-21T06:00.

First 5 BEST lines (`--run 2026-12-11 --best-hours 5`):

```text
BEST rank=1 hour=2026-11-26T17:00 open=3 critical=2 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
BEST rank=2 hour=2026-11-26T18:00 open=3 critical=2 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
BEST rank=3 hour=2026-11-26T15:00 open=2 critical=2 levels=DOCK:critical,RECEIVING:critical,STORAGE:-,PICKING:-
BEST rank=4 hour=2026-11-26T16:00 open=2 critical=2 levels=DOCK:critical,RECEIVING:critical,STORAGE:-,PICKING:-
BEST rank=5 hour=2026-11-21T15:00 open=2 critical=1 levels=DOCK:critical,RECEIVING:alert,STORAGE:-,PICKING:-
```

No replay-until default was chosen; that is the author's decision in 03-08 (D-26).

## Expected red window

Run after the last commit: `bash scripts/run_tests.sh RuleTest PipelineTest` (the only ObjectScript classes that read `data/humidity-expected.json`).

| Test method | Result |
|---|---|
| `BasketRisk.Test.RuleTest:TestAnswerKeyReplay` | red, 290 failed assertions (constant zone temperatures against hourly ones) |
| `BasketRisk.Test.PipelineTest:TestTracerWeatherToIssue` | red, 1 failed assertion (hour of the first request) |
| every other method of the two classes | passed, including `RuleTest:TestAnswerKeyZonesMatchLookup` |

03-06 closes this window. `check_humidity.sh` against the running production is expected to fail until 03-08 restarts it on the new code; it was not run against the production here. After the test run: `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`. The other seven test classes were not run in this plan, and no file under `src/` changed.

## Task Commits

1. **Task 1 (tracer, TDD): zone oracle and key** - `da07f06` (test, RED), `fb729cc` (test: oracle and key, GREEN)
2. **Task 2: humidity oracle and regenerated key** - `51c982c` (test)
3. **Task 3 (TDD): check_humidity until axis** - `ed5080f` (test, RED), `f8578da` (feat, GREEN)

**Plan metadata:** the `docs(03-04)` commit that adds this file.

Tracer feedback gate (interactive, `end-of-phase`, automated verify only): after `fb729cc` the Task 1 verify ran again (17 tests OK, `ZONE-ORACLE-MATCH`). Tracer verified end-to-end, then Task 2.

Both keys were committed before any IRIS impact code. Because of the Task 3 commits, `git log --oneline -5` shows both key commits, not `-3` as the plan's verification line says.

## TDD record

- **Task 1 RED** (`da07f06`): `NO_COLOR=1 python3 -I scripts/test_zone_oracle.py SlotRule.test_lots_after_the_fifth_go_to_the_overflow_zone`, exit 1, `tdd-red-evidence` verdict `RED_EVIDENCE_OK`. Semantic assessment: the target test ran and failed on its planned assertion because the slot rule was missing; no load or fixture fault.
- **Task 3 RED** (`ed5080f`): `NO_COLOR=1 python3 -I scripts/test_check_humidity.py CheckHumidityUntil.test_until_selects_run`, exit 1, `RED_EVIDENCE_OK`. Semantic assessment: the planned assertion failed because the script refused `--until` with a usage error.
- **REFACTOR:** none.

## Decisions Made

No threshold, window, zone value, soft item or default hour was chosen. Rules the plan did not spell out, as implemented (03-05 `Impact` has to agree with the first two):

- A zone lists every basket whose BOM uses an exposed item, also with 0 affected orders. On the current data all five baskets have at least 7.
- An order without a requested date is not affected, as in SQL. The data has none.
- A lot without an expiration date stops the zone oracle, because D-03 gives it no rank. The data has none.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] The order status is compared without case**
- **Found during:** Task 1, first run on the real dump
- **Issue:** the key showed 0 affected orders. The stored values are `Open`, `Closed`, `FullShip`, `PartialShip`; the upper-case values in the plan's interfaces block are what `GROUP BY` returns under SQL's default collation.
- **Fix:** the oracle compares `status.upper() == "OPEN"`; a test with `Open` and `PartialShip` was added and seen failing first.
- **Files modified:** scripts/zone_oracle.py, scripts/test_zone_oracle.py
- **Verification:** 29 orders and 9 stores, equal to the research and to a separate SQL count (`orderStatus = ?` with `OPEN`)
- **Committed in:** fb729cc

**2. [Rule 2 - Missing Critical] The dump checks that each query finished**
- **Found during:** Task 1
- **Issue:** "no row for a tag" alone would accept a result cut off by a fetch error.
- **Fix:** each statement prints its final SQLCODE; anything but 100 stops the dump.
- **Files modified:** scripts/zone_oracle.py
- **Committed in:** fb729cc

**3. [TDD flow] Task 1 has two commits**
- The plan names one commit for Task 1. A RED commit (`da07f06`, tests and a command-line skeleton) precedes it; the plan's commit message is on the GREEN commit, whose type is therefore `test` and not `feat`.

**4. [Verification] ObjectScript tests were run**
- The plan says host tests only. `RuleTest` and `PipelineTest` were run to name the red tests exactly, as the dispatch asked.

Small additions in Task 3: a fifth new test (`test_malformed_until_is_a_usage_error`) and `until=` also on the `CHECK-HUMIDITY-FAIL` line.

**Total deviations:** 4 (1 bug, 1 missing check, 1 commit shape, 1 extra verification). **Impact:** no change of scope or rules.

## Issues Encountered

None beyond the deviations.

## User Setup Required

None - no external service configuration required.

## Known Stubs

None.

## Next Phase Readiness

- 03-05 can compare `LotZoneTest` and `ImpactTest` with `data/zone-expected.json` (`run_tests.sh` copies `data/`). An ObjectScript comparison of `orderStatus` outside SQL must not expect the literal `OPEN`.
- 03-06 turns `RuleTest` and `PipelineTest` green on the hourly temperatures.
- 03-08: only 2026-11-26T17:00 and 18:00 have three zones open at the same time.
- `build/zone-dump.tsv` and `data/sensor-readings.csv` are gitignored. A fresh clone regenerates them with `python3 -I scripts/gen_sensor_readings.py` and `python3 -I scripts/zone_oracle.py dump --out build/zone-dump.tsv`. The humidity key records the sha256 of the readings and of `zones.csv`.

---
*Phase: 03-zones-and-impact*
*Completed: 2026-12-03*

## Self-Check: PASSED

The seven plan files and this summary exist; commits `da07f06`, `fb729cc`, `51c982c`, `ed5080f` and `f8578da` are ancestors of HEAD. Host tests at the end: zone oracle 17, check_humidity 15, sensor readings 9, weather data 13, all OK; `ZONE-ORACLE-MATCH` and `ORACLE-MATCH`.
