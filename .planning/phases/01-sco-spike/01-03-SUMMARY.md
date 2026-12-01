---
phase: 01-sco-spike
plan: 03
subsystem: sco-data-read
tags: [objectscript, sco, sql, bom, inventory, embedded-python, spike]

requires:
  - phase: 01-sco-spike
    provides: "01-01 run-cos.sh runner"
provides:
  - "SPK-02-lots-bom.md: parameterized lot and BOM reads from ObjectScript, counts against the CSVs, D-11 integrity report, facts for Phases 3 and 4"
  - "SPK-spike-notes.md: Embedded Python runs in the SCO container (D-10)"
affects: [01-04, 01-05, phase-02-humidity-production, phase-03-impact, phase-04-lot-api]

actuals:
  tokens: 9000
  tasks: 2
  commits: 2
plan_head_before: c75cd102059b96985a6f740ad4d5316c39283b7a
plan_head_after: 798130f0d19e766140a5472b400315a8f478d1b1

tech-stack:
  added: []
  patterns:
    - "One-command-per-line .cos files with prepared %SQL.Statement and bound ? parameters; machine-readable @@ lines checked by a stdlib python3 heredoc against the CSVs at run time"
    - "SELECT DISTINCT %EXACT(col) to see the true spelling of a value under the case-insensitive default collation"

key-files:
  created:
    - .planning/phases/01-sco-spike/SPK-02-lots-bom.md
    - .planning/phases/01-sco-spike/SPK-spike-notes.md
  modified: []

key-decisions:
  - "Facts only: no packable rule, no expired or near-expiry count, no Humidity.Risk class (deferred to Phases 2 and 4)"
  - "Embedded Python needs no fallback: the zone RH index can stay in Python as the brief says"

requirements-completed: [SPK-02]

coverage:
  - id: D1
    description: "Lots of PART001 and BOM of PROD002 read from ObjectScript with bound parameters; ProductInventory and BOM counts equal the CSV data rows"
    requirement: SPK-02
    verification:
      - kind: integration
        ref: "bash build/spike/lots-bom-check.sh (SPK-02-OK; negative run with one CSV row removed gives DIFF and exit 1)"
        status: pass
    human_judgment: false
  - id: D2
    description: "D-11 integrity report from SQL only, with the 8 x 16 wording corrected to 39 rows over 8 baskets and 16 components"
    requirement: SPK-02
    verification:
      - kind: integration
        ref: "@@D11 lines in build/spike/out/lots-bom.log"
        status: pass
    human_judgment: true
    rationale: "The author should read the wording-slip note and the zero-quantity lot fact"
  - id: D3
    description: "Embedded Python returns a value to ObjectScript in the SCO container"
    verification:
      - kind: integration
        ref: "bash build/spike/run-cos.sh build/spike/embedded-python.cos embedded-python (@@PY sqrt16-ok=1)"
        status: pass
    human_judgment: false

duration: 15min
completed: 2026-12-01
status: complete
---

# Phase 1 Plan 03: Lots, BOM and Embedded Python Summary

**ObjectScript reads the lots of PART001 and the BOM of PROD002 with bound SQL parameters, ProductInventory (120) and BOM (39) equal the CSV data rows, the BOM has no orphans (39 rows, 8 baskets, 16 components), and Embedded Python 3.12.3 runs in the SCO container.**

## Performance

- **Duration:** about 15 min
- **Tasks:** 2 (both auto)
- **Files:** 2 committed notes files; 3 gitignored scripts in `build/spike/`

## Accomplishments

- `bash build/spike/lots-bom-check.sh` ends with `SPK-02-OK`: `ProductInventory db=120 csv=120`, `BOM db=39 csv=39`, `lots PART001 db=8 csv=8`, `bom PROD002 db=4 csv=4`. Expected values are read from the CSVs at run time. The check was run once against a copy of the inventory CSV with a row removed and printed `DIFF` with exit 1.
- D-11 (SQL only): 0 components without inventory, 0 BOM baskets missing from `SC_Data.Product`, 0 `PROD%` products without BOM rows, 0 inventory products missing from `SC_Data.Product`, `parentItemId` empty in all 39 rows. Lots per component sum to 120.
- Embedded Python: `sys.version` is `3.12.3 (main, Aug 31 2026, 10:18:26) [GCC 13.3.0]` and `math.sqrt(16)` came back as 4 with the ObjectScript comparison equal to 1. No fallback decision is needed for Phase 2.

## Task Commits

1. **Task 1 (lots, BOM, D-11):** `5cb22c1` - `docs(01-03): lots and BOM reads from ObjectScript, counts vs CSVs, D-11 report (SPK-02)`
2. **Task 2 (Embedded Python):** `798130f` - `docs(01-03): Embedded Python runs in the SCO container (D-10)`

All scripts live in gitignored `build/` (D-09); only `.planning/` files were committed. `git ls-files build src` is empty.

## Decisions Made

- No `packable` rule, no expired or near-expiry count and no Humidity.Risk class were written; they are recorded as open for Phases 2 and 4.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Case-insensitive DISTINCT hid the unit spelling difference**
- **Found during:** Task 1
- **Issue:** The first run of the D-11 unit queries printed `'EACH'` for both `unitOfMeasure` and `quantityUom`, although the `@@LOT` rows show `Each`. IRIS SQL `DISTINCT` uses the case-insensitive default collation.
- **Fix:** Both queries now use `SELECT DISTINCT %EXACT(col)`, which prints `'EACH'` for BOM and `'Each'` for inventory, matching the plan's "as observed" requirement.
- **Files modified:** `build/spike/lots-bom.cos` (gitignored)
- **Commit:** n/a; finding in `5cb22c1`

**2. [Rule 2 - Extra probe] lotNumber, status and expirationDate NULL counts**
- The plan names `lotNumber` as an example of a column that stays NULL, so three more `@@D11` lines were added to measure it: `lotNumber` non-empty 0, `status` values `''`, `expirationDate` NULL 0. Also found: the fifth PART001 lot has quantity 0 (recorded as a fact, no rule).

**Total deviations:** 2 (1 bug, 1 extra probe). **Impact:** none on scope.

## Issues Encountered

None.

## Open questions for the author

- **Zero-quantity lots:** PART001 has a lot with quantity 0 (`3a96c0df-...`). Whether it counts as a lot for exposure and `packable` is a Phase 4 decision.
- **D-11 wording:** CONTEXT says "8 baskets × 16 components"; the data is 39 rows over 8 baskets and 16 components. Confirm the CONTEXT wording can be corrected.

## Known Stubs

None.

## Threat Flags

None. All value-taking SQL uses `?` binding (T-01-11); the check script only reads the CSVs (T-01-12); the Python probe imports only `sys` and `math` (T-01-13); no installs (T-01-SC).

## Next Phase Readiness

Ready for 01-04 (remap verifier). Nothing was written to `SC_Data` or compiled into namespace `SC`.

## Self-Check: PASSED

- `.planning/phases/01-sco-spike/SPK-02-lots-bom.md` and `SPK-spike-notes.md` exist and are committed.
- Commits `5cb22c1` and `798130f` are ancestors of HEAD.
- `git ls-files build src` is empty.
