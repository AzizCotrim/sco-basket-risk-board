---
phase: "07"
slug: "community-idea-dpi-i-767-api-docs"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-08"
---

# Phase 07 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | IRIS `%UnitTest`, Python `unittest`, shell checks |
| **Config file** | none |
| **Quick run command** | `bash scripts/compile.sh && bash scripts/run_tests.sh DocsTest LotApiTest` |
| **Full suite command** | `see 07-RESEARCH.md, "Validation Architecture"` |
| **Estimated runtime** | over 30 seconds (full suite) |

---

## Sampling Rate

- **After every task commit:** Run `bash scripts/compile.sh && bash scripts/run_tests.sh DocsTest LotApiTest`
- **After every plan wave:** Run `the full suite of 07-RESEARCH.md plus scripts/check_docs.sh`
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** 120 seconds

---

## Per-Task Verification Map

Filled per task once the plans exist. Behavior-to-command map: 07-RESEARCH.md, "Phase Requirements -> Test Map (BON-01)".

---

## Wave 0 Requirements

- [ ] `src/BasketRisk/Test/DocsTest.cls`
- [ ] `scripts/check_docs.sh`
- [ ] An "old" instance for the web application upgrade test (D-15)

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Password dialog and "Try it out" in a real browser | BON-01 | A native dialog cannot be asserted | Open `/docs` of the Lot API, sign in, run one GET |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 120s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
