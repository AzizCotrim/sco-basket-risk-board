---
phase: 04-lot-api
plan: 13
subsystem: testing
tags: [lot-api, humidity-board, check-script, readme, review-disposition, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-09 answer key with humidityBoard; 04-10 BasketRisk.Humidity.BoardState; 04-11 restarted hosts with a complete persisted board; 04-12 humidityBoard in both lot answers, summary warning and the @@LOT-BOARD line"
provides:
  - "scripts/check_lots.sh compares the humidity board through the precondition, the service classes, REST and independent SQL of the persisted row"
  - "README Lot API rule 'Humidity board' with the rebuild window and the warning, and Try it outputs with the board"
  - "04-NOTES.md 'Humidity board verification (G-04-2)' with VERIFIED-HUMIDITY-BOARD=1"
  - "WR-01 recorded as fixed in 04-REVIEW-DISPOSITION.md (8 findings still open)"
affects: [phase-04-verification, briefing, packaging, README]

# Actuals (#2632)
actuals:
  tokens: 2783
  tasks: 2
  commits: 2
plan_head_before: 22a43ced22a1be5faa761c86413f6e1a892ed603
plan_head_after: fe8842b56268c973af5f9a6fdcbc42c387ef55a4

tech-stack:
  added: []
  patterns:
    - "README command outputs are pasted by a script that runs the command blocks of the README, then rerun to confirm they match"

key-files:
  created: []
  modified:
    - scripts/check_lots.sh
    - README.md
    - .planning/phases/04-lot-api/04-NOTES.md
    - .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md

key-decisions:
  - "04-13: check_lots.sh needs the key's state A humidity board (precondition) and compares it in the service classes, REST and the persisted row; README documents the board and its rebuild window; WR-01 recorded as fixed"

patterns-established:
  - "A lot check stops (exit 2) on a board that is not the key's state, and mutation runs use temporary key copies only"

requirements-completed: [EVAL-02, LOT-03, LOT-04]

coverage:
  - id: D1
    description: "One command proves the 13 lot key cases with humidityBoard through the service classes and REST, confirms the persisted board row by bound SQL, stops on a board that is not state A and reports a changed board for its case"
    requirement: EVAL-02
    verification:
      - kind: e2e
        ref: "bash scripts/check_lots.sh (CHECK-LOTS-OK cases=13)"
        status: pass
      - kind: e2e
        ref: "bash scripts/check_lots.sh --key <copy with states.A.board.complete=false> (CHECK-LOTS-PRECONDITION, exit 2)"
        status: pass
      - kind: e2e
        ref: "bash scripts/check_lots.sh --key <copy with case 1 lastHour changed> (DIFF 1 service and rest lines, exit 1)"
        status: pass
    human_judgment: false
  - id: D2
    description: "README 'Lot API' explains humidityBoard, when the board is complete, the rebuild window and the summary warning, with Try it outputs copied from a run"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "plan 04-13 task 2 README greps (warning text 1, lastHour 2) and a second run of the README command blocks with unchanged output"
        status: pass
    human_judgment: true
    rationale: "Whether Sam understands from humidityBoard and the summary when the numbers are complete is the task's human-check"
  - id: D3
    description: "Verification evidence of the board in 04-NOTES.md and WR-01 marked fixed in the disposition record"
    requirement: EVAL-02
    verification:
      - kind: other
        ref: "grep VERIFIED-HUMIDITY-BOARD=1 in 04-NOTES.md (1) and the WR-01 regex check on 04-REVIEW-DISPOSITION.md (3)"
        status: pass
    human_judgment: false

duration: 3min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 13: Lot Check, README and WR-01 for the Humidity Board Summary

**`check_lots.sh` now proves the 13 lot cases with the humidity board three ways, the README tells Sam when the board is incomplete and how long a rebuild takes, and WR-01 is recorded as fixed.**

## Performance

- **Duration:** about 3 min (start recorded at 2026-12-04T00:27:30Z, after the context reading)
- **Completed:** 2026-12-04T00:30Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments

- The check stops with `CHECK-LOTS-PRECONDITION` when the running board is not the key's state A board, sends each case the board of its state to `Next.Print` / `Packable.Print`, and compares the persisted row of `BasketRisk.Humidity.Service` by bound SQL. It still only reads.
- README "Lot API" has the **Humidity board** rule (D-38 to D-40), including that right after a start `lastHour` still shows the previously saved hour (D-41 (2)). Rebuild figures: about 5.5 minutes at `CallInterval` 2 (the 04-03 and 04-11 restarts, 5 min 27 s each) and about 81 minutes at 30 s (the review's 162 cycles).
- Try it prints `humidityBoard` for both endpoints.

## Verification

`bash scripts/check_lots.sh` (exit 0, run again after both task commits):

```
CHECK-LOTS-OK cases=13
```

Copy of the key with `states.A.board.complete=false` (exit 2):

```
CHECK-LOTS-PRECONDITION the humidity board is not the key's state A board: it is @@LOT-BOARD complete=1 lastHour=2026-11-26T17:00, the key needs @@LOT-BOARD complete=0 lastHour=2026-11-26T17:00
```

Copy of the key with the `lastHour` of case 1 changed (exit 1):

```
CHECK-LOTS-FAIL
DIFF oracle key LOT-ORACLE-MATCH key.cases[0].body.humidityBoard.lastHour: '2026-11-26T16:00' in the file, '2026-11-26T17:00' recomputed
DIFF 1 service.body.humidityBoard.lastHour 2026-11-26T16:00 2026-11-26T17:00
DIFF 1 rest.body.humidityBoard.lastHour 2026-11-26T16:00 2026-11-26T17:00
```

`check_openapi.py`: `OPENAPI-KEYS-OK cases=13`. The full IRIS suite was not run again; 04-NOTES.md quotes the 04-12 run (159 methods, All PASSED), and `src/`, `data/` and `docs/` are unchanged since `73711f8`.

README commands rerun from the README text: 5 command blocks (4 of Try it, 1 of Check); the two lot outputs changed (the `humidityBoard` line), the 404, 401 and check outputs were identical. A second run matched all 5. Board lines printed:

```
humidityBoard: {"complete": true, "lastHour": "2026-11-26T17:00"}
PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared
packable: 0  packableIncludingHeld: 35
humidityBoard: {"complete": true, "lastHour": "2026-11-26T17:00"}
```

Disposition change: WR-01 `open` -> `fixed` in the frontmatter and the table, `open: 9` -> `open: 8`. WR-02 and IN-01 to IN-07 are unchanged.

Acceptance greps: task 1 printed 2, 1 and 0; task 2 printed 1 and 1. Task verifies: 1, 1 (precondition), 2 (DIFF 1 lines), 1, 2, 1 and 3.

Tracer gate: interactive run, `end-of-phase`, automated-only verify. The verify was run again after the task 1 commit, passed (1), and execution continued to task 2.

The persisted board still reads complete at 2026-11-26T17:00 with the state A holds. No host was restarted, enabled or disabled and no production setting was changed.

## Task Commits

1. **Task 1: Tracer: check_lots.sh compares the humidity board** - `30384cd` (test)
2. **Task 2: README rule and outputs, verification notes, WR-01 fixed** - `fe8842b` (docs)

**Plan metadata:** the docs commit that adds this file.

## Files Created/Modified

- `scripts/check_lots.sh` - board in the key reading, precondition, service arguments, independent SQL and header comment
- `README.md` - "Humidity board" rule, Try it commands and outputs, Check text
- `.planning/phases/04-lot-api/04-NOTES.md` - "Humidity board verification (G-04-2)"
- `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md` - WR-01 fixed

## Decisions Made

None. No threshold, setting or business rule was added or changed.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- **Open point for the author (live mode only, read from the code, not run).** A start of the Service sends Reset, which deletes the humidity issues and resets the zone state. Under D-38 and D-41 (3) a live board reads complete after the first answered sample with nothing pending, but with `ConsecutiveHours` 2 no zone can open before a second hour. In that interval `complete` is `true` while soft lots can still read as good. The default replay is not affected. The code and the README rule follow D-38 as decided; whether to change the rule or document this is the author's decision.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Last plan of phase 04 and of gap G-04-2; ready for phase verification.
- Pending human-check (end-of-phase): read the README "Humidity board" rule and the Try it outputs as Sam on a December Monday.
- The live-mode point above awaits the author.

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*

## Self-Check: PASSED

The four modified files exist; commits `30384cd` and `fe8842b` are ancestors of HEAD.
