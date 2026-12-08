---
phase: 06-packaging-and-demo
plan: 05
subsystem: docs
tags: [screenshots, png, sco-workbench, power-bi, briefing, headless-chrome]

requires:
  - phase: 06-packaging-and-demo
    provides: "06-02: the D-18 briefing polish, the preview server and the headless Chrome layout check"
provides:
  - "Five README evidence images that pass scripts/check_images.py --require all"
  - "scripts/check_images.py: PNG, minimum size, size limit and metadata checks, with --strip"
  - "scripts/workbench_up.sh: optional Workbench step at commit 552b3cc"
  - "KPI cards of one row with equal height, each button directly below its card text (AC-4, AC-23)"
affects: [06-06, 06-13, 06-14]

actuals:
  tokens: 4640
  tasks: 3
  commits: 10
plan_head_before: 0b6435384af48cdce7c4f272bf59b93f49d206a6
plan_head_after: 4e48840e6f6d8e54e645df54da59fad9e767ffff

tech-stack:
  added: []
  patterns:
    - "README images are listed in the IMAGES table of check_images.py and stripped of metadata before commit"

key-files:
  created:
    - scripts/check_images.py
    - scripts/workbench_up.sh
    - docs/images/briefing-desktop.png
    - docs/images/briefing-phone.png
    - docs/images/workbench-dock-issue.png
  modified:
    - powerbi/screenshots/supplier-ranking.png
    - powerbi/screenshots/supplier-selected.png
    - web/index.html
    - scripts/briefing_layout_check.js
    - scripts/briefing_layout_check.py
    - scripts/test_briefing_polish.py
    - .planning/phases/06-packaging-and-demo/06-UI-SPEC.md
    - .planning/phases/06-packaging-and-demo/deferred-items.md

key-decisions:
  - "Author, 2026-12-08 (AC-22): cards of one row get equal height only, not equal width"
  - "Author, 2026-12-08: card buttons sit directly below the card text, not pinned to the bottom of the stretched card"
  - "Author, 2026-12-08: the Power BI screenshots are used as they are, an exception to D-19 ('Filtrar (0)' buttons, selection handles in the second image)"
  - "Author, 2026-12-08: humidity issue Details become readable sentences (changes Phase 3 D-22); wording not yet approved, due before 12-14, no code written"
  - "Executor choice, not an author rule: the minimum image sizes and the 1,500,000 byte limit of check_images.py"

patterns-established:
  - "Measure a button position from the last element of the card body, not from the body box, which can grow"

requirements-completed: [PKG-03]

coverage:
  - id: D1
    description: "The five evidence images exist, are PNG, large enough, below the size limit and carry no text or EXIF metadata"
    requirement: PKG-03
    verification:
      - kind: other
        ref: "python3 -I scripts/check_images.py --require all (IMAGES-OK checked=5)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Optional Workbench step pinned at 552b3cc, refusing a clone at another commit or with local changes"
    verification:
      - kind: other
        ref: "bash scripts/workbench_up.sh --check (WORKBENCH-PIN-OK commit=552b3cc)"
        status: pass
    human_judgment: true
    rationale: "The default mode (build and start) was only run with a fake docker, never on a real one"
  - id: D3
    description: "KPI cards of a row have equal height and each button sits directly below its card text"
    verification:
      - kind: automated_ui
        ref: "python3 -I scripts/briefing_layout_check.py (LAYOUT-CHECK-OK criteria=20 states=9; AC-4 and AC-23)"
        status: pass
    human_judgment: true
    rationale: "AC-22: the author has not yet looked at the final version"
  - id: D4
    description: "Phone briefing, Workbench DOCK issue and the two Power BI views show what the README will claim"
    verification: []
    human_judgment: true
    rationale: "Image content is a visual judgement; the Power BI images carry a recorded exception to D-19"

duration: "about 2h 45min wall clock, including waits for the author"
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 05: README evidence images and optional Workbench step Summary

**Five checked evidence images (briefing desktop and phone, DOCK humidity issue in the SCO Workbench, two Power BI views), a Workbench start script pinned at 552b3cc, and the card layout change the author asked for while looking at the page.**

## Performance

- **Duration:** about 2h 45min wall clock (first commit 2026-12-08T13:27Z), including waits for the author
- **Completed:** 2026-12-08
- **Tasks:** 3 of 3
- **Files changed:** 12 code, image and planning files before this summary

## Accomplishments

- `check_images.py --require all` prints `IMAGES-OK checked=5`.
- `workbench_up.sh --check` prints `WORKBENCH-PIN-OK commit=552b3cc`; no tracked file of the author's clone is modified.
- Cards of one row have the same height; each button starts 8px below its card text (AC-23, new).

| Image | Size (px) | How it was made |
|-------|-----------|-----------------|
| docs/images/briefing-desktop.png | 1440x900 | headless Chrome on the preview server, state ok |
| docs/images/briefing-phone.png | 750x1624 | headless Chrome through a PowerShell relay, 375x812 CSS viewport at scale 2, first row open |
| docs/images/workbench-dock-issue.png | 1440x900 | headless Chrome through a PowerShell relay, DOCK issue in the Workbench |
| powerbi/screenshots/supplier-ranking.png | 2164x1212 | taken by the author |
| powerbi/screenshots/supplier-selected.png | 2167x1223 | taken by the author |

## Task Commits

1. **Task 1: desktop briefing image and image checks** - `2085adc` (feat)
2. **Task 2: optional Workbench step at a pinned commit** - `f82a704` (feat), `d0f14db` (docs: what it did not check)
3. **Task 3: screenshots** - `cf22406` (phone and Workbench), `a8f9a55` (Power BI)

Card layout from the author's look, outside the plan's tasks:

- `65e8666` (fix) equal card height; `e7cca9e` (docs) desktop image retaken
- `f2bf620` (fix) button below the card text; `e9d2b8e` (docs) desktop image retaken
- `4e48840` (docs) the author's answers in deferred-items.md

## The author's answers (2026-12-08)

**AC-22.** The author wrote: "a unica coisa do 1 que nao gostei é que os quadros ao lado do quadro Supplier on-time delivery nao estao todos do mesmo tamanho", then "só a altura". Approved apart from the card height; the fix is applied. **Open: the author has not yet looked at the final version.**

**Closed 2026-12-08 (recorded during 06-06):** the author approved the final briefing look ("Aprovado (Recommended)").

**Card buttons: "Abaixo do texto (Recommended)".** Equal height kept, button directly below the text. The criterion was written first and failed on the unfixed page (up to 427px between text and button). The new desktop image was compared with the one of `2085adc`: the three buttons that were on the first screen (on-time, late POs, open issues) are there again at the same place. The Expiring button was below the first screen then and still is.

**Power BI: "Usar como estão (Recommended)".** Exception to D-19 and to this plan's "no non-English Power BI interface" prohibition:

- the buttons read "Filtrar (0)" (Portuguese), because the author could not get Power BI to change its language;
- `supplier-selected.png` shows selection handles around the supplier table. Resize handles belong to an editing view; which view the images were taken in was not confirmed.

These images are therefore not "retaken in a fully English interface". **06-13: the README caption must not claim a fully English interface or reading view.**

**Issue Details as readable sentences.** Recorded in deferred-items.md, not built: changes Phase 3 D-22, waits for the author's approval of the exact wording, due before the 2026-12-14 freeze, and `workbench-dock-issue.png` must be retaken afterwards.

## Verification

| Check | Result |
|-------|--------|
| `check_images.py --require all` | IMAGES-OK checked=5 |
| `workbench_up.sh --check` | WORKBENCH-PIN-OK commit=552b3cc |
| tracked changes inside `sco-workbench/` | 0 |
| `pull` or `reset` calls in `workbench_up.sh` | 0 |
| `briefing_layout_check.py` | LAYOUT-CHECK-OK criteria=20 states=9 |
| `briefing_layout_check.py --only AC-20 --compare-text` (page of ee47da6) | OK, same words in 9 states |
| `test_briefing_polish.py` / `test_preview_briefing.py` | 30 / 14 tests OK |
| `unittest discover -s scripts` | 325 tests OK |

## Decisions Made

Executor choices, not author rules: the minimum width and height of each image in `check_images.py`, the reading of "below 1.5 MB" as 1,500,000 bytes, and `--check` doing the same preparation as the default mode (clone if absent, create `.env` if absent).

## Deviations from Plan

1. **Phone and Workbench images were not taken by the author.** Task 3 assigned them to the author; an executor captured them with headless Chrome through a PowerShell relay (`cf22406`).
2. **Power BI images do not meet D-19** (see above). Accepted by the author.
3. **Card layout changed** (`65e8666`, `f2bf620`): not in this plan's file list; asked by the author. It replaces R1 and AC-4 of the UI-SPEC and adds AC-23.
4. **The desktop image was retaken twice** after those layout changes.

The phone image was not retaken after `f2bf620`: in one column no card is stretched, and AC-23 measured 8px at 375px before the fix as after it.

## Issues Encountered

- As an earlier executor of this plan reports: one of its commands, which would have read `sco-workbench/.env`, was blocked by the permission guard; it had written a line that would have worked around the block and removed it before running. This was not independently checked.

## Not checked

- The default mode of `workbench_up.sh` (build and start) was only run with a fake docker. On the author's machine it would recreate the running Workbench without `build/workbench.override.yml`.
- The live half of AC-21 with the changed page (`setup_briefing.sh`, `check_briefing.sh`) is still carried by 06-06; the author's instance was not changed.
- Firefox, Safari, a real phone.

## Open items

- AC-22: the author's look at the final version.
- Wording of the issue Details, then code and a new Workbench image, before 12-14.
- `powerbi/basket-risk-board.pbit` is modified and not committed (saved after the screenshots; new `SecurityBindings` entry, changed layout and data model schema, not reviewed). The author decides.

## User Setup Required

None.

## Next Phase Readiness

The images are ready for 06-13, with the caption limit above. PKG-03 also belongs to 06-13, where the README table is written.

---
*Phase: 06-packaging-and-demo*
*Completed: 2026-12-08*

## Self-Check: PASSED

The five created files listed as new and the ten commits were found.
