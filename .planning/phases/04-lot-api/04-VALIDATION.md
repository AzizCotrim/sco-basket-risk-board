---
phase: "04"
slug: "lot-api"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-03"
---

# Phase 04 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution. Source: 04-RESEARCH.md, "Validation Architecture".

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| Framework | `%UnitTest` (IRIS) for classes; stdlib `unittest` for host scripts |
| Config file | none; `scripts/run_tests.sh` sets `^UnitTestRoot` and copies `data/` to `/tmp/basketrisk-data/` |
| Quick run command | `bash scripts/compile.sh && bash scripts/run_tests.sh LotRuleTest LotServiceTest LotApiTest` |
| Full suite command | `bash scripts/compile.sh && bash scripts/run_tests.sh && for t in scripts/test_*.py; do python3 -I "$t" || exit 1; done && bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 && bash scripts/check_lots.sh` |
| Estimated runtime | about 2 to 3 minutes with the replay complete |

Baseline: 03-08-SUMMARY reports 11 classes and 108 methods passing; the repo now has 12 test classes and 109 `Method Test` lines (`MissingReadingTest` came later). The full suite was not run during research.

---

## Sampling Rate

- **Per task commit:** compile plus the touched test classes.
- **Per wave merge:** all `%UnitTest` classes and host tests (only while the replay is complete).
- **Phase gate:** full suite green, `CHECK-HUMIDITY-OK`, `CHECK-LOTS-OK` before `/gsd-verify-work`.
- **Max feedback latency:** 180 seconds

---

## Verification Map (by requirement; task IDs live in the PLAN.md files)

| Req | Behavior | Test Type | Automated Command | File Exists | Status |
|-----|----------|-----------|-------------------|-------------|--------|
| LOT-01 | boundaries days -1, 0, 20, 21; FEFO with uid tie | unit (pure) | `bash scripts/run_tests.sh LotRuleTest` | yes | ✅ green |
| LOT-01 | cases 1 to 5 against the key; zero-quantity lots omitted | unit + SQL | `bash scripts/run_tests.sh LotServiceTest` | yes | ✅ green |
| LOT-02 | cases 8 to 12; used lot quantities add up to `packable * quantityPerBasket`; `summary` | unit | `bash scripts/run_tests.sh LotServiceTest` | yes | ✅ green |
| LOT-03 | hold by test issue; closed test issue releases; non-soft not held; missing link is the 503 kind; unreadable or invalid input never "good" | unit | `bash scripts/run_tests.sh LotServiceTest` | yes | ✅ green |
| LOT-04 | SQL-character text, lower case, trailing space, over-long id; 400/404/503 mapping; UrlMap has only GET routes | unit | `bash scripts/run_tests.sh LotApiTest` | yes | ✅ green |
| LOT-04 | web application setup runs twice with one application and password-only auth | unit | `bash scripts/run_tests.sh LotApiTest` | yes | ✅ green |
| LOT-01/02 | service equals REST equals key (state A), 401 without credentials | smoke/e2e | `bash scripts/check_lots.sh` | yes | ✅ green |
| EVAL-02 | oracle rules on synthetic dumps | host unit | `python3 -I scripts/test_lot_oracle.py` | yes | ✅ green |
| EVAL-02 | committed key equals a fresh dump; independent SQL | check | `bash scripts/check_lots.sh` | yes | ✅ green |
| WR-03 | missing link fails `ZoneInputs`; no state or issue change | unit (tx rollback) | `bash scripts/run_tests.sh ZoneTest MissingReadingTest` | yes | ✅ green |
| WR-01 | repeated hour re-emits only unapplied; Service resends the last hour until applied | unit with probes | `bash scripts/run_tests.sh PipelineTest ReplayRetryTest ServiceTest` | yes | ✅ green |
| WR-05 | chain still equals the zone key | unit | `bash scripts/run_tests.sh ImpactTest LotZoneTest` | yes | ✅ green |
| WR-01/03 | replay on the restarted production still equals the humidity key | e2e | `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900` | yes | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [x] `scripts/lot_oracle.py`, `scripts/test_lot_oracle.py`, `data/lot-expected.json` (after the three fixes, before lot code)
- [x] `src/BasketRisk/Test/LotRuleTest.cls`, `LotServiceTest.cls`, `LotApiTest.cls`
- [x] `src/BasketRisk/TestSupport/` probes for WR-01
- [x] `scripts/check_lots.sh`

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Restart of the humidity hosts after WR-01/WR-03 and rebuild of the demo board | LOT-03 | A restart replays the demo and removes the issues until it finishes; the author chooses when | Author approves at a checkpoint, then `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900` |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 180s
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** validated 2026-12-03 (full IRIS suite, host tests, CHECK-LOTS-OK and CHECK-HUMIDITY-OK green after plan 04-07; quick command 4 s)

## Validation Audit 2026-12-03

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
