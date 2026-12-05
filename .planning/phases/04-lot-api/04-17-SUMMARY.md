---
phase: 04-lot-api
plan: 17
subsystem: infra
tags: [iris, interoperability, production-restart, humidity-board, verification, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-14 live completeness rule, 04-15 WR-04 and WR-05 fixes, 04-19 live count restarts (compiled, not yet loaded by the running hosts); 04-11 restart procedure and the author's keep-2 for CallInterval"
provides:
  - "The running BasketRisk humidity Service and Process execute the 04-14, 04-15 and 04-19 code (jobs 12345 and 12344, started after the 04-19 compile)"
  - "Demo board rebuilt in state A at Today 2026-12-11, replay stop 2026-11-26T17:00, persisted board complete"
  - "Author reply and restart evidence in 04-NOTES.md (APPROVED_RULE_RESTART=yes, VERIFIED-RULE-RESTART=1)"
affects: [04-18, lot-api, briefing]

# Actuals (#2632)
actuals:
  tokens: 1503
  tasks: 2
  commits: 1
plan_head_before: 8fdf4d856c12edec51e6f44fafedbb5f9def1f04
plan_head_after: 773810f88024c16e50848108f0c0245dc117b937

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - .planning/phases/04-lot-api/04-NOTES.md

key-decisions:
  - "04-17: the author replied 'Reiniciar agora (Recommended)': the three BasketRisk hosts were restarted once on the 04-14, 04-15 and 04-19 code, CallInterval stays 2; state A rebuilt and the persisted board reads complete at 2026-11-26T17:00 (VERIFIED-RULE-RESTART=1)"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "After Enable(0) and Enable(1) of the three BasketRisk hosts the rebuilt board is state A again, with the count of issues that are not ours unchanged (0)"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0"
        status: pass
    human_judgment: false
  - id: D2
    description: "The restarted humidity Service persists the board state: Complete 1, LastHour 2026-11-26T17:00"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "scripts/iris.sh bound SELECT Complete, LastHour FROM BasketRisk_Humidity.BoardState WHERE ConfigName = BasketRisk.Humidity.Service"
        status: pass
    human_judgment: false
  - id: D3
    description: "The Service and the Process run in jobs started after the 04-19 compile (1056 to 12345, 1055 to 12344)"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "job gate of 04-17-PLAN.md Task 2 (Ens.Job Enumerate against the PRE-RESTART-JOB lines of 04-NOTES.md) printed 2"
        status: pass
    human_judgment: false
  - id: D4
    description: "No setting changed: the Service CallInterval is still 2"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "Production.Status() line @@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2"
        status: pass
    human_judgment: false

# Metrics
duration: 8min
completed: 2026-12-04
status: complete
---

# Phase 4 Plan 17: Restart on the Board Rule Code Summary

**With the author's approval the three BasketRisk hosts were restarted once: the Service and the Process run in new jobs on the 04-14, 04-15 and 04-19 code, the demo board was rebuilt as state A and its persisted state reads complete at 2026-11-26T17:00**

## Performance

- **Duration:** about 8 min, including the replay rebuild of about 5.5 min (01:21:33 to 01:27:00 UTC)
- **Started:** 2026-12-05T01:20:41Z (this continuation, Task 2)
- **Completed:** 2026-12-05T01:28:22Z
- **Tasks:** 2 (Task 1 answered by the author before this continuation)
- **Files modified:** 1

## Author's reply (Task 1)

> Reiniciar agora (Recommended)

Recorded in 04-NOTES.md as `APPROVED_RULE_RESTART=yes`. The other option was "Agora não".

## Accomplishments

- Health gate passed before any change: `sco-ce-setup-sco-1` healthy, weather mock running, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, `@@COMPLETE 1`; N0 = 0.
- One `Enable(0)`, `Enable(1)`, `Status()` session at 01:21:32 UTC, two `@@APPLY-OK`, no `@@ENABLE-ERROR` or `@@APPLY-ERROR`.
- The rebuilt board passed the key check and the persisted board turned complete again. During the rebuild (01:24:43 UTC) the row read `0 2026-11-23T22:00`.

## Evidence

Job numbers (before at 01:21:18 UTC, after at 01:27:15 UTC); the job gate printed `2`:

```
PRE-RESTART-JOB BasketRisk.Humidity.Process 1055
PRE-RESTART-JOB BasketRisk.Humidity.Service 1056
@@HOSTJOB BasketRisk.Humidity.Process 12344
@@HOSTJOB BasketRisk.Humidity.Service 12345
```

Board check, board row and CallInterval:

```
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
@@BOARDROW 1 2026-11-26T17:00
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

Service start line logged **2026-12-05 01:21:33.254**, after the 04-19 compile of **2026-12-05T01:10:46Z**:

```
BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
```

Event Log of the BasketRisk hosts since 01:21:30 UTC: 5 information entries, no error, warning or alert.

## Task Commits

1. **Task 1: Author decision: restart the BasketRisk hosts** - no files, no commit (answered by the author)
2. **Task 2: Restart and verify** - `773810f` (docs)

## Files Created/Modified

- `.planning/phases/04-lot-api/04-NOTES.md` - author reply, pre-restart jobs and restart verification (G-04-9).

## Decisions Made

None beyond the author's reply to Task 1.

## Deviations from Plan

None in the production steps. One note on method: the Task 2 precondition names `compile.sh` and `run_tests.sh`. Both write to the instance, so, as in 04-11, they were not run again. The precondition was checked read-only: the 04-19 commits are in HEAD, `src/`, `scripts/` and `data/` are unchanged since `ba618b7`, 04-19-SUMMARY.md records `@@COMPILE-ERRORS=0` and `All PASSED` (42 methods), and the text of the 12 `BasketRisk.Humidity` classes in IRIS equals `src/` apart from blank lines, trailing spaces and generated storage blocks.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 04-18 can copy its README outputs and evidence from the running production: state A, replay complete at 2026-11-26T17:00.
- The live board rule was not exercised on the running production, which stays in replay mode; its evidence is the live cycle tests of 04-14, 04-15 and 04-19 (flagged assumption of the plan).
- `compile.sh` and `run_tests.sh` were not run after this restart. A recompile of humidity host classes would again not be loaded by the running hosts.

## Self-Check: PASSED

`04-NOTES.md` and this summary exist, commit `773810f` is an ancestor of HEAD, the plan's gates printed `1` (author reply), `1` (board row), `2` (job gate) and `1` (CallInterval), and the acceptance grep printed `1`.

---
*Phase: 04-lot-api*
*Completed: 2026-12-04*
