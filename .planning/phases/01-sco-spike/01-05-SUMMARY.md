---
phase: 01-sco-spike
plan: 05
subsystem: dataset-load-and-handoff
tags: [workbench, compose-override, sample-data, handoff, spike]
status: complete

requires:
  - phase: 01-sco-spike
    provides: "01-04 verifier and build/sco-data/basketrisk; 01-03 lots-bom-check; 01-01 run-cos.sh"
provides:
  - "SPK-03-remap-verify.md: ## Load path and ## Wipe and reload (D-08)"
  - "SPK-handoff.md: index of findings, per-phase evidence for Phases 2, 3, 4 and 6, 15 open questions for the author"
  - "build/workbench.override.yml and build/spike/load-sample-data.sh (gitignored, D-09)"
affects: [phase-02, phase-03, phase-04, phase-06-bootstrap]

actuals:
  tokens: 26000
  tasks: 3
  commits: 3
plan_head_before: 7b0d1a4dc591cae43d7efd6fdc5aa77f9277409b
plan_head_after: 617da5353fd3b3bbe016e5ff4903f9c5d2031fe6

tech-stack:
  added: []
  patterns:
    - "Compose override kept in build/, absolute host path, read-only bind of build/sco-data at /sample-data with SAMPLE_DATA_DIR"
    - "Load script gates the Workbench response: HTTP 200, ignored headers only from the drops list, no orphan rows; token read per run, never printed"

key-files:
  created:
    - .planning/phases/01-sco-spike/SPK-handoff.md
    - .planning/phases/01-sco-spike/01-05-SUMMARY.md
  modified:
    - .planning/phases/01-sco-spike/SPK-03-remap-verify.md

key-decisions:
  - "No wipe: 01-04 recorded HEADER_MAP changed: no, so D-08 does not allow one; wipe-sc-data.cos was not created"
  - "The load path through the compose override worked first time; the docker cp fallback was not needed"

requirements-completed: [SPK-03]

coverage:
  - id: D1
    description: "The remapped set loads from build/sco-data through a compose override outside sco-workbench/, with no ignored header outside the drops list and no orphan rows"
    requirement: SPK-03
    verification:
      - kind: integration
        ref: "bash build/spike/load-sample-data.sh (last line LOAD-OK; 17 files ok=True, orphanRows=0, ignoredHeaders=[])"
        status: pass
    human_judgment: false
  - id: D2
    description: "The sco-workbench clone is unchanged by the load"
    requirement: SPK-03
    verification:
      - kind: other
        ref: "diff of git -C sco-workbench status --porcelain before and after (identical)"
        status: pass
    human_judgment: false
  - id: D3
    description: "After the load the verifier passes for 17 tables and the lots/BOM check passes"
    requirement: SPK-03
    verification:
      - kind: integration
        ref: "python3 build/spike/verify_dataset.py build/sco-data/basketrisk (VERIFY-OK tables=17); bash build/spike/lots-bom-check.sh (SPK-02-OK)"
        status: pass
    human_judgment: false
  - id: D4
    description: "SPK-handoff.md indexes the findings and lists at least seven open questions without proposed answers"
    requirement: SPK-03
    verification:
      - kind: other
        ref: "heading check and numbered-list count (15) from the plan's verify commands"
        status: pass
    human_judgment: true
    rationale: "Whether the questions are phrased without leading the author needs a human read"
---

# Phase 1 Plan 05: Load path, wipe decision and phase handoff Summary

The remapped dataset loads from the repo-owned `build/sco-data` through a Workbench compose override with a clean response gate and an untouched `sco-workbench/` clone; no wipe was needed (D-08); and `SPK-handoff.md` gives Phases 2 to 6 one index of the evidence plus 15 open questions for the author.

## What was done

1. **Task 1, load path (commit d53e6ae).** Recorded the clone's `git status` (one pre-existing untracked entry), wrote `build/workbench.override.yml` (absolute host path, `:ro`), recreated only the Workbench container, and wrote `build/spike/load-sample-data.sh`. The Workbench came back with project name `sco-workbench`, the `sco-workbench_workbench-data` volume reused, `/sample-data` mounted read-only. The script listed `basketrisk`, posted the load (HTTP 200) and printed 17 `@@LOAD` lines, each `ok=True`, `orphanRows=0`, `ignoredHeaders=[]`, `rows=0` and `skippedRows` equal to the CSV row count (the `uid` values already existed, Pitfall 8). Last line `LOAD-OK`. Clone status before and after identical. Verifier `VERIFY-OK tables=17`. `## Load path` appended to `SPK-03-remap-verify.md`.
2. **Task 2, wipe decision (commit 018aa0c).** The `HEADER_MAP changed:` line reads `no`, so no wipe ran and `build/spike/wipe-sc-data.cos` does not exist. Verifier `VERIFY-OK tables=17` and lots/BOM check `SPK-02-OK` re-run on the unchanged data. `## Wipe and reload (D-08)` appended, stating that a load into empty tables was not exercised.
3. **Task 3, handoff (commit 617da53).** `SPK-handoff.md` with the six required headings and 15 numbered open questions, each with an evidence pointer and no proposed answer. It records the corrected D-11 wording (39 rows, 8 baskets, 16 components) and that the Embedded Python concern now has evidence.

## Deviations from Plan

None. The plan was executed as written, with the Task 2 `no` branch taken.

## Observations worth the author's attention

- With `SAMPLE_DATA_DIR` set, the Workbench lists only `basketrisk`; the image's `CrunchCo Holiday Rush` set is no longer offered until the override is reverted (open question 6 in the handoff; revert command in `SPK-03-remap-verify.md`).
- The load proved the path, not an insert into empty tables, because every row was skipped (open question 5).
- The planned handoff question 7 ("closed issues that cannot be reopened") did not apply as worded: reopen works and the Issue cube ended at 0 facts. Question 7 was written from what the findings show (re-alerting and the close routes) instead.
- The Workbench Issue Management visual check from 01-02 is still open (question 8).

## Auth gates

None.

## Known Stubs

None.

## Threat Flags

None. The token was read into a shell variable per run and never printed or stored (grep for a long bearer value on all `SPK-*.md` files and on the load log and response finds nothing); `docker compose config` was not used; only `build/sco-data` is mounted, read-only; `git ls-files build src` is empty (D-09).

## Next Phase Readiness

Phase 1 evidence is complete for the author's read. Phase 2's discuss can start from `SPK-handoff.md`; the open questions (severity direction, impacted object of a zone issue, re-alert by reopen or new issue, ISS-03 storage) block design decisions there, not this phase.

## Self-Check: PASSED

- FOUND: `.planning/phases/01-sco-spike/SPK-handoff.md`, `.planning/phases/01-sco-spike/SPK-03-remap-verify.md` (both `## Load path` and `## Wipe and reload (D-08)`)
- FOUND (gitignored, not committed): `build/workbench.override.yml`, `build/spike/load-sample-data.sh`; ABSENT as intended: `build/spike/wipe-sc-data.cos`
- FOUND commits: d53e6ae, 018aa0c, 617da53
