---
phase: 01-sco-spike
plan: 01
subsystem: sco-issue-api
tags: [objectscript, sco, issues, spike, iris]

requires: []
provides:
  - "Observed behavior of create, update, sync, close, reopen and delete on SC_Data.Issue through SC.Core.API.Data.IssueApiImpl and SC.Core.API.KPI.IssueApiImpl"
  - "Gitignored spike harness in build/spike (runner, read-back, tracer, lifecycle)"
affects: [01-02, phase-02-humidity-production, phase-03-impact]

actuals:
  tokens: 9700
  tasks: 2
  commits: 1
plan_head_before: 8896ae300373a638fe828f15b1e48674bcbf7226
plan_head_after: a75a40a9bc905009ad79d1d1858c178341cd50ef

tech-stack:
  added: []
  patterns:
    - "Direct ClassMethod calls on %REST.Impl classes with %request/%response stubs, reading both the return value and %response.Status"
    - "Static .cos files fed to iris session; runner fails on IRIS runtime errors, STEP-FAIL or missing SCRIPT-END"

key-files:
  created:
    - .planning/phases/01-sco-spike/SPK-01-issue-lifecycle.md
  modified: []

key-decisions:
  - "Fallback rung 1 (direct official API call) covered create, update, sync, close, reopen and delete; no raw SC.Data.Issue write needed"
  - "Spike marker is source=BasketRisk-spike plus uid prefix BasketRisk-spike-; processName never set"

requirements-completed: [SPK-01]

coverage:
  - id: D1
    description: "Create, update, close and delete of an SCO issue from ObjectScript, each state visible through SCO REST, SQL and the Workbench read model"
    requirement: SPK-01
    verification:
      - kind: integration
        ref: "bash build/spike/issue-tracer.sh (TRACER-OK) and bash build/spike/issue-lifecycle.sh (LIFECYCLE-OK)"
        status: pass
    human_judgment: false
  - id: D2
    description: "SPK-01-issue-lifecycle.md findings for Phase 2 (close routes, reopen, sync semantics, cube lag, open questions)"
    verification: []
    human_judgment: true
    rationale: "Content quality of the findings and the open questions for the author need a human read"

duration: 21min
completed: 2026-12-01
status: complete
---

# Phase 1 Plan 01: SCO Issue Lifecycle Summary

**An SCO issue can be created, updated, closed (two routes), reopened and deleted from ObjectScript through the official `SC.Core.API.*` ClassMethods, with each state visible through SCO REST, SQL and the Workbench read model, and `SC_Data.Issue` returned to 0 rows.**

## Performance

- **Duration:** 21 min (2026-11-30T23:45:02Z to 2026-12-01T00:05:55Z), including three 75-second background-task waits
- **Tasks:** 2 (1 tracer, 1 auto)
- **Files:** 1 committed notes file; 11 gitignored scripts in `build/spike/`

## Accomplishments

- Tracer slice: ObjectScript `CreateIssue` -> read back through SCO REST (`@@REST ... http=200`) and Workbench (`@@WB ... http=200`) -> `DeleteIssue` -> 0 rows (`TRACER-OK`).
- Full lifecycle (`LIFECYCLE-OK`): partial `UpdateIssue`, `SyncIssue` semantics, `CloseIssue` versus `UpdateIssue status=closed`, update and reopen after close, delete, Issue cube lag.
- Findings written to `SPK-01-issue-lifecycle.md` with ten required headings and pasted output, no credentials.

## Facts 01-02 reads

- **Fallback rung used:** rung 1 (direct ClassMethod call with `%request`/`%response` stubs) for every operation.
- **`source` accepted on create:** yes.
- **`CloseIssue` identifier:** the issue `uid` (the numeric `ID` retry was not needed).
- **Reopen works:** yes, `UpdateIssue(uid, {"status":"open"})`; `resolutionType` and `resolutionNote` are not cleared. `UpdateIssue` is accepted on a closed issue.
- `UpdateIssue` is partial; `SyncIssue` is a full replace of an existing issue (clears omitted fields including `status`, needs `uid` in the body, not an upsert).
- `CloseIssue` always sets `resolutionType=manual`; only `UpdateIssue status=closed` produced `noLongerValid`. Neither sets `closeTime`; `UpdateIssue` can.
- Workbench bands: severity 3 and 4 show `High`, severity 2 shows `Medium`; urgency 2 shows `Medium`. Direction settled in 01-02.
- Issue cube facts lag the table by about one background cycle and ended at 0.

## Task Commits

1. **Task 1 (tracer) and Task 2 (lifecycle):** `a75a40a` - `docs(01-01): SCO issue lifecycle findings from ObjectScript (SPK-01)`. Both tasks produce one committed file (the notes file); all scripts live in gitignored `build/` (D-09), so there is a single task-level commit instead of one per task.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Plan's tracer body is rejected by CreateIssue**
- **Found during:** Task 1
- **Issue:** The body without impacted fields returns 404 `Unable to find  with uid []` and creates nothing, also through REST POST. `CreateIssue` requires `impactedObjectType` and `impactedObjectId` naming an existing `SC_Data` object.
- **Fix:** Added `impactedObjectType=Product`, `impactedObjectId=PART001` to the tracer and lifecycle bodies; documented the finding and a probe table.
- **Files modified:** `build/spike/issue-tracer-create.cos`, `build/spike/issue-life-*.cos` (gitignored)
- **Commit:** a75a40a (notes)

**2. [Rule 1 - Bug] Success return is a string, not an object**
- **Found during:** Task 1
- **Issue:** `r.%ToJSON()` raised `<INVALID OREF>` because a successful create/update returns a JSON string.
- **Fix:** All `.cos` files guard with `$isobject(r)`.

**3. [Rule 2 - Extra probe] SyncIssue and closeTime**
- Ran `build/spike/issue-life-extra.cos` to answer what `SyncIssue` is and whether `closeTime` can be set; the L3 issue was deleted.

### Process notes

- The commit guard first blocked work on `main` (protected). The coordinator moved the run to `gsd/phase-01-sco-spike`; the guard then passed (`is-protected` false). Protection config was not changed.
- Per-task commits collapsed into one because the only committable artifact is the notes file.
- Exploratory probe issues were created and deleted along the way; the table ended at 0 rows.

**Total deviations:** 3 (2 auto-fixed bugs, 1 extra probe). **Impact:** none on scope; Phase 2 learns that issues need an existing impacted object.

## Issues Encountered

None blocking. Open questions for the author are recorded in the notes file (reopen versus new issue, close route and `closeTime`, what a zone's impacted object is, `SyncIssue` clearing `status`).

## Known Stubs

None.

## Threat Flags

None. Direct ClassMethod calls skip the REST `SC_Data_API:WRITE` / `SC_BI_API:WRITE` checks (T-01-04, accepted and recorded under Security notes).

## Next Phase Readiness

Ready for 01-02 (field table, severity direction, payload size).

## Self-Check: PASSED

- `.planning/phases/01-sco-spike/SPK-01-issue-lifecycle.md` exists and is committed in `a75a40a`.
- `bash build/spike/issue-readback.sh 0` exits 0; `git ls-files build src` is empty.
