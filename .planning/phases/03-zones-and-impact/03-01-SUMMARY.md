---
phase: 03-zones-and-impact
plan: 01
subsystem: data
tags: [python, stdlib, synthetic-sensor-data, humidity, zones, data-model, D-01, D-02, D-03, D-07, D-08, D-09, D-12, D-13]

requires:
  - phase: 02-humidity-pipeline
    provides: scripts/humidity_oracle.py (zone_rh, run_zone), data/weather-replay.json, data/humidity-expected.json settings
provides:
  - data/zones.csv, the four zones with the D-01 values, exposure rank, K=5 and overflow zone DOCK
  - data/item-zones.csv, the 16-row item to zone table of D-02 as approved
  - data/sensor-model.json with the author's warmest hour (23 UTC)
  - scripts/gen_sensor_readings.py, deterministic generator of data/sensor-readings.csv (2112 rows, gitignored)
  - scripts/preview_cycle.py, humidity outcome per candidate warmest hour
  - 03-NOTES.md with the preview, the author decisions and the approved custom object definitions
affects: [03-03 custom objects and loader, 03-04 answer keys, 03-05 lot zone link, 03-06 zone lookup, 03-08 ReplayUntil default]

actuals:
  tokens: 7674        # chars/4 over the added and removed lines of this plan's three commits (30699 chars)
  tasks: 3
  commits: 7          # measured with rev-list from plan_head_before; 3 are this plan's, 4 are 03-02's, run while 03-01 was paused
plan_head_before: a47b3d653808d01a66b3803f1896b4b31ac3edbb
plan_head_after: e21343d02d95651ecaf9221ce1ebd72975d770bb

tech-stack:
  added: []
  patterns:
    - "Generator inputs live only in data/zones.csv and data/sensor-model.json; scripts hold no private copy of the zone numbers"
    - "Readings are rounded once, in the generator; consumers read the CSV values and do not recompute the formula"
    - "Author decisions are recorded verbatim in 03-NOTES.md with machine-readable lines that later plans check"

key-files:
  created:
    - data/zones.csv
    - data/item-zones.csv
    - data/sensor-model.json
    - scripts/gen_sensor_readings.py
    - scripts/test_sensor_readings.py
    - scripts/preview_cycle.py
    - .planning/phases/03-zones-and-impact/03-NOTES.md
  modified:
    - .gitignore

key-decisions:
  - "Author: the warmest hour of the daily cycle is 23 UTC (18h local); at this hour STORAGE opens once, with max RH 50.62 against the 50 alert threshold"
  - "Author: the three custom objects BasketRiskZone, BasketRiskSensorReading and BasketRiskLotZone are approved as in the plan interfaces block, with lotRank and placement required"
  - "Author: the D-02 item to zone table is approved without changes"

patterns-established:
  - "Host tests pin the contract of an author setting (recorded and within range), not its value"

requirements-completed: [ZONE-01, ZONE-02, ZONE-03]  # copied from the plan; REQUIREMENTS.md stays Pending until the sibling plans that share them finish

coverage:
  - id: D1
    description: "data/zones.csv and data/item-zones.csv hold the D-01 zone values, K=5, overflow zone DOCK and the 16-row D-02 item table"
    requirement: ZONE-01
    verification:
      - kind: other
        ref: "03-01-PLAN.md Task 1 acceptance commands: ZONES-OK, ITEMS-OK"
        status: pass
    human_judgment: false
  - id: D2
    description: "Deterministic sensor generator: byte-identical output, 2112 rows aligned with the replay hours, 2-decimal values around the zone temperature, refusal without a warmest hour, run driven by the recorded hour"
    requirement: ZONE-02
    verification:
      - kind: unit
        ref: "python3 -I scripts/test_sensor_readings.py (9 tests OK)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Cycle preview prints the humidity outcome for all 24 candidate warmest hours and for constant temperatures"
    verification:
      - kind: other
        ref: "python3 -I scripts/preview_cycle.py (24 PREVIEW lines and 1 PREVIEW-CONST, identical on rerun)"
        status: pass
    human_judgment: false
  - id: D4
    description: "03-NOTES.md records the author's reply, the suggestion it accepts, the machine-readable decision lines and the approved data model"
    verification:
      - kind: other
        ref: "grep of WARMEST_HOUR_UTC, DATA_MODEL, ITEM_ZONES (1 each), MODEL_OBJECT (3), MODEL_ATTR (14, equal to the plan interfaces block)"
        status: pass
    human_judgment: true
    rationale: "Fidelity of the record to what the author decided is a judgment item (plan prohibition ZONE-02), and the data model is one-way once 03-03 creates it"
  - id: D5
    description: "data/sensor-readings.csv is generated with 2112 data rows, ignored by git and not committed"
    requirement: ZONE-02
    verification:
      - kind: other
        ref: "row count 2112; git check-ignore matches .gitignore; git ls-files lists no such file"
        status: pass
    human_judgment: false

duration: 18min
completed: 2026-12-03
status: complete
---

# Phase 3 Plan 01: Zone Data, Sensor Generator and Author Decisions Summary

**Versioned zone and item tables, a deterministic stdlib sensor generator with a 24-hour cycle preview, and the author's recorded choices: warmest hour 23 UTC, the three custom object definitions and the D-02 item table**

## Performance

- **Duration:** 18 min wall clock, including the wait at the author checkpoint
- **Started:** 2026-12-03T10:13:49Z
- **Completed:** 2026-12-03T10:32Z
- **Tasks:** 3 (Task 2 was the author checkpoint)
- **Files modified:** 8

## Accomplishments
- `data/zones.csv`, `data/item-zones.csv` and `data/sensor-model.json` are the only home of the zone numbers, item placement and generator parameters.
- `scripts/gen_sensor_readings.py` writes 2112 hourly readings, identical on every run.
- `scripts/preview_cycle.py` gave the author the outcome of every candidate warmest hour, computed with the rounded temperatures.
- `03-NOTES.md` holds the preview, the decisions and the exact object definitions that 03-03 creates.

## Author decision

The orchestrator presented the three decisions in Portuguese, with the one-way consequence of B, and suggested "A: 23, B: approve, C: approve". The author's reply, verbatim:

> "vou seguir sua sugestao"

Effective answers: `WARMEST_HOUR_UTC=23`, `DATA_MODEL=approved`, `ITEM_ZONES=approved`. In B, `lotRank` and `placement` are required (the research had suggested optional).

PREVIEW line of the chosen hour:

```text
PREVIEW warmest=23 storage_issues=1 max_rh=DOCK:81.70,RECEIVING:64.03,STORAGE:50.62,PICKING:44.50 dock_transitions=14 best_hour=2026-11-26T17:00 levels=DOCK:critical,RECEIVING:critical,STORAGE:alert,PICKING:-
```

## Task Commits

1. **Task 1 (tracer, TDD): zone data, deterministic generator, preview** - `d7ca3dd` (test, RED), `c5b5392` (feat, GREEN)
2. **Task 2: author checkpoint** - no commit; answered by the author
3. **Task 3: record the answers, set the warmest hour, generate and ignore the readings** - `e21343d` (docs)

**Plan metadata:** the `docs(03-01)` commit that adds this file.

## TDD record (Task 1)

- **RED** (`d7ca3dd`): `NO_COLOR=1 python3 -I scripts/test_sensor_readings.py TemperatureTest.test_cycle_peaks_at_the_warmest_hour`, exit 1, target test failed on its assertion (`None != 17.25`) against a generator skeleton. `tdd-red-evidence` verdict `RED_EVIDENCE_OK`. Semantic assessment: the planned assertion failed because the formula was missing; no load, import or fixture fault.
- **GREEN** (`c5b5392`): host test green with 8 tests. A ninth test was added in Task 3.
- **REFACTOR:** none.

## Files Created/Modified
- `data/zones.csv` - four zones: temperature, base dew point, draft factor, exposure rank, soft lot slots, overflow zone
- `data/item-zones.csv` - fixed item to zone table, 16 rows
- `data/sensor-model.json` - amplitude per draft factor, warmest hour 23, hour window
- `scripts/gen_sensor_readings.py` - deterministic generator of `data/sensor-readings.csv`
- `scripts/test_sensor_readings.py` - 9 host tests
- `scripts/preview_cycle.py` - F1 decision aid
- `.gitignore` - ignores `data/sensor-readings.csv`
- `.planning/phases/03-zones-and-impact/03-NOTES.md` - preview, decisions, approved data model

## Decisions Made
The three author decisions above. No threshold, zone value, name or placement was chosen by the executor.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None. Plan 03-02 ran and completed on the same branch while this plan was paused, so the measured commit count (7) includes its 4 commits.

## Notes for later plans

- Python `round()` sends exact ties to the even digit: the STORAGE peak 18.625 is written as 18.62 and the trough 17.375 as 17.38. 03-03, 03-04 and 03-06 must use the CSV values; a half-up recomputation would give 18.63 at the peak.
- STORAGE clears the 50 alert threshold by only 0.62 RH point at warmest hour 23. A change to the cycle, the STORAGE inputs or the rounding must be checked against the answer key.
- `best_hour=2026-11-26T17:00` for hour 23 is evidence for the `ReplayUntil` default, which remains the author's decision in 03-08.
- ZONE-01, ZONE-02 and ZONE-03 are shared with later plans, so REQUIREMENTS.md is not marked yet. The custom object, the load and the lot link are still to be built.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 03-03 can start: `DATA_MODEL=approved` and the `MODEL_OBJECT` and `MODEL_ATTR` lines are committed.
- `data/sensor-readings.csv` is not in git; a fresh clone regenerates it with `python3 -I scripts/gen_sensor_readings.py`.

---
*Phase: 03-zones-and-impact*
*Completed: 2026-12-03*

## Self-Check: PASSED

The 8 plan files exist, commits d7ca3dd, c5b5392 and e21343d are ancestors of HEAD, and the quoted PREVIEW line matches the preview output.
