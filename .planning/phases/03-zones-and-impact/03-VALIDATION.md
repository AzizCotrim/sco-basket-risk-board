---
phase: "03"
slug: zones-and-impact
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-02"
---

# Phase 3 — Validation Strategy

> Per-phase validation contract. Source: `03-RESEARCH.md` § Validation Architecture.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `%UnitTest` (IRIS) for classes; stdlib `unittest` for host scripts |
| **Config file** | none; `scripts/run_tests.sh` sets `^UnitTestRoot` and copies `data/` to `/tmp/basketrisk-data/` |
| **Quick run command** | `bash scripts/compile.sh && bash scripts/run_tests.sh ZoneTest LotZoneTest ImpactTest` |
| **Full suite command** | `bash scripts/compile.sh && bash scripts/run_tests.sh && python3 -I scripts/test_weather_data.py && python3 -I scripts/test_sensor_readings.py && bash scripts/check_humidity.sh --today 2026-12-11` |
| **Estimated runtime** | ~120 seconds |

## Sampling Rate

- **After every task commit:** quick run command
- **After every plan wave:** `bash scripts/run_tests.sh` (all classes) plus host tests
- **Before `/gsd-verify-work`:** full suite green, `check_humidity.sh` for the approved (today, until)
- **Max feedback latency:** 120 seconds

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 3-xx-xx | TBD | TBD | ZONE-01 | — | zones.csv and BasketRiskZone hold the D-01 numbers | unit + SQL | `bash scripts/run_tests.sh ZoneTest` | rewrite | ⬜ pending |
| 3-xx-xx | TBD | TBD | ZONE-02 | — | generator deterministic, 2112 rows, 2-decimal | host unit + SQL | `python3 -I scripts/test_sensor_readings.py` | ❌ W0 | ⬜ pending |
| 3-xx-xx | TBD | TBD | ZONE-03 | — | 120 lots linked 15/30/45/30 | unit vs oracle | `bash scripts/run_tests.sh LotZoneTest` | ❌ W0 | ⬜ pending |
| 3-xx-xx | TBD | TBD | ZONE-04 | — | exposed set only the five soft items | unit | `bash scripts/run_tests.sh ImpactTest` | ❌ W0 | ⬜ pending |
| 3-xx-xx | TBD | TBD | ISS-03 | — | parameterized SQL; issueData <= 512 and parses | unit + SQL | `bash scripts/run_tests.sh ImpactTest IssueTest` | ❌ W0 | ⬜ pending |

*Task IDs are filled by the planner.*

## Wave 0 Requirements

- [ ] `src/BasketRisk/Test/LotZoneTest.cls`, `ImpactTest.cls` — ZONE-03, ZONE-04, ISS-03
- [ ] `scripts/zone_oracle.py` — independent K-rule and impact answer key
- [ ] `scripts/test_sensor_readings.py` — determinism, count, mean, rounding
- [ ] Rewrites of `ZoneTest`, `IssueTest`, `PipelineTest` assertions

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Author picks the warmest hour of the daily cycle | ZONE-02 | Author decision (brief decision 3) | Review table in 03-RESEARCH.md F1 |
| Object/attribute names (D-13) and scmodel create | ZONE-01 | One-way door in SCO data model | Human checkpoint before create |

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 120s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
