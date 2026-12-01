# SPK-01: SCO issue lifecycle from ObjectScript

Observed 2026-11-30 against `sco-ce-setup-sco-1` (IRIS 2026.1, namespace `SC`). Facts only: every claim below was observed by running the call and reading its output. Spike scripts live in gitignored `build/spike/` (D-09); the calls are reproduced here as ObjectScript lines fed to `iris session iris -U SC`.

## Tracer

Rung used (D-01): **rung 1**, the direct ClassMethod call `SC.Core.API.Data.IssueApiImpl.CreateIssue` with `%request` / `%response` stubs. `source` was accepted on create, so no `UpdateIssue` detour and no raw `SC.Data.Issue` write was needed.

Stubs required before every call:

```objectscript
set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
```

### Finding that changed the plan's tracer body

The tracer body in the plan (uid, description, triggerType `API`, severity, source) is **rejected** with a 404 and creates nothing. Same answer through REST `POST /api/SC/scdata/v1/issues`, so it is the implementation, not the stubs:

```
RESULT create {"Status":"Error","Message":"Unable to find  with uid []"} status=404
```

`CreateIssue` requires `impactedObjectType` and `impactedObjectId`, and the impacted object must exist in `SC_Data`. Probes (each deleted afterwards):

| Body (besides `uid`) | Result |
|---|---|
| `uid` only; or `triggerType` + `severity` + `source`, no impacted fields | 404 `Unable to find  with uid []`, no row |
| `impactedObjectType=Product`, `impactedObjectId=PART001` | 201, row created |
| `impactedObjectType=Product`, `impactedObjectId=NOPE999` | 404 `No Product with uid [NOPE999] was found.` |
| any body with an unknown field (`bogusField`) | 400 `Failed to import json: ERROR #9404: Unexpected field in input, bogusField, using class base mapping.` |

Other facts from the same probes:

- A **successful** `CreateIssue` returns a **string** holding the JSON of the created issue (`$isobject(r)=0`), with `%response.Status = 201`. A **failure** returns a `%DynamicObject` `{"Status":"Error","Message":...}`. Callers must test `$isobject(r)` before calling `r.%ToJSON()`.
- `source` is accepted on create (RESEARCH A1 answered: yes, even though it is not in the OpenAPI `issue` schema). Unknown fields are rejected (RESEARCH Pitfall 2 confirmed).
- `triggerType=API` is accepted when the impacted fields are present.
- The success body does not echo `ID`; `GetIssueById` adds `ID`.

### Final tracer calls (pasted output from `build/spike/out/issue-tracer.log`)

```
RESULT create {"recordCreatedTime":"2026-11-30T23:47:25.712Z","lastUpdatedTime":"2026-11-30T23:47:25.712Z","uid":"BasketRisk-spike-tracer","description":"BasketRisk spike tracer issue","triggerType":"API","impactedObjectType":"Product","impactedObjectId":"PART001","source":"BasketRisk-spike","severity":3,"status":"open"} isobject=0 status=201
RESULT get {"ID":"6","recordCreatedTime":"2026-11-30T23:47:25.712Z","lastUpdatedTime":"2026-11-30T23:47:25.712Z","uid":"BasketRisk-spike-tracer",...,"source":"BasketRisk-spike","severity":3,"status":"open"} code=200
OBS create count=1
STEP-OK create
@@SQL prefix=1 source=1 total=1
@@CUBE facts=1
@@RESTLIST source=1 nomatch=0
@@REST uid=BasketRisk-spike-tracer http=200 status=open severity=3 urgency= source=BasketRisk-spike dlen=29 ilen=0
@@WB uid=BasketRisk-spike-tracer http=200 status=Open severity=High urgency= dlen=29 ilen=0
RESULT delete {"Status":"Success","Message":"Successfully deleted Issue with uid [BasketRisk-spike-tracer]. "} status=200
OBS delete count=0
STEP-OK delete
@@SQL prefix=0 source=0 total=0
@@CUBE facts=1
@@RESTLIST source=0 nomatch=0
TRACER-OK
```

- SCO REST and the Workbench read model (`GET http://localhost:3000/api/issues/{uid}`, bearer token read from `/config.json` per run, not recorded) both answered 200 for the new issue. The Workbench shows severity 3 as the band `High` and status as the label `Open`.
- `DeleteIssue` really removes the row (A5 answered for the row; cube effect is in the lifecycle sections below).
- `@@CUBE facts`: the Issue cube fact table was 0 before the spike. It read 1 at the first read-back after the exploratory create probes (all spike rows already deleted) and stayed 1 through the tracer's create and delete. Whether it is a leftover fact is examined in `## Delete and Issue cube`.

### Shape of the REST list body

`GET /api/SC/scdata/v1/issues?source=BasketRisk-spike` returns a **JSON array** of issue objects (no `ID`, no `latestAnalysis`); `GET /issues/{uid}` returns one object and adds `ID`:

```
[{"uid":"BasketRisk-spike-tracer","description":"BasketRisk spike tracer issue","triggerType":"API","impactedObjectType":"Product","impactedObjectId":"PART001","source":"BasketRisk-spike","severity":3,"status":"open","recordCreatedTime":"2026-11-30T23:47:33.195Z","lastUpdatedTime":"2026-11-30T23:47:33.195Z"}]
```

The filter on `source` is honoured: a non-matching value (`BasketRisk-nomatch`) returned `[]` (`nomatch=0`), so the filter is not silently ignored for this attribute.

## API surface used

All calls are direct ClassMethod calls from `iris session iris -U SC` (rung 1). Signatures as read from the container in research; bodies are deployed and unreadable, so every behavior below was observed.

| Class | Method | Used for |
|---|---|---|
| `SC.Core.API.Data.IssueApiImpl` | `CreateIssue(body As %DynamicObject) As %DynamicObject` | create |
| | `UpdateIssue(issueId As %String, body As %DynamicObject) As %DynamicObject` | partial update |
| | `SyncIssue(issueId As %String, body As %DynamicObject) As %DynamicObject` | full replace of an existing issue |
| | `DeleteIssue(issueId As %String) As %DynamicObject` | delete |
| | `GetIssueById(issueId As %String, Output statusCode As %Numeric) As %DynamicObject` | read one |
| `SC.Core.API.KPI.IssueApiImpl` | `CloseIssue(issueId As %String, body As %DynamicObject, Output statusCode As %Numeric) As %DynamicAbstractObject` | close |

- **Stub requirement:** `%request` and `%response` must exist before every call (`set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()`). Re-creating `%response` before each call avoids reading a stale status.
- **`issueId` is the issue `uid`** for `UpdateIssue`, `SyncIssue`, `DeleteIssue`, `GetIssueById` and **`CloseIssue`**. `CloseIssue` answered 200 with the uid; the numeric `ID` retry branch was never needed (`OBS close-L1 by-uid code=200`, numeric ID was 10).
- **Return shapes differ by outcome.** Success of `CreateIssue` and `UpdateIssue` (and `SyncIssue`) returns a **string** holding the issue JSON, with `%response.Status` `201` for create and `200 OK` for update and sync. Failures return a `%DynamicObject` `{"Status":"Error","Message":...}` with the HTTP-style code in `%response.Status`. `DeleteIssue` and `CloseIssue` return an object `{"Status":"Success","Message":...}` on success. Always test `$isobject(r)` before `r.%ToJSON()`.
- **Required on create:** `uid`, plus `impactedObjectType` and `impactedObjectId` naming an object that exists in `SC_Data` (see `## Tracer`). Unknown JSON fields are rejected with 400.
- **Accepted on create** (verified in the lifecycle run): `description`, `triggerType`, `triggerObjectId`, `severity`, `urgency`, `source`, `impactedObjectType`, `impactedObjectId`. `status`, `resolutionType`, `resolutionNote` and `closeTime` were accepted on `UpdateIssue`. Size limits, `issueData`, `issueCategory`, `issueRegion` and the full field table belong to plan 01-02.

## Create, update, sync

Each call as one line, with the pasted result. Columns of the `SELECT * FROM SC_Data.Issue` dump in order: `ID, closeTime, description, impactedObjectId, impactedObjectType, issueCategory, issueData, issueRegion, lastUpdatedTime, processName, recordCreatedTime, resolutionNote, resolutionType, resolutionUser, severity, source, status, triggerObjectId, triggerType, uid, urgency` (empty cells are blank in the pasted rows).

1. `CreateIssue(L1)` with uid `BasketRisk-spike-life-1`, description `BasketRisk spike lifecycle issue`, triggerType `API`, triggerObjectId `BasketRisk-spike`, impactedObjectType `Product`, impactedObjectId `PART001`, severity 2, urgency 2, source `BasketRisk-spike`:
   ```
   RESULT create-L1 {"recordCreatedTime":"2026-11-30T23:49:09.188Z","lastUpdatedTime":"2026-11-30T23:49:09.188Z","uid":"BasketRisk-spike-life-1","description":"BasketRisk spike lifecycle issue","triggerType":"API","triggerObjectId":"BasketRisk-spike","impactedObjectType":"Product","impactedObjectId":"PART001","source":"BasketRisk-spike","severity":2,"urgency":2,"status":"open"} status=201
   DUMP L1-after-create
   10		BasketRisk spike lifecycle issue	PART001	Product				2026-11-30 23:49:09.188		2026-11-30 23:49:09.188				2	BasketRisk-spike	open	BasketRisk-spike	API	BasketRisk-spike-life-1	2
   ```
   `status` defaulted to `open`. `closeTime`, `issueCategory`, `issueData`, `issueRegion`, `processName`, `resolution*` stayed empty.
2. `UpdateIssue(L1, {"severity":4})`: **partial update.** `description`, `urgency`, `source`, `triggerObjectId` and the rest survived; only `severity` and `lastUpdatedTime` changed.
   ```
   RESULT update-L1-severity4 {"recordCreatedTime":"2026-11-30T23:49:09.188Z","lastUpdatedTime":"2026-11-30T23:49:09.189Z","uid":"BasketRisk-spike-life-1","description":"BasketRisk spike lifecycle issue",...,"severity":4,"urgency":2,"status":"open"} status=200 OK
   DUMP L1-after-update
   10		BasketRisk spike lifecycle issue	PART001	Product				2026-11-30 23:49:09.189		2026-11-30 23:49:09.188				4	BasketRisk-spike	open	BasketRisk-spike	API	BasketRisk-spike-life-1	2
   ```
   Read-back right after: `@@REST uid=BasketRisk-spike-life-1 http=200 status=open severity=4 urgency=2 source=BasketRisk-spike dlen=32 ilen=0` and `@@WB uid=BasketRisk-spike-life-1 http=200 status=Open severity=High urgency=Medium dlen=32 ilen=0`. The Workbench shows severity 4 as `High` and urgency 2 as `Medium` (it showed severity 3 as `High` and, for L2 with severity 2, `Medium`).
3. `SyncIssue("BasketRisk-spike-life-sync", <full body with uid>)` on a uid that does not exist: **not an upsert.**
   ```
   RESULT sync-new {"Status":"Error","Message":"Issue with uid BasketRisk-spike-life-sync does not exist."} status=404
   OBS sync-new created=0 getcode=404
   ```
4. `SyncIssue(L1, {"severity":3})` (body without `uid`): refused, nothing changed.
   ```
   RESULT sync-L1-severity3 {"Status":"Error","Message":"uid can not be updated or overwritten"} status=400
   ```
5. Extra probe (not in the plan, run to answer what `SyncIssue` is): issue L3 created with description and urgency, then `SyncIssue(L3, {uid, triggerType, impactedObjectType, impactedObjectId, severity 3, source})`. It is a **full replace**: every field absent from the body was cleared, including `description`, `urgency`, `triggerObjectId` and **`status`, which became empty instead of `open`**.
   ```
   RESULT sync-L3-full-body-no-description {"recordCreatedTime":"2026-11-30T23:53:20.348Z","lastUpdatedTime":"2026-11-30T23:53:20.418Z","uid":"BasketRisk-spike-life-3","triggerType":"API","impactedObjectType":"Product","impactedObjectId":"PART001","source":"BasketRisk-spike","severity":3} status=200 OK
   DUMP L3-after-sync
   12			PART001	Product				2026-11-30 23:53:20.418		2026-11-30 23:53:20.348				3	BasketRisk-spike			API	BasketRisk-spike-life-3
   ```
   (`status`, `description`, `urgency`, `triggerObjectId` blank.) A body that carries the issue's own `uid` is accepted by `SyncIssue` and by `UpdateIssue` (`update-L3-with-uid-in-body` answered 200 OK).

Answer to RESEARCH Open Question about update semantics: `UpdateIssue` is partial, `SyncIssue` is a full replace of an existing issue and needs the uid in its body.

## Background task effects

`SC_MasterTask` runs every minute. Each issue was dumped before and after a 75-second wait, with no call of ours in between:

- After create/update: `L1-after-update` (lastUpdatedTime `23:49:09.189`) versus `L1-after-wait` 75 s later: the rows are identical in all 21 columns. No `processName`, `issueData`, `issueCategory`, `issueRegion` or `urgency` change appeared; no analysis run was visible in the row.
- After close: `L1-after-close` (lastUpdatedTime `23:50:24.792`, status `closed`) versus `L1-after-wait2` 75 s later: identical. `L2-after-update-closed` versus `L2-after-wait2`: identical.
- Closed issues were not removed or altered by any background task within the two 75-second windows (about 75 to 150 seconds after the close). Whether `CleanUpIssues` acts after a longer age is **not known**: only these short windows were observed.

## Close routes compared

Both closes were observed on a fresh issue, then dumped. `closeTime` stayed empty on both routes.

| Route | status | closeTime | resolutionType | resolutionUser | resolutionNote |
|---|---|---|---|---|---|
| `CloseIssue(L1, {"comment":"BasketRisk spike close via CloseIssue"})` | `closed` | empty | `manual` | empty | `BasketRisk spike close via CloseIssue` (the comment) |
| `UpdateIssue(L2, {"status":"closed","resolutionType":"noLongerValid","resolutionNote":"zone normalised (spike)"})` | `closed` | empty | `noLongerValid` | empty | `zone normalised (spike)` |

```
RESULT close-L1-by-uid {"Status":"Success","Message":"Successfully closed issue with id [BasketRisk-spike-life-1]. "} status=200 OK
OBS close-L1 by-uid code=200
DUMP L1-after-close
10		BasketRisk spike lifecycle issue	PART001	Product				2026-11-30 23:50:24.792		2026-11-30 23:49:09.188	BasketRisk spike close via CloseIssue	manual		4	BasketRisk-spike	closed	BasketRisk-spike	API	BasketRisk-spike-life-1	2
RESULT update-L2-closed {"recordCreatedTime":"2026-11-30T23:50:24.836Z",...,"severity":2,"urgency":2,"status":"closed","resolutionType":"noLongerValid","resolutionNote":"zone normalised (spike)"} status=200 OK
DUMP L2-after-update-closed
11		BasketRisk spike lifecycle issue	PART001	Product				2026-11-30 23:50:24.836		2026-11-30 23:50:24.836	zone normalised (spike)	noLongerValid		2	BasketRisk-spike	closed	BasketRisk-spike	API	BasketRisk-spike-life-2	2
```

Read-back after both closes: `@@REST uid=BasketRisk-spike-life-1 http=200 status=closed severity=4 ...`, `@@WB uid=BasketRisk-spike-life-1 http=200 status=Closed severity=High urgency=Medium ...`, `@@REST uid=BasketRisk-spike-life-2 http=200 status=closed ...`, `@@WB uid=BasketRisk-spike-life-2 http=200 status=Closed severity=Medium urgency=Medium ...`.

Facts:
- `CloseIssue` fixes `resolutionType` at `manual`; it cannot produce `noLongerValid`. `UpdateIssue` with `status=closed` can set `noLongerValid` (the class documentation's meaning for "the condition that raised the issue no longer holds").
- Neither route sets `closeTime` or `resolutionUser`. `closeTime` **can** be set by `UpdateIssue` (extra probe): `{"status":"closed","closeTime":"2026-11-30T23:55:00.000Z"}` was accepted and stored as `closeTime = 2026-11-30 23:55:00`.
- Both closes were visible through SCO REST (`status=closed`), SQL, and the Workbench read model (`status=Closed`).
- The `CloseIssue` REST route `POST /api/SC/scbi/v1/closeissue/{uid}` was not needed and not exercised.

## Update and reopen after close

Run on L1 after it had been closed with `CloseIssue` (and after a 75-second wait):

```
RESULT update-L1-after-close-severity5 {"recordCreatedTime":"2026-11-30T23:49:09.188Z","lastUpdatedTime":"2026-11-30T23:51:40.445Z","uid":"BasketRisk-spike-life-1",...,"severity":5,"urgency":2,"status":"closed","resolutionType":"manual","resolutionNote":"BasketRisk spike close via CloseIssue"} status=200 OK
DUMP L1-after-update-after-close
10		BasketRisk spike lifecycle issue	PART001	Product				2026-11-30 23:51:40.445		2026-11-30 23:49:09.188	BasketRisk spike close via CloseIssue	manual		5	BasketRisk-spike	closed	BasketRisk-spike	API	BasketRisk-spike-life-1	2
RESULT update-L1-reopen {"recordCreatedTime":"2026-11-30T23:49:09.188Z","lastUpdatedTime":"2026-11-30T23:51:40.446Z","uid":"BasketRisk-spike-life-1",...,"severity":5,"urgency":2,"status":"open","resolutionType":"manual","resolutionNote":"BasketRisk spike close via CloseIssue"} status=200 OK
DUMP L1-after-reopen
10		BasketRisk spike lifecycle issue	PART001	Product				2026-11-30 23:51:40.446		2026-11-30 23:49:09.188	BasketRisk spike close via CloseIssue	manual		5	BasketRisk-spike	open	BasketRisk-spike	API	BasketRisk-spike-life-1	2
```

- `UpdateIssue` is **accepted on a closed issue** (severity 4 became 5, status stayed `closed`).
- **Reopen works:** `UpdateIssue(uid, {"status":"open"})` moved the issue from `closed` back to `open` with the same uid and ID.
- The close data is **not cleared on reopen**: `resolutionType=manual` and the old `resolutionNote` remained on the open issue.

## Delete and Issue cube

```
RESULT delete-L1 {"Status":"Success","Message":"Successfully deleted Issue with uid [BasketRisk-spike-life-1]. "} status=200
RESULT delete-L2 {"Status":"Success","Message":"Successfully deleted Issue with uid [BasketRisk-spike-life-2]. "} status=200
RESULT delete-sync-absent {"Status":"Error","Message":"No Issue with uid [BasketRisk-spike-life-sync] was found."} status=404
OBS prefix-after-delete 0
```

- `DeleteIssue` removes the row whatever its status (open, closed or reopened). A delete on an absent uid answers 404 with an error object. The final read-back showed `@@SQL prefix=0 source=0 total=0`: `SC_Data.Issue` is back to 0 rows (D-02).
- Issue cube fact table `SC_Core_Analytics_Cube_IssueCube.Fact` (baseline 0 before the spike):

| Moment | facts |
|---|---|
| start of the lifecycle run (0 issues; a debug issue had been deleted a few seconds earlier) | 1 |
| after create L1 and update (1 issue) | 1 |
| right after create L2 and the close of L1 (2 issues) | 1 |
| right after deleting L1, L2 (0 issues) | 2 |
| 75 s later | 0 |
| final read-back, 0 issues | 0 |

  The fact count lags the table: with 0 issues it read 1 and then 2 right after the deletes, and it reached 0 within one 75-second wait. Do not infer a one-to-one issue-to-fact relation from these numbers; what is observed is that the cube follows the table within about one background cycle and ended at 0 after cleanup.

## Gaps and fallbacks (D-01)

| Operation | Rung used | Notes |
|---|---|---|
| create | 1 (direct `CreateIssue`) | needed `impactedObjectType` + `impactedObjectId` of an existing object, not in the plan's tracer body; `source` accepted on create, so rung 2 was not needed |
| update | 1 (`UpdateIssue`) | partial |
| sync | 1 (`SyncIssue`) | full replace, existing issues only |
| close | 1 (`CloseIssue` by uid) | always `resolutionType=manual`; `UpdateIssue status=closed` is the only route that set `noLongerValid` |
| reopen | 1 (`UpdateIssue status=open`) | works; close data stays |
| delete | 1 (`DeleteIssue`) | works |
| read | 1 (`GetIssueById`, SQL, REST, Workbench) | |

No rung 2, 3 or 4 was used. The REST POST create (rung 3) returns the same 404 as the direct call for a body without impacted fields, which shows the requirement is in the implementation, not in the terminal stubs. No gap forced a raw `SC.Data.Issue` write.

## Security notes

- Direct ClassMethod calls from the terminal run with the terminal user's privileges and **skip** the `SC_Data_API:WRITE` and `SC_BI_API:WRITE` checks that the REST routes enforce (`x-ISC_RequiredResource` in the spec). That is acceptable for this local spike. Phase 2's `BasketRisk.Issue.Operation` runs inside the production, so what it may do is set by the production's user, not by this terminal session; Phase 2 should not rely on the terminal's privileges.
- The Workbench bearer token is read from `GET /config.json` on every read-back run and is never printed or stored in this file or in the logs; the scripts use the documented local `superuser` account only.
- Output, scripts and logs live in gitignored `build/` (D-09); only this notes file is committed.

## Open questions for the author

1. **Closed issues and re-alerting (ISS-04):** reopen works and update-after-close is accepted, and close data (`resolutionType`, `resolutionNote`) is not cleared on reopen. Should Phase 2 reopen the same issue when a zone goes back above its limit, or raise a new issue? If it reopens, should it clear `resolutionType` and `resolutionNote` itself?
2. **`resolutionType` on close:** `CloseIssue` always gives `manual`; only `UpdateIssue status=closed` can record `noLongerValid` ("zone normalised"). Which route should Phase 2 use? Also neither route sets `closeTime`; `UpdateIssue` can set it. Should Phase 2 set `closeTime` itself?
3. **Impacted object requirement:** `CreateIssue` only accepts an issue whose `impactedObjectType`/`impactedObjectId` point at an existing `SC_Data` object. A warehouse zone is not an `SC_Data` object, so Phase 2's discuss needs to choose what an issue's impacted object is (for example a product, or a `Location` row if zones are represented there). This contradicts RESEARCH, which listed only `uid` as required.
4. **`SyncIssue` clears omitted fields, including `status`:** if Phase 2 ever uses it, `status` must be sent or it ends up empty. `UpdateIssue` avoids this.
5. **Contradiction with RESEARCH:** RESEARCH expected `CreateIssue` to need only the documented fields. It also expected the closed-issue clean-up to be a risk to "one issue per zone"; within about 150 seconds of closing nothing removed the closed issue, but longer-term behavior of `CleanUpIssues` remains unobserved.
6. **Severity direction** is not settled here: the Workbench banded severity 4 and 3 as `High` and 2 as `Medium`. The severity 1 versus 5 comparison is in 01-02.
