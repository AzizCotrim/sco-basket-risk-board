---
phase: 01-sco-spike
plan: 04
subsystem: dataset-remap-verification
tags: [python, sco, sql, dataset, remap, verifier, spike]

requires:
  - phase: 01-sco-spike
    provides: "01-01 run-cos.sh runner"
provides:
  - "SPK-03-remap-verify.md: verifier result per table, drops list with reasons, HEADER_MAP status, loader facts, open questions"
  - "build/sco-data/basketrisk/: remapped CSV set (gitignored) for the Workbench sample-data load in 01-05"
affects: [01-05, phase-06-bootstrap]

actuals:
  tokens: 14000
  tasks: 2
  commits: 1
plan_head_before: d2aded1965a0b34dc010ce0767832d660fe287ec
plan_head_after: 3280cd9cd94b2fd0844133f07b846e25a826ee79

tech-stack:
  added: []
  patterns:
    - "Three-way verifier: raw headers, remapped headers, live INFORMATION_SCHEMA columns; row counts and per-column non-empty counts against live tables"
    - "HEADER_MAP imported with importlib from scripts/remap_dataset.py, never copied"

key-files:
  created:
    - .planning/phases/01-sco-spike/SPK-03-remap-verify.md
  modified: []

key-decisions:
  - "HEADER_MAP changed: no. The remap needs no fix, so 01-05 has no reason to wipe SC_Data (D-08)"
  - "ImageUrl stays dropped; mapping it to Product.costCurrency is left to the author"

requirements-completed: [SPK-03]

coverage:
  - id: D1
    description: "All 17 remapped CSVs match the live SC_Data schema: every header matched or on the justified drops list; row counts and per-column non-empty counts equal"
    requirement: SPK-03
    verification:
      - kind: integration
        ref: "python3 build/spike/verify_dataset.py build/sco-data/basketrisk (VERIFY-OK tables=17)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The verifier is able to fail: raw dataset/ headers give exit 1 with 63 UNMAPPED lines; a tampered copy gives ROWDIFF and NONEMPTYDIFF"
    requirement: SPK-03
    verification:
      - kind: integration
        ref: "python3 build/spike/verify_dataset.py dataset (exit 1); tampered copy of build/sco-data/basketrisk (exit 1)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Drops list (ImageUrl, Type) and the ImageUrl/costCurrency question recorded for the author"
    requirement: SPK-03
    verification:
      - kind: other
        ref: "SPK-03-remap-verify.md headings and HEADER_MAP changed line grep"
        status: pass
    human_judgment: true
    rationale: "The author decides whether ImageUrl maps to costCurrency"

duration: 15min
completed: 2026-12-01
status: complete
---

# Phase 1 Plan 04: Remap Verifier Summary

**The remapped CSVs and the live SC_Data tables agree for all 17 tables (row counts and 138 per-column non-empty counts), exactly two raw headers are dropped with reasons, and HEADER_MAP did not change.**

## Performance

- **Duration:** about 15 min
- **Tasks:** 2 (both auto)
- **Files:** 1 committed note; 2 gitignored scripts in `build/spike/`; 17 gitignored remapped CSVs in `build/sco-data/basketrisk/`

## Accomplishments

- `python3 build/spike/verify_dataset.py build/sco-data/basketrisk` ends with `VERIFY-OK tables=17`; `--headers-only` does too. Schema dump: 617 columns over 32 tables.
- Guard: on raw `dataset/` the verifier exits 1 (63 `UNMAPPED`, 195 failure lines). On a remapped copy with one cell emptied and one row removed it exits 1 with `ROWDIFF` and `NONEMPTYDIFF` lines, so counts are really compared.
- **HEADER_MAP changed: no.** `scripts/remap_dataset.py` is untouched, so 01-05 has no corrected map that would justify a wipe and reload under D-08.

## Task Commits

1. **Task 1 (remap, schema dump, verifier):** no commit. Everything is under gitignored `build/` (D-09); nothing is force-added.
2. **Task 2 (SPK-03 note):** `3280cd9` - `docs(01-04): remap verified against live SC_Data schema, drops list, HEADER_MAP unchanged (SPK-03)`

## Decisions Made

- None beyond the plan. The `ImageUrl` drop was kept; the question is recorded for the author.

## Deviations from Plan

None - plan executed exactly as written. The verifier also prints a final `VERIFY-FAIL failures=N` line on exit 1, which the plan did not name but does not conflict with it.

## Issues Encountered

None.

## Open questions for the author

- `products.csv` `ImageUrl` holds `USD` in all 24 rows: map it to `Product.costCurrency` or keep dropping it?
- `salesOrders.csv` `Type` (always `Sales`) has no destination column: confirm the drop.

## Known Stubs

None.

## Threat Flags

None. Identifiers in the generated SQL come only from the INFORMATION_SCHEMA dump and are double-quoted, the schema query binds `SC_Data` with `?` (T-01-14); subprocess calls use argument lists and the script has no `shell=True` (T-01-15); the remap wrote only to `build/sco-data/basketrisk` and `dataset/` is unchanged (T-01-16); nothing under `build/` or `src/` is tracked and `scripts/remap_dataset.py` is not staged (T-01-17); no installs (T-01-SC).

## Next Phase Readiness

Ready for 01-05: `build/sco-data/basketrisk/` holds the 17 remapped CSVs to load, and `HEADER_MAP changed: no` is recorded in `SPK-03-remap-verify.md`. Nothing was written to `SC_Data` by this plan.

## Self-Check: PASSED

- `.planning/phases/01-sco-spike/SPK-03-remap-verify.md` exists and is committed; `build/spike/verify_dataset.py`, `build/spike/schema-dump.cos` exist; 17 CSVs in `build/sco-data/basketrisk/`.
- Commit `3280cd9` is an ancestor of HEAD.
- `git ls-files build src` is empty; `git diff --quiet -- dataset` succeeds.
