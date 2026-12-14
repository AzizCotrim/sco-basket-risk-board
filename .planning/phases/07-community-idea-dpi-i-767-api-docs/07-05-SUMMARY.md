---
phase: 07-community-idea-dpi-i-767-api-docs
plan: 05
subsystem: packaging
tags: [ipm, objectscript, bash, bootstrap, demo, swagger-ui]

requires:
  - phase: 07-community-idea-dpi-i-767-api-docs
    provides: BasketRisk.Docs.REST and Builder, BasketRiskFront.Lots, WebApp.InstallDocs, check_docs.sh (plans 07-02 to 07-04)
provides:
  - step apidocs in BasketRisk.Setup.Install.App (before apiapp); apiapp state upgraded
  - module.xml with the BasketRisk.Docs.PKG resource and the FileCopy of docs/openapi.json
  - check_ipm.sh checks of BasketRiskFront.Lots, the docs classes and /docs
  - bootstrap.sh runs check_docs.sh and shows @@WEBAPP-UPGRADED; no setup_lots.sh call any more
  - check_demo.sh covers /docs behind the proxy (52 checks)
  - PHASE7-GREEN in 06-NOTES.md, D13-GREEN 07-05 and CODE-COMMITS 07-05 in 07-NOTES.md
affects: [07-06, 06-12, 06-15]

plan_head_before: cc86e5c2a4d980cdcc92f1e6861df5410b0cc6d5
plan_head_after: 31ce8284b28cf70b7915eadc58e85354cf9bef23

actuals:
  # chars/4 over the added lines of src/, scripts/ and module.xml (this SUMMARY and the notes not counted)
  tokens: 1650
  tasks: 3
  # MEASURED: git rev-list --count cc86e5c..31ce828 (three code commits; d6650b6, a phase-3 docs commit made by someone else on the branch during the run, is after 31ce828)
  commits: 3

status: complete
duration: 19 min
completed: 2026-12-14

key-files:
  modified:
    - src/BasketRisk/Setup/Install.cls
    - module.xml
    - scripts/install_app.sh
    - scripts/check_ipm.sh
    - scripts/bootstrap.sh
    - scripts/check_demo.sh
    - .planning/phases/07-community-idea-dpi-i-767-api-docs/07-NOTES.md
    - .planning/phases/06-packaging-and-demo/06-NOTES.md

key-decisions:
  - "FileCopy of a single file needs a file path as target (spec/openapi.json); a directory target ending in / fails with 'File not copied: -2' (A9)"
  - "bootstrap.sh no longer calls setup_lots.sh: the IPM module installs the docs, so the bootstrap proves the IPM path alone"

requirements-completed: [BON-01]

coverage:
  - id: P1
    description: "An IPM install carries /docs: step apidocs, docs classes, front class, vendored files, spec"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "build/phase7/install-app-dev.log (INSTALL-APP-OK, @@INSTALL-APP-OK steps=...,apidocs,apiapp,production) and check-ipm-dev.log (CHECK-IPM-OK checks=14)"
        status: pass
    human_judgment: false
  - id: P2
    description: "A throwaway class that only extends BasketRisk.Docs.REST gets page, skeleton spec and byte-exact bundle"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "build/phase7/generic-probe.log: page 200 text/html, spec SKELETON-OK, bundle SHA-OK"
        status: pass
    human_judgment: false
  - id: P3
    description: "A fresh compose project gets a checked /docs from one bootstrap.sh run"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "build/phase7/p7-bootstrap.log: CHECK-DOCS-OK, BOOTSTRAP-OK elapsed=407s"
        status: pass
    human_judgment: false
  - id: P4
    description: "Old demo volumes are upgraded through IPM by demo_up.sh --local; the proxy serves /docs with the published login only"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "build/phase7/demo-up.log (@@WEBAPP-UPGRADED, CHECK-DEMO-OK checks=52, DEMO-UP-OK) and a second check_demo.sh run (52 checks pass)"
        status: pass
    human_judgment: false
---

# Phase 7 Plan 05: IPM, bootstrap and demo carry /docs Summary

**One IPM load now installs the Lot API docs (step `apidocs` before `apiapp`), and a fresh bootstrap and an upgrade over old demo volumes both end with a checked `/docs`, with no manual step.**

## Tasks

| Task | Name | Commit |
|------|------|--------|
| 1 (tracer) | IPM module installs /docs; generic probe on dev | 71fc1ca |
| 2 | Bootstrap runs check_docs.sh; fresh install on basket-risk-p7 | 8e28449 |
| 3 | check_demo.sh covers /docs; demo upgrade; D-13 trail | 31ce828 |

## Evidence

Generic probe (dev, `build/phase7/generic-probe.log`):

```
PROBE page 200 text/html
PROBE spec SKELETON-OK
PROBE bundle SHA-OK
PROBE anonymous 401 challenge=no
```

`GENERIC-PROBE-CHALLENGE: no`: a class stored in SC gets 401 with no Basic challenge (finding for the guide, 07-06). The probe application and class were deleted (cleanup gate printed 2); nothing is under `src/` or in git.

Fresh install (`basket-risk-p7`, one run, project removed with `down -v`, 0 volumes left):

```
CHECK-DOCS-OK base=http://localhost:52779/api/SC/basketrisk/v1 checks=17
BOOTSTRAP-OK steps=ready,passwords,production,dataset-fetch,ipm,app,dataset,weather,zone-data,replay,board,checks elapsed=407s
```

Upgrade over the old local demo volumes (`demo_up.sh --local`, one run):

```
@@WEBAPP-UPGRADED /api/SC/basketrisk/v1 DispatchClass BasketRisk.API.Lots to BasketRiskFront.Lots
CHECK-DEMO-OK base=http://localhost:8080 checks=52 ca=none
DEMO-UP-OK address=http://localhost:8080 user=sam
```

check_demo.sh went from 42 to 52 checks: `docs`, `docs-spec`, `docs-bundle` 200; `docs-anonymous` and `docs-wrong-password` 401; POST, PUT, DELETE, PATCH, OPTIONS on /docs answer 404. `deploy/Caddyfile` is unchanged. `test_deploy_demo.py`: 43 tests OK. The demo and dev stacks were stopped afterwards, volumes kept.

D-13: `D13-GREEN 07-05` recorded with ET date 2026-12-14 (inside the extended deadline). `PHASE7-GREEN` is 31ce8284b28cf70b7915eadc58e85354cf9bef23 and contains every Phase 7 code commit of 07-01 to 07-05 (gate GREEN-OK).

## Deviations from Plan

**1. [Rule 3 - Blocker] FileCopy of docs/openapi.json with a directory target failed (assumption A9)**
- **Found during:** Task 1, first `install_app.sh` on dev (`ERROR! File not copied: -2`)
- **Fix:** read `%IPM.ResourceProcessor.FileCopy.NormalizeNames`: a file source takes a file path as target. The entry is now `InstallDirectory="${dataDir}basketrisk-module/spec/openapi.json"`, so the file still lands where `WebApp.InstallFiles` reads it. No directory copy needed; `Name="docs/openapi.json"` is kept.
- **Files modified:** module.xml
- **Commit:** 71fc1ca

**2. [Rule 1 - Consistency] bootstrap.sh no longer calls setup_lots.sh**
- **Found during:** Task 2
- **Issue:** the call was a stopgap (quick task 261211-8bs, audit finding B1) because the IPM module did not install /docs. With step `apidocs` it is redundant, its comment would be wrong, and it would hide whether IPM alone is enough.
- **Fix:** removed it; `step_app` prints the `@@WEBAPP-UPGRADED` line of the IPM output. The inline curl of `/docs` in `step_checks` is replaced by `check_docs.sh` (17 checks). `setup_lots.sh` itself stays for the author's instance.
- **Files modified:** scripts/bootstrap.sh
- **Commit:** 8e28449

**Total deviations:** 2 auto-fixed. **Impact:** none on scope; both keep the plan's outcome.

## Notes for the author

- Another commit, d6650b6 (`docs(phase-3): re-verify ...`), landed on this branch during the run, not from this plan. It is `.planning` only and does not affect PHASE7-GREEN.
- `.planning/research/` is still untracked and untouched.
- The 06-15 redeploy: use a ref at or after PHASE7-GREEN (see 06-NOTES.md). Rehearsing a ref at or before PHASE7-BASE now needs `docker compose -p basket-risk-demo down -v` first.
- No public server action was needed or taken.

## Known Stubs

None.

## Threat Flags

None. The only new surface is `/docs` on the existing Lot API rule, covered by T-07-20 and checked by `docs-anonymous` and `docs-wrong-password`.

## Self-Check: PASSED

Commits 71fc1ca, 8e28449, 31ce828 are ancestors of HEAD; module.xml, Install.cls, install_app.sh, check_ipm.sh, bootstrap.sh and check_demo.sh exist and pass `bash -n`; the plan's acceptance and verify gates printed their expected values.
