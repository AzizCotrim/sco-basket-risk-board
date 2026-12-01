---
phase: "02"
slug: humidity-pipeline
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-01"
---

# Phase 02 — Validation Strategy

> Per-phase validation contract. Source: `02-RESEARCH.md` § Validation Architecture.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `%UnitTest` (IRIS) for classes; stdlib `unittest` for host scripts |
| **Config file** | none — needs `^UnitTestRoot` pointing to a copied `src/` |
| **Quick run command** | `bash scripts/run_tests.sh` (RiskTest + RuleTest, no production) |
| **Full suite command** | `bash scripts/run_tests.sh && python3 -I -m unittest scripts/test_weather_data.py && bash scripts/check_humidity.sh` |
| **Estimated runtime** | ~30 seconds (quick), replay check longer |

## Sampling Rate

- **After every task commit:** quick run (RiskTest + RuleTest)
- **After every plan wave:** all `BasketRisk/Test` suites + host unittest
- **Before `/gsd-verify-work`:** full suite green, replay SQL check green
- **Max feedback latency:** 60 seconds

## Per-Task Verification Map

| Requirement | Behavior | Test Type | Automated Command | File Exists | Status |
|-------------|----------|-----------|-------------------|-------------|--------|
| HUM-03 | `Rh` returns verified vectors, deterministic | unit | `scripts/run_tests.sh` (RiskTest) | ❌ W0 | ⬜ pending |
| HUM-04 | Rule reproduces transition table (N=2, close=2) | unit | `scripts/run_tests.sh` (RuleTest) | ❌ W0 | ⬜ pending |
| HUM-01 | Recorded file: 528 hours, no nulls | host unit | `python3 -I -m unittest scripts/test_weather_data.py` | ❌ W0 | ⬜ pending |
| HUM-02 | Live mode parses forecast; unset returns to replay | integration (manual-assisted) | see Manual-Only | — | ⬜ pending |
| HUM-05 | `Today` setting cuts the replay | integration | `scripts/check_humidity.sh` | ❌ W0 | ⬜ pending |
| ISS-01/02 | One issue per zone, never duplicated | SQL check | `scripts/check_humidity.sh` | ❌ W0 | ⬜ pending |
| ISS-04 | Close after below-limit time; reopen clears resolution | integration | `scripts/run_tests.sh` (IssueTest, `BasketRisk-test-` uids) | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

## Wave 0 Requirements

- [ ] `src/BasketRisk/Test/RiskTest.cls`, `RuleTest.cls`, `ZoneTest.cls`
- [ ] `scripts/run_tests.sh`, `scripts/check_humidity.sh`
- [ ] Host answer-key oracle script reading `data/weather-replay.json` (D-25)
- [ ] `scripts/test_weather_data.py`

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Live Open-Meteo mode | HUM-02 | Needs container recreate and live network | Set `BASKETRISK_WEATHER_URL` via compose override, recreate `sco`, read Event Log line |
| Severity bands in Workbench | D-01 | Visual | Create throwaway issues severity 1/5, check Issue Management |

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
