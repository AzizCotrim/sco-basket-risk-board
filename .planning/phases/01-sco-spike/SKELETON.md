# Walking Skeleton — Basket Risk Board

**Phase:** 1 (SCO Spike)
**Generated:** 2026-11-30

> Adapted from the standard skeleton template. Phase 1 is a spike: there is no app, no route of our own,
> no UI of our own and no deployment yet, and no code is committed before 2026-12-07 (D-09). The
> skeleton is therefore the thinnest end-to-end slice through the stack that every later phase builds on:
> **ObjectScript call → SCO issue created → visible through SCO's issue REST API and the Workbench Issue
> Management read model → deleted again.** Template sections that do not apply are marked as such below,
> with the reason.

## Capability Proven End-to-End

From an ObjectScript script fed to `iris session` in namespace `SC`, the developer creates one SCO issue
through `SC.Core.API.Data.IssueApiImpl.CreateIssue`, sees it through `GET /api/SC/scdata/v1/issues/{uid}`
(SCO) and `GET http://localhost:3000/api/issues/{uid}` (the Workbench backend route that feeds the Issue
Management page), and deletes it through `DeleteIssue`, leaving `SC_Data.Issue` with 0 rows whose `uid`
starts with `BasketRisk-spike-`.

Proven by: plan 01-01, Task 1 (`bash build/spike/issue-tracer.sh` prints `TRACER-OK`).

## Architectural Decisions

Only decisions already made by the author (CLAUDE.md, `docs/contest-brief.md`, `01-CONTEXT.md`) or facts
verified in the running container (`01-RESEARCH.md`) are recorded here. Nothing in this table is a new
decision.

| Decision | Choice | Rationale | Source |
|---|---|---|---|
| Runtime | IRIS 2026.1 (Build 234U) inside the mandatory image `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`, container `sco-ce-setup-sco-1`, namespace `SC` | Contest requirement; never changed | CLAUDE.md |
| Language | ObjectScript for everything except the zone RH index (Embedded Python, Phase 2). Phase 1 only proves Embedded Python runs | Author's MVP scope | CLAUDE.md, brief, D-10 |
| Issue API | `SC.Core.API.Data.IssueApiImpl` (CreateIssue, UpdateIssue, SyncIssue, DeleteIssue, GetIssueById, GetIssues) and `SC.Core.API.KPI.IssueApiImpl.CloseIssue`. Direct `SC.Data.Issue` writes only as a recorded fallback | Official path keeps SCO side effects (cube, UI) | D-01, RESEARCH "Issue API: what is actually there" |
| Calling convention from a terminal | Stub `%request` and `%response` before each call; read both the returned object and `%response.Status` | The API classes extend `%REST.Impl`; errors come back as objects, not exceptions | RESEARCH Pattern 1 (verified) |
| Observation surface | SCO REST `/api/SC/scdata/v1/issues`, SQL on `SC_Data.Issue`, Workbench `/api/issues` | `/csp/sc` returns 404 in the Community Edition | RESEARCH Architectural Responsibility Map |
| Spike marker | `source = BasketRisk-spike` plus the `uid` prefix `BasketRisk-spike-`; `processName` is never set | Planner's discretion under D-02; `processName` may trigger an analysis run | D-02, RESEARCH anti-patterns |
| Data access | `SC_Data.*` through `%SQL.Statement` with `?` parameters | Parameterized SQL only | CLAUDE.md conventions |
| Dataset load | `scripts/remap_dataset.py dataset build/sco-data/basketrisk`, loaded by the Workbench sample-data loader reading `build/sco-data` through `build/workbench.override.yml`; never through files inside `sco-workbench/` | Repo-owned output, clone never edited | D-08, RESEARCH "Loading from a repo-owned directory" (exercised by plan 01-05) |
| Directory layout | Production code later in `src/` (package `BasketRisk`, path mirrors package, `.Service` / `.Process` / `.Operation`). Phase 1 creates nothing in `src/`: spike scripts live in gitignored `build/spike/`, findings in `.planning/phases/01-sco-spike/SPK-*.md` | No code commits before 2026-12-07 | CLAUDE.md, D-09 |
| Auth | Local development uses the documented `superuser` account. The demo's read-only user is Phase 6 (DEMO-01) | Local-only tooling in Phase 1 | CLAUDE.md, ROADMAP Phase 6 |

**Not decided here (the author's, carried forward):** mapping humidity alert / critical to `severity` or
`urgency`, the field that identifies a zone, the "time below the limit" that closes an issue (Phase 2
discuss, brief decision 4, ISS-04); how the lots → baskets → orders list is stored given the field limits
(Phase 3); the clean-clone bootstrap (Phase 6, pending the community answer).

## Stack Touched in Phase 1 (adapted)

| Template layer | Applies in Phase 1? | How Phase 1 proves it |
|---|---|---|
| Project scaffold (framework, build, lint, test runner) | No: no app framework, build or lint exists or is created before 2026-12-07 (D-09) | The spike runner `build/spike/run-cos.sh` (gitignored) is the test runner: it fails on IRIS runtime errors and on missing sentinels (plan 01-01, Task 1) |
| Routing | No: no route of our own | The routes exercised are SCO's (`/api/SC/scdata/v1/issues`) and the Workbench's (`/api/issues`) |
| Database: one real write and one real read | Yes | Issue create and delete through the SCO API (01-01 Task 1); parameterized reads of `SC_Data.ProductInventory` and `SC_Data.BOM` (01-03 Task 1) |
| UI: one interactive element wired to the API | No UI of our own | The visible end is the Workbench Issue Management read model `GET /api/issues/{uid}` (01-01 Task 1); the page itself is looked at in the end-of-phase human check (01-02 Task 3) |
| Deployment / local full-stack run | No deployment | Documented local run command: `bash build/spike/issue-tracer.sh` against the running `sco-ce-setup-sco-1`, `webgateway` and `sco-workbench-workbench-1` containers |

## Out of Scope (Deferred to Later Slices)

- Any `BasketRisk` class in `src/`, production hosts, the humidity pipeline (Phase 2).
- Severity / urgency mapping, zone identifier field, close timing (Phase 2 discuss).
- Compiling a `[Language = python]` class through `LoadDir` (Phase 2, first task).
- Zones dataset, sensor readings, lot → zone link, the lots → baskets → orders impact list (Phase 3).
- Lot API, the `packable` rule, counting expired and near-expiry lots (Phase 4).
- Monday briefing page, Issue cube use, SCO KPI (Phase 5).
- Clean-clone bootstrap, demo mode, online demo (Phase 6).

## Subsequent Slice Plan

Phase 1 expansion slices on top of the tracer:

- 01-01 Task 2: full issue lifecycle (update, sync, close by two routes, update and reopen after close, delete, Issue cube).
- 01-02: field acceptance, severity and urgency as the Workbench shows them, payload size and format (D-03), the 21-column field table (D-04), final cleanup to 0 rows.
- 01-03: lots and BOM read from ObjectScript with counts against the CSVs, D-11 integrity report, Embedded Python probe (D-10).
- 01-04: dataset verifier (CSV vs remapped vs live schema vs live counts), drops list, `HEADER_MAP` fix loop.
- 01-05: load from `build/sco-data` through the Workbench override, conditional wipe and reload (D-08), phase handoff and open questions.

Later phases, each one slice on top of this skeleton without changing its decisions:

- Phase 2: one SCO issue per warehouse zone from the humidity production in replay mode, severity rising in the same issue.
- Phase 3: zone dataset and the exposed lots → baskets → open orders list on each zone issue.
- Phase 4: `GET /lots/next` and `GET /baskets/{id}/packable` with the lot answer key.
- Phase 5: Monday briefing page with 4 KPIs pointing to affected baskets.
- Phase 6: clean-clone install, evaluation, README, submission, online demo.
