---
phase: 02-humidity-pipeline
plan: 03
subsystem: humidity
tags: [sco-issues, workbench, severity, author-decisions]

requires:
  - phase: 01-sco-spike
    provides: issue API facts (CreateIssue needs an existing impacted object, Workbench read-back recipe)
provides:
  - scripts/check_severity_bands.sh (D-01 check, repeatable, leaves no issue behind)
  - 02-NOTES.md with the severity mapping, the author's GRACE and LOT answers and the status of the other open items
affects: [02-04 Rule, 02-05 Operation and Exposure, 02-08]

plan_head_before: 214a7105f9e665dbef33334a12e18a8dc24ea291
plan_head_after: 6d936c53780cfde556a3d3ed2a726965e330c617

actuals:
  tokens: 2550    # chars/4 over the 2 files created (10182 chars)
  tasks: 3
  commits: 2      # measured: git rev-list --count 214a710..6d936c5 (task commits only; the metadata commit follows)

key-files:
  created:
    - scripts/check_severity_bands.sh
    - .planning/phases/02-humidity-pipeline/02-NOTES.md
  modified: []

key-decisions:
  - "Severity direction (D-01), by evidence: Workbench bands 1 Low, 2 Medium, 3 High, 5 High, so alert = severity 2 / urgency 2 and critical = severity 3 / urgency 3"
  - "Author, 2026-12-01: GRACE=keep (A-keep), the issue keeps its level until the close"
  - "Author, 2026-12-01: LOT=today (B-today), earliest-expiring soft-list lot at the Today setting, expected d9abe5f0-6cc5-4c2d-afac-3991f6893ea7"

requirements-completed: [ISS-01, ISS-02, HUM-04]

coverage:
  - id: D1
    description: "The Workbench bands for severity and urgency 1, 2, 3 and 5 were read and the alert/critical mapping recorded"
    requirement: ISS-02
    verification:
      - kind: integration
        ref: "bash scripts/check_severity_bands.sh -> @@SEVERITY-MAP direction=higher-is-worse alert=2 critical=3 urgency-alert=2 urgency-critical=3"
        status: pass
    human_judgment: false
  - id: D2
    description: "No throwaway issue survives and no issue outside the BasketRisk-check- prefix is touched"
    requirement: ISS-01
    verification:
      - kind: integration
        ref: "script output @@LEFT 0 on every run; SC_Data.Issue count 0 afterwards"
        status: pass
    human_judgment: false
  - id: D3
    description: "The author's answers to open questions 1 and 2 are recorded verbatim with GRACE= and LOT= lines before any rule or Operation code exists"
    requirement: HUM-04
    verification:
      - kind: automated
        ref: "grep -Eq '^GRACE=' and '^LOT=' on 02-NOTES.md"
        status: pass
    human_judgment: false

duration: 15min
completed: 2026-12-01
status: complete
---

# Phase 2 Plan 03: Severity Direction and Author Decisions Summary

**The Workbench shows severity and urgency 1 Low, 2 Medium, 3 High, 5 High, so humidity issues use alert 2/2 and critical 3/3; the author chose GRACE=keep and LOT=today and both are recorded in 02-NOTES.md.**

## Performance

- **Duration:** about 15 min (including the wait for the author's decision)
- **Completed:** 2026-12-01
- **Tasks:** 3 (1 tracer, 1 decision checkpoint, 1 auto)
- **Files:** 2 created

## Accomplishments

- `scripts/check_severity_bands.sh` creates four throwaway issues (`BasketRisk-check-sev-{1,2,3,5}`), reads their bands from the Workbench read model, deletes them by exact uid and counts what is left with a bound `%STARTSWITH ?` query. It is self-contained and idempotent (an EXIT trap and a pre-run delete handle interrupted runs). The token is never echoed and reaches curl through a header file descriptor.
- The mapping line printed by the check:

```
@@SEVERITY-MAP direction=higher-is-worse alert=2 critical=3 urgency-alert=2 urgency-critical=3
```

- The author's reply, verbatim: Rule A = "A-keep (Recomendado)", Rule B = "B-today (Recomendado)". Recorded as `GRACE=keep` and `LOT=today`, with the expected lot `d9abe5f0-6cc5-4c2d-afac-3991f6893ea7` (PART003, 1690 units, expires 2026-12-14).
- Every other open item has its source in 02-NOTES.md: close time 2 hours (D-08), replay pace and zone inputs (D-21, D-14), coordinates from `SC_Data.Location.coordinates` (D-16 adjusted), all issues closed at the default Today (for the Phase 3 discuss), and the weather file versus brief section 3 item 8 (for the author to confirm).

## Tracer feedback gate

Tracer verified end-to-end: the `<verify>` commands were automated-only and were re-run (mapping line present, `@@LEFT 0`), then the plan continued to the author's decision checkpoint.

## Task Commits

1. **Task 1: Tracer, throwaway issues banded by the Workbench, mapping recorded (D-01)** - `82a2e93` (feat)
2. **Task 2: Author decision (checkpoint, no commit)** - answered 2026-12-01
3. **Task 3: Record the author's answers and the status of the other open items** - `6d936c5` (docs)

**Plan metadata:** added by the final docs commit (see git log, `docs(02-03)`).

## Files Created/Modified

- `scripts/check_severity_bands.sh` - the D-01 check
- `.planning/phases/02-humidity-pipeline/02-NOTES.md` - severity direction, author decisions, status of the other open items

## Decisions Made

See key-decisions above. None was taken by the executor: the mapping follows from the Workbench output by the plan's own rule, and GRACE and LOT are the author's.

## Deviations from Plan

None - plan executed exactly as written. The date precondition (2026-12-07) was satisfied by the author's recorded go-ahead (commit 000ffea) and the Workbench answered 200.

## Known Stubs

None.

## Threat Flags

None. T-02-08 (only the `BasketRisk-check-` prefix, exact-uid deletes, `@@LEFT 0` on every run), T-02-09 (token never echoed, acceptance grep 0) and T-02-10 (verbatim reply committed before dependent code) hold; T-02-SC: no package install was run.

## Next Phase Readiness

02-04 reads `GRACE=keep` for the Rule and the oracle. 02-05 reads `SEVERITY_*` / `URGENCY_*` for the Operation and `LOT=today` plus the expected lot uid for the Exposure test.

## Self-Check: PASSED
