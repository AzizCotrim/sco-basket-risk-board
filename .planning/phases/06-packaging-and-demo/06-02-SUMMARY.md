---
phase: 06-packaging-and-demo
plan: 02
subsystem: ui
tags: [css, responsive, headless-chrome, unittest, wsl]

requires:
  - phase: 05-monday-briefing
    provides: web/index.html and scripts/preview_briefing.py (fixtures per UI state)
provides:
  - "web/index.html with rules R1 to R17 of 06-UI-SPEC.md"
  - "scripts/briefing_layout_check.py and .js: AC-1 to AC-20 measured in headless Chrome on the preview fixtures"
  - "scripts/test_briefing_polish.py: every R rule present, script and markup equal to ee47da6 but for the components class"
affects: [06-05, 06-06]

actuals:
  tokens: 12014
  tasks: 3
  commits: 3
plan_head_before: 173b071caba83c642e216a5e6c1f3d2dd996432f
plan_head_after: b5fed6389c4f00f421d658b788871c42c7b3e88c
commits: 3

tech-stack:
  added: []
  patterns:
    - "Layout criteria are measured by a same-origin harness page that sizes one iframe per viewport and writes JSON for --dump-dom"
    - "A headless Windows Chrome called from WSL is started again when it prints nothing (new port not forwarded yet)"

key-files:
  created:
    - scripts/briefing_layout_check.py
    - scripts/briefing_layout_check.js
    - scripts/test_briefing_polish.py
  modified:
    - web/index.html

key-decisions:
  - "Executor choice, not an author rule: AC-20 compares the words of every visible text node and the body innerText without white space, because R3 makes the item code inline and changes only the spacing of innerText"
  - "Executor choice, not an author rule: AC-20 also compares each card selection and every row open, at 1440 and 375"
  - "R2 and R3 were built in Task 1, not Task 2, because AC-1 (the Task 1 verify) cannot pass with R1 alone"

patterns-established:
  - "test_briefing_polish pins the page script and markup to ee47da6: a later intended change of either must update that test"

requirements-completed: [DEMO-01]

coverage:
  - id: D1
    description: "Compact KPI cards, wider Expiring card, board closer to the cards (R1 to R3, AC-1 to AC-6)"
    requirement: "DEMO-01"
    verification:
      - kind: automated_ui
        ref: "python3 -I scripts/briefing_layout_check.py --compare-text build/briefing-ee47da6.html"
        status: pass
    human_judgment: false
  - id: D2
    description: "Header weights, disabled buttons, spacing, last-row borders and board fit from 1024px (R4 to R8, R10, R11, AC-7 to AC-12)"
    requirement: "DEMO-01"
    verification:
      - kind: automated_ui
        ref: "python3 -I scripts/briefing_layout_check.py --compare-text build/briefing-ee47da6.html"
        status: pass
      - kind: unit
        ref: "scripts/test_briefing_polish.py"
        status: pass
    human_judgment: false
  - id: D3
    description: "Readable board, tables and row detail below 640px (R9, R12 to R17, AC-13 to AC-19)"
    requirement: "DEMO-01"
    verification:
      - kind: automated_ui
        ref: "python3 -I scripts/briefing_layout_check.py --compare-text build/briefing-ee47da6.html"
        status: pass
    human_judgment: false
  - id: D4
    description: "Same words and figures in every preview state, script changed only by the components class (AC-20)"
    requirement: "DEMO-01"
    verification:
      - kind: automated_ui
        ref: "python3 -I scripts/briefing_layout_check.py --compare-text build/briefing-ee47da6.html"
        status: pass
      - kind: unit
        ref: "scripts/test_briefing_polish.py#test_script_changes_only_by_the_components_class"
        status: pass
    human_judgment: false
  - id: D5
    description: "The page reads well to the author on a desktop first screen and a phone-width window (AC-22)"
    requirement: "DEMO-01"
    verification: []
    human_judgment: true
    rationale: "Pending end-of-phase human check; not run, not passed"

duration: 9min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 02: Briefing polish Summary

**The briefing has the seventeen layout rules of the UI-SPEC: the KPI cards drop from 701px to 543px, the board no longer scrolls from 1024px up and reads below 640px, with AC-1 to AC-20 measured in headless Chrome and no word or figure changed.**

## Performance

- **Duration:** about 9 min
- **Started:** 2026-12-08T11:46:47Z
- **Completed:** 2026-12-08T11:56:00Z
- **Tasks:** 3
- **Files modified:** 4

## Task Commits

1. **Task 1: tracer, R1 through page, preview server and harness (with R2 and R3)** - `ba98c2d` (feat)
2. **Task 2 RED: static checks of the polish rules** - `56a859e` (test)
3. **Task 2 GREEN: R4 to R17 and the measured criteria** - `b5fed63` (feat)
4. **Task 3: static regression** - no file changed, so no commit

## Acceptance criteria, measured

Headless Chrome on Windows, preview fixtures. "Before" is the page of ee47da6 measured by the same script.

| AC | Limit | Measured | Before |
|----|-------|----------|--------|
| AC-1 | cards 560px or less (1440x900) | 543.4px | 701.4px |
| AC-2 | board heading top 1060px or less | 1041.4px | 1167.4px |
| AC-3 | card 3 = 1.5 x others, within 2px | 363/242px at 1200, 384/256px at 1440 and 1920 | equal widths |
| AC-4 | Open issues card shorter than Expiring | 298.4px against 543.4px | both 701.4px |
| AC-5 | card 3 table, no horizontal scroll at 8 widths | scrollWidth = clientWidth at all 8 | pass |
| AC-6 | DOM block order unchanged | header, banner, week, cards, detail, board, chase | pass |
| AC-7 | detail headers 600, basket headers 400, name 600 | 25 headers and 8 rows pass | headers 400 |
| AC-8 | every strong 600 (nodata) | 10 of 10 | some 700 |
| AC-9 | disabled colours, opacity 1 (unavailable) | 4 buttons and Refresh while loading pass | accent, opacity 0.7 |
| AC-10 | header gap 32px, week padding 24px, no default p margin | 32px, 24px, none, in all 9 states | 16px, 16px, 14px margins |
| AC-11 | no bottom border on last detail rows | 39 tables pass | 1px on th |
| AC-12 | no board scroll at 1024, 1040, 1200, 1440 | 959, 975, 1135, 1198px, each equal to its wrapper, closed and open | 983px in 959px |
| AC-13 | no page scroll at 320, 375, 639, every state | pass in all 9 states | pass |
| AC-14 | first column 128px, within 2px | 128px, 119 cells in 9 tables | 94.2 to 393.5px |
| AC-15 | Show details one line, inside its cell, 48px or more | 112 x 48px | pass |
| AC-16 | no board row taller than 175px | 159px | 210px |
| AC-17 | detail box = wrapper minus 16px, summary readable | 310/326px, 255/271px, 574/590px | 951.1px in 310px |
| AC-18 | box does not move when the wrapper scrolls | left 25px before and after | 41px to -632px |
| AC-19 | R9 and R12 to R17 absent at 640px and wider | 9 and 10 computed properties pass | not applicable |
| AC-20 | same words and figures in every state | pass in all 9 states, 1440 and 375 | reference |

Last line of the run: `LAYOUT-CHECK-OK criteria=20 states=9`.

The check was also proven to fail: on the old page, on a copy with one word changed and on a copy that hides the notes.

## AC-21

- Static half, run here: `scripts/test_preview_briefing.py` passes (14 tests) and the page script parses (`node --check`).
- Live half (page installed, `check_briefing.sh` prints `CHECK-BRIEFING-OK`): **not run here**. Carried by 06-06 on a fresh development instance. The author's instance was not touched and no command of this plan targeted `sco-ce-setup-sco-1` or port 52773.

## AC-22 (pending, end-of-phase human check)

Not run, not passed. To look:

1. `python3 -I scripts/preview_briefing.py --state ok --port 8765`
2. Open http://127.0.0.1:8765/index.html at desktop size (first screen), then in a phone-width window with one row opened. Ctrl+C stops the server.

Recommendation: approve if the cards no longer push the board far below them and the phone layout shows the narrow first column with a readable detail. One thing to look at: on the phone the "Cannot pack today" chip wraps to two lines; no criterion covers it.

As the UI-SPEC accepted (OQ-2 A), the first basket row is still below a 1440x900 first screen.

## Not covered

Firefox, Safari, a real phone, a screen reader (backlog 999.1) and the live IRIS page (06-06). Figures hold for Chrome on Windows with Segoe UI.

## TDD

- RED: `NO_COLOR=1 python3 -I -m unittest discover -s scripts -p 'test_briefing_polish.py' -v` ran 29 tests with 18 failures; `check tdd-red-evidence` returned `RED_EVIDENCE_OK` for `test_rule_r4`, which failed on its own assertion (the rule was absent). R1 to R3 already passed because Task 1 added them.
- GREEN: 29 tests pass after `b5fed63`. No refactor commit.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Task 1 verify could not pass with R1 alone**
- **Found during:** Task 1
- **Issue:** AC-1 is the height of the card row, set by the Expiring card. R1 leaves it at 701px. Measured on scratch copies: 638px with R2 only, 627px with R3 only, 543px with both.
- **Fix:** R2 and R3, exactly as the UI-SPEC writes them, moved from Task 2 into Task 1.
- **Files modified:** web/index.html
- **Committed in:** ba98c2d

**2. [Rule 3 - Blocking] The browser sometimes printed nothing**
- **Found during:** Task 1
- **Issue:** Windows Chrome called from WSL got `net::ERR_CONNECTION_REFUSED` on a port opened a moment before (WSL had not forwarded it yet).
- **Fix:** the runner starts the browser again, up to 10 times, only when the output is empty. 15 of 15 runs passed afterwards.
- **Files modified:** scripts/briefing_layout_check.py
- **Committed in:** ba98c2d

**3. [Rule 1 - Check design] AC-20 does not compare raw innerText**
- **Found during:** Task 2
- **Issue:** the plan asks to compare body innerText, but R3 turns the item code into an inline element, which removes a line break without changing any word.
- **Fix:** compare the words of each visible text node, and innerText with white space removed.
- **Files modified:** scripts/briefing_layout_check.js
- **Committed in:** b5fed63

---

**Total deviations:** 3 auto-fixed. **Impact:** same final page as planned; no value, word or rule outside the UI-SPEC.

## Issues Encountered

None beyond the deviations above.

## User Setup Required

None.

## Next Phase Readiness

- 06-05 can take screenshots of the polished page; `briefing_layout_check.py` has the browser discovery and the preview start it needs.
- 06-06 must run `check_briefing.sh` on the installed page (live half of AC-21).
- DEMO-01 is also declared by later plans of this phase, so it stays open in REQUIREMENTS.md until they finish.

## Self-Check: PASSED

The 3 created files and web/index.html exist; commits ba98c2d, 56a859e and b5fed63 are ancestors of HEAD. No preview server was left running.
