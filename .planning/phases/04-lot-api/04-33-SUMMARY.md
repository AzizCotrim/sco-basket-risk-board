---
phase: 04-lot-api
plan: 33
subsystem: docs
tags: [readme, humidity-board, review-disposition, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "README 'Humidity board' sub-bullet 'A Service that is not running' (plan 04-32); UAT test 46 decision and gap G-04-46 (review WR-13)"
provides:
  - "README sub-bullet 'A Service that is not running' says how to detect a stopped humidity Service in live mode and in replay (review text)"
  - "WR-13 recorded as fixed in 04-REVIEW-DISPOSITION.md"
affects: [phase-04-verification, phase-06-readme]

# Actuals (#2632): chars/4 over the lines added by the two task commits
actuals:
  tokens: 276
  tasks: 2
  commits: 2
plan_head_before: 7f003e284e55fb3c17da02f07c4b2bab45c8c1f2
plan_head_after: 134bdaa793def28adc5e92787956844b7b3085ea

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - README.md
    - .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md

key-decisions:
  - "The author's UAT test 46 decision (option A) is applied with the review text for WR-13: one README sub-bullet, text only, no code, number, setting, restart or openapi change"
  - "WR-13 is recorded as fixed; 17 findings stay open, IN-07 among them, and the WR-12 row keeps its plan 04-32 record"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "The README 'A Service that is not running' sub-bullet says that lastHour shows the age of the saved board in live mode, and that in replay the host is checked with BasketRisk.Setup.Production.Status() (the @@JOB and @@RUNNING lines)"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "04-33-PLAN.md task 1 exact-text gate (README-ONLY-WR13), whole-line and old-advice greps and the eight acceptance criteria"
        status: pass
    human_judgment: false
  - id: D2
    description: "04-REVIEW-DISPOSITION.md records WR-13 as fixed with the author's decision and gap G-04-46; open 17, total 35"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "04-33-PLAN.md task 2 verify command and the nine acceptance criteria"
        status: pass
    human_judgment: false

# Metrics
duration: 1min
completed: 2026-12-05
status: complete
---

# Phase 4 Plan 33: README advice for a stopped humidity Service that works in replay (G-04-46) Summary

**The README now limits the `lastHour` advice for a stopped humidity Service to live mode and, for replay (the default), points to `BasketRisk.Setup.Production.Status()`, in the review's words chosen by the author; WR-13 is recorded as fixed.**

## Performance

- **Duration:** 1 min
- **Started:** 2026-12-05T21:22:27Z
- **Completed:** 2026-12-05T21:23:05Z (task commits and measurements)
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments

- Replaced README line 172 with the review's WR-13 text; the rest of the README is byte for byte the 3934396 README.
- Recorded WR-13 as fixed in the review disposition; open findings went from 18 to 17, total stays 35.

## README line 172

Before:

```markdown
  - **A Service that is not running.** A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, `complete: true` included, until the next start; check `lastHour` to see how old it is.
```

After:

```markdown
  - **A Service that is not running.** A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, `complete: true` included, until the next start. In live mode `lastHour` shows how old that value is. In replay `lastHour` is a replayed hour, and a finished replay shows the same value whether the Service runs or not, so check the host with `BasketRisk.Setup.Production.Status()` (the `@@JOB` and `@@RUNNING` lines).
```

## Disposition change

| Item | Before | After |
|------|--------|-------|
| WR-13 (frontmatter and table) | open, source `-` | fixed, source cites UAT test 46, gap G-04-46 and plan 04-33 |
| `open` | 18 | 17 |
| `total` | 35 | 35 |

IN-07 stays open and the WR-12 row keeps its plan 04-32 record.

## Gate outputs

### Task 1 (tracer)

| Check | Expected | Output |
|-------|----------|--------|
| Verify 1: README-ONLY-WR13 count | 1 | 1 PASS |
| Verify 2: whole-line grep of the new sub-bullet | 1 | 1 PASS |
| Verify 3: old advice grep | 0 | 0 PASS |
| `wc -l < README.md` | 257 | 257 PASS |
| Humidity board sub-bullets | 9 | 9 PASS |
| Line follows "A live hour with no sample." | 1 | 1 PASS |
| Line precedes "A clock set back." | 1 | 1 PASS |
| Digits in the sub-bullet | 0 | 0 PASS |
| Try it board outputs (`"lastHour": "2026-11-26T17:00"`) | 2 | 2 PASS |
| docs/openapi.json sha256 `c5a3760e...847feb` | 1 | 1 PASS |
| CODE-UNCHANGED (src, scripts, data, web, docs against 3934396) | 1 | 1 PASS |

Tracer feedback gate (interactive, `end-of-phase`, automated verify only): the three verify commands were re-run after the commit and printed 1, 1 and 0. This also met the Task 2 precondition.

### Task 2

| Check | Expected | Output |
|-------|----------|--------|
| Verify: WR-13 frontmatter, row and `open: 17` count | 3 | 3 PASS |
| `disposition: open` entries | 17 | 17 PASS |
| `disposition: fixed` entries | 18 | 18 PASS |
| Table rows | 35 | 35 PASS |
| Rows without exactly 5 pipes | 0 | 0 PASS |
| `total: 35` | 1 | 1 PASS |
| IN-07 row open | 1 | 1 PASS |
| IN-07 frontmatter open | 1 | 1 PASS |
| WR-12 plan 04-32 record | 1 | 1 PASS |
| WR-11 row open | 1 | 1 PASS |

### Plan-level verification

`git diff --quiet 3934396 -- src scripts data web docs` printed CODE-UNCHANGED, docs/openapi.json keeps sha256 `c5a3760ef6c6bb4cfff0e81b1ab218af93581fddc3e48f6f719810ed18847feb`, and the README has both Try it board outputs. Nothing was run against IRIS: no compile, test, `Status()` call, restart or setting change, as the plan requires. The names in the new sentence were checked in the source only: `ClassMethod Status()` at `src/BasketRisk/Setup/Production.cls:297`, which writes the `@@JOB` (line 313) and `@@RUNNING` (line 318) lines.

## Task Commits

Each task was committed atomically:

1. **Task 1: README sub-bullet carries the review's WR-13 text** - `56f152c` (docs)
2. **Task 2: Record WR-13 as fixed in the review disposition** - `134bdaa` (docs)

## Files Created/Modified

- `README.md` - one sub-bullet of the Humidity board rule replaced.
- `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md` - WR-13 fixed, open 17.

## Decisions Made

None beyond the author's UAT test 46 decision (option A), applied as written in the plan.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Gap G-04-46 is closed in the README and the disposition; Phase 04 is ready for verification.
- 17 review findings stay open in 04-REVIEW-DISPOSITION.md, IN-07 among them.

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*

## Self-Check: PASSED

README.md, 04-REVIEW-DISPOSITION.md and this SUMMARY exist; commits `56f152c` and `134bdaa` are ancestors of HEAD and resolve as the two commits of plan 04-33.
