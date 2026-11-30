# Phase 1: SCO Spike - Research

**Researched:** 2026-11-30
**Domain:** SCO Community Edition 2026.1 (IRIS 2026.1 build 234U) - issue data API, SC_Data schema, Workbench sample-data loader, Embedded Python
**Confidence:** HIGH for everything read or probed in the container this session; MEDIUM/LOW (tagged `[ASSUMED]`) for the runtime behavior of the deployed issue API, whose method bodies are not readable.

All probes in this session were read-only (SELECTs, `%Dictionary` reads, Atelier `GET`, `GET /issues`). No issue, row or class was created, changed or deleted. Nothing was committed.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Issue lifecycle (SPK-01)**
- **D-01:** Use SCO's own API first for create / update / close. Candidates found in namespace `SC`: `SC.Core.Util.IssueUtil`, `SC.Core.API.KPI.IssueApiImpl`, `SC.Core.Util.KpiIssueUtil`, data class `SC.Data.Issue`. Fall back to writing `SC.Data.Issue` directly only if the official API does not cover an operation, and record that gap and why. Reason: issues created through the official path carry SCO side effects (Issue cube, UI), which the Monday briefing's "open issues" KPI depends on.
- **D-02:** Every spike issue carries a fixed marker (for example `processName` or `source` = `BasketRisk-spike`; planner picks the field after reading the class). The spike ends with `SC_Data.Issue` back at 0 rows (delete the test issues), so Phase 2 starts clean and the open-issues KPI does not begin polluted. If the official API cannot delete, leave them closed, filter by the marker, and record it.
- **D-03:** The test issue carries a realistic impact payload (lots → baskets → open orders, dozens of entries) in `issueData` / `description`, to learn the maximum size, accepted format and how the SCO UI shows it. This de-risks ISS-03 (Phase 3). Record the findings.
- **D-04:** Record all 21 columns of `SC_Data.Issue` in a table in the phase directory: who fills it (SCO or us), value used, accepted values (for example `status`, `severity` 1-5 where 1 is most critical, `urgency`) and what SCO does with it. The mapping of humidity alert / critical to `severity`, and which field identifies the zone, are NOT decided here. They belong to Phase 2's discuss (brief decision 4).

**Remap verification (SPK-03)**
- **D-05:** Verify, fix the map, then re-verify. Write a verifier that compares CSV headers, remapped headers and the real `SC_Data` columns (read from `%Dictionary` / `INFORMATION_SCHEMA` in the container), and fix `HEADER_MAP` in `scripts/remap_dataset.py` when the error is clear. This does not decide the bootstrap (that stays pending the author's community question).
- **D-06:** "No column lost" means: every CSV column either maps to a real `SC_Data` column or is in an explicit list of drops with a reason (for example `ImageUrl`, which holds `USD` in all 24 product rows, a likely column shift). Any header that is neither mapped nor listed makes the verifier fail. The drops list feeds the README's dataset-quality note.
- **D-07:** Depth of comparison: row count per table, column names, and per-column non-empty counts between CSV and table. This catches columns that loaded entirely empty or shifted. No row-by-row sampling.
- **D-08:** Local dev data may be wiped and reloaded if a corrected map requires it. The remap output goes to a repo-owned, gitignored directory (for example `build/sco-data/`; `build/` is already in `.gitignore`), never into `sco-workbench/` (CLAUDE.md rule: never edit it). How to load from there without editing the clone is for research to find; if there is no way, ask the author again.

**Working before 2026-12-07**
- **D-09:** The coding-before-12-07 question is still unanswered by the organizers. Work happens on disk and spike results go into notes under `.planning/phases/01-sco-spike/`. Scripts and code (the verifier, the `remap_dataset.py` fix, any ObjectScript) are NOT committed until 2026-12-07, or earlier if the organizers answer that it is allowed. Planning documents under `.planning/` can be committed as usual.

**Extra probes**
- **D-10:** Embedded Python: prove only that it runs. One minimal call inside the container (Python version, one stdlib import, a value returned to ObjectScript). No `BasketRisk.Humidity.Risk` and no stub class. If it fails, record the exact error and stop: the fallback (index in ObjectScript) is the author's decision before Phase 2.
- **D-11:** BOM ↔ inventory join: an integrity report by SQL only. How many BOM components have no `ProductInventory` row, how many baskets have no BOM rows, whether the IDs match (`PROD###` baskets, `PART###` components; `Parent Item Id` is empty in all 39 rows), and confirm 39 BOM rows = 8 baskets × 16 components. It reports facts only. The `packable` rule belongs to Phase 4.

### Claude's Discretion
- Which exact `SC.Data.Issue` field carries the spike marker (D-02), after reading the classes.
- Format of the verifier (ObjectScript, SQL or Python outside the container) and of the notes files, as long as D-04 to D-07 hold.
- How ObjectScript snippets are run (reusable script file vs ad-hoc terminal), with commands kept reproducible in the notes.

### Deferred Ideas (OUT OF SCOPE)
- Mapping alert / critical to SCO `severity`/`urgency`, the zone identifier field and the "time below limit" that closes an issue: Phase 2 discuss (brief decision 4, ISS-04, still pending from the author).
- Counting the 8 expired and 51 expiring-within-21-days lots: left out of the spike by the author; belongs to the lot API checks in Phase 4.
- `packable` rule and the Candy Canes 35-basket check: Phase 4.
- Clean-clone bootstrap (password expiry, `external/` ownership, remap and load wiring): Phase 6, pending the author's community question.
- Whether `BasketRisk.Humidity.Risk` can be compiled as a `[Language = python]` class via `LoadDir`: left to Phase 2's first task.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| SPK-01 | Developer can create, update and close an SCO issue from ObjectScript code, with the issue fields recorded | The official API covers create, update, sync, close **and delete**: `SC.Core.API.Data.IssueApiImpl` (CreateIssue/UpdateIssue/SyncIssue/DeleteIssue/GetIssueById/GetIssues) and `SC.Core.API.KPI.IssueApiImpl.CloseIssue`. A direct ClassMethod call works from a terminal when `%request`/`%response` are stubbed (verified on a read). The 21 columns, types, MAXLENs and VALUELISTs are listed below. |
| SPK-02 | Developer can read lots (`SC_Data.ProductInventory`) and the BOM (`SC_Data.BOM`) from ObjectScript code | Parameterized `%SQL.Statement` works from `iris session` (verified: PART001 = 8 lots, PROD002 = 4 BOM rows). Baseline counts and the D-11 integrity facts are already measured below. |
| SPK-03 | Dataset loads into SCO with no silent column loss (remap checked against the real `SC_Data` schema, row counts compared with the CSVs) | A prototype verifier already ran: 0 unmatched headers for the script's output, 17/17 tables with equal row counts and equal per-column non-empty counts. How to load from `build/` without editing `sco-workbench/` is found (two ways). |
</phase_requirements>

## Summary

The official issue API is richer than CONTEXT.md assumed, and it is a black box. `SC.Core.Util.IssueUtil` and `SC.Core.Util.KpiIssueUtil` do **not** create or close issues: the first is analysis and workflow (`runIssueAnalysis`, `completeIssueWorkflow`, `WorkflowActionStatus`, ...), the second only raises issues from a KPI definition. The create / update / delete surface is `SC.Core.API.Data.IssueApiImpl` (the `/api/SC/scdata/v1/issues` REST backend, not listed in CONTEXT) and close is `SC.Core.API.KPI.IssueApiImpl.CloseIssue` (`/api/SC/scbi/v1/closeissue/{issueId}`). Every one of these classes is **deployed**: the method signatures are readable, the bodies are empty (`Deployed=1`, `Implementation.Size=0`), so required fields, partial-update semantics and side effects can only be learned by running them. That is the real work of SPK-01 and it is not research-able further without writing data.

Four facts change how the plan must be written. (1) `issueData` is `MAXLEN = 512` and `description` is `MAXLEN = 128`, so D-03's "dozens of entries" cannot live inline in the issue; the spike must find out whether SCO rejects or truncates and record that Phase 3 needs a pointer plus a summary, with the full impact list stored elsewhere. (2) The severity direction is contradicted inside SCO's own material: the class says "the higher the value, the more severe", the Workbench bands `>=3` as High, but the KPI skill says "1 = most critical". D-04 assumes 1 is most critical; the spike must test it, not assume it. (3) The currently loaded data is already correct against the script's current map (row counts and per-column non-empty counts all equal), so the "wipe and reload" of D-08 is only needed to prove the load path from `build/`, not to repair data. (4) D-11's "39 BOM rows = 8 baskets × 16 components" is wrong arithmetic: it is 39 rows, 8 distinct baskets, 16 distinct components (8 × 16 would be 128).

**Primary recommendation:** drive the issue lifecycle by calling `SC.Core.API.Data.IssueApiImpl` / `SC.Core.API.KPI.IssueApiImpl` ClassMethods directly from an `iris session` script with `%request` and `%response` stubbed, observe each result through `GET /api/SC/scdata/v1/issues` and `SC_Data.Issue`, and write every observed behavior into the field table; load the remapped dataset from `build/sco-data/` by mounting it as the Workbench's `SAMPLE_DATA_DIR` through a compose override file that lives outside `sco-workbench/`.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Issue create / update / close / delete | SCO API classes in IRIS (`SC.Core.API.*`) | REST `/api/SC/scdata/v1`, `/api/SC/scbi/v1` (same classes behind `%REST.Impl`) | The classes are the official path; REST is a fallback transport that exercises the identical code. |
| "Visible in SCO" proof | `GET /api/SC/scdata/v1/issues` + `SC_Data.Issue` SQL | Workbench Issue Management page (http://localhost:3000, uses the same REST API) | `/csp/sc` returns 404 in CE, so the Workbench page and REST are the only SCO-side views. |
| Lot and BOM reads | IRIS SQL (`%SQL.Statement`, parameterized) | - | Data lives in `SC_Data.*`. |
| Header/column/count verification | Host-side Python (stdlib) reading CSVs, querying the container through `docker exec ... iris session` | In-container SQL for counts | Needs CSVs (host) and schema (container); Python needs no extra install. |
| Dataset load | Workbench backend `POST /api/sample-data/load` (uses `LOAD DATA`) | Direct `LOAD DATA FROM FILE` in IRIS (not recommended) | The Workbench loader already does uid dedupe, FK ordering and type coercion. |
| Embedded Python probe | IRIS (`%SYS.Python`) | - | Runs in-process in the SCO container. |

## Standard Stack

### Core
| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| IRIS in `sco-ce-setup-sco-1` | 2026.1 (Build 234U) [VERIFIED: `write $zv` output: "IRIS for UNIX (Ubuntu Server LTS for x86-64 Containers) 2026.1 (Build 234U) Fri Mar 27 2026 14:07:14 EDT"] | Run ObjectScript probes, SQL, Embedded Python | Mandatory image; commands already in CLAUDE.md. |
| `iris session iris -U SC` fed by stdin | - | Reproducible ObjectScript snippets | Pattern already documented in CLAUDE.md. |
| `SC.Core.API.Data.IssueApiImpl`, `SC.Core.API.KPI.IssueApiImpl` | shipped with SCO 1.7.3 | Issue lifecycle | Official API (D-01). |
| `%SQL.Statement` with `?` parameters | IRIS | Lot and BOM reads | Parameterized-SQL rule in CLAUDE.md. |
| Python 3 stdlib (`csv`, `json`, `subprocess`, `pathlib`) | host 3.14.4 [VERIFIED: `python3 --version`] | Verifier, extends `scripts/remap_dataset.py` | No packages needed. |
| Workbench sample-data loader | `sco-workbench` commit 552b3cc | Load the remapped CSVs | Already used to load the current data. |

### Supporting
| Tool | Version | Purpose | When to Use |
|------|---------|---------|-------------|
| `curl` + basic auth `superuser:SYS` | host | `GET /api/SC/scdata/v1/issues`, Atelier `GET /api/atelier/v1/SC/doc/<Class>.cls` | Observing issue state; reading class signatures. |
| `docker compose -f ... -f ...` override | Compose v5.7.1 [VERIFIED: `docker compose version`] | Point the Workbench at `build/sco-data` | Reproducible load path. |
| `jq` | host | Pretty-print REST output | Optional. |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Direct ClassMethod calls | `%Net.HttpRequest` to `/api/SC/scdata/v1/issues` | Still "from ObjectScript", no `%response` stub needed, but adds an HTTP hop, auth handling and 503/connection-limit risk. Use only if direct calls misbehave. |
| `SC.Core.API.*` | `SC.Data.Issue` `%New()/%Save()` or SQL `INSERT` | Skips SCO side effects (D-01 reason). Only as a recorded fallback. |
| Workbench loader | Hand-written `LOAD DATA` | Re-implements dedupe, FK order, boolean coercion. Do not. |

**Installation:** nothing to install. No external packages are introduced by this phase (stdlib Python, existing containers).

## Package Legitimacy Audit

No external packages are installed or recommended in this phase (host Python is stdlib-only; everything else is already in the running containers). The `package-legitimacy` gate is not applicable.

| Package | Registry | Age | Downloads | Source Repo | Verdict | Disposition |
|---------|----------|-----|-----------|-------------|---------|-------------|
| (none) | - | - | - | - | - | - |

**Packages removed due to [SLOP] verdict:** none
**Packages flagged as suspicious [SUS]:** none

## Architecture Patterns

### System Architecture Diagram

```
                       (host)                                              (containers)
 dataset/*.csv ──> scripts/remap_dataset.py ──> build/sco-data/<set>/*.csv
        │                  │                              │
        │                  │                   [compose override: SAMPLE_DATA_DIR=/sample-data,
        │                  │                    bind build/sco-data -> /sample-data:ro]
        │                  │                              v
        │                  │             Workbench backend :3000  POST /api/sample-data/load {folder}
        │                  │                              │  (Bearer token from GET /config.json)
        │                  │                              v  LOAD DATA, uid dedupe, FK order
        │                  │                       IRIS ns SC: SC_Data.* tables  <───────────────┐
        │                  │                              ^                                       │
        └──> verifier.py ──┴── reads headers, counts ─────┘   docker exec ... iris session -U SC  │
              (CSV vs remapped vs INFORMATION_SCHEMA vs table counts)                              │
                                                                                                   │
 spike .cos scripts (stdin) ──> iris session -U SC                                                 │
        set %request/%response stubs                                                               │
        ├─> SC.Core.API.Data.IssueApiImpl.CreateIssue / UpdateIssue / DeleteIssue ──> SC_Data.Issue ┘
        ├─> SC.Core.API.KPI.IssueApiImpl.CloseIssue(id, {"comment":..}, .status)
        ├─> %SQL.Statement ? params ──> ProductInventory / BOM (SPK-02, D-11 report)
        └─> %SYS.Python.Import("math") (D-10)
 observe: GET http://localhost:52773/api/SC/scdata/v1/issues (+ Workbench Issue Management page)
 notes  : .planning/phases/01-sco-spike/*.md  (committed);  scripts: build/spike/ (gitignored, D-09)
```

### Recommended Project Structure
```
.planning/phases/01-sco-spike/
├── 01-RESEARCH.md              # this file
├── SPK-01-issue-fields.md      # D-04 table: 21 columns, who fills, value, accepted values, SCO behavior
├── SPK-01-issue-lifecycle.md   # exact calls, bodies, outputs, size-limit findings, delete result
├── SPK-02-lots-bom.md          # counts + D-11 integrity report
├── SPK-03-remap-verify.md      # verifier output, drops list with reasons, load path used
└── SPK-spike-notes.md          # Embedded Python result, open findings for Phase 2
build/                          # gitignored (already in .gitignore)
├── sco-data/basketrisk/*.csv   # remap output (the Workbench "set" folder)
└── spike/*.cos, verify_dataset.py   # scripts stay uncommitted until 2026-12-07 (D-09)
```
`build/` is listed in `.gitignore` line 4 [VERIFIED: `.gitignore` contents "sco-workbench/ sco-ce-setup/ .DS_Store __pycache__/ .env build/"], so scripts parked there cannot be committed by accident. Paste the exact commands into the notes so they stay reproducible without committing code.

### Pattern 1: Calling a `%REST.Impl` ClassMethod from a terminal
**What:** The `SC.Core.API.*` classes extend `%REST.Impl`; their error and header paths call `%SetStatusCode` / `%SetHeader`, which dereference the process variable `%response`. A terminal session has neither `%request` nor `%response`.
**Evidence:** Without stubs, `GetIssues()` fails with `<UNDEFINED> 9 %SetStatusCode+1^%REST.Impl.1 %response`; `GetIssueById("nope-uid",.sc)` works because it only returns a status. With stubs, `GetIssues()` returned `[]` with `status=200 OK`. [VERIFIED: probes this session]
**When to use:** every direct call to `SC.Core.API.Data.IssueApiImpl` and `SC.Core.API.KPI.IssueApiImpl`.
```objectscript
// Source: probe run in sco-ce-setup-sco-1, ns SC (read-only GetIssues)
set %request=##class(%CSP.Request).%New(), %response=##class(%CSP.Response).%New()
set r=##class(SC.Core.API.Data.IssueApiImpl).GetIssues()
write r.%ToJSON(),!            // [] when SC_Data.Issue is empty
write %response.Status,!       // "200 OK"
```
After each write call, read `%response.Status` too: the API reports errors there (and in the returned `{"Status":"Error","Message":...}` object), not as an ObjectScript exception. Check both. Example observed on a miss: `{"Status":"Error","Message":"No Issue with uid [nope-uid] was found."}` with `statusCode=404`.

### Pattern 2: Read-after-write through the same REST surface SCO's UI uses
**What:** After every create/update/close/delete, read back with `GET /api/SC/scdata/v1/issues/{uid}` (adds `ID` and `latestAnalysis`) and `SELECT * FROM SC_Data.Issue WHERE source = ?`. Wait at least 60-90 seconds on the first issue and re-read, because `SC_MasterTask` runs every minute (`DailyFrequency=1`, `DailyIncrement=1`) and issue tasks (`AnalyzeAllNewIssues`, `SynchIssueCube`, `CleanUpIssues`, `UpdateKPIIssue`) exist whose bodies are hidden. [VERIFIED: `%SYS.Task` rows; task class names from `%Dictionary`]; what MasterTask does to a bare issue is `[ASSUMED]` unknown, so observe it.
```bash
# Source: REST spec scdata (datamodelAPI.spec), basic auth superuser:SYS
curl -s -u superuser:SYS "http://localhost:52773/api/SC/scdata/v1/issues?source=BasketRisk-spike"
```
The list endpoint filters by equality on any class attribute, and **unknown query parameters are silently ignored** (returns everything), so a typo in a filter name looks like success. [CITED: `sco-workbench/backend/src/iris/issue-rest-client.ts` header comment: "UNKNOWN parameters are silently ignored (SCO iterates its own attribute list, not the request)"]

### Pattern 3: Verifier = three-way comparison, run outside the container
**What:** One stdlib Python script that, per CSV, (a) resolves the table by the Workbench's own name rule, (b) maps remapped headers to `INFORMATION_SCHEMA.COLUMNS` case-insensitively with `ID`/`UID` -> `uid`, (c) fails on any header that is neither matched nor on an explicit drops list, (d) compares row count and per-column non-empty counts against the live table. A working prototype already ran this session (results below), so the plan is to promote it, not design it.
**DB-side non-empty count that works for all column types:**
```sql
SELECT COUNT(*) AS n,
  SUM(CASE WHEN "col" IS NULL OR CAST("col" AS VARCHAR(4000))='' THEN 0 ELSE 1 END) AS c0
FROM SC_Data.<Table>
```
(`COUNT(col)` alone is not enough: an empty CSV cell may load as `''`.) Table and column names come from `INFORMATION_SCHEMA`, never from CSV input, so this stays inside the parameterized-SQL rule.

### Anti-Patterns to Avoid
- **Calling the API with no stubs and reading the exception as "API unusable":** it is only `%response` missing (Pattern 1).
- **Trusting HTTP-style success without reading the body/`%response.Status`:** errors come back as objects.
- **Using `processName` as the spike marker:** `processName` is the "analytics process name" and `SC.Core.BP.Service.SingleIssueBS` / `AnalyzeAllNewIssues` exist to run analysis on issues; a fake process name could trigger or fail an analysis run. Use `source` (see Issue field table). [ASSUMED] that a populated `processName` triggers analysis; confirm by observation before ever setting it.
- **Putting the impact list in `issueData`/`description`:** see Pitfall 1.
- **Wiping `SC_Data` tables out of FK order:** `DELETE` parents first fails on FK constraints (order below).

## Issue API: what is actually there

### Classes and signatures (read from the container)
Read via Atelier `GET /api/atelier/v1/SC/doc/<Class>.cls` and `%Dictionary`. Signatures are verbatim; bodies are empty because the classes are deployed.

| Class | Method | Signature | Use for |
|-------|--------|-----------|---------|
| `SC.Core.API.Data.IssueApiImpl` | `CreateIssue` | `ClassMethod CreateIssue(body As %DynamicObject) As %DynamicObject` | create |
| | `UpdateIssue` | `ClassMethod UpdateIssue(issueId As %String, body As %DynamicObject) As %DynamicObject` | update (PUT/PATCH semantics unknown) |
| | `SyncIssue` | `ClassMethod SyncIssue(issueId As %String, body As %DynamicObject) As %DynamicObject` | "synchronize" (upsert?, unknown) |
| | `DeleteIssue` | `ClassMethod DeleteIssue(issueId As %String) As %DynamicObject` | **delete** (answers D-02) |
| | `GetIssueById` | `ClassMethod GetIssueById(issueId As %String, Output statusCode As %Numeric) As %DynamicObject` | read one |
| | `GetIssues` | `ClassMethod GetIssues() As %DynamicObject` | list (reads query params from `%request`) |
| `SC.Core.API.KPI.IssueApiImpl` | `CloseIssue` | `ClassMethod CloseIssue(issueId As %String, body As %DynamicObject, Output statusCode As %Numeric) As %DynamicAbstractObject` | **close** |
| | `closeIssueWithComment` | `ClassMethod closeIssueWithComment(issue As SC.Data.Issue, comment As %String) As %Status` | close an open object |
| | `UpdateKpiIssues` | `ClassMethod UpdateKpiIssues(body As %DynamicObject) As %DynamicAbstractObject` | KPI-driven only |
| `SC.Core.Util.IssueUtil` | `runIssueAnalysis`, `completeIssueWorkflow`, `WorkflowActionStatus`, `getIssuesForObject`, `constructJsonForObjectIssue`, `convertIssueToJson`, `getWorkflowId`, `UpdateIssueAndIssueAnalysisStatus` | | analysis/workflow/read helpers; **no create/close** |
| `SC.Core.Util.KpiIssueUtil` | `updateIssuesForKpi`, `processDatedKpiIssues`, `checkKpiIssueExist`, ... | | raises/closes issues **for a KPI definition only** |

[VERIFIED: class sources fetched through Atelier REST this session; `SC.Core.API.Data.IssueApiImpl` lines 16-40 and `SC.Core.API.KPI.IssueApiImpl` lines 13-29; `Deployed=1`, `Implementation.Size=0` from `%Dictionary.CompiledClass/CompiledMethod`.]

`SC.Core.API.Data.IssueApiImpl` extends `SC.Core.API.Data.DataApiBase`, whose own comment says "The object has a primary key "uid", with associated index "uidIndex"" and "Class must inherit from %Persistent, %JSON.Adaptor". `SC.Core.API.Data.IssueApiImpl` is **not** in CONTEXT.md's candidate list; add it.

### REST contract (OpenAPI in `datamodelAPI.spec` and `scbiAPI.spec`)
- Base: `/api/SC/scdata/v1` -> dispatch `datamodelAPI.disp`; `/api/SC/scbi/v1` -> `scbiAPI.disp`. [VERIFIED: `Security.Applications` rows "/api/SC/scdata/v1 | datamodelAPI.disp | SC | 1 | auth=32", "/api/SC/scbi/v1 | scbiAPI.disp | SC | 1 | auth=32"]
- `POST /issues` (CreateIssue, needs `SC_Data_API:WRITE`), `PUT /issues/{issueId}` (SyncIssue) and update (UpdateIssue), `DELETE /issues/{issueId}` (DeleteIssue), `GET /issues`, `GET /issues/{issueId}`.
- `POST /closeissue/{issueId}` with `closeMessage`: `"required": ["comment"]`, one property `comment` (string).
- The documented `issue` schema has only `"required": ["uid"]` and properties `uid, description, triggerType (enum KPI, externalEvent, BPL, API), triggerObjectId, impactedObjectType, impactedObjectId, severity (number), closeTime (date-time), status (string)`. **It does not list** `issueData`, `source`, `urgency`, `issueCategory`, `issueRegion`, `processName`, `resolution*`. Whether `CreateIssue` accepts them is unknown; `SC.Core.Data.TimeStampedData` extends `%JSON.Adaptor` with `Parameter %JSONIGNOREINVALIDFIELD = 0`, which means an unknown JSON field is **rejected**, not ignored. [VERIFIED: `SC.Core.Data.TimeStampedData` line 10] Whether the API calls `%JSONImport` is `[ASSUMED]`; test it: first create with the 9 documented fields, then add the others one at a time.
- `recordCreatedTime` is `OUTPUTONLY` in JSON and `ReadOnly` + SQL-computed; `lastUpdatedTime` is SQL-computed on insert and update. [VERIFIED: `SC.Core.Data.TimeStampedData` lines 13 and 16]

### The 21 columns of `SC_Data.Issue` (input for D-04's table)
Types from `INFORMATION_SCHEMA.COLUMNS` and the class source (`SC.Core.Data.Internal.Issue`, line numbers in the source column). "Filled by" is what the code makes certain; the rest is **to be observed** by the spike and written into `SPK-01-issue-fields.md`.

| # | Column | SQL type | Source constraint (verbatim) | Filled by (known) |
|---|--------|----------|------------------------------|-------------------|
| 1 | `ID` | bigint, NOT NULL | default `$i(^SC.Data.IssueD)` | SCO (auto id) |
| 2 | `closeTime` | timestamp | `Property closeTime As %DateTime;` (l.84) | unknown: us via update, or `CloseIssue`? observe |
| 3 | `description` | varchar(128) | `Property description As %String(MAXLEN = 128);` (l.18) | us |
| 4 | `impactedObjectId` | varchar(64) | `Property impactedObjectId As %String(MAXLEN = 64);` (l.48) | us |
| 5 | `impactedObjectType` | varchar(64) | `Property impactedObjectType As %String(MAXLEN = 64);` (l.45) | us |
| 6 | `issueCategory` | varchar(64) | `Property issueCategory As %String(MAXLEN = 64);` "no predefined values" (l.21) | us |
| 7 | `issueData` | varchar(512) | `Property issueData As %String(MAXLEN = 512);` (l.51) | us |
| 8 | `issueRegion` | varchar(32) | `Property issueRegion As %String(MAXLEN = 32);` (l.24) | us |
| 9 | `lastUpdatedTime` | timestamp | `SqlComputeOnChange = (%%INSERT, %%UPDATE)` | SCO |
| 10 | `processName` | varchar(64) | `Property processName As %String(MAXLEN = 64);` (l.54) | us (avoid, see anti-patterns) |
| 11 | `recordCreatedTime` | timestamp | `SqlComputeOnChange = %%INSERT`, ReadOnly | SCO |
| 12 | `resolutionNote` | varchar(512) | `Property resolutionNote As %String(MAXLEN = 512);` (l.104) | observe (is `CloseIssue.comment` stored here?) |
| 13 | `resolutionType` | varchar(50) | `Property resolutionType As %String(VALUELIST = ",manual,bpl,noLongerValid");` (l.95) | observe |
| 14 | `resolutionUser` | varchar(64) | `Property resolutionUser As %String(MAXLEN = 64);` (l.87) | observe |
| 15 | `severity` | integer | `Property severity As %Integer;` doc: "severity level (the higher the value, the more severe)" (l.59-60) | us |
| 16 | `source` | varchar(64) | `Property source As %String(MAXLEN = 64);` "issue source" (l.57) | us (spike marker, recommended) |
| 17 | `status` | varchar(50), default `"open"` | `Property status As %String(VALUELIST = ",open,workflow,workflow action triggered,workflow action success,workflow action error,closed") [ InitialExpression = "open" ];` (l.69) | SCO default, then API |
| 18 | `triggerObjectId` | varchar(64) | `Property triggerObjectId As %String(MAXLEN = 64);` "triggering event UID" (l.42) | us |
| 19 | `triggerType` | varchar(50) | `Property triggerType As %String(VALUELIST = ",KPI,externalEvent,BPL,API");` (l.31); doc: "externalEvent: triggered by external events, e.g., weather, etc." | us |
| 20 | `uid` | varchar(256), NOT NULL | `Property uid As %String(MAXLEN = 256);` `Index uidIndex On uid [ PrimaryKey ];` (l.13-15) | **us: not auto-generated**; `required: ["uid"]` in the spec |
| 21 | `urgency` | integer | `Property urgency As %Integer;` doc: "urgency level (the higher the value, the more urgent)" (l.63) | us |

Close-related facts from the class docs [VERIFIED: l.83-101]: `resolutionType` values and meaning are "manual: user close the issue manually", "bpl: issue resolved through a BPL process", "noLongerValid: for KPI related, this means the record no longer matches the KPI condition. Other examples include external event triggered issue is closed due to the event is over or event changed which no longer impact the records." The last sentence is exactly the ISS-04 case (zone normalised). Which of `CloseIssue` or `UpdateIssue status=closed` can set `resolutionType=noLongerValid` is unknown; test both.

### Severity direction: conflicting evidence (must be resolved empirically)
| Source | Statement |
|--------|-----------|
| `SC.Core.Data.Internal.Issue` l.59 | "severity level (the higher the value, the more severe)" |
| `SC.Core.Data.Internal.IssueAnalysis` l.26-27 | "severity level (the higher the value, the more severe)" |
| Workbench `issues/issue-list.ts` `bandOf` | `n >= 3` -> 'High', `n === 2` -> 'Medium', else 'Low' |
| KPI skill `kpi-definition.md` l.25 | "**defaultIssueSeverity** — 1–5 severity for raised issues (1 = most critical … 5 = least)" |
| CONTEXT D-04 | "`severity` 1-5 where 1 is most critical" |

Two of three SCO-side readers say higher = more severe, and the display layer the user will see (Workbench Issue Management) bands high numbers as High. The spike should create/update one issue at severity 1 and at 5 and record which one the Workbench Issue Management page shows as High. This is a fact for Phase 2's discuss, not a decision here. Note for the planner: D-04's parenthetical is the opposite of the class documentation, so do not copy it into the notes template as "accepted values".

### Size limits and D-03
`description` 128, `issueData` 512, `resolutionNote` 512 characters. A payload of "dozens of entries" (for example 5 lots + 8 baskets + N order ids) will exceed 512 characters. What happens on overflow (reject with a validation error vs silent truncation) is `[ASSUMED]` unknown: `%String` with `MAXLEN` rejects on `%Save`/`%ValidateObject` by default (no `TRUNCATE`), which suggests rejection. The spike must test three sizes (just under, just over, large) and record error text, the stored length, and how the Workbench shows it. The expected conclusion for Phase 3 is: `issueData` holds a short summary plus a key, and the full lots -> baskets -> orders list lives in a BasketRisk-owned structure referenced from `impactedObjectId` or `issueData`. That conclusion is for the author to take; the spike supplies the evidence.

## Dataset findings (SPK-03)

### Current state (all read-only)
- All 17 CSV-backed tables: row counts equal CSV rows and per-column non-empty counts equal for every mapped column. [VERIFIED: prototype run this session, "tables with diffs: 0"]

| Table | CSV rows | DB rows |
|-------|---------|---------|
| BOM | 39 | 39 |
| Carrier | 3 | 3 |
| Customer | 10 | 10 |
| DemandPlan | 38 | 38 |
| InventoryThreshold | 24 | 24 |
| Location | 17 | 17 |
| ProductInventory | 120 | 120 |
| Product | 24 | 24 |
| PurchaseOrderLine | 2974 | 2974 |
| PurchaseOrder | 1510 | 1510 |
| SalesOrderLine | 7161 | 7161 |
| SalesOrder | 3620 | 3620 |
| SalesShipmentLine | 6625 | 6625 |
| SalesShipment | 4204 | 4204 |
| Supplier | 6 | 6 |
| SupplyShipmentLine | 2786 | 2786 |
| SupplyShipment | 1777 | 1777 |

- `scripts/remap_dataset.py` output (run into the scratchpad, not `build/`) against the real `INFORMATION_SCHEMA.COLUMNS`: **0 unmatched headers in all 17 files**, treating `ID`/`UID` as the key (`uid`) and matching other headers case-insensitively, which is exactly how the Workbench loader pairs headers. [VERIFIED: prototype]
- The raw `dataset/` CSVs have many unmatched headers (for example BOM: `bomid, Parent Item Id, Unit of Measure, Is Alternate`), confirming the remap is necessary. [VERIFIED: prototype]
- Intentional drops in the script: `products.csv` `ImageUrl` (all 24 values are `USD`) and `salesOrders.csv` `Type` (all 3620 values are `Sales`). `SC_Data.SalesOrder` has no `type` column (it has `orderStatus`, `orderCurrency`, ... but no type); `SC_Data.Product` has `costCurrency`, so the `USD` in `ImageUrl` looks like a currency that belongs in `costCurrency`. Whether to map `ImageUrl -> costCurrency` instead of dropping is the **author's** call (D-06 says list it as a drop with a reason; surface the alternative, do not apply it). [VERIFIED: value counts from `dataset/products.csv`, `dataset/salesOrders.csv`; column list from `INFORMATION_SCHEMA`]
- `Parent Item Id` is empty in all 39 BOM rows and `SubstituteFor` is empty too, so `parentItemId` and `substituteFor` load as 0 non-empty (this is expected, not a loss). `Is Alternate` is `NO` in all 39 rows and loads as `0`. [VERIFIED]
- The currently loaded set came from `sco-workbench/SampleData/CrunchCo Holiday Rush/`, an **untracked** folder inside the clone (`git -C sco-workbench status` shows `?? "SampleData/CrunchCo Holiday Rush/"`). Its `salesOrders.csv` still has an `orderType` header (a leftover from an older map), which the loader ignores and reports as an ignored header. `.planning/codebase/TESTING.md` records that this folder was the output target of `remap_dataset.py` earlier. So the live data matches the current script **by content**, not by provenance: the load from `build/` has never been exercised. [VERIFIED: file contents; the "older map" explanation is `[ASSUMED]`]
- Loaded-but-never-populated columns: the tables have many columns no CSV carries (for example `ProductInventory.lotNumber`, `status`, `inventoryType`, `valueCurrency`); they stay NULL. A "lot" is one `ProductInventory` row identified by its GUID `uid` (for example `179458b8-4e8d-4c9a-9d5d-e45fe68c8012`). `unitOfMeasure` is `EACH` in BOM and `quantityUom` is `Each` in inventory (case differs); matters when Phases 3-4 compare. [VERIFIED: SELECTs]

### How the Workbench loader treats headers (why the verifier must exist anyway)
The loader pairs each header with a column **by name, case-insensitive**, takes the first of `UID`/`ID` as the key, loads only columns it finds, and reports the rest as `ignoredHeaders` in its response. [CITED: `sco-workbench/backend/src/iris/sc-data-load-ops.ts` header comment points 4 and 7; `util/sc-data-mapping.ts` line 46 `export const KEY_HEADERS = ['UID', 'ID'] as const;`] So the loader already says "this header went nowhere", but only in the HTTP response of one run, which a Workbench page user can overlook. The verifier keeps that signal and fails the build on it. Also: the loader converts boolean words for BIT columns itself (`coerceScDataCell`), so `VALUE_FIXES` for `isAlternate` in the script is redundant but harmless.

### D-11 integrity report (facts, measured now)
| Check | Result |
|-------|--------|
| BOM components (`itemId`) with no `ProductInventory` row | 0 |
| BOM `productId` not in `SC_Data.Product` | 0 |
| `PROD%` products with no BOM rows | 0 |
| `ProductInventory.productId` not in `SC_Data.Product` | 0 |
| Distinct BOM baskets / components / rows | 8 / 16 / 39 |
| Lots per component | PART001 8 (qty 70), PART002 6, PART003 8, PART004 9, PART005 7, PART006 8, PART007 8, PART008 9, PART009 7, PART010 6, PART011 8, PART012 8, PART013 8, PART014 8, PART015 7, PART016 5 (120 in total) |
| `Parent Item Id` | empty in all 39 rows |

[VERIFIED: SQL probes this session.] **Correct D-11's wording:** 39 rows over 8 distinct baskets and 16 distinct components; "8 × 16" would be 128. Each basket uses 4-5 components (PROD002 has 4). Candy Canes (PART001): 8 lots, total quantity 70, matching the brief's finding.

### Loading from a repo-owned directory without touching `sco-workbench/`
The loader reads CSVs from the Workbench **container's** filesystem: default `/app/SampleData` (baked into the image by `COPY SampleData ./SampleData`, [CITED: `sco-workbench/Dockerfile` l.110]) or the directory in `SAMPLE_DATA_DIR`. [VERIFIED: `util/sample-data.ts` l.21-22 `export const DEFAULT_SAMPLE_DATA_DIR = join(REPO_ROOT, "SampleData");` and the `resolveSampleDataDir` comment "An explicit `SAMPLE_DATA_DIR` wins"; running container has `SAMPLE_DATA_DIR` empty.] Each subfolder of that directory is one set. The folder list is re-read on every `GET /folders` request, so a folder added to a running container shows up with no restart. [CITED: `sample-data-routes.ts` `router.get('/folders', ...)` calls `listSampleDataFolders` per request]

Two ways, neither edits `sco-workbench/`:

1. **Reproducible (recommended for the final answer and Phase 6):** a compose override file kept outside the clone, for example `build/workbench.override.yml`:
   ```yaml
   services:
     workbench:
       environment:
         SAMPLE_DATA_DIR: /sample-data
       volumes:
         - /home/aziz/projects/sco-basket-risk-board/build/sco-data:/sample-data:ro
   ```
   Run: `docker compose -f sco-workbench/docker-compose.yml -f build/workbench.override.yml up -d --no-build`. `docker compose config` with this override rendered correctly this session: project name stays `sco-workbench` (so the `workbench-data` volume is reused), `SAMPLE_DATA_DIR: /sample-data` is in the environment and the bind mount appears. [VERIFIED: `docker compose ... config` output; the override was not applied]. Use an absolute host path (relative paths resolve against the first `-f` file's directory, i.e. inside `sco-workbench/`). Recreating the Workbench container resets its in-memory API token (see below); the SQLite volume survives.
2. **Quick spike path:** `docker cp build/sco-data/basketrisk sco-workbench-workbench-1:/app/SampleData/`. Lands in the container's writable layer; lost if the container is recreated. Fine for the spike, not for the bootstrap. This `docker cp` was not executed in research; the "no restart needed" claim rests on the code reading above.

**Triggering the load:** the Workbench UI page "Load sample data" (browser) or the API. The API needs a Bearer token: `GET http://localhost:3000/config.json` returns `{apiBaseUrl, namespace, apiToken, aiEnabled}` without auth, then `POST /api/sample-data/load` with `{"folder":"basketrisk"}` and `Authorization: Bearer <apiToken>`. Without a token the same call returns `401 {"error":"Unauthorized"}` [VERIFIED: GET `/api/sample-data/folders` -> 401 this session; token presence in `/config.json` verified, value not printed]. The response lists per-file `rows`, `skippedRows`, `orphanRows`, `ignoredHeaders` and `ok`; the verifier should treat any non-empty `ignoredHeaders` that is not on the drops list as a failure.

**Idempotency trap (drives D-08):** the load only adds rows; a row whose `uid` is already present is **skipped, never updated**. So loading corrected output over the existing data changes nothing for existing rows. To prove the `build/` path and to apply any map correction, wipe first, then load. Since the current map already verifies clean, a wipe is only needed if the plan wants to exercise the `build/` load end to end (recommended: it is the only way to satisfy "after loading the remapped dataset" literally).

**Wipe order** (children first, derived from the foreign keys reported by `%Dictionary.CompiledForeignKey`; each line may only be deleted once everything that references it is empty):
`SalesShipmentLine`, `SupplyShipmentLine`, `SalesShipment`, `SupplyShipment`, `SalesOrderLine`, `PurchaseOrderLine`, `SalesOrder`, `PurchaseOrder`, `BOM`, `DemandPlan`, `InventoryThreshold`, `ProductInventory`, `Customer`, `Supplier`, `Carrier`, `Product`, `Location`. `SalesShipment`/`SupplyShipment` have a self-reference (`parentShipmentId`), which a single `DELETE FROM` handles when the whole table goes. [VERIFIED: FK list this session] Take a before-snapshot of the counts above first so a failed reload can be compared. `SC_Data.Issue` and the other empty tables are not touched.

## Embedded Python (D-10)
Works in the container. [VERIFIED: probe]
```
set sys=##class(%SYS.Python).Import("sys") write sys.version      -> 3.12.3 (main, Aug 31 2026, 10:18:26) [GCC 13.3.0]
set m=##class(%SYS.Python).Import("math") write m.sqrt(16)         -> 4
```
`$system.Python.Version()` and `##class(%SYS.Python).%GetPythonRuntimeLibrary()` do **not** exist (`<METHOD DOES NOT EXIST>`); do not use them in the probe. Version comes from `sys.version`. The container also has system `/usr/bin/python3` 3.12.3 with packages such as `aiohttp` under `/usr/irissys/mgr/python`. Compiling a `[Language = python]` class via `LoadDir` is explicitly deferred to Phase 2.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Creating/closing/deleting issues | `SC.Data.Issue` `%New/%Save` or SQL `INSERT/UPDATE/DELETE` | `SC.Core.API.Data.IssueApiImpl` + `SC.Core.API.KPI.IssueApiImpl.CloseIssue` | Side effects (workflow, cube, `lastUpdatedTime`) live in the API; D-01. |
| Loading CSVs into `SC_Data` | `LOAD DATA` scripts | Workbench `POST /api/sample-data/load` | uid dedupe, FK order, BIT coercion, orphan detection, ignored-header report are already there. |
| Header-to-column matching | A hand-kept column list | `INFORMATION_SCHEMA.COLUMNS` | The product's own loader spells some columns differently from the class (`customerID` vs `customerId`); read the live names. |
| Counting non-empty cells in SQL | `COUNT(col)` | `SUM(CASE WHEN col IS NULL OR CAST(col AS VARCHAR(4000))='' ...)` | `COUNT(col)` treats `''` as a value. |
| Reading deployed class bodies | Decompilers or guessing | Black-box tests of the API | Bodies are not in the image (`Implementation.Size=0`). |

**Key insight:** the spike's deliverable is observed behavior of a black box, so every claim in the notes must be backed by a pasted call and its output.

## Common Pitfalls

### Pitfall 1: The impact list does not fit in an issue
**What goes wrong:** `issueData` holds 512 characters, `description` 128. A realistic lots -> baskets -> orders list is larger. A rejected create looks like a spike failure, or a silent truncation looks like success.
**Why it happens:** the columns are small `%String` fields; there is no stream field on `SC.Data.Issue` (the storage defines `StreamLocation ^SC.Data.IssueS` but no stream property is declared in `SC.Core.Data.Internal.Issue`).
**How to avoid:** test just-under / just-over / large; read back the stored length with `SELECT LENGTH(issueData) ...`; record the error text.
**Warning signs:** HTTP 400/500 body or `%response.Status` not `200 OK` on create; stored length not equal to sent length.

### Pitfall 2: Unknown JSON fields are rejected, and unknown query params are ignored
**What goes wrong:** a create with a field the class lacks fails (`%JSONIGNOREINVALIDFIELD = 0`), while a filter with a misspelled attribute silently returns all issues.
**How to avoid:** build bodies from the 21-column list; assert the filtered count equals the expected count, never "non-empty".

### Pitfall 3: Background tasks may touch the new issue
**What goes wrong:** `SC_MasterTask` runs every minute; `AnalyzeAllNewIssues`, `SynchIssueCube`, `CleanUpIssues`, `UpdateKPIIssue` exist. A just-created issue can change status/`urgency` or be cleaned up by something.
**How to avoid:** re-read each issue after 1-2 minutes and record any field that changed without our call. Do not set `processName`. Whether `CleanUpIssues` deletes closed non-KPI issues is unknown; record it, because Phase 2's "one issue per zone" depends on closed issues staying put or not.

### Pitfall 4: Deleting leaves the Issue cube stale
**What goes wrong:** `SC_Data.Issue` returns to 0 rows but `IssueCube` facts remain until `SynchIssueCube` runs; the Monday briefing's open-issues KPI would start polluted.
**How to avoid:** the baseline fact count is 0 (`SELECT COUNT(*) FROM SC_Core_Analytics_Cube_IssueCube.Fact` = 0 before the spike). Check it again after cleanup, wait for a sync cycle, and record. [VERIFIED: baseline 0 this session; table name from `%Dictionary.CompiledClass` `SqlSchemaName.SqlTableName` = `SC_Core_Analytics_Cube_IssueCube.Fact`]

### Pitfall 5: `iris session` exit codes hide failures
**What goes wrong:** a script that errors still exits 0 and prints `<UNDEFINED>` mid-output; `write sc` without checking it reads as success.
**How to avoid:** every script ends each step with `write "STEP-OK"` only after checking `$$$ISOK(sc)` / `%response.Status`; the runner greps for `ERR`, `<`-style errors and expected sentinels. CLAUDE.md already says never report success without reading the output.

### Pitfall 6: Workbench API token changes when the container is recreated
**What goes wrong:** `WORKBENCH_API_TOKEN` is unset, so an ephemeral token is generated per start (log line "[auth] No WORKBENCH_API_TOKEN set; generated an ephemeral API token for this run"). A script that caches the token breaks after the compose override recreates the container.
**How to avoid:** fetch `/config.json` right before each load call. Never print or store the token in notes.

### Pitfall 7: Relative bind-mount paths in a compose override
**What goes wrong:** relative paths resolve against the first `-f` file's directory (`sco-workbench/`), so `../build/...` or `./build/...` points somewhere unintended.
**How to avoid:** absolute host path, or `--project-directory` on the command.

### Pitfall 8: Reload corrections on top of existing rows do nothing
Already described above (uid skipped, never updated). Wipe before reload; verify counts before and after.

## Code Examples

### Direct create/update/close/delete skeleton (to be validated by the spike)
```objectscript
// Source: signatures read from SC.Core.API.Data.IssueApiImpl / SC.Core.API.KPI.IssueApiImpl via Atelier;
// body shapes ASSUMED from the OpenAPI "issue" and "closeMessage" definitions; run in ns SC.
set %request=##class(%CSP.Request).%New(), %response=##class(%CSP.Response).%New()
set uid="BasketRisk-spike-001"                       // our choice, not an SCO convention [ASSUMED fine]
set body={"uid":(uid),"description":"spike issue","triggerType":"API","severity":3,"source":"BasketRisk-spike"}
set r=##class(SC.Core.API.Data.IssueApiImpl).CreateIssue(body)
write r.%ToJSON()," status=",%response.Status,!
set r=##class(SC.Core.API.Data.IssueApiImpl).UpdateIssue(uid,{"severity":5})   // partial body semantics unknown
write r.%ToJSON()," status=",%response.Status,!
set r=##class(SC.Core.API.KPI.IssueApiImpl).CloseIssue(uid,{"comment":"spike close"},.code)
write r.%ToJSON()," code=",$get(code)," status=",%response.Status,!
set r=##class(SC.Core.API.Data.IssueApiImpl).DeleteIssue(uid)
write r.%ToJSON()," status=",%response.Status,!
```
Only `uid`, `description`, `triggerType` (`API` is in the enum), `severity`, `comment` are in the documented contract; `source` is in the class but not in the OpenAPI `issue` schema (so the first create may reject it; if so, create with the documented fields and set `source` through `UpdateIssue`, and record which worked).

### Parameterized lot and BOM read (SPK-02)
```objectscript
// Source: verified in the container this session (read-only)
set st=##class(%SQL.Statement).%New()
set sc=st.%Prepare("SELECT uid, productId, quantity, expirationDate FROM SC_Data.ProductInventory WHERE productId = ? ORDER BY expirationDate")
set rs=st.%Execute("PART001")           // 8 rows
while rs.%Next() { write rs.%Get("uid")," ",rs.%Get("quantity")," ",rs.%Get("expirationDate"),! }
// BOM for one basket
set st2=##class(%SQL.Statement).%New()
set sc=st2.%Prepare("SELECT itemId, quantity, unitOfMeasure FROM SC_Data.BOM WHERE productId = ?")
set rs2=st2.%Execute("PROD002")         // 4 rows
```
For the SPK-02 criterion ("counts match the CSVs") compare `SELECT COUNT(*)` from `ProductInventory` (120) and `BOM` (39) with the CSV row counts, and the verifier already does it for all tables.

### Verifier header pairing (rules the loader uses)
```python
# Source: ported from sco-workbench planScDataColumns / resolveScDataTable (read this session)
def norm(s): return re.sub(r'[^a-z0-9]', '', s.lower())          # file name vs table name
# header -> column: lower-cased exact match; ID/UID -> uid (UID preferred); ID (identity) column never written
```

## State of the Art

| Old Approach (CONTEXT assumption) | Current Fact | Impact |
|-----------------------------------|--------------|--------|
| Candidates are `IssueUtil`, `KpiIssueUtil`, `KPI.IssueApiImpl` | Create/update/delete is `SC.Core.API.Data.IssueApiImpl`; close is `KPI.IssueApiImpl.CloseIssue`; `IssueUtil`/`KpiIssueUtil` are analysis and KPI-only | Plan targets the right classes; D-02's "if the API cannot delete" branch is moot unless `DeleteIssue` misbehaves. |
| Official path for issues is KPI-driven | `UpdateKpiIssues {kpi}` raises issues per impacted record of an `issueKpi` KPI (`triggerType=KPI`, `triggerObjectId=<KPI name>`) [CITED: Workbench `issues-ops.ts` comment SC-2721] | Not the model for "one issue per zone"; direct create with `triggerType` `externalEvent`/`BPL`/`API` fits. Phase 2 decides. |
| Remap map unverified | Verified against the live schema, 0 unmatched headers | SPK-03 reduces to promoting the prototype and proving the `build/` load. |

**Deprecated/outdated:** none relevant.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `CreateIssue` accepts fields beyond the 9 in the OpenAPI schema (`source`, `issueData`, `urgency`, ...) | Issue API | Marker field and D-03 payload need another route (UpdateIssue or direct object save). |
| A2 | Over-length `description`/`issueData` is rejected, not truncated | Size limits | Silent truncation would lose impact data unnoticed; the spike's three-size test decides. |
| A3 | Setting `processName` triggers an analysis run | Anti-patterns | If it does not, `processName` would be a fine marker too; low risk either way. |
| A4 | `SC_MasterTask` (every minute) may modify or clean up new issues | Pitfall 3 | Spike must observe; if it deletes closed issues, Phase 2's lifecycle changes. |
| A5 | `DeleteIssue` actually removes the row (and the cube fact after sync) | Pitfall 4 | If it only marks, D-02 falls back to "closed + filter by marker". |
| A6 | `docker cp` into `/app/SampleData` shows up in the Workbench without a restart | Load path | If not, use the compose override path instead (also verified to render). |
| A7 | The `orderType` header in the live SampleData is a leftover of an older map | Dataset findings | Cosmetic; does not affect the plan. |
| A8 | Higher `severity` = more severe in the SCO UI | Severity table | Phase 2 mapping (alert/critical) would be inverted; the spike's severity 1 vs 5 observation settles it. |
| A9 | The compose override with `up -d --no-build` recreates only the workbench and keeps its volume | Load path | Config render supports it (same project name and volume); the actual `up` was not run. |

## Open Questions

1. **What does `CloseIssue` set?**
   - What we know: signature and `closeMessage {comment}` (required).
   - What's unclear: status, `closeTime`, `resolutionType`, `resolutionUser`, `resolutionNote`, and whether it also terminates a workflow.
   - Recommendation: read back all 21 columns before and after, in the field table.
2. **Can an issue be re-opened or have `severity` changed after close?** Phase 2 raises severity in place (ISS-02) while open; closed behavior matters for re-alerting. Test update-after-close.
3. **Severity direction** (see table). Recommendation: observe in the Workbench, tell the author; do not decide.
4. **Does the author want `ImageUrl -> costCurrency` instead of a drop?** Recommendation: list it as a drop with the reason "all 24 values are `USD`; probable shifted column; `Product.costCurrency` exists"; ask only if the author wants to change it.
5. **Is parking spike scripts in gitignored `build/` and pasting commands into committed notes acceptable under D-09?** Notes are allowed; "scripts and code are not committed" is read here as files. If the author reads D-09 as also excluding pasted code blocks, keep the notes to commands that only call existing SCO classes (no BasketRisk code exists in the spike anyway).
6. **Test issue lifecycle against a clean `SC_Data.Issue` only.** Baseline is 0 rows now; if anything else creates issues between research and execution (for example a KPI the author enables), the "back to 0 rows" check must filter by marker rather than assume 0.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| SCO container `sco-ce-setup-sco-1` | all | ✓ (healthy) | IRIS 2026.1 (Build 234U) | - |
| Web gateway `webgateway` (52773) | REST read-back, Atelier | ✓ | - | `iris session` only |
| Workbench container `sco-workbench-workbench-1` (3000) | load path, Issue page | ✓ | `sco-workbench:mvp` | - |
| Embedded Python (`%SYS.Python`) | D-10 | ✓ | Python 3.12.3 | - |
| Host `python3` | verifier | ✓ | 3.14.4 | - |
| `docker`, `docker compose` | everything | ✓ | 29.9.3 / v5.7.1 | - |
| `curl`, `jq` | read-back | ✓ | - | - |
| SCO UI at `/csp/sc` | "visible in SCO" | ✗ (404) | - | Workbench Issue Management page + REST + SQL |

**Missing dependencies with no fallback:** none.
**Missing dependencies with fallback:** `/csp/sc` UI (use Workbench page and REST).

## Validation Architecture

Nyquist validation is enabled (`workflow.nyquist_validation: true`). There is no test framework in the repo (`.planning/codebase/TESTING.md`: "No test framework, no test files, no CI workflows"). For a spike the right check is a scripted assertion with a non-zero exit code, not a unit-test suite.

### Test Framework
| Property | Value |
|----------|-------|
| Framework | none; stdlib Python assertion script + `iris session` sentinel greps |
| Config file | none |
| Quick run command | `python3 build/spike/verify_dataset.py` (header + count check, seconds) |
| Full suite command | the same script plus the issue-lifecycle `.cos` script and its grep assertions |

### Phase Requirements -> Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| SPK-01 | create -> update -> close -> delete leaves `SC_Data.Issue` with 0 rows for marker `BasketRisk-spike`; each step visible via `GET /issues` | integration (script) | `docker exec -i sco-ce-setup-sco-1 iris session iris -U SC < build/spike/issue-lifecycle.cos` then `curl ... /issues?source=BasketRisk-spike` and grep sentinels | ❌ Wave 0 |
| SPK-01 | 21-column field table exists and has 21 rows | doc check | `grep -c '^| [0-9]' SPK-01-issue-fields.md` equals 21 | ❌ Wave 0 |
| SPK-02 | `SELECT COUNT(*)` for `ProductInventory` = 120 and `BOM` = 39, equal to CSV rows, read through ObjectScript | integration (script) | `.cos` script printing counts + Python compare | ❌ Wave 0 |
| SPK-03 | all 17 tables: remapped headers all matched or on the drops list; row counts and per-column non-empty counts equal | script | `python3 build/spike/verify_dataset.py build/sco-data/basketrisk` exits 0 | ❌ Wave 0 (prototype exists in the research scratchpad) |
| SPK-03 | the load came from `build/sco-data` | script | Workbench `POST /api/sample-data/load` response has `ok: true`, `totalOrphanRows: 0`, and only drops-listed `ignoredHeaders` | ❌ Wave 0 |

### Sampling Rate
- **Per task commit:** the relevant script for that task (there are no commits of code before 12-07; run per task completion instead).
- **Per wave merge:** all scripts above.
- **Phase gate:** verifier exits 0, issue table at 0 marker rows, notes files present with 21-row table, before `/gsd-verify-work`.

### Wave 0 Gaps
- [ ] `build/spike/verify_dataset.py` - promote the research prototype (`build/spike/prototype/check_headers.py` and `gen_counts.py`, gitignored; they read `cols.raw`, a tab-separated dump of `INFORMATION_SCHEMA.COLUMNS` for `SC_Data`, and a remap output dir) into one self-contained script with a drops list and an exit code.
- [ ] `build/spike/issue-lifecycle.cos` - create/update/close/delete with sentinels.
- [ ] `build/spike/lots-bom.cos` - parameterized reads and the D-11 report.
- [ ] `build/workbench.override.yml` - load-path override (absolute host path).

## Security Domain

`security_enforcement` is enabled (ASVS level 1). This phase is local-only developer tooling.

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no (local dev only) | Container defaults `superuser`/`SYS` are already documented in CLAUDE.md; never copy them into committed files beyond what CLAUDE.md has, never reuse for the public demo (Phase 6). |
| V3 Session Management | no | - |
| V4 Access Control | partly | The REST calls need `SC_Data_API:WRITE` / `SC_BI_API:WRITE`; direct ClassMethod calls bypass resource checks (they run as `irisowner`/`%All` in the terminal). Note this in the notes: Phase 2's `Operation` will run inside the production, not as `%All`. |
| V5 Input Validation | yes | Parameterized SQL (`?`) for all reads; the only interpolated SQL text is table/column names taken from `INFORMATION_SCHEMA`. The verifier must not build SQL from CSV cell values. |
| V6 Cryptography | no | - |

### Known Threat Patterns
| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| SQL injection via CSV-derived identifiers in the verifier | Tampering | Table/column names only from `INFORMATION_SCHEMA`; quote identifiers; never from CSV values. |
| Leaking the Workbench API token (ephemeral Bearer token in `/config.json`) | Information disclosure | Fetch per call, do not write to notes or logs. |
| Leaking `.env` contents (`sco-workbench/.env` has AWS token placeholders) | Information disclosure | Never `cat` or paste `.env`; it is gitignored. |
| Shell injection in `docker exec`/`iris session` wrappers | Tampering | Static heredocs or files; pass dynamic values as ObjectScript parameters, not interpolated into shell strings. |
| Test data left in `SC_Data.Issue` | Integrity | Marker + cleanup verification (D-02). |

## Sources

### Primary (HIGH confidence, read in the running container/repo this session)
- `SC.Core.API.Data.IssueApiImpl`, `SC.Core.API.KPI.IssueApiImpl`, `SC.Core.Util.IssueUtil`, `SC.Core.Util.KpiIssueUtil`, `SC.Data.Issue`, `SC.Core.Data.Internal.Issue`, `SC.Core.Data.Internal.IssueAnalysis`, `SC.Core.Data.TimeStampedData`, `SC.Core.API.Data.DataApiBase`, `SC.Core.API.ApiBaseImpl`, `SC.Core.Tasks.*`, `SC.Core.Analytics.Cube.IssueCube` - Atelier REST `GET /api/atelier/v1/SC/doc/<Class>.cls` and `%Dictionary`.
- `datamodelAPI.spec`, `scbiAPI.spec` OpenAPI XData (issue paths, `issue`, `closeMessage`, `kpiIssueMessage` definitions) - Atelier REST.
- `INFORMATION_SCHEMA.COLUMNS`, `%Dictionary.CompiledForeignKey`, `Security.Applications`, `%SYS.Task` - SQL in the container.
- `sco-workbench/backend/src/server/sample-data-routes.ts`, `util/sample-data.ts`, `util/sc-data-mapping.ts`, `iris/sc-data-load-ops.ts`, `iris/issue-rest-client.ts`, `iris/issues-ops.ts`, `issues/issue-list.ts`; `sco-workbench/Dockerfile`, `docker-compose.yml`.
- `sco-workbench/backend/.claude/skills/kpi/SKILL.md` and `kpi/references/kpi-definition.md`, `data-integration/SKILL.md` (no issue-creation or dataset-loading content).
- `scripts/remap_dataset.py`, `dataset/*.csv`, `.planning/codebase/TESTING.md`, `CLAUDE.md`, `docs/contest-brief.md`, `CONTEST_DESCRIPTION.md`.

### Secondary (MEDIUM confidence)
- None used.

### Tertiary (LOW confidence)
- None used; all `[ASSUMED]` items are in the Assumptions Log.

No web or Context7 lookups were made: the domain is a product-specific, locally installed API and the authoritative source is the container itself.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - all tools probed present.
- Issue API surface and columns: HIGH for signatures, types and limits; LOW for runtime behavior (deployed, bodies unreadable; must be tested by the spike).
- Dataset/remap: HIGH - prototype verifier run against live data.
- Load path: MEDIUM-HIGH - code read and compose render verified, the load itself not executed.
- Embedded Python: HIGH - executed.

**Research date:** 2026-11-30
**Valid until:** 2026-12-14 (the container image is pinned; only the local data state can drift)
