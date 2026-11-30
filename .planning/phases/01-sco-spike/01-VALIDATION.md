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
| **Framework** | none; stdlib Python assertion script + `iris session` sentinel greps |
| **Config file** | none — Wave 0 creates scripts under `build/spike/` (gitignored, D-09) |
| **Quick run command** | `python3 build/spike/verify_dataset.py build/sco-data/basketrisk` |
| **Full suite command** | quick command + `build/spike/issue-lifecycle.cos` + `build/spike/lots-bom.cos` with sentinel greps |
| **Estimated runtime** | ~30 seconds |

---

## Sampling Rate

- **After every task commit:** no code commits before 2026-12-07 (D-09); run the relevant script on task completion.
- **After every plan wave:** run all scripts.
- **Before `/gsd-verify-work`:** verifier exits 0, `SC_Data.Issue` has 0 rows with the spike marker, notes files present.
- **Max feedback latency:** 60 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-XX-XX | TBD | TBD | SPK-01 | — | create/update/close/delete leaves 0 marker rows | integration | `iris session iris -U SC < build/spike/issue-lifecycle.cos` + grep sentinels | ❌ W0 | ⬜ pending |
| 01-XX-XX | TBD | TBD | SPK-01 | — | 21-row field table exists | doc check | `grep -c '^| [0-9]' SPK-01-issue-fields.md` equals 21 | ❌ W0 | ⬜ pending |
| 01-XX-XX | TBD | TBD | SPK-02 | — | counts ProductInventory=120, BOM=39 via ObjectScript | integration | `iris session iris -U SC < build/spike/lots-bom.cos` | ❌ W0 | ⬜ pending |
| 01-XX-XX | TBD | TBD | SPK-03 | T-SQL | headers mapped or on drops list; row and non-empty counts equal | script | `python3 build/spike/verify_dataset.py build/sco-data/basketrisk` exits 0 | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky. Task IDs filled in by the planner.*

---

## Wave 0 Requirements

- [ ] `build/spike/verify_dataset.py` — SPK-03 (promote research prototype)
- [ ] `build/spike/issue-lifecycle.cos` — SPK-01
- [ ] `build/spike/lots-bom.cos` — SPK-02
- [ ] `build/workbench.override.yml` — load-path override (absolute host path)

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Issue and severity direction visible in Workbench Issue Management | SPK-01 | UI-only observation | Create issues with severity 1 and 5; record which one the page shows as High |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
