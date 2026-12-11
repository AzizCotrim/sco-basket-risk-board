---
milestone: v1
audited: 2026-12-11
reaudited: 2026-12-11 (after B1 fix 41e965e)
status: gaps_found
scores:
  requirements: 36/39
  phases: 5/7
  integration: 5/6
  flows: 1/2
gaps:
  requirements:
    - id: "PKG-01"
      status: "unsatisfied"
      phase: "Phase 6"
      verification_status: "missing"
      evidence: "Phase 6 has no VERIFICATION.md; REQUIREMENTS.md marks it Pending; the bootstrap does not install the Phase 7 docs component (B1)"
    - id: "DEMO-02"
      status: "unsatisfied"
      phase: "Phase 6"
      verification_status: "missing"
      evidence: "Pending; no evidence of a VPS deploy, read-only user or URL in the README"
    - id: "BON-01"
      status: "partial"
      phase: "Outside phases (Phase 7)"
      verification_status: "missing"
      evidence: "Pending; Phase 7 classes and spec exist but have no install path in bootstrap/IPM (B1); no VERIFICATION.md"
    - id: "PKG-06"
      status: "partial"
      phase: "Phase 6"
      verification_status: "missing"
      evidence: "Marked Complete, but module.xml has no BasketRisk.Docs package, so the IPM install lacks /docs"
  integration:
    - id: "B1"
      status: "resolved for bootstrap.sh in 41e965e (setup_lots.sh in step app, CHECK-DOCS-OK in step checks); /docs 200 re-confirmed live. Open: IPM-only install (install_app.sh, module.xml) still lacks /docs; no clean-clone bootstrap run"
      requirements: [BON-01, PKG-01, PKG-06, LOT-04]
      evidence: "(original finding) BasketRisk.Setup.WebApp.InstallDocs is called only from scripts/setup_lots.sh; bootstrap.sh, Install.cls, install_app.sh and module.xml never call it. /docs answers 200 here only because setup_lots.sh was run by hand."
  flows:
    - id: "Flow 2 (clean-clone bootstrap)"
      breaks_at: "docs component install (Phase 7)"
tech_debt:
  - phase: 06-packaging-and-demo
    items:
      - "06-16-PLAN has no SUMMARY; no VERIFICATION.md"
      - "README has no /docs or Swagger mention and no DPI-I-767 mention"
      - "board step takes about 15 min (replay to 2026-11-26T17:00); live-weather install stops at board by design"
  - phase: 07-community-idea-dpi-i-767-api-docs
    items:
      - "07-04 to 07-06 have no SUMMARY; no VERIFICATION.md"
  - phase: 03-zones-and-impact
    items:
      - "Lots with more than one zone link row: the Lot API answers 500 while the humidity pipeline counts the lot in both zones (docs/guide.md L135); only the loader enforces one row per lot"
nyquist:
  compliant_phases: [03, 04, 05]
  not_validated_phases: [01, 02, 06, 07]
  missing_phases: []
  overall: partial
---

# Milestone v1 audit: Basket Risk Board

**Status: gaps_found.** Phases 1 to 5 are verified and wired together. The milestone is blocked by the unverified Phase 6 and Phase 7, two Pending requirements and one integration gap (B1).

## Phases

| Phase | VERIFICATION | Nyquist |
|---|---|---|
| 01 sco-spike | passed (3/3) | NOT-VALIDATED (draft) |
| 02 humidity-pipeline | passed (8/8) | NOT-VALIDATED (draft) |
| 03 zones-and-impact | passed (11/11) | COMPLIANT (validated 2026-12-11) |
| 04 lot-api | passed (124/124) | COMPLIANT |
| 05 monday-briefing | passed (113/113) | COMPLIANT |
| 06 packaging-and-demo | **missing** (blocker) | NOT-VALIDATED (draft) |
| 07 community-idea-dpi-i-767-api-docs | **missing** (blocker) | NOT-VALIDATED (draft) |

## Requirements

36 of 39 are checked in REQUIREMENTS.md.

| Req | Final status | Reason |
|---|---|---|
| SPK-01..03, HUM-01..05, ZONE-01..04, ISS-01..04, LOT-01..04, BRF-01..06, EVAL-01..03 | satisfied | VERIFICATION passed (Phases 1 to 5) and live checks match. EVAL-01 and EVAL-03 belong to Phase 6, which has no VERIFICATION.md, so they are **partial** until Phase 6 is verified. |
| PKG-02..05, DEMO-01 | partial | Marked Complete, but Phase 6 is unverified |
| PKG-06 | partial | IPM module lacks the Docs package (B1) |
| PKG-01 | unsatisfied | Pending, B1, unverified |
| DEMO-02 | unsatisfied | Pending, no deploy evidence |
| BON-01 | partial | Phase 7 not installable by bootstrap (B1), unverified |
| BON-02, BON-03 | outside phases | Pending (BON-02 window 12-04 to 12-06 has passed; BON-03 is during voting) |

## Integration (checked live against the running container)

- P3 zones → P2 issues → P4 `Lot.Stock.Holds` (LOT-03) → P5 briefing: wired. The briefing reuses the Lot rule, with no second copy.
- `check_lots.sh` returned CHECK-LOTS-OK (13 cases). `check_briefing.sh` returned CHECK-BRIEFING-OK. `/docs` returned 200.
- Not re-run: the raise and close transitions (covered by the Phase 4 and 5 tests).
- **B1 (blocker):** fix by adding a docs step to `Install.App` (stage `docs-src`, `spec` and `swagger-ui` and add the package to `module.xml`), or by having `bootstrap.sh` call `setup_lots.sh`. Then add a docs check to the `checks` step.

## Next steps

1. Fix B1, which is a code gap.
2. Run `/gsd-verify-work` or `/gsd-execute-phase` to finish Phases 6 and 7 (06-16, 07-04 to 07-06) until they have a VERIFICATION.md.
3. Close DEMO-02 and PKG-01 (author pending items).
4. Optional: `/gsd-validate-phase 1`, `2`, `6` and `7`.

## Re-audit after B1 fix (2026-12-11)

- B1 is closed for the bootstrap path (commit 41e965e, quick 261211-8bs). `/docs` answers 200 live.
- Still open: PKG-06 stays partial because `module.xml` has no Docs package, so the IPM-only install lacks `/docs`. A full clean-clone `bootstrap.sh` (about 15 min) was not run.
- Unchanged blockers: Phase 6 and Phase 7 have no VERIFICATION.md (06-16, 07-04 to 07-06 have no SUMMARY); PKG-01 and DEMO-02 are Pending (author items). Status stays `gaps_found`, 36/39 checked.
