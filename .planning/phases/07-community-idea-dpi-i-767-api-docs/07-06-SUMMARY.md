---
phase: 07-community-idea-dpi-i-767-api-docs
plan: 06
subsystem: docs
tags: [guide, readme, bonus-table, swagger-ui]

requires:
  - phase: 07-community-idea-dpi-i-767-api-docs
    provides: docs component, pruned spec, IPM install and checks (plans 07-01 to 07-05)
provides:
  - docs/guide.md section "API documentation", setup_lots.sh and check_docs.sh commands
  - docs/development.md pointers to setup_lots.sh and check_docs.sh
  - README Bonus Table row "Community Idea" claimed, plus one line in the demo script
  - README gate, APPLIED and CODE-COMMITS 07-06 in 07-NOTES.md
affects: [06-12, 06-15]

plan_head_before: a13ee56914333d8c289223712a06b338bbf07d14
plan_head_after: e70ee51d719f32435239698447b1418aa0ad6706

actuals:
  tasks: 3
  commits: 3

status: complete
completed: 2026-12-14

key-files:
  modified:
    - docs/guide.md
    - docs/development.md
    - README.md
---

# Plan 07-06: guide, README gate and bonus claim

## What was done
- Task 1 (a7c7ab0, 2d14f8d): the guide documents `/docs` end to end (setup, sign-in, reuse by another %CSP.REST class, prerequisites, D-19 limits, public-application warning, check commands).
- Task 2 (checkpoint): put to the author in a dialog on 2026-12-14. Answer: `claim`, wording unchanged.
- Task 3 (e70ee51): Bonus Table row set to Claimed with the approved text, one line added after the curl example. `scripts/test_readme.py`: 22 tests OK.

## Honest limits of the gate
- The author did not report the portal status of DPI-I-767 today (last recorded: Community Opportunity, 2026-12-09), the browser result or the Console read. They are recorded as "not reported" in 07-NOTES.md.
- A10 (no Content-Security-Policy error in a real browser Console) is still not confirmed by a Console read. Evidence: headless render check with the real CSP header, `DOCS-RENDER-OK operations=2`.
- D-13 deadline was extended by the author from 2026-12-11 to 2026-12-14 (commit 73df388); D13-GREEN 07-04 and 07-05 are dated 2026-12-14 ET.

## Deviations
- The executor stopped at the checkpoint and refused to apply a relayed answer; the orchestrator applied Task 3 and this SUMMARY itself from the author's dialog answer.
