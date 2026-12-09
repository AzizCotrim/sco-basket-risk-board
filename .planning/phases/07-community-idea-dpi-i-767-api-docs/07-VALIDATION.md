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
| **Quick run command** | `bash scripts/compile.sh && bash scripts/run_tests.sh DocsTest LotApiTest` (from 07-04 on; before that `LotApiTest LotServiceTest`) |
| **Full suite command** | `bash scripts/compile.sh && bash scripts/setup_lots.sh && bash scripts/run_tests.sh && bash scripts/check_lots.sh && bash scripts/check_docs.sh --render && python3 -I scripts/check_openapi.py && python3 -I -m unittest discover -s scripts -p 'test_*.py'` |
| **Estimated runtime** | quick: under 120 s; full suite: a few minutes; long runs below: up to about 20 minutes |

---

## Sampling Rate

- **After every task commit:** Run the quick command (target under 120 s).
- **After every plan wave:** Run the full suite (minutes, not seconds).
- **Before `/gsd-verify-work`:** Full suite must be green.
- **Max feedback latency:** 120 seconds for the per-task quick command and for every gate that reads a file, a log
  or one HTTP answer. Two gates read the log of a long run instead of running it: the fresh install of 07-05 Task 2
  (`build/phase7/p7-bootstrap.log`; bootstrap waits up to 900 s for the board) and the demo upgrade of 07-05 Task 3
  (`build/phase7/demo-up.log`). Those runs happen once, in the background, inside the task's action; their gates
  answer in seconds. The 07-02 replay wait (`check_humidity.sh --wait 900`) is also a background, post-box step.

---

## Per-Task Verification Map

Behavior-to-command background: 07-RESEARCH.md, "Phase Requirements -> Test Map (BON-01)". Commands are abbreviated;
the exact gate is the `<automated>` element of the task. Status is set during execution.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 07-01-01 | 01 | 1 | BON-01 | T-07-SC | Package approved and idea text/status given by the author before any file enters the repo | manual checkpoint (blocking) | none: author's answer recorded verbatim | n/a | pending |
| 07-01-02 | 01 | 1 | BON-01 | T-07-SC, T-07-01, T-07-02, T-07-27 | Vendored bytes pinned; PHASE7-BASE before any Phase 7 code; deploy ref rule in 06-NOTES.md | static + git | `sha256sum --strict -c SHA256SUMS`; BASE-OK; COMMITS-MATCH 07-01; REF-RULE-OK | created by the task | pending |
| 07-02-01 | 02 | 2 | BON-01 | T-07-04, T-07-09 | Anonymous docs 401 with Basic challenge; signed page 200; Lot route unchanged (dev, port 52774) | HTTP | `curl ... /docs` challenge and status; `lots/next?item=PART002` 200; G1/G2 lines | dev instance | pending |
| 07-02-02 | 02 | 2 | BON-01 | T-07-03, T-07-06, T-07-08, T-07-10 | Byte-exact bundle, no absolute URL, two-path spec; GET-only routes; removal procedure written | HTTP + unit + static | bundle sha256; SPEC-OK; no `https?://`; `run_tests.sh LotApiTest LotServiceTest`; removal steps >= 11; COMMITS-MATCH 07-02 | dev instance | pending |
| 07-02-03 | 02 | 2 | BON-01 | T-07-04 | Browser dialog, UI, "Try it out" without second login; on drop, REMOVAL-COMPLETE | manual checkpoint + git | browser by the author; REMOVAL-COMPLETE gate on drop | n/a | pending |
| 07-03-01 | 03 | 3 | BON-01 | T-07-11, T-07-12 | Exact-state DispatchClass upgrade only; anonymous challenge on lots/next and docs | integration | `compile.sh && setup_lots.sh` SETUP-LOTS-OK; `@@API class=BasketRiskFront.Lots`; challenge x2; rerun upgraded=0 | created by the task | pending |
| 07-03-02 | 03 | 3 | BON-01 | T-07-11 | Upgrade refusal on any other difference; Lot and briefing unchanged; green by 2026-12-11 ET | unit + regression + static | `run_tests.sh LotApiTest LotServiceTest BriefingApiTest`; CHECK-LOTS-OK cases=13; CHECK-BRIEFING-OK; D13-GREEN 07-03; COMMITS-MATCH 07-03 | partly (tests extended) | pending |
| 07-04-01 | 04 | 4 | BON-01 | T-07-18 | Spec has only Lot paths and their 11 schemas | unit + HTTP | `run_tests.sh DocsTest LotApiTest`; PRUNED-OK | W0: DocsTest created here | pending |
| 07-04-02 | 04 | 4 | BON-01 | T-07-15, T-07-17 | Outside-in checks; login on stdin; no wrong password for an existing account | integration | `check_docs.sh` CHECK-DOCS-OK; unreachable rc=2; bad base rc=2 | W0: check_docs.sh created here | pending |
| 07-04-03 | 04 | 4 | BON-01 | T-07-16 | Loopback pass-through only on 127.0.0.1; render shows two GET operations; green by 2026-12-11 ET | unit + smoke + static | `unittest test_docs_render_check.py`; `check_docs.sh --render`; D13-GREEN 07-04; COMMITS-MATCH 07-04 | created by the task | pending |
| 07-05-01 | 05 | 5 | BON-01 | T-07-22, T-07-28 | IPM installs docs; a throwaway class without hand spec gets /docs; probe removed | integration (logs) | `install-app-dev.log` INSTALL-APP-OK with apidocs; `check-ipm-dev.log` CHECK-IPM-OK; 3 PROBE lines; probe cleanup x2; GENERIC-PROBE lines | logs written by the task | pending |
| 07-05-02 | 05 | 5 | BON-01 | T-07-22 | Fresh install order of the docs mapping | integration (log of one background run) | FRESH-OK from `p7-bootstrap.log`; no `basket-risk-p7_` volume | log written by the task | pending |
| 07-05-03 | 05 | 5 | BON-01 | T-07-20, T-07-21, T-07-23, T-07-SC | Demo proxy: login, 401 with challenge, 4xx for non-GET; upgrade over old volumes; green by 2026-12-11 ET | integration (log) + static | `demo-up.log` @@WEBAPP-UPGRADED and DEMO-UP-OK; CHECK-DEMO-OK; Caddyfile unchanged; D13-GREEN 07-05; COMMITS-MATCH 07-05; GREEN-OK | log written by the task | pending |
| 07-06-01 | 06 | 6 | BON-01 | T-07-25 | Guide states prerequisites, limits and the public-application warning | static + integration | `unittest test_readme.py`; `### API documentation`; old setup line gone; CHECK-DOCS-OK | exists | pending |
| 07-06-02 | 06 | 6 | BON-01 | T-07-24 | Status re-check, browser check, date reading and wording approved by the author | manual checkpoint (blocking) | none: answers recorded verbatim | n/a | pending |
| 07-06-03 | 06 | 6 | BON-01 | T-07-24, T-07-26 | README matches the decision; removal complete from any point | static + git | `unittest test_readme.py`; APPLIED line; REMOVAL-COMPLETE (or SKIP-NOT-REMOVE) | exists | pending |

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
- [ ] Feedback latency < 120s (quick command and every gate; long runs are logged once in the background and their gates read the log)
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
