---
phase: "01"
slug: "sco-spike"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-30"
---

# Phase 01 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | none; stdlib Python assertion scripts + `iris session` sentinel greps through `build/spike/run-cos.sh` |
| **Config file** | none — scripts are created in-task under `build/spike/` (gitignored, D-09) |
| **Quick run command** | `python3 build/spike/verify_dataset.py build/sco-data/basketrisk` |
| **Full suite command** | `bash build/spike/issue-tracer.sh && bash build/spike/lots-bom-check.sh && python3 build/spike/verify_dataset.py build/sco-data/basketrisk` |
| **Estimated runtime** | ~60 seconds for the full suite (the lifecycle and gate scripts take ~4 minutes because of `hang 75` waits and are run once per task, not per sample) |

---

## Sampling Rate

- **After every task commit:** no code commits before 2026-12-07 (D-09); run the task's `<automated>` commands on task completion (only `.planning/` notes are committed).
- **After every plan wave:** run the full suite command.
- **Before `/gsd-verify-work`:** verifier exits 0, `bash build/spike/issue-final-gate.sh` ends with `ISSUE-GATE-OK` (SC_Data.Issue at 0 rows), the SPK-*.md notes files are present.
- **Max feedback latency:** 60 seconds (except the two scripts with background-task waits noted above)

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-01-01 | 01 | 1 | SPK-01 | T-01-01, T-01-02, T-01-03 | tracer issue created, visible in SCO REST and Workbench, deleted; token never printed | integration (tracer) | `bash build/spike/issue-tracer.sh` then `bash build/spike/issue-readback.sh 0` | ❌ created in task | ⬜ pending |
| 01-01-02 | 01 | 1 | SPK-01 | T-01-01, T-01-02 | update / sync / close / reopen / delete observed; 0 spike rows after | integration | `grep -q '^LIFECYCLE-OK' build/spike/out/issue-lifecycle.log && bash build/spike/issue-readback.sh 0` + headings and token checks on SPK-01-issue-lifecycle.md | ❌ created in task | ⬜ pending |
| 01-02-01 | 02 | 2 | SPK-01 | T-01-06 | field acceptance and severity/urgency bands observed; field issues deleted | integration | `bash build/spike/issue-fields.sh` | ❌ created in task | ⬜ pending |
| 01-02-02 | 02 | 2 | SPK-01 | T-01-06, T-01-08 | payload sizes (under / just over / large) recorded; parameterized payload SQL | integration | `bash build/spike/issue-payload.sh` | ❌ created in task | ⬜ pending |
| 01-02-03 | 02 | 2 | SPK-01 | T-01-06, T-01-07 | 21-row field table; SC_Data.Issue total 0 | integration + doc check | `bash build/spike/issue-final-gate.sh` + python 21-row table check (prints `21 []`) | ❌ created in task | ⬜ pending |
| 01-03-01 | 03 | 2 | SPK-02 | T-01-11 | ObjectScript counts equal CSV counts; parameterized reads | integration | `bash build/spike/lots-bom-check.sh` | ❌ created in task | ⬜ pending |
| 01-03-02 | 03 | 2 | SPK-02 (D-10) | T-01-13 | Embedded Python returns a value to ObjectScript | integration | `bash build/spike/run-cos.sh build/spike/embedded-python.cos embedded-python && grep -q '^@@PY sqrt16-ok=1$' build/spike/out/embedded-python.log` | ❌ created in task | ⬜ pending |
| 01-04-01 | 04 | 2 | SPK-03 | T-01-14, T-01-15, T-01-16 | headers mapped or on drops list; row and non-empty counts equal; verifier fails on raw headers | script | `python3 build/spike/verify_dataset.py build/sco-data/basketrisk` exits 0; on `dataset` exits 1 with `UNMAPPED` | ❌ created in task | ⬜ pending |
| 01-04-02 | 04 | 2 | SPK-03 | T-01-17 | notes + HEADER_MAP status; dataset/ untouched; nothing staged under scripts/ or tracked under build/ | doc + git guard | headings check + `git diff --quiet -- dataset && git diff --cached --quiet -- scripts/remap_dataset.py && test -z "$(git ls-files build src)"` | ❌ created in task | ⬜ pending |
| 01-05-01 | 05 | 3 | SPK-03 | T-01-18, T-01-19, T-01-20, T-01-23 | load from build/sco-data; no ignored header outside drops; clone unchanged | integration | `bash build/spike/load-sample-data.sh` + sco-workbench status diff + full verifier | ❌ created in task | ⬜ pending |
| 01-05-02 | 05 | 3 | SPK-03 | T-01-21 | wipe only if HEADER_MAP changed; final verify and lots/BOM check | script | `python3 build/spike/verify_dataset.py build/sco-data/basketrisk && bash build/spike/lots-bom-check.sh` | ✅ (01-03, 01-04) | ⬜ pending |
| 01-05-03 | 05 | 3 | SPK-01..03 | T-01-18 | handoff with ≥ 7 open questions; no token in findings | doc check | headings check + python open-question count + negative bearer grep on SPK-*.md | ❌ created in task | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky.*

---

## Wave 0 Requirements

No separate Wave 0 plan: each script is created by the task that first runs it, and the tracer (01-01-01) creates the shared runner first.

- [ ] `build/spike/run-cos.sh`, `build/spike/issue-readback.sh` — created by 01-01-01 (used by 01-02, 01-03, 01-04)
- [ ] `build/spike/issue-life-*.cos`, `issue-lifecycle.sh` — created by 01-01-02 (SPK-01)
- [ ] `build/spike/lots-bom.cos`, `lots-bom-check.sh` — created by 01-03-01 (SPK-02)
- [ ] `build/spike/verify_dataset.py`, `schema-dump.cos` — created by 01-04-01 (SPK-03, promotes the research prototype)
- [ ] `build/workbench.override.yml`, `build/spike/load-sample-data.sh` — created by 01-05-01 (load path, absolute host path)

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| How the Issue Management page lays out a long issueData | SPK-01 (D-03) | Visual layout (wrapping, scrolling, any cut in the UI) | 01-02-03 `<human-check>`: run `issue-payload-demo.cos`, open the issue in the Workbench, then run `issue-final-gate.sh` to delete it |

The severity band the Workbench shows is no longer manual: 01-02-01 reads it from the Workbench backend route `GET /api/issues/{uid}`, which is the page's data source.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references (scripts are created in-task, listed above)
- [x] No watch-mode flags
- [ ] Feedback latency < 60s (two scripts wait for SC_MasterTask by design; see Test Infrastructure)
- [ ] `nyquist_compliant: true` set in frontmatter (left to the plan checker)

**Approval:** pending
