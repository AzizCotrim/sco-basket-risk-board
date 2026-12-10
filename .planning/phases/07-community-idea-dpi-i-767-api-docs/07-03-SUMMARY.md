---
phase: 07-community-idea-dpi-i-767-api-docs
plan: 03
subsystem: api-docs
tags: [objectscript, setup, webapp, upgrade, swagger-ui, idempotent]

requires:
  - phase: 07-community-idea-dpi-i-767-api-docs
    provides: BasketRisk.Docs.REST, BasketRiskFront.Lots, vendored Swagger UI files, docs/openapi.json, GO-NOGO go and DOCS-STORAGE SC (plans 07-01, 07-02)
  - phase: 05-monday-briefing
    provides: BasketRisk.Setup.Briefing.EnsureFrontMapping, FrontDirectory, FrontDatabaseDirectory and the setup_briefing.sh pattern
provides:
  - scripts/setup_lots.sh, the rerunnable Lot API setup (stages front class, docs sources, vendored files and spec)
  - WebApp.Ensure(name,.upgraded) with the one D-15 exception, WebApp.Install(.upgraded) with the @@WEBAPP-UPGRADED marker
  - WebApp.InstallDocs, InstallFiles, EnsureDocsMapping (inactive while DOCSDATABASE is empty)
  - the author's instance upgraded: DispatchClass BasketRiskFront.Lots, /docs behind the same login
affects: [07-04, 07-05, 07-06]

plan_head_before: fa99f56910391e4a7cff15b770967a066ca9d13b
plan_head_after: fa837b36fe5f2a319a43546f21d043b9978d413c

actuals:
  # chars/4 over the added lines of src/ and scripts/ in fa99f56..fa837b3 (this SUMMARY and 07-NOTES.md not counted)
  tokens: 4300
  tasks: 2
  # MEASURED: git rev-list --count fa99f56..fa837b3 (two code commits; the docs commit with this SUMMARY comes after)
  commits: 2

tech-stack:
  added: []
  patterns:
    - "Exact-state upgrade: one property of an existing web application is rewritten only from one named old value and only when every other compared property matches"
    - "Setup script modelled on setup_briefing.sh: host lock, fresh staging directory, marker parsing with here-strings"

key-files:
  created:
    - scripts/setup_lots.sh
  modified:
    - src/BasketRisk/Setup/WebApp.cls
    - src/BasketRisk/Test/LotApiTest.cls
    - .planning/phases/07-community-idea-dpi-i-767-api-docs/07-NOTES.md

key-decisions:
  - "scripts/compile.sh stays unchanged: DOCS-STORAGE is SC, so BasketRisk/Docs is compiled with the rest of src/ and DOCSDATABASE is empty (EnsureDocsMapping does nothing)"
  - "For storage SC, InstallDocs checks that BasketRisk.Docs.REST is stored in the same database directory as BasketRisk.Setup.WebApp, i.e. not mapped elsewhere"

requirements-completed: [BON-01]

coverage:
  - id: D1
    description: "compile.sh then setup_lots.sh upgrades the Lot API web application of the author's instance to DispatchClass BasketRiskFront.Lots with no manual step, and a rerun changes nothing"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "bash scripts/setup_lots.sh: SETUP-LOTS-OK docs=SC front=1 files=6 webapp=1 upgraded=1, rerun upgraded=0; Security.Applications reads class=BasketRiskFront.Lots auth=32 roles=SC_SC_API_RO:SC_SC_Dictionary_Select"
        status: pass
    human_judgment: false
  - id: D2
    description: "The D-15 rule: upgrade only from the exact value BasketRisk.API.Lots with every other property equal; any other difference is an error and nothing is rewritten"
    requirement: BON-01
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/LotApiTest.cls#TestWebAppUpgrade (run_tests.sh LotApiTest LotServiceTest BriefingApiTest: All PASSED; mutation that rewrites MatchRoles makes it fail on the dev instance)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Anonymous GET of lots/next and docs answers 401 with a Basic challenge, a signed GET of docs answers 200, on the author's instance"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "curl against http://localhost:52773/api/SC/basketrisk/v1: both anonymous paths carry www-authenticate: basic; signed docs 200"
        status: pass
    human_judgment: false
  - id: D4
    description: "Lot API answers and the briefing are unchanged"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "scripts/check_lots.sh: CHECK-LOTS-OK cases=13; scripts/check_briefing.sh: CHECK-BRIEFING-OK after setup_briefing.sh refreshed the stale installed page"
        status: pass
    human_judgment: false
  - id: D5
    description: "The front class shape (DocsSpecFile, Next, Packable, no property, IRISLOCALDATA storage) is pinned"
    requirement: BON-01
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/LotApiTest.cls#TestLotsFrontPackage (All PASSED)"
        status: pass
    human_judgment: false
  - id: D6
    description: "Date guard D-13 and commit trail in 07-NOTES.md"
    requirement: BON-01
    verification:
      - kind: other
        ref: "07-NOTES.md: D13-GREEN 07-03 with et=2026-12-10; CODE-COMMITS 07-03 equals the removal list for scope (07-03) (COMMITS-MATCH)"
        status: pass
    human_judgment: false

duration: 5min
completed: 2026-12-10
status: complete
---

# Phase 7 Plan 03: Rerunnable Lot API setup and the D-15 upgrade Summary

**`scripts/setup_lots.sh` installs the front class, the vendored Swagger UI files and the spec, and `WebApp.Ensure` upgrades the author's Lot API application from `BasketRisk.API.Lots` to `BasketRiskFront.Lots` under an exact-state rule, so `/docs` and the browser password dialog work with no manual step.**

## Performance

- **Duration:** about 5 min by the clock, 2026-12-10 06:17 to 06:21 (Brasilia time, UTC-3)
- **Tasks:** 2 (Task 1 tracer, Task 2 auto)
- **Files modified:** 4 (3 in `src/` and `scripts/`, plus 07-NOTES.md)

## Accomplishments

- `WebApp.Ensure(name,.upgraded)`: an existing application is compared on NameSpace, DispatchClass, AutheEnabled, Enabled and MatchRoles. A difference other than DispatchClass is the error naming that property, as before. When only DispatchClass differs and the stored value is exactly `BasketRisk.API.Lots`, only DispatchClass is rewritten and `upgraded=1`. Any other stored DispatchClass is an error. `Install(.upgraded)` prints `@@WEBAPP-UPGRADED ...` before `@@WEBAPP-OK`.
- `InstallDocs` checks the documentation classes (compiled, and not mapped away from the other BasketRisk packages), maps and compiles the front class the way `InstallFront` does, and `InstallFiles` copies the five vendored files and the spec (6 files), comparing sizes. `EnsureDocsMapping` is in place but inactive (`DOCSDATABASE` is empty).
- `scripts/setup_lots.sh` takes the host lock `/tmp/basketrisk-iris.lock`, stages `/tmp/basketrisk-lots/` fresh, runs the two setup calls and prints the result line.
- The author's instance was upgraded and a rerun reported `upgraded=0`.

## Check results (author's instance `sco-ce-setup-sco-1`)

```
@@LOTAPI-DOCS-OK storage=SC files=6
@@WEBAPP-UPGRADED /api/SC/basketrisk/v1 DispatchClass BasketRisk.API.Lots to BasketRiskFront.Lots
@@WEBAPP-OK /api/SC/basketrisk/v1
SETUP-LOTS-OK docs=SC front=1 files=6 webapp=1 upgraded=1        (first run, after bash scripts/compile.sh)
SETUP-LOTS-OK docs=SC front=1 files=6 webapp=1 upgraded=0        (second run)
@@API class=BasketRiskFront.Lots auth=32 roles=SC_SC_API_RO:SC_SC_Dictionary_Select
anonymous lots/next and docs: www-authenticate: basic on both; signed docs: 200
run_tests.sh LotApiTest LotServiceTest BriefingApiTest: All PASSED
CHECK-LOTS-OK cases=13
CHECK-BRIEFING-OK sections=meta,board,cards,suppliers,baskets[].basket,... checks=oracle,service,rest,kpi,sql,auth,page,openapi,bi
```

`check_briefing.sh` first printed `CHECK-BRIEFING-FAIL diffs=1` (`DIFF page bytes web/index.html (71794 bytes): install the page again 70043 other bytes`), the stale installed page the plan flagged. `bash scripts/setup_briefing.sh` printed `SETUP-BRIEFING-OK role=1 front=1 webapp=1 page=71794 kpi=1 cube=1777 views=4` and the recheck passed.

The mutation check ran on the dev instance only (`basket-risk-dev-sco-1`): a temporary edit of `Ensure` that also rewrote MatchRoles made `TestWebAppUpgrade` fail on five assertions. The edit was discarded with `git checkout -- src/BasketRisk/Setup/WebApp.cls` and never committed; dev was recompiled from the real tree and the test passed again.

## Date guard (D-13)

`D13-GREEN 07-03: 2026-12-10T06:20:13-03:00 et=2026-12-10` is in `## D-13 date trail` of 07-NOTES.md (ET date on or before 2026-12-11). `CODE-COMMITS 07-03` is the removal-list result for scope `(07-03)`.

## Task Commits

1. **Task 1: tracer, setup_lots.sh and the D-15 upgrade** - `3504de4e9a6e36bcd8c80248486398c26f025448` (feat)
2. **Task 2: upgrade and front package tests** - `fa837b36fe5f2a319a43546f21d043b9978d413c` (test)

## Deviations from Plan

None in the code: the plan was executed as written, with two environment notes.

- **Dev instance state from the spike.** The first rehearsal of `setup_lots.sh` on the dev instance failed with `-13` copying the Swagger files, because `/durable/iris/basketrisk-docs` there had been created as root by the manual install of plan 07-02. On a fresh instance the setup creates the directory as `irisowner`. I removed that directory on the dev instance only (step 6 of the removal procedure; it holds copies of tracked files) and reran: `SETUP-LOTS-OK ... upgraded=0` twice. The author's instance has no such directory (its data directory is `/external/dur/`) and was not affected.
- **Stale briefing page.** `check_briefing.sh` reported `DIFF page bytes` before the setup rerun, as the plan's flagged assumption said; `setup_briefing.sh` fixed it (a documented step, not a regression).

## Known Stubs

None.

## Threat Flags

None. The new surface is the one of the threat model (T-07-11 mitigated by `TestWebAppUpgrade`, T-07-SC by size comparison after copy; the sha256 check of the served files is plan 07-04).

## Open points for later plans

- A10 (no Content-Security-Policy error in the browser Console of the docs page) stays open for plan 07-06, as recorded in 07-NOTES.md.
- Concurrency assumption of the plan stands: the Lot API answers 404 or 500 on an old instance between `compile.sh` and the end of `setup_lots.sh`.

## Self-Check: PASSED

- `scripts/setup_lots.sh`, `src/BasketRisk/Setup/WebApp.cls`, `src/BasketRisk/Test/LotApiTest.cls`: present.
- Commits `3504de4` and `fa837b3` are ancestors of HEAD.
- Acceptance criteria of both tasks re-run: all pass (grep counts, `bash -n`, `compile.sh` unchanged against 0870a3a, test method counts).
