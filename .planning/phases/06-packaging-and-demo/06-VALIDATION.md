---
phase: "06"
slug: "packaging-and-demo"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-07"
---

# Phase 06 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> Source: `06-RESEARCH.md`, section "Validation Architecture".

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | IRIS `%UnitTest` (`src/BasketRisk/Test`), Python `unittest` (`scripts/test_*.py`), shell checkers with answer keys |
| **Config file** | none; runners are `scripts/run_tests.sh` and `unittest discover` |
| **Quick run command** | `python3 -I -m unittest discover -s scripts -p 'test_*.py'` |
| **Full suite command** | quick command, then `bash scripts/run_tests.sh`, `bash scripts/check_humidity.sh`, `bash scripts/check_lots.sh`, `bash scripts/check_briefing.sh` |
| **Estimated runtime** | quick under 30 seconds |

IRIS commands need `SCO_CONTAINER` when the instance is not `sco-ce-setup-sco-1`.

---

## Sampling Rate

- **After every task commit:** quick run command; read compile output for class changes
- **After every plan wave:** full suite on the development instance
- **Before `/gsd-verify-work`:** one approved clean-clone run from scratch (D-05) plus `check_demo.sh`
- **Max feedback latency:** 30 seconds (quick command)
- No long waits: every test uses the accelerated replay

---

## Per-Requirement Verification Map

Task IDs are assigned by the plans.

| Requirement | Secure Behavior / Behavior | Test Type | Automated Command | File Exists | Status |
|-------------|----------------------------|-----------|-------------------|-------------|--------|
| PKG-01 | Clean clone to complete board; 17 table counts; rerun safe | end to end | `bash scripts/bootstrap.sh` ending in `BOOTSTRAP-OK` | ❌ W0 | ⬜ pending |
| PKG-01 | Checksum manifest rejects a changed CSV; loader refuses partial table | unit | `unittest` + `bash scripts/run_tests.sh DatasetTest` | ❌ W0 | ⬜ pending |
| PKG-06 | Module installs on a fresh instance; `BasketRiskFront` in the right database; anonymous gets 401 | smoke | `scripts/check_ipm.sh` | ❌ W0 | ⬜ pending |
| DEMO-01 | Allowed paths 401 anonymous / 200 demo user; others 404; writes refused | integration | `scripts/check_demo.sh --base <url>` | ❌ W0 | ⬜ pending |
| DEMO-01 | No enabled account keeps the shipped password (checked inside IRIS, no login; the test shows the check can fail) | unit + integration | `bash scripts/run_tests.sh DemoUserTest`, `DemoUser.CheckDefaults()` on the demo container | ❌ W0 | ⬜ pending |
| DEMO-01 | Existing figures read as the demo user | integration | `check_lots.sh`, `check_briefing.sh` with `BASKETRISK_API_USER` | ✅ (may need adapting) | ⬜ pending |
| DEMO-02 | Same from outside; 1972 and 52773 closed; valid certificate (staging: only the staging roots trusted) | smoke, inside an approved deploy only | `scripts/deploy_demo.sh deploy` runs `scripts/check_demo.sh --base https://sco.azizcotrim.tech --external [--ca-file deploy/letsencrypt-staging-roots.pem]` | ❌ W0 | ⬜ pending |
| EVAL-01 | Scenarios match the committed key; demo board unchanged | integration | `bash scripts/run_eval.sh`, then `bash scripts/check_humidity.sh` | ❌ W0 | ⬜ pending |
| EVAL-03, PKG-02..04 | README sections and statements in order; TL;DR equals Open Exchange text; links resolve | static | `scripts/test_readme.py` | ❌ W0 | ⬜ pending |
| PKG-05 | Published, submitted, video | manual | checklist (D-17) | manual | ⬜ pending |
| D-18 | UI-SPEC acceptance criteria | manual + unit | `scripts/test_preview_briefing.py`, `scripts/briefing_layout_check.py`; live `check_briefing.sh` in the bootstrap checks step on a fresh development instance (06-06), never on the author's instance | ✅ | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

Spikes and tests on disposable instances (the development instance and the local demo instance) need no per-run approval (D-32). Approval stays mandatory for anything that stops or changes the author's environment, for each clean-clone run (D-05) and for every VPS connection (D-11). At most one disposable instance runs next to the author's stack: the development instance is stopped before the local demo instance starts (D-31).

- [ ] Fresh-instance spike: password file and `CSP.ini`, named volume, peak `docker stats`
- [ ] IPM spike: install inside its transaction
- [ ] Read-only user spike against `/basketrisk/data` and the Lot API
- [ ] License spike with parallel clients
- [ ] Eval message injection spike
- [ ] New files: `data/dataset.sha256`, `data/humidity-scenarios.json` (before the runner), `check_ipm.sh`, `check_demo.sh`, `run_eval.sh`, `test_readme.py`

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Open Exchange publication, contest submission, video | PKG-05 | Done by the author (D-17) | Follow the checklist delivered by the plan |
| Official clean-clone run | PKG-01 | Stops the author's containers (D-05) | Author approves each run |
| First deploy and redeploys | DEMO-02 | Author approves every deploy (D-11) | Author creates DNS, approves, Claude runs the script |
| Power BI screenshots | D-19 | Needs Power BI Desktop | Author opens the final `.pbit` and retakes them |
| Briefing visual checks | D-18 | Visual layout | UI-SPEC acceptance criteria |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 30s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
