---
phase: 06-packaging-and-demo
plan: 03
subsystem: testing
tags: [evaluation, answer-key, humidity, oracle, unittest, iris]

requires:
  - phase: 02-humidity-pipeline
    provides: scripts/humidity_oracle.py (zone_rh, run_zone), data/humidity-expected.json settings, BasketRisk.Humidity.Risk.Rh
  - phase: 03-zones-and-exposure
    provides: data/zones.csv (DOCK constants)
provides:
  - "data/humidity-scenarios.json: committed answer key of the ten D-13 scenarios (37 simulated hours)"
  - "scripts/eval_oracle.py: writes, checks (--check) and compares with IRIS (--iris-check) the key"
  - "scripts/test_eval_oracle.py: 25 tests, including each D-13 sentence and broken-key copies"
affects: [06-11]

actuals:
  tokens: 9417
  tasks: 3
  commits: 2
plan_head_before: a5f3961d851b94a58f921798c5b5bc57559c1ff5
plan_head_after: 41cc2f7f070b82ff68db315aa543ffb1940ab9cd
commits: 2

tech-stack:
  added: []
  patterns:
    - "Evaluation answer key derived by an independent Python oracle, approved by the author and committed alone before the runner exists"

key-files:
  created:
    - scripts/eval_oracle.py
    - scripts/test_eval_oracle.py
    - data/humidity-scenarios.json
  modified: []

key-decisions:
  - "Author, 2026-12-08 (06-03 checkpoint, D-24): 'vou seguir a sua recomendacao', the recommendation being to approve the proposed input values and the hour lists S01 to S10 unchanged"
  - "Executor choice, not an author rule: the key also holds, for every hour, the issue status (none, open, closed) and issue count; a reopen is the action 'open' after a 'close'"
  - "Executor choice, not an author rule: --iris-check also requires IRIS to put each RH on the same side of 50 and 60 as the key, not only within 1e-9"

patterns-established:
  - "data/humidity-scenarios.json is never regenerated or edited to match a run; a change after the first eval run needs the author's approval and its own commit"

requirements-completed: [EVAL-01]

coverage:
  - id: D1
    description: "Answer key writer and checker for the ten scenarios, reusing the Phase 2 oracle"
    requirement: "EVAL-01"
    verification:
      - kind: unit
        ref: "python3 -I -m unittest discover -s scripts -p 'test_eval_oracle.py' -v"
        status: pass
      - kind: integration
        ref: "python3 -I scripts/eval_oracle.py --iris-check data/humidity-scenarios.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "Author-approved key of the ten D-13 scenarios, committed alone before any runner code"
    requirement: "EVAL-01"
    verification:
      - kind: other
        ref: "python3 -I scripts/eval_oracle.py --check data/humidity-scenarios.json"
        status: pass
      - kind: other
        ref: "git show --name-only --format= 41cc2f7 (only data/humidity-scenarios.json)"
        status: pass
    human_judgment: false

duration: about 14min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 03: Humidity Scenario Answer Key Summary

**Ten D-13 humidity scenarios (37 hours) with expected RH, level, action and issue state, derived by the Phase 2 oracle, RH confirmed on IRIS, approved by the author and committed alone before any runner code**

## Performance

- **Duration:** about 14 min wall clock, checkpoint wait included
- **Started:** about 2026-12-08T11:56Z (end of 06-02; the exact start of Task 1 was not carried over the checkpoint)
- **Completed:** 2026-12-08T12:10Z
- **Tasks:** 3 (one of them the author's checkpoint)
- **Files modified:** 3

## Accomplishments

- `scripts/eval_oracle.py` loads `humidity_oracle.py` by file path, so the RH formula and the event rule are not copied. It refuses settings other than 50, 60, 2, 2, keep.
- The five inputs give the same RH in Python and in `BasketRisk.Humidity.Risk.Rh` (`EVAL-RH-IRIS-MATCH inputs=5`), with 50 and 60 reached exactly.
- `data/humidity-scenarios.json` holds S01 to S10 in zone DOCK (14 C, base dew point 5 C, draft factor 0.8) and has its own commit.

## Author Approval (Task 2, D-24)

- **Answer, word for word:** "vou seguir a sua recomendacao" (Portuguese: "I will follow your recommendation")
- **Date:** 2026-12-08
- **Recommendation answered:** approve the proposed input values and hour lists S01 to S10 unchanged (`approve`)
- **How it reached this executor:** relayed by the orchestrator in the continuation prompt
- **Result:** no value or hour list changed; the committed key is byte-identical to the draft (`build/eval/humidity-scenarios.draft.json`)

| Input | Outdoor dew point (C) | Zone RH (%) |
|-------|-----------------------|-------------|
| BELOW_50 | 3.0 | 48.83 |
| AT_50 | 3.419842062572079 | 50 |
| BETWEEN | 6.0 | 57.74 |
| AT_60 | 6.694246219560152 | 60 |
| ABOVE_60 | 7.0 | 61.02 |

The same reply also settled a healthcheck question that is not part of this plan; nothing was done about it here.

## Task Commits

1. **Task 1: scenario draft from the Phase 2 oracle, checked against IRIS RH** - `2fa671e` (test)
2. **Task 2: author approves the scenario input values** - no commit (checkpoint)
3. **Task 3: write the approved key and commit it alone** - `41cc2f7` (test)

## Verification

| Check | Result |
|-------|--------|
| test_eval_oracle | 25 tests, OK |
| `--check data/humidity-scenarios.json` | `EVAL-ORACLE-MATCH scenarios=10` |
| `--iris-check data/humidity-scenarios.json` | `EVAL-RH-IRIS-MATCH inputs=5` |
| Files in the key commit other than the key | 0 |
| Scenarios in the key | 10 |
| `src/BasketRisk/TestSupport/EvalProcess.cls` | absent |
| `def run_zone` or `def zone_rh` in eval_oracle.py | 0 |

The IRIS check ran on the default container of `scripts/iris.sh` (`sco-ce-setup-sco-1`). It calls one pure classmethod and writes nothing. No container was restarted and no setting changed.

## Files Created/Modified

- `scripts/eval_oracle.py` - writes, checks and tabulates the key; compares its RH values with IRIS
- `scripts/test_eval_oracle.py` - tests of the scenarios, the inputs, the key check and the IRIS check
- `data/humidity-scenarios.json` - the answer key for EVAL-01

## Decisions Made

See `key-decisions` in the frontmatter: the author's approval, and two executor choices made in Task 1 that add to the plan without changing any rule or value.

## Deviations from Plan

None in Task 3. Task 1 added the two items listed as executor choices (per-hour issue state in the key, threshold side in the IRIS check).

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 06-11 can read `data/humidity-scenarios.json`. A reopen appears as the action `open` after a `close` (S10), so the runner has to check that the issue is the same one.
- EVAL-01 stays pending in REQUIREMENTS.md until 06-11, which also declares it, has run the scenarios through the production.
- The probe row EVAL-01 (unclassified) stays a flagged assumption, as the plan says.

## Self-Check: PASSED

Found: `scripts/eval_oracle.py`, `scripts/test_eval_oracle.py`, `data/humidity-scenarios.json`, `build/eval/scenarios-draft.md` (S01 to S10); commits `2fa671e` and `41cc2f7` are ancestors of HEAD.

---
*Phase: 06-packaging-and-demo*
*Completed: 2026-12-08*
