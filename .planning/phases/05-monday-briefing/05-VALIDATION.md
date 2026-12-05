---
phase: "5"
slug: "monday-briefing"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-05"
---

# Phase 5 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution. Source: `05-RESEARCH.md` § Validation Architecture.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | IRIS `%UnitTest` (`src/BasketRisk/Test`), Python stdlib `unittest` (`scripts/test_*.py`), shell checks against answer keys |
| **Config file** | none |
| **Quick run command** | `bash scripts/compile.sh && bash scripts/run_tests.sh Briefing<Name>Test` ; `python3 -I scripts/test_briefing_oracle.py` |
| **Full suite command** | `bash scripts/run_tests.sh` ; `bash scripts/check_briefing.sh` ; `bash scripts/check_lots.sh` ; `python3 -I scripts/check_openapi.py` |
| **Estimated runtime** | not measured yet |

---

## Sampling Rate

- **After every task commit:** compile plus the touched test class (or the Python test)
- **After every plan wave:** `bash scripts/run_tests.sh` and `bash scripts/check_briefing.sh` once it exists
- **Before `/gsd-verify-work`:** full suite green on the running board in state A
- **Max feedback latency:** to be measured in the first wave

---

## Per-Requirement Verification Map

Task IDs are defined by the PLAN.md files; each task carries its own `<automated>` command.

| Requirement | Secure / correct behavior | Test Type | Automated Command | File Exists |
|-------------|---------------------------|-----------|-------------------|-------------|
| BRF-01 | Anonymous GET of page and data is 401 with a `Basic` challenge; authorised page equals `web/index.html`; no external URL, no `innerHTML`; 4 cards; setup runs twice | smoke | `bash scripts/check_briefing.sh` | ❌ W0 |
| BRF-02 | KPI definition as designed; engine counts equal SQL per supplier and total; percentages and status equal the key | integration | `bash scripts/check_briefing.sh` | ❌ W0 |
| BRF-02 | Parser and guards (error envelope, zero base, unknown label, delivered-count mismatch D-49, boundaries 35 / 40 / 39.78, ties); missing KPI gives `Unavailable` | unit + integration | `bash scripts/run_tests.sh BriefingOnTimeTest` | ❌ W0 |
| BRF-03 | Today is not overdue; equal days are not promised late; both counted in both, units once; missing data fails the block | unit + integration | `bash scripts/run_tests.sh BriefingSupplyTest` | ❌ W0 |
| BRF-04 | Day 21 lot not expiring; expired apart; zero stock text; open means not closed; incomplete versus unreadable board | unit + integration | `bash scripts/run_tests.sh BriefingStockIssueTest` | ❌ W0 |
| BRF-05 | View orders and filter lists, tie rules D-22, D-41, D-43; order rule equals `Impact.Chain` after refactor | unit + integration | `bash scripts/run_tests.sh BriefingBoardTest ImpactTest` | ❌ W0 |
| BRF-06 | SQL views equal the answer key | integration | `bash scripts/check_briefing.sh` | ❌ W0 |

---

## Wave 0 Requirements

- [ ] `scripts/briefing_oracle.py`, `scripts/test_briefing_oracle.py`, `data/briefing-expected.json` (key committed alone, before service code)
- [ ] `scripts/check_briefing.sh`, `scripts/setup_briefing.sh`
- [ ] `src/BasketRisk/Test/Briefing*Test.cls`
- [ ] Spike tasks (first writes): role plus web application challenge (D-47); KPI create plus printed value envelope; cube build
- [ ] New routes in `docs/openapi.json`

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Browser password dialog, one login, Refresh, card selection, row expansion, responsive layout, unavailable styles | BRF-01 | no headless browser | UAT in the author's browser |
| ODBC connection, cross-filter, clear, colours; `.pbit` without data | BRF-06 | Power BI Desktop on Windows | Author runs the report; inspect the `.pbit` zip |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency measured and acceptable
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
