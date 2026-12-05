---
phase: 04-lot-api
plan: 27
subsystem: docs
tags: [readme, openapi, humidity-board, live-mode, review-disposition, verification, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-25 clock set back rule, reduced poll gate, live cycle tests and mutation run; 04-26 restart on that code"
provides:
  - "README Lot API Humidity board states what a clock set back does in live mode (D-47), with a pointer from Replay and live"
  - "README and docs/openapi.json name a weather answer without the hour as a cause of a skipped live hour (review IN-15)"
  - "04-NOTES.md 'Clock fix verification (G-04-22, G-04-23)' with VERIFIED-CLOCK-FIXES=1"
  - "WR-08, WR-09 and IN-15 recorded as fixed; 12 findings open of 25"
affects: [phase-04 verification, phase-06 judge-facing README]

# Actuals (#2632)
actuals:
  tokens: 1975
  tasks: 2
  commits: 2
plan_head_before: dc0aeb1b784827ad6c57d9d3b57d0837571e4b48
plan_head_after: ae294068f36d6a1b50d48424578e0bb37903d88e

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - README.md
    - docs/openapi.json
    - .planning/phases/04-lot-api/04-NOTES.md
    - .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md

key-decisions:
  - "D-47 (author) documented as the 04-25 tests prove it; no threshold, number or setting added to the README or openapi.json, info.version stays 1"
  - "WR-08, WR-09 and IN-15 recorded as fixed with the author's decisions; every other finding keeps its disposition"

patterns-established: []

requirements-completed: [LOT-03, LOT-04, EVAL-02]

coverage:
  - id: D1
    description: "The README Humidity board rule says what a clock set back does in live mode, what the Event Log warning names and when the board turns complete again; Replay and live points to it"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "04-27-PLAN.md Task 1 greps: 'A clock set back' in the Lot API rules and in Replay and live, 'in every cycle' in the rules"
        status: pass
    human_judgment: true
    rationale: "04-27-PLAN.md Task 2 human-check: the author reads the new bullet and the skipped-hour parenthesis as Sam and confirms they are understandable"
  - id: D2
    description: "README and openapi.json name the same third cause of a skipped live hour; Try it outputs, the LivePollSeconds row and info.version are unchanged"
    requirement: LOT-04
    verification:
      - kind: other
        ref: "04-27-PLAN.md Task 1 acceptance greps and python3 -I scripts/check_openapi.py (OPENAPI-KEYS-OK cases=13)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The running production passes the full suite, the 13 lot cases and the openapi check"
    requirement: EVAL-02
    verification:
      - kind: integration
        ref: "bash scripts/run_tests.sh (16 classes, 187 methods passed, exit 0)"
        status: pass
      - kind: e2e
        ref: "bash scripts/check_lots.sh (CHECK-LOTS-OK cases=13)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Evidence of G-04-22 and G-04-23 in 04-NOTES.md and WR-08, WR-09, IN-15 fixed in 04-REVIEW-DISPOSITION.md"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "04-27-PLAN.md Task 2 gates: VERIFIED-CLOCK-FIXES=1 count 1, disposition count 7, IN-12 and IN-14 open, total 25"
        status: pass
    human_judgment: false

duration: 3min
completed: 2026-12-05
status: complete
---

# Phase 4 Plan 27: Document and verify the clock fix Summary

**The README now says that a live clock set back sends and counts nothing and leaves the humidity board incomplete until the clock passes the last evaluated hour or the Service restarts (D-47), README and openapi.json name a weather answer without the hour as a cause of a skipped live hour, and the running production passed 187 tests, the 13 lot cases and the openapi check.**

## Performance

- **Duration:** about 3 min
- **Started:** 2026-12-05T12:27:06Z
- **Completed:** 2026-12-05T12:29:28Z (last task commit measured)
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments

- The rule Sam and the operator read covers the clock set back case and its consequence for a clock that ran ahead.
- UAT gaps G-04-22 and G-04-23 have their evidence in 04-NOTES.md (`VERIFIED-CLOCK-FIXES=1`).
- The review record has WR-08, WR-09 and IN-15 as fixed.

## Verification

Run on the production restarted in 04-26, replay complete at 2026-11-26T17:00. No host or container was restarted, enabled or disabled and no setting changed.

- `bash scripts/run_tests.sh`: exit 0, 16 classes, 187 methods passed, 0 failed, `All PASSED` (12:27:42 to 12:28:05 UTC). Run again by the tracer feedback gate after commit `8dea26c`: the same result (ended 12:28:53 UTC).
- `bash scripts/check_lots.sh`: `CHECK-LOTS-OK cases=13` (both runs).
- `python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json`: `OPENAPI-KEYS-OK cases=13` (both runs).
- Read after the second run: `@@COMPLETE 1`, `@@OTHER 0`, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, board row complete 1 at `2026-11-26T17:00`, CallInterval 2.

The container is in replay mode, so the clock rule was not exercised on the running production; its evidence is the live cycle tests of 04-25.

## Text Changes

**README, Humidity board, "A live hour with no sample":** the parenthesis now reads "(every weather fetch of the hour failed, or the weather answer did not contain it, or the Service ran no cycle in it)".

**README, Humidity board, new sub-bullet "A clock set back":**

> In live mode, the server clock can be set back to an hour before the last evaluated hour. The Service then sends and counts nothing, and writes a warning to the Event Log in every cycle while the clock stays before that hour. The warning names the clock hour and the last evaluated hour. The Service also saves the board incomplete. The board stays incomplete until the clock passes the last evaluated hour and a later hour is evaluated (then the **Live** rule above decides again), or until the humidity Service restarts (then the **Live** rule applies from the start). So a clock that ran ahead and is corrected back keeps the board incomplete until it passes the last evaluated hour again.

**README, "Replay and live", new paragraph:** "For what happens when the server clock is set back, see the "A clock set back" rule of the Humidity board under "Lot API"."

**docs/openapi.json, `HumidityBoard.complete` description:** the same three causes in the same words; nothing else changed.

## Disposition Changes

- WR-08: open to fixed (author option A, D-47; plans 04-25, 04-26, 04-27)
- WR-09: open to fixed (author decision, D-47; plan 04-25)
- IN-15: open to fixed (author decision, D-47; plan 04-27)
- `open: 15` to `open: 12`; `total: 25` unchanged

## Task Commits

1. **Task 1 (tracer): README and openapi state the clock rule and the third skipped-hour cause** - `8dea26c` (docs)
2. **Task 2: verification notes and the three dispositions** - `ae29406` (docs)

## Files Created/Modified

- `README.md` - clock set back sub-bullet, third skipped-hour cause, pointer from Replay and live
- `docs/openapi.json` - third skipped-hour cause in `HumidityBoard.complete`
- `.planning/phases/04-lot-api/04-NOTES.md` - "Clock fix verification (G-04-22, G-04-23)"
- `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md` - WR-08, WR-09, IN-15 fixed

## Decisions Made

None beyond the plan. Wording choices of the executor in the new bullet, not author rules: it uses "the last evaluated hour" (the plan's flagged assumption) while the Event Log message itself says "last answered hour", and it adds that the warning names both hours, as `TestLiveEarlierHourIsNotSent` checks.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- All 27 plans of Phase 4 have a summary; phase verification is next.
- Open for end-of-phase review: the Task 2 human-check (read the "A clock set back" bullet and the "A live hour with no sample" parenthesis as Sam).
- 12 review findings stay open in 04-REVIEW-DISPOSITION.md, among them IN-12 and IN-14.

## Self-Check: PASSED

- FOUND: `README.md`, `docs/openapi.json`, `.planning/phases/04-lot-api/04-NOTES.md`, `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md`
- FOUND commits: `8dea26c`, `ae29406`

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*
