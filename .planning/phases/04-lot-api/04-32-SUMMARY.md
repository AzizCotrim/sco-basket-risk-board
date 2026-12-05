---
phase: 04-lot-api
plan: 32
subsystem: docs
tags: [readme, humidity-board, lot-answer-key, review-disposition, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "README 'Humidity board' rule and 'Check' paragraph (04-13 to 04-31); UAT test 43 and 44 decisions and gaps G-04-43 (review WR-12) and G-04-44 (review IN-21)"
provides:
  - "README 'Humidity board' sub-bullet 'A Service that is not running' (review text)"
  - "README 'Check' paragraph dates the lot answer key as the git history shows (review text)"
  - "WR-12 and IN-21 recorded as fixed in 04-REVIEW-DISPOSITION.md"
affects: [phase-04-verification, phase-06-readme]

# Actuals (#2632): chars/4 over the lines added by the three task commits
actuals:
  tokens: 559
  tasks: 3
  commits: 3
plan_head_before: 8842e29ca56a2fbede23b862a4c826c89607663e
plan_head_after: 7394d8e110f75736e7b818d4c4cd7b1ca40980e0

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - README.md
    - .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md

key-decisions:
  - "The author's UAT test 43 decision (option A) is applied with the review text for WR-12 only: one README sub-bullet, no OnTearDown or other code change, no restart, setting or number"
  - "The author's UAT test 44 decision (option A) is applied with the review text for IN-21: only the first sentence of the README Check paragraph changed"
  - "WR-12 and IN-21 are recorded as fixed; 17 findings stay open, IN-07 among them"

patterns-established: []

requirements-completed: [LOT-03, EVAL-02]

coverage:
  - id: D1
    description: "The README 'Humidity board' rule says that a disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, complete: true included, until the next start, and points to lastHour"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "04-32-PLAN.md task 1 exact-text gate (README-ONLY-WR12), the whole-line and position greps and the five acceptance criteria"
        status: pass
    human_judgment: false
  - id: D2
    description: "The README 'Check' paragraph says the expected lots and counts were first committed before the lot code existed and the humidityBoard fields were added later by regenerating the file"
    requirement: EVAL-02
    verification:
      - kind: other
        ref: "04-32-PLAN.md task 2 exact-text gate (README-ONLY-WR12-IN21), HISTORY-OK, KEY-SAME-WITHOUT-BOARD and the other acceptance criteria"
        status: pass
    human_judgment: false
  - id: D3
    description: "04-REVIEW-DISPOSITION.md records WR-12 and IN-21 as fixed with the author's decisions and gaps G-04-43 and G-04-44; open 17, total 34"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "04-32-PLAN.md task 3 verify command and the nine acceptance criteria"
        status: pass
    human_judgment: false

# Metrics
duration: 2min
completed: 2026-12-05
status: complete
---

# Phase 4 Plan 32: README board rule for a stopped Service and answer key history (G-04-43, G-04-44) Summary

**The README now says that a stopped humidity Service leaves the last saved board in place, `complete: true` included, and dates the lot answer key as `git log` shows, both in the review's words chosen by the author; WR-12 and IN-21 are recorded as fixed.**

## Performance

- **Duration:** about 2 min
- **Started:** 2026-12-05T20:44:36Z
- **Completed:** 2026-12-05T20:45:59Z
- **Tasks:** 3
- **Files modified:** 2

## Accomplishments

- One sub-bullet added under "Humidity board" (now 9 sub-bullets), between "A live hour with no sample." and "A clock set back.".
- The sentence that dated the whole answer key before the lot code is replaced by two sentences that match the history.
- WR-12 and IN-21 moved from `open` to `fixed` in the review disposition, citing 04-UAT.md tests 43 and 44.

## README sub-bullet added (line 172)

> **A Service that is not running.** A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, `complete: true` included, until the next start; check `lastHour` to see how old it is.

## README Check sentence

Before (5fc77ce):

> The 13 lot queries and their expected answers are in `data/lot-expected.json`, written by `scripts/lot_oracle.py` from a raw table dump before the lot code existed.

After (line 253):

> The 13 lot queries and their expected answers are in `data/lot-expected.json`, written by `scripts/lot_oracle.py` from a raw table dump. The expected lots and counts were first committed before the lot code existed; the `humidityBoard` fields were added later by regenerating the file with the same script, before the answers carried them.

The rest of the paragraph is unchanged.

## Gate outputs

Task 1 (tracer), run before the commit; the four verify commands were run again after it with the same results:

| Gate | Result | Expected |
|------|--------|----------|
| README equals the 5fc77ce README with only the WR-12 line inserted (README-ONLY-WR12) | 1 | 1 |
| Sub-bullet as a whole line, word for word | 1 | 1 |
| It follows "A live hour with no sample." | 1 | 1 |
| It is followed by "A clock set back." | 1 | 1 |
| README line count | 257 | 257 |
| Humidity board sub-bullets | 9 | 9 |
| Try it `lastHour` outputs | 2 | 2 |
| docs/openapi.json sha256 c5a3760e... | 1 | 1 |
| src, scripts, data, web, docs unchanged since 5fc77ce | 1 | 1 |

Task 2, run before the commit and again after the Task 3 commit:

| Gate | Result | Expected |
|------|--------|----------|
| README equals the 5fc77ce README with only both changes (README-ONLY-WR12-IN21) | 1 | 1 |
| Old clause "raw table dump before the lot code existed" | 0 | 0 |
| Review sentences followed by the unchanged rest of the paragraph | 1 | 1 |
| README line count | 257 | 257 |
| Paragraph start, once | 1 | 1 |
| Task 1 gate (README-ONLY-WR12) | 1 | 1 |
| Commit order the sentence states (HISTORY-OK) | 1 | 1 |
| Key equals the 4f1677a key without the board fields (KEY-SAME-WITHOUT-BOARD) | 1 | 1 |
| data/lot-expected.json sha256 fd868970... | 1 | 1 |
| src, scripts, data, web, docs unchanged since 5fc77ce | 1 | 1 |

Task 3, run before the commit and again after it:

| Gate | Result | Expected |
|------|--------|----------|
| WR-12 and IN-21 fixed in frontmatter and table with gap ids, `open: 17` | 5 | 5 |
| `disposition: open` entries | 17 | 17 |
| `disposition: fixed` entries | 17 | 17 |
| Table rows | 34 | 34 |
| Rows without exactly 5 pipes | 0 | 0 |
| `total: 34` | 1 | 1 |
| IN-07 row still open with source `-` | 1 | 1 |
| IN-07 still open in the frontmatter | 1 | 1 |
| IN-19 still fixed | 1 | 1 |
| WR-11 still open | 1 | 1 |

## Disposition change

WR-12 and IN-21: `open` to `fixed` in the frontmatter and the table, with sources citing 04-UAT.md test 43 (gap G-04-43) and test 44 (gap G-04-44) and plan 04-32. `open: 19` to `open: 17`; `total: 34` and `recorded:` unchanged. No other finding changed.

## Task Commits

Each task was committed atomically:

1. **Task 1: README humidity board rule for a Service that is not running** - `7305762` (docs)
2. **Task 2: README answer key sentence matches the git history** - `b32fe37` (docs)
3. **Task 3: Record WR-12 and IN-21 as fixed in the review disposition** - `7394d8e` (docs)

## Files Created/Modified

- `README.md` - one sub-bullet added (line 172), first sentence of the Check paragraph replaced (line 253)
- `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md` - WR-12 and IN-21 fixed, open count 17

## Decisions Made

None beyond the plan: both wordings are the author's choices in UAT tests 43 and 44 (review WR-12 and IN-21 Fix texts). The position of the WR-12 sub-bullet is the planner's choice, as flagged in the plan; moving it would change no wording.

## Deviations from Plan

None - plan executed exactly as written.

The tracer feedback gate ran as `end-of-phase` with automated checks only: the four verify commands passed again after the Task 1 commit, so no checkpoint was raised.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Gaps G-04-43 and G-04-44 are closed; this is the last plan of Phase 4, ready for the phase verification.
- Text-only change: nothing was run against IRIS, no host was restarted and no setting was changed.
- Review IN-07 was not requested and stays open.

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*

## Self-Check: PASSED

SUMMARY.md, README.md and 04-REVIEW-DISPOSITION.md exist; commits 7305762, b32fe37 and 7394d8e are ancestors of HEAD; the new sub-bullet is on README line 172 and the Check paragraph on line 253.
