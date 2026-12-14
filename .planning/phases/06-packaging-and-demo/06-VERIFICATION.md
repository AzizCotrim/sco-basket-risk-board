---
phase: 06-packaging-and-demo
verified: 2026-12-14T19:24:32Z
status: gaps_found
score: 11/14 must-haves verified
covered_files: [".gitignore", ".planning/phases/06-packaging-and-demo/06-01-PLAN.md", ".planning/phases/06-packaging-and-demo/06-01-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-02-PLAN.md", ".planning/phases/06-packaging-and-demo/06-02-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-03-PLAN.md", ".planning/phases/06-packaging-and-demo/06-03-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-04-PLAN.md", ".planning/phases/06-packaging-and-demo/06-04-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-05-PLAN.md", ".planning/phases/06-packaging-and-demo/06-05-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-06-PLAN.md", ".planning/phases/06-packaging-and-demo/06-06-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-07-PLAN.md", ".planning/phases/06-packaging-and-demo/06-07-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-08-PLAN.md", ".planning/phases/06-packaging-and-demo/06-08-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-09-PLAN.md", ".planning/phases/06-packaging-and-demo/06-09-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-10-PLAN.md", ".planning/phases/06-packaging-and-demo/06-10-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-11-PLAN.md", ".planning/phases/06-packaging-and-demo/06-11-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-12-PLAN.md", ".planning/phases/06-packaging-and-demo/06-12-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-13-PLAN.md", ".planning/phases/06-packaging-and-demo/06-13-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-14-PLAN.md", ".planning/phases/06-packaging-and-demo/06-14-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-15-PLAN.md", ".planning/phases/06-packaging-and-demo/06-15-SUMMARY.md", ".planning/phases/06-packaging-and-demo/06-16-PLAN.md", ".planning/phases/06-packaging-and-demo/06-16-SUMMARY.md", "README.md", "compose.demo-server.yaml", "compose.demo.yaml", "compose.yaml", "data/briefing-expected.json", "data/dataset.sha256", "data/humidity-scenarios.json", "deploy/Caddyfile", "deploy/demo.env", "deploy/letsencrypt-staging-roots.pem", "deploy/webgateway/CSP.conf", "deploy/webgateway/CSP.ini", "docs/deploy.md", "docs/development.md", "docs/evaluation.md", "docs/guide.md", "docs/images/briefing-desktop.png", "docs/images/briefing-phone.png", "docs/images/workbench-dock-issue.png", "docs/openexchange.md", "docs/scan-accepted.txt", "docs/submission-checklist.md", "module.xml", "powerbi/screenshots/supplier-ranking.png", "powerbi/screenshots/supplier-selected.png", "scripts/bootstrap.sh", "scripts/briefing_layout_check.js", "scripts/briefing_layout_check.py", "scripts/briefing_oracle.py", "scripts/check_demo.sh", "scripts/check_humidity.sh", "scripts/check_images.py", "scripts/check_ipm.sh", "scripts/demo_up.sh", "scripts/deploy_demo.sh", "scripts/eval_oracle.py", "scripts/fetch_dataset.sh", "scripts/install_app.sh", "scripts/install_ipm.sh", "scripts/iris.sh", "scripts/record_weather.py", "scripts/run_eval.sh", "scripts/scan_publish.sh", "scripts/test_briefing_polish.py", "scripts/test_check_humidity.py", "scripts/test_deploy_demo.py", "scripts/test_eval_oracle.py", "scripts/test_fetch_dataset.py", "scripts/test_readme.py", "scripts/test_weather_data.py", "scripts/workbench_up.sh", "src/BasketRisk/Issue/Details.cls", "src/BasketRisk/Issue/Operation.cls", "src/BasketRisk/Lot/Stock.cls", "src/BasketRisk/Setup/Dataset.cls", "src/BasketRisk/Setup/DemoUser.cls", "src/BasketRisk/Setup/Install.cls", "src/BasketRisk/Setup/Production.cls", "src/BasketRisk/Test/DatasetTest.cls", "src/BasketRisk/Test/DemoUserTest.cls", "src/BasketRisk/Test/IssueTest.cls", "src/BasketRisk/Test/LotServiceTest.cls", "src/BasketRisk/Test/PipelineTest.cls", "src/BasketRisk/TestSupport/EvalOperation.cls", "src/BasketRisk/TestSupport/EvalProcess.cls", "src/BasketRisk/TestSupport/EvalService.cls", "web/index.html"]
covered_digest: "v4:sha256:a775f5e7875eb6e67c582421057d2ea0e7fd9323c6a329a54a973b15c630a41c"
behavior_unverified: 1
overrides_applied: 0
gaps:
  - truth: "The app is published on Open Exchange and submitted by 2026-12-18, with the demo video by 2026-12-19 (ROADMAP SC4, PKG-05)"
    status: failed
    reason: "Not done yet and not overdue (today 2026-12-14). Every remaining step needs the author's own accounts (D-17); 06-16 is partial. No code closes this gap."
    artifacts:
      - path: "docs/submission-checklist.md"
        issue: "Steps 3 to 7 are still 'open'"
      - path: "README.md"
        issue: "No Open Exchange or video link; Video row of the Bonus Table is 'Not claimed'"
      - path: ".planning/REQUIREMENTS.md"
        issue: "PKG-05 is ticked and marked Complete although 06-16-SUMMARY.md says it is pending"
    missing:
      - "Author: make the repo public (by 12-16), publish on Open Exchange, apply to the contest (by 12-18), record the video (by 12-19)"
      - "Then 06-16 Task 3: add the public links to README.md and docs/openexchange.md, keep the TL;DR identical, run test_readme.py"
      - "Set PKG-05 back to pending until then"
  - truth: "The author reviewed the publication scan findings and decided each one before publication (06-14)"
    status: partial
    reason: "bash scripts/scan_publish.sh at HEAD ends SCAN-PUBLISH-REVIEW findings=14 accepted=32 (exit 1), while the checklist records SCAN-PUBLISH-OK findings=0 (review WR-02)"
    artifacts:
      - path: ".planning/phases/02-humidity-pipeline/02-REVIEW-FIX.md"
        issue: "Absolute home path holding the local user name at HEAD (lines 4 and 15)"
      - path: "docs/submission-checklist.md"
        issue: "Records a scan result and a 'deployed commit differs only by README and notes' statement that are no longer true"
    missing:
      - "Replace the absolute path in 02-REVIEW-FIX.md with a repository-relative one"
      - "Author decides each remaining finding (swagger-ui false positives, private addresses in Phase 7 notes, history entries); add accepted ones to docs/scan-accepted.txt until the scan ends OK"
      - "Update the 'Checks done' section of the checklist"
behavior_unverified_items:
  - truth: "After a restart of the SCO container the demo login still works and the board is rebuilt to the same frozen state (06-08)"
    test: "Start the local demo (bash scripts/demo_up.sh --local), run docker compose -p basket-risk-demo restart sco, then bash scripts/check_demo.sh --base http://localhost:8080 --wait 900"
    expected: "CHECK-DEMO-OK with the same published login, board complete at 2026-11-26T17:00"
    why_human: "The only evidence is one observed run of 2026-12-08 recorded in 06-NOTES.md, before Phase 7 changed Process.cls and Exposure.cls. No repeatable test exercises a restart, and the verifier did not restart or start any stack."
---

# Phase 6: Packaging and Demo Verification Report

**Phase Goal:** As a judge, I want to run the app from a clean clone and read the evidence, so that I can score it and try the online demo.
**Mode:** mvp (user story validated with `user-story.validate`)
**Verified:** 2026-12-14T19:24:32Z, HEAD `c609f3a`
**Status:** gaps_found
**Re-verification:** No, initial verification

## Summary

The technical part of the goal holds at HEAD: a fresh clone carries what it needs, the checks pass, the
humidity evaluation reproduces, and the online demo answers with the committed figures. The phase is not
complete because nothing is published or submitted yet (author-only steps, not overdue) and because the
publication scan is red at HEAD. Neither needs a new code plan.

## User Flow Coverage

| Step of the user story | Expected | Evidence | Status |
|---|---|---|---|
| Get the code | Public clone URL | Repository still private (06-16 partial, checklist step 3 open) | pending author |
| Run it from a clean clone | 3 commands, no API key, complete board | Clean-clone runs 1 and 2 (06-NOTES.md); fresh-project bootstrap of 07-05 on the same code; today a fresh local `git clone` at HEAD (no `dataset/`, no `build/`) passed tests, dataset fetch and a bootstrap rerun | verified (from a local path, not from GitHub) |
| Open the board | Briefing with four KPIs and basket rows | `CHECK-BRIEFING-OK` on the dev instance at HEAD | verified |
| Read the evidence | README with evaluation, criteria table, Bonus Table | `test_readme.py` 22 OK, images OK; one false Bonus row (see warnings) | verified with a warning |
| Try the online demo | URL and read-only login work | Live GET requests today | verified |
| Score it | App on Open Exchange and in the contest | Not published, not submitted | failed (not due until 12-18) |

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | SC1: clean clone works in at most 3 commands, no API key, no CSVs in the repo; same package runs as a local demo | VERIFIED | README Install shows the three commands. `git ls-files '*.csv'` lists only the two project files. Runs on `afe55e1` and `15925b8` ended `BOOTSTRAP-OK`; 07-05 fresh project ended `BOOTSTRAP-OK` on code identical to HEAD (no non-planning, non-docs change since `31ce828`; `docs/openapi.json` unchanged). Today's clone: 402 tests OK (1 data-dependent skip), `FETCH-DATASET-OK files=17`, `docker compose config -q` OK, pinned IPM installer URL still serves the pinned size and sha256 |
| 2 | SC2: about 10 humidity scenarios recorded before running, matched by independent SQL; both evaluations in the README | VERIFIED | Re-run today at HEAD: `RUN-EVAL-OK scenarios=10 hours=37`. Key committed alone (`41cc2f7`) before the runner (`fd1cb9c`) and unchanged. README publishes 10/10 and lot 13/13; `CHECK-LOTS-OK cases=13` today |
| 3 | SC3: README order, identical TL;DR, demo script, criteria table, Bonus Table, synthetic data and Open-Meteo notes | VERIFIED | `test_readme.py` 22 OK (order, TL;DR identity, data names and nature, local demo command, IPM path). Demo-script figures for PROD002 (70 held in 7 lots, 4 STORAGE and 3 DOCK, 35 if cleared, 10 orders) match the live demo. See WR-01 |
| 4 | SC4: published on Open Exchange and submitted by 12-18, video by 12-19 | FAILED | 06-16 partial; no links exist. Not due yet |
| 5 | SC5: online demo on an own domain, read-only user, URL and credentials in README, sized from `docker stats`, not blocking the rest | VERIFIED | Today: page, `/data`, `lots/next`, `packable` 200; anonymous 401; `/csp/sys`, `/api/atelier/`, `/api/SC/scbi/` 404; 1972 and 52773 closed; Let's Encrypt certificate (expires 2027-03-09); live `meta`, `board`, `cards` equal `data/briefing-expected.json`; page byte-equal to `web/index.html`. Sizing in 06-NOTES.md |
| 6 | SC6: IPM install, verified | VERIFIED | `CHECK-IPM-OK module=basket-risk-board version=1.0.0 checks=14` today on the dev instance; `zpm load` from the clean clone succeeded in the bootstrap rerun. Not published to the registry (stated in README) |
| 7 | Pinned, checksummed dataset; 17 tables, 30938 rows; complete tables skipped, partial ones refused | VERIFIED | `@@DATASET-OK tables=17 loaded=0 skipped=17 rows=30938` today; `DatasetTest` passed today (orchestrator run of all 27 classes); no delete statement in `Setup/Dataset.cls` |
| 8 | D-18 briefing polish (AC-1 to AC-22) without changing words or figures | VERIFIED | `LAYOUT-CHECK-OK criteria=20 states=9` today; `test_briefing_polish.py` in the 402; `CHECK-BRIEFING-OK`; author approved AC-22 (deferred-items.md) |
| 9 | Evidence images exist, clean, from the polished page; Workbench step pinned | VERIFIED | `IMAGES-OK checked=5`; all five viewed: no password, token or personal name. Power BI "Filtrar (0)" is an exception to D-19 accepted by the author and disclosed in README |
| 10 | Bootstrap rerun resumes without duplicating or restarting; a second run is refused | VERIFIED | Today: rerun from the fresh clone on the dev instance ended `BOOTSTRAP-OK` in 19 s (`skipped=17`, `zone-data kept`, `replay kept`); with the lock held and a stand-in `docker`, output `BOOTSTRAP-LOCKED`, exit 2 |
| 11 | Demo mode: allow-list proxy, wrong password never reaches IRIS, account only reads | VERIFIED | Caddyfile allow-list read and probed live; `DemoUserTest` passed today; `CHECK-DEMO-OK checks=46 ca=system` recorded at deploy and `checks=52` locally in 07-05 (write methods and wrong password not re-sent to the public server) |
| 12 | Demo survives a restart of the SCO container | PRESENT_BEHAVIOR_UNVERIFIED | See `behavior_unverified_items` |
| 13 | Deploy script: approval gate, preflight, rerun keeps secrets, mount check, trust per mode | VERIFIED | `test_deploy_demo.py` with fake ssh, part of the 402 tests; the live deploy records in 06-NOTES.md |
| 14 | Publication findings decided before publication | FAILED (partial) | Scan red at HEAD with 14 findings; no credential among those reviewed (06-REVIEW WR-02) |

**Score:** 11/14 truths verified (1 present, behavior-unverified; 2 failed)

No gap is covered by a later phase (Phase 7 is the Community Idea), so nothing is deferred.

### Required Artifacts and Key Links

`verify.artifacts`: all declared artifacts of the 16 plans exist and pass.
`verify.key-links`: three links not matched.

| Link | Tool result | Manual finding |
|---|---|---|
| `bootstrap.sh` to `check_humidity.sh` (06-06) | pattern not found | WIRED: the value is passed through `BOARD_UNTIL=2026-11-26T17:00` |
| `deploy_demo.sh` to `demo_up.sh` (06-12, `port443=demo`) | pattern not found | WIRED: it is a runtime output, recorded in Deploy 1 and Deploy 2 |
| `README.md` to `docs/openexchange.md` (06-16) | pattern not found | NOT WIRED yet: the Open Exchange link waits for publication (truth 4) |

### Data-Flow Trace (Level 4)

| Artifact | Source | Produces real data | Status |
|---|---|---|---|
| Public briefing page | `/basketrisk/data` from the deployed IRIS instance | yes, equal to the independent key | FLOWING |
| Public Lot API | loaded `SC_Data` tables and humidity issues | yes, live lots with zone issue levels | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result |
|---|---|---|
| Quick tests on a fresh clone | `python3 -I -m unittest discover -s scripts -p 'test_*.py'` | 402 OK, 1 skipped |
| Humidity evaluation | `SCO_CONTAINER=basket-risk-dev-sco-1 bash scripts/run_eval.sh` | 37/37 pass |
| Board, lots, briefing, package | `check_humidity.sh`, `check_lots.sh`, `check_briefing.sh`, `check_ipm.sh` | all OK |
| Bootstrap rerun from the clone | `bash scripts/bootstrap.sh` | `BOOTSTRAP-OK`, `CHECK-DOCS-OK checks=17` |
| README images | `check_images.py --require all` | `IMAGES-OK checked=5` |
| Publication scan | `scan_publish.sh` | FAIL, 14 findings |

Not re-run: a first data load on a new volume (it would have left a new instance behind), and a clone from GitHub.

### Probe Execution

No `probe-*.sh` scripts exist or are declared; not applicable.

### Requirements Coverage

The ten IDs of the PLAN frontmatter equal the ten IDs REQUIREMENTS.md maps to Phase 6. No orphans.

| Requirement | Source plans | Status here | REQUIREMENTS.md today | Note |
|---|---|---|---|---|
| EVAL-01 | 06-03, 06-11 | SATISFIED | Complete | |
| EVAL-03 | 06-11, 06-13 | SATISFIED | Complete | |
| PKG-01 | 06-01, 06-06, 06-09, 06-15 | SATISFIED | **Pending (stale)** | Clone from the GitHub address still to be tried once public |
| PKG-02 | 06-13 | SATISFIED | Complete | |
| PKG-03 | 06-05, 06-13 | SATISFIED | Complete | Online Demo row is false (WR-01) |
| PKG-04 | 06-13 | SATISFIED | Complete | |
| PKG-05 | 06-14, 06-16 | **BLOCKED** (author steps) | **Complete (wrong)** | |
| PKG-06 | 06-04, 06-09 | SATISFIED | Complete | |
| DEMO-01 | 06-02, 06-07, 06-08 | SATISFIED | Complete | |
| DEMO-02 | 06-08, 06-09, 06-10, 06-12, 06-15 | SATISFIED | **Pending (stale)** | Deployed and reachable |

### Prohibitions

- **Wired enforcement found:** loader never deletes (`DatasetTest`), polish changes no words (`test_briefing_polish`), answer key and thresholds unchanged (`test_eval_oracle`, `run_eval.sh` refusal, one key commit), package never rewrites a differing web app (`BriefingApiTest`, `LotApiTest`), no secret or server address committed (`scan_publish.sh`, `test_deploy_demo`), demo account never gets `%All` (`DemoUserTest`), tests reach no VPS (`DEPLOY_SSH`), clean path needs no `dataset/` (today's clone).
- **unverified-prohibition, human review recommended (test-tier without an automated regression test):**
  - IPM install never enables a host: code does it (`Setup/Production.cls` line 89, `Enabled=0`), but neither a test nor `check_ipm.sh` asserts the disabled state.
  - Rerun never restarts a running replay: observed today (`replay kept`), no test.
  - `InvalidLoginLimit` unchanged: no reference in `src/`, `scripts/`, compose or `deploy/`.
  - `check_demo.sh` never sends another password to IRIS: by code reading only.
  - Clean-clone run never reads the author's durable directory; runner never feeds the demo hosts; history not rewritten: by code or record only.
- **Judgment-tier:** the approvals for stopping the author's containers and for each VPS connection are recorded verbatim in 06-NOTES.md (06-09, 06-12, 06-15). Nothing was published by Claude. "No threshold restated differently from the code": non-authoritative LLM verdict is consistent (50, 60, 2 and 2 in `docs/guide.md`, `docs/evaluation.md` and `Humidity/Process.cls`).

### Anti-Patterns Found

No `TBD`, `FIXME`, `XXX`, `TODO` or `HACK` marker in files changed since the phase started. The two conditional test skips are data guards and are not the only proof of any requirement.

| File | Finding | Severity | Impact |
|---|---|---|---|
| `README.md` Bonus Table | WR-01: "Online Demo, Not claimed, Not deployed" while the same file gives the live URL | Warning, fix before submission | A judge reads false evidence; 2 points not claimed. The claim is the author's decision; `scripts/test_readme.py` line 303 changes with it |
| `docs/submission-checklist.md` | "Deployed commit differs from the submitted tree only by README, Open Exchange and notes edits" | Warning | False since Phase 7 (app code, module and scripts changed) |
| Public demo | Runs `15925b8`; `/api/SC/basketrisk/v1/docs` answers 404 | Warning | The claimed Community Idea feature cannot be tried online; Humidity and Issue code online is older than the submitted tree (figures still match) |
| `scripts/demo_up.sh` | WR-03: a failed account proof exits and leaves the proxy running | Warning | Confirmed by reading lines 270 to 325 |
| `compose.yaml` | WR-04: ports 1972 and 52773 on all interfaces with the default password | Warning | Disclosed in README; keep or change deliberately |
| `scripts/bootstrap.sh`, `Setup/Dataset.cls` | WR-05: reset hint `docker compose down -v` during a demo run targets the installed instance | Warning | Possible data loss for the user following the hint |
| Review IN-01 to IN-03 | See 06-REVIEW.md | Info | All eight review findings are still `open` in 06-REVIEW-DISPOSITION.md |

### Test Quality Audit

| Test | Requirement | Provenance | Assertion level | Verdict |
|---|---|---|---|---|
| `run_eval.sh` with `humidity-scenarios.json` | EVAL-01, EVAL-03 | independent Python rule, key committed first, inputs approved by the author | behavioral | OK |
| `test_readme.py` | PKG-02, PKG-03, PKG-04 | README text | value, with tests that show each checker can fail | OK for structure; it does not check that "Not claimed" reasons are true |
| `test_fetch_dataset.py`, `DatasetTest` | PKG-01 | pinned checksums | value and behavioral | OK |
| `test_deploy_demo.py`, `DemoUserTest` | DEMO-01, DEMO-02 | fake ssh; instance queries | behavioral | OK |

Disabled tests on requirements: 0. Circular patterns: 0.

### Human Verification Required

1. **Publication (truth 4).** Repo public by 12-16, Open Exchange, application by 12-18, video by 12-19; then 06-16 Task 3. Expected: links resolve and the TL;DR stays identical.
2. **Clone from GitHub after it is public.** Run the three README commands from the public URL, ideally on a machine without the images. Expected: `BOOTSTRAP-OK`. Why human: the repo is private and the first image download was never measured.
3. **Publication scan and images (truth 14).** Decide the 14 findings and open every tracked image.
4. **Online Demo bonus and redeploy.** Decide the Bonus Table row, and whether to redeploy so the demo serves `/docs` and the submitted code (VPS connections need approval, D-11).
5. **Demo restart (truth 12).** See `behavior_unverified_items`.
6. **Harvested from 06-02 (AC-22).** At desktop size and phone width with one row open, say whether the briefing reads well. Already recorded as approved on 2026-12-08.
7. **Harvested from 06-12.** Open https://sco.azizcotrim.tech on a phone, log in with the published credentials. Expected: the four KPI cards with the README figures. No recorded answer was found.
8. **Unverified prohibitions** listed above: review or accept.

### Gaps Summary

Two gaps, both closed without a new build: the author's publication steps (not overdue) and the publication scan, which must be green before the repo goes public on 12-16. Recommended before that date: fix the Online Demo row (WR-01), correct PKG-01, PKG-05 and DEMO-02 in REQUIREMENTS.md, and triage the review warnings.

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts (33/33, none missing).

### Verifier actions on the environment

Only the disposable instance `basket-risk-dev` was written to (one evaluation run that cleaned up after itself, one bootstrap rerun from a clone in the session scratchpad). The author's instance was not touched. The public demo received GET and HEAD requests and two TCP probes. No container or volume was removed. No source file was changed.

---

_Verified: 2026-12-14T19:24:32Z_
_Verifier: Claude (gsd-verifier)_
