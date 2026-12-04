---
phase: 04-lot-api
plan: 11
subsystem: infra
tags: [iris, interoperability, production-restart, humidity-board, verification, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-10 BasketRisk.Humidity.BoardState and the Service that writes it; 04-03 restart procedure and the author's keep-2 for CallInterval"
provides:
  - "The running BasketRisk hosts execute the 04-10 code; the board row of BasketRisk.Humidity.Service reads Complete 1, LastHour 2026-11-26T17:00"
  - "Demo board rebuilt in state A at Today 2026-12-11, replay stop 2026-11-26T17:00"
  - "Author reply and restart evidence in 04-NOTES.md (VERIFIED-BOARD-RESTART=1)"
affects: [04-12, 04-13, lot-api, briefing]

# Actuals (#2632)
actuals:
  tokens: 1181
  tasks: 2
  commits: 1
plan_head_before: 188ec2142d3a59e7df0f9f82efcb3b4328d207eb
plan_head_after: 3c3d1123e8e5a233c07cb608e6e8539a10f16183

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - .planning/phases/04-lot-api/04-NOTES.md

key-decisions:
  - "04-11: the author replied 'Reiniciar, manter 2 (Recommended)': the three BasketRisk hosts were restarted once on the 04-10 code, CallInterval stays 2; state A rebuilt and the persisted board reads complete at 2026-11-26T17:00 (VERIFIED-BOARD-RESTART=1)"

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
    description: "The running humidity Service persists the board state: Complete 1, LastHour 2026-11-26T17:00"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "scripts/iris.sh bound SELECT Complete, LastHour FROM BasketRisk_Humidity.BoardState WHERE ConfigName = BasketRisk.Humidity.Service"
        status: pass
    human_judgment: false
  - id: D3
    description: "No setting changed: the Service CallInterval is still 2"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "scripts/iris.sh Production.Status() line @@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2"
        status: pass
    human_judgment: false

# Metrics
duration: 8min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 11: Restart on the board code Summary

**With the author's approval the three BasketRisk hosts were restarted once on the 04-10 code; the replay rebuilt state A in about 5.5 minutes and the persisted humidity board reads complete at 2026-11-26T17:00.**

## Performance

- **Duration:** about 8 min (continuation after the Task 1 checkpoint)
- **Started:** 2026-12-04T00:13:40Z
- **Completed:** 2026-12-04T00:21Z
- **Tasks:** 2 (Task 1 is the author checkpoint, no commit)
- **Files modified:** 1

## Accomplishments

- The author's question and reply are recorded verbatim in 04-NOTES.md with `APPROVED_BOARD_RESTART=yes`.
- Health gate passed right before the restart; N0 (`@@OTHER`) was 0 and is still 0.
- Restart at 00:14:30 UTC with `Enable(0)`, `Enable(1)`, `Status()`; no `@@ENABLE-ERROR` or `@@APPLY-ERROR`. Replay complete at 00:19:57 UTC.
- DOCK and RECEIVING are open critical, STORAGE open alert, no PICKING issue; the three issue lines are identical to the ones of the 04-03 restart.

## Verification evidence

Author's reply to Task 1 (selected label, verbatim): `Reiniciar, manter 2 (Recommended)`; option text: `Reinicia agora, CallInterval continua 2, e depois verifica o state A e o BoardState completo em 2026-11-26T17:00.`

```
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
@@BOARDROW 1 2026-11-26T17:00
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

- The three plan `<verify>` commands each printed 1, and the acceptance grep (`VERIFIED-BOARD-RESTART=1` or `BOARD-RESTART-DEFERRED=1`) printed 1.
- Event Log of the BasketRisk hosts since 00:14:00 UTC: 5 information entries, no error, warning or alert.

## Task Commits

1. **Task 1: Author decision: restart the BasketRisk hosts** - no commit (checkpoint; the reply is recorded by Task 2)
2. **Task 2: restart the BasketRisk hosts and verify the rebuilt board and its persisted state** - `3c3d112` (docs)

## Files Created/Modified

- `.planning/phases/04-lot-api/04-NOTES.md` - sections "Author decision: board restart (G-04-2)" and "Board restart verification (G-04-2)"

## Decisions Made

None beyond the author's reply above.

## Deviations from Plan

**1. Task 2 precondition checked read-only**
- **Found during:** Task 2, before the restart
- **Issue:** The precondition names `bash scripts/compile.sh` and `bash scripts/run_tests.sh ...`. Both write to the instance, and the executor may only use read-only checks for a precondition.
- **Check used instead:** `db57f78` and `49beecd` are in HEAD; `src/`, `scripts/` and `data/` are unchanged since `49beecd`, where 04-10-SUMMARY.md records `@@COMPILE-ERRORS=0` and `All PASSED` for the four classes; IRIS holds compiled `BoardState` and `Service` classes whose exported text equals `src/` apart from blank lines and the generated storage block of BoardState.
- **Not done:** the two commands were not run again in this plan.
- **Files modified:** none

---

**Total deviations:** 1 (verification method of the precondition).
**Impact on plan:** None on the production. The restart check and the board row show the running Service executes the 04-10 code.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 04-12 and 04-13 can start: the board row of `BasketRisk.Humidity.Service` exists and reads complete at 2026-11-26T17:00, and the demo board is state A.
- UAT gap G-04-2 stays open until 04-12 and 04-13 are done. LOT-03 is shared with those plans.
- The approval covered one restart. Another restart needs a new answer from the author.

## Self-Check: PASSED

- FOUND: .planning/phases/04-lot-api/04-NOTES.md
- FOUND: .planning/phases/04-lot-api/04-11-SUMMARY.md
- FOUND: 3c3d112

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
