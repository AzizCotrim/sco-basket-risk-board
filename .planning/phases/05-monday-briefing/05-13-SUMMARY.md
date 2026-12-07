---
phase: 05-monday-briefing
plan: 13
subsystem: reporting
tags: [power-bi, pbit, odbc, screenshots, bonus-bi]

requires:
  - phase: 05-monday-briefing
    provides: "views BasketRisk_BI.Context, SupplierRanking, LatePOLine, SupplierBasket (05-12), Connect steps (05-03)"
provides:
  - "powerbi/basket-risk-board.pbit: one-page template without data, Which supplier to chase"
  - "powerbi/screenshots/supplier-ranking.png and supplier-selected.png"
  - "README Power BI steps and screenshots; *.pbix ignored"
affects: [phase-05-uat, phase-06]

actuals:
  tokens: 2309     # chars/4 over the added text lines of 41deebd, da26595, fb5c887; .pbit and PNGs are binary and not counted
  tasks: 3
  commits: 10      # measured from the ledger; only 3 of the 10 belong to this plan (see "Task Commits")

plan_head_before: fc97acdd6285ce917f536d2354ac40646ded6ad5
plan_head_after: fb5c887b3f064827b04098b9c7d79cc87338fe13

tech-stack:
  added: []
  patterns:
    - "A .pbit is checked as an untrusted zip (python3 -I, zipfile only) for data values in UTF-8 and UTF-16LE before it is committed"

key-files:
  created:
    - powerbi/basket-risk-board.pbit
    - powerbi/screenshots/supplier-ranking.png
    - powerbi/screenshots/supplier-selected.png
  modified:
    - README.md
    - .gitignore
    - .planning/phases/05-monday-briefing/05-UI-SPEC.md
    - .planning/phases/05-monday-briefing/05-REVIEW-DISPOSITION.md
    - .planning/phases/05-monday-briefing/05-HUMAN-CHECKS.md

key-decisions:
  - "Author, 2026-12-07 (coluna=fornecedor): Affected baskets has SupplierRanking[name] = supplier as its last column; closes WR-04"
  - "Author, 2026-12-07 (option A): the incomplete first template was completed by script outside Power BI, which is not a Microsoft-supported route"

requirements-completed: [BRF-06]

coverage:
  - id: D1
    description: "The committed template holds no data model, no supplier name and no PO id, and no .pbix is tracked"
    requirement: BRF-06
    verification:
      - kind: other
        ref: "05-13-PLAN.md Task 3 python3 -I zipfile check: PBIT-CLEAN (113 words); git ls-files '*.pbix' empty"
        status: pass
    human_judgment: false
  - id: D2
    description: "The committed template opens in Power BI Desktop, imports the four views and filters on a supplier click"
    requirement: BRF-06
    verification: []
    human_judgment: true
    rationale: "This exact file has not been opened in Power BI Desktop; it was changed by script after the author's last export"
  - id: D3
    description: "Screenshots of the page with no selection and with Cocoa Ridge Chocolatiers selected, linked in the README"
    requirement: BRF-06
    verification:
      - kind: manual_procedural
        ref: "powerbi/screenshots/*.png viewed against data/briefing-expected.json bi"
        status: pass
    human_judgment: true
    rationale: "Compared by eye; the 27 late PO rows of the selected supplier were not counted because the table scrolls"
  - id: D4
    description: "README steps to connect and build the report match the delivered page"
    requirement: BRF-06
    verification:
      - kind: other
        ref: "README steps compared with the template's Report/Layout and DataModelSchema"
        status: pass
    human_judgment: true
    rationale: "Nobody has rebuilt the report from the revised steps"

duration: "Task 3 about 5min; Task 2 waited on the author"
completed: 2026-12-07
status: complete
---

# Phase 5 Plan 13: Power BI report Summary

**One-page Power BI template without data (Which supplier to chase: supplier click to late POs and affected baskets), with two screenshots and build steps in the README. The final committed file has not yet been opened in Power BI Desktop.**

## Pending human check

Open the committed `powerbi/basket-risk-board.pbit` (commit `da26595`) once in Power BI Desktop. It should
import the four views and show the page; clicking Cocoa Ridge Chocolatiers twice should filter and then clear.
It is listed in `05-HUMAN-CHECKS.md` and as an open `unrun-verify` entry in `.planning/WINDOWS.md`.

## Resume signals

- First: "report saved filter=ok coluna=fornecedor". The first template found on 2026-12-07 held only the
  Supplier ranking table.
- Later, after opening the completed file, taking both screenshots and exporting again: "agora esta certo, e
  atualizei os prints e o .pbit".

## Task Commits

1. **Task 1: README build steps and pbix ignore rule** - `41deebd` (docs)
2. **Task 2: Author builds, checks and exports** - human checkpoint, no commit
3. **Task 3: template, screenshots, README** - `da26595` (docs)
4. **Task 3: UI spec, review disposition, human checks** - `fb5c887` (docs)

The ledger count `fc97acd..fb5c887` is 10. The other 7 commits are phase 5 fixes and records made while the
checkpoint was waiting (`1a4ce0b`, `d38c10e`, `a4501ab`, `806dbf1`, `6c9377d`, `8bdb5dd`, `8761c01`), not part
of this plan.

## Checks (2026-12-07)

| Check | Output |
|---|---|
| Task 3 .pbit search (113 words: supplier names and PO ids) | `PBIT-CLEAN` |
| `git ls-files '*.pbix'` | none |
| `git ls-files powerbi` | 3 files |
| README mentions of `powerbi/screenshots/supplier-selected.png` | 2 |
| Task 2 files exist and are not empty | `PBI-FILES-OK` |
| Task 1: `### Build the report` / title / colours / `.gitignore` | 1 / 3 / 4 / 1 |
| Task 1: view row counts Context/SupplierRanking/LatePOLine/SupplierBasket | `1/6/107/48` |
| Template searched for account name, user paths, e-mail, password, login, supplier codes (base theme file excluded) | no hit |
| PNG text or EXIF chunks; account name or personal data visible | none |

Zip entries of the committed template: `Version`, `[Content_Types].xml`, `DataModelSchema`, `DiagramLayout`,
`Report/Layout`, `Settings`, `Metadata`,
`Report/StaticResources/SharedResources/BaseThemes/Fluent2-CY26SU11.json`.

SHA-256 of the committed template: `8487f91f76b300ff13a4fb922ddd3174e10265bb9b51d99c33a0a45b2697c04e`.

What the screenshots show (viewed by the orchestrator and the executor): 6 suppliers, in the order and with
the counts, percentages and status of the answer key; no green; with Cocoa Ridge Chocolatiers selected,
8 basket rows that match the key, and only that supplier in the visible late PO rows. The key has 27 late PO
rows for it; they were not counted from the image. The click filter in both directions is the author's report
(`filter=ok`), given before the script edits.

Not exercised: a supplier with a blank % (the loaded data has none) and an empty filtered table.

The report adds only the two colour measures of the README. The Business today card reads the earliest value of
the one-row Context view. No rule of the views is computed again.

## Deviations from Plan

**1. The template was completed by script, not in Power BI (author's choice "A")**
- **Found during:** Task 2
- **Issue:** the first exported template held only the Supplier ranking table.
- **Fix:** the orchestrator edited the `.pbit` outside Power BI: page title, Business today card, Affected
  baskets and Late POs tables, conditional colours, sort by `chaseRank`; then page 1600x900, date format
  `mmm d, yyyy` on `businessToday`, `requested` and `committed`, totals off. Hand editing a `.pbit` is not a
  Microsoft-supported route. The author opened that file, took the screenshots and exported again.
- **Commit:** `da26595`

**2. The author's export carried a supplier name (D-34), removed by script**
- **Found during:** Task 3 preparation
- **Issue:** the export was made with Cocoa Ridge Chocolatiers still selected, so the supplier name was in the
  cached `query` field of the visuals.
- **Fix:** the orchestrator removed the `query` and `dataTransforms` caches and `SecurityBindings`. The result
  passes the data check. The same transformation on the previous version opened in Power BI Desktop; this final
  file has not been opened.
- **Commit:** `da26595`

**3. Supplier column added to Affected baskets (author decision, WR-04)**
- README and `05-UI-SPEC.md` list it; WR-04 is marked fixed. Commits `da26595`, `fb5c887`.

**4. README matched to the delivered page**
- Canvas size, date format, totals off, table placement, a note that a selection is saved inside the template,
  and "load the tables one at a time" for a persisting license error (what worked for the author). The template
  itself has parallel loading off.

**Total deviations:** 4 (2 script edits of the template, 1 author decision, 1 documentation alignment).
**Impact:** BRF-06 is delivered, with one open check on the final file.

## Issues Encountered

- The final `.pbit` is not yet opened in Power BI Desktop (see "Pending human check").

## Next Phase Readiness

Last plan of phase 5. Before the submission, open the committed template once. If it does not open, build it
again from the README steps or export it again from Power BI Desktop with every selection cleared, and repeat
the Task 3 check.

## Self-Check: PASSED

The three files under `powerbi/` exist; commits `41deebd`, `da26595` and `fb5c887` are ancestors of HEAD.
The self-check does not cover opening the template in Power BI Desktop.
