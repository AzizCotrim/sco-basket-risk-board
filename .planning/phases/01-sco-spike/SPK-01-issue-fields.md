# SPK-01: Issue fields, severity and urgency bands, payload limits

Observed 2026-12-01 against `sco-ce-setup-sco-1` (IRIS 2026.1, namespace `SC`). Facts only: every cell was read from the output of a run (`build/spike/out/issue-fields.log`, gitignored, D-09). Calls are direct `SC.Core.API.Data.IssueApiImpl.CreateIssue` ClassMethod calls with `%request` / `%response` stubs (rung 1, see `SPK-01-issue-lifecycle.md`).

Base body B used in every case: description `BasketRisk spike field test`, triggerType `API`, triggerObjectId `BasketRisk-spike`, impactedObjectType `Product`, impactedObjectId `PART001`, severity 2, status `open`, plus the `uid` `BasketRisk-spike-<case>`.

## The 21 columns of SC_Data.Issue

One row per column of `SC_Data.Issue`, in the order of the RESEARCH list. Every cell comes from the runs recorded in this file, `SPK-01-issue-payload.md` and `SPK-01-issue-lifecycle.md` (referred to as 01-01).

| # | Column | SQL type and limit | Filled by | Value used in spike | Accepted values (observed) | What SCO does with it |
|---|---|---|---|---|---|---|
| 1 | `ID` | bigint, not null | SCO | not sent; read back as 6, 10, 11, 12 in 01-01 | auto id; returned by `GetIssueById`, not echoed by the create response | SCO assigns it from a counter; it is not needed by any API call, which all take the `uid`. |
| 2 | `closeTime` | timestamp | us (create or update); no close route sets it | `2026-12-11T08:00:00Z` on create; `2026-11-30T23:55:00.000Z` on `UpdateIssue` (01-01) | ISO text accepted on create and on update | Stored as `2026-12-11 08:00:00` (no milliseconds, no zone). Setting it on an open issue did not close it. Neither `CloseIssue` nor `UpdateIssue status=closed` fills it (01-01). |
| 3 | `description` | varchar(128) | us | `BasketRisk spike field test`; 120 characters from the payload | up to 120 characters observed accepted | 135 and 1000 characters were refused with 400 `ERROR #9406` on `description`; nothing is truncated. The Workbench read model returns the stored text in full. |
| 4 | `impactedObjectId` | varchar(64) | us | `PART001` | id of an existing `SC_Data` object | Required with the type: absent gives 404 `Unable to find  with uid []`; `NOPE999` gives 404 `No Product with uid [NOPE999] was found.` (01-01). |
| 5 | `impactedObjectType` | varchar(64) | us | `Product` | `Product` accepted; other types not exercised | Required with the id; the pair is looked up in `SC_Data`, so a warehouse zone cannot be an impacted object unless it exists there. |
| 6 | `issueCategory` | varchar(64) | us | `BasketRisk-spike` | any text up to 64 characters (class: no predefined values) | Accepted on create and stored as sent. No background change or Workbench band was seen. |
| 7 | `issueData` | varchar(512) | us | `spike issueData text`; 500 characters; a 110-character JSON string | text up to 500 characters observed; JSON text round-trips exactly | 520 and 8861 characters refused with 400 `ERROR #9406` on create; 520 refused on update, issue unchanged. SCO REST and Workbench return the full stored string. Not changed by the background task in 75-second windows (01-01). |
| 8 | `issueRegion` | varchar(32) | us | `spike` | short text accepted; the 32-character limit was not probed | Accepted on create and stored as sent. |
| 9 | `lastUpdatedTime` | timestamp | SCO | not sent | set by SCO | Set at create and moved on every update, close or reopen (01-01 dumps); not sent by us in any case. |
| 10 | `processName` | varchar(64) | not exercised | never set | not exercised | Not set by design (RESEARCH A3): the field may belong to SCO's analysis workflow and the spike did not want to trigger it. |
| 11 | `recordCreatedTime` | timestamp | SCO | not sent | set by SCO | Set at create and unchanged by update, close or reopen (01-01 dumps). |
| 12 | `resolutionNote` | varchar(512) | both: us on create/update, `CloseIssue` comment | `spike note` on create; close comments of 500, 512, 513 and 600 characters | text up to 512 characters | `CloseIssue` stores its `comment` here. With 513 or 600 characters `CloseIssue` answers 200 `Successfully closed` but the issue stays open and the note is empty. Not cleared on reopen (01-01). |
| 13 | `resolutionType` | varchar(50): manual, bpl, noLongerValid | both: us on create/update; `CloseIssue` sets `manual` | `manual` on create; `noLongerValid` via `UpdateIssue` (01-01) | `manual`, `noLongerValid` observed; `bpl` not exercised | Accepted on an open issue without closing it. `CloseIssue` always writes `manual`; only `UpdateIssue status=closed` produced `noLongerValid`. Not cleared on reopen (01-01). |
| 14 | `resolutionUser` | varchar(64) | us | `spike` | short text accepted | Accepted on create and stored as sent. Neither close route fills it (01-01). |
| 15 | `severity` | integer | us | 1, 2, 3, 5 (also 4 in 01-01) | integers 1 to 5 accepted and stored as sent; other values not probed | Workbench band: 1 `Low`, 2 `Medium`, 3 to 5 `High`. Direction is in conflict across SCO sources; see the section on severity and urgency. The mapping from humidity alert/critical is Phase 2's to decide. |
| 16 | `source` | varchar(64) | us | `BasketRisk-spike` | any text up to 64 characters | Accepted on create although not in the OpenAPI schema; the REST list filter `?source=` honours it (01-01). |
| 17 | `status` | varchar(50): open, workflow, workflow action triggered, workflow action success, workflow action error, closed | SCO default `open`, then us or `CloseIssue` | `open` sent on create | `open` and `closed` observed; the workflow values were not exercised | Defaults to `open`. `CloseIssue` and `UpdateIssue status=closed` set `closed`; `UpdateIssue status=open` reopens. `SyncIssue` without `status` leaves it empty (01-01). Workbench shows `Open` / `Closed`. |
| 18 | `triggerObjectId` | varchar(64) | us | `BasketRisk-spike` | any text up to 64 characters | Stored as sent; no lookup was observed. |
| 19 | `triggerType` | varchar(50): KPI, externalEvent, BPL, API | us | `API`; `Weather` as the negative case | `API` accepted; `KPI`, `externalEvent`, `BPL` not exercised | `Weather` refused with 400 `ERROR #9406` on `triggerType` and no row is created. |
| 20 | `uid` | varchar(256), not null, primary key | us (not generated) | `BasketRisk-spike-<case>` | text up to 256 characters; the REST and API calls identify an issue by it | Required on create. `SyncIssue` refused a body without it (`uid can not be updated or overwritten`) and accepted one carrying the issue's own uid (01-01). |
| 21 | `urgency` | integer | us | 1, 2, 5 | integers accepted and stored as sent; other values not probed | Workbench band: 1 `Low`, 2 `Medium`, 5 `High`. Not in the OpenAPI schema; accepted on create. |

## Field acceptance on create

"Accepted" is a parameterized `SELECT COUNT(*) FROM SC_Data.Issue WHERE uid = ?` after the call. "Stored value" is read back from `SC_Data.Issue` by SQL.

| Case (uid suffix) | Field sent besides B | Value sent | Accepted | http | Response message | Stored value |
|---|---|---|---|---|---|---|
| `f-base` | none (documented fields only) | - | yes | 201 | none | all B values; `source`, `urgency`, `issueData`, `issueCategory`, `issueRegion`, `resolution*`, `closeTime` empty |
| `f-source` | `source` | `BasketRisk-spike` | yes | 201 | none | `source = BasketRisk-spike` |
| `f-issuedata` | `issueData` | `spike issueData text` | yes | 201 | none | `issueData = spike issueData text` |
| `f-urgency` | `urgency` | 2 | yes | 201 | none | `urgency = 2` |
| `f-category` | `issueCategory` | `BasketRisk-spike` | yes | 201 | none | `issueCategory = BasketRisk-spike` |
| `f-region` | `issueRegion` | `spike` | yes | 201 | none | `issueRegion = spike` |
| `f-restype` | `resolutionType` | `manual` | yes | 201 | none | `resolutionType = manual`, status stayed `open` |
| `f-resuser` | `resolutionUser` | `spike` | yes | 201 | none | `resolutionUser = spike` |
| `f-resnote` | `resolutionNote` | `spike note` | yes | 201 | none | `resolutionNote = spike note` |
| `f-closetime` | `closeTime` | `2026-12-11T08:00:00Z` | yes | 201 | none | `closeTime = 2026-12-11 08:00:00`, status stayed `open` |
| `f-badtrigger` | `triggerType` (outside the VALUELIST) | `Weather` | **no** | 400 | `Failed to import json: ERROR #9406: Unexpected format for value of field, triggerType, using class base mapping` | no row |
| `f-unknown` | `zoneId` (property the class does not have) | `spike` | **no** | 400 | `Failed to import json: ERROR #9404: Unexpected field in input, zoneId, using class base mapping.` | no row |

Facts that follow from the table:

- `CreateIssue` accepts every one of the 21 columns it was given that has a JSON property, not only the nine in the OpenAPI `issue` schema: `source`, `urgency`, `issueData`, `issueCategory`, `issueRegion`, `resolutionType`, `resolutionUser`, `resolutionNote` and `closeTime` were all stored on create (RESEARCH A1 and A8: yes).
- A value outside a VALUELIST is rejected with 400 and creates no row (`triggerType=Weather`).
- A property the class does not have is rejected with 400 and creates no row (`zoneId`). A zone id therefore cannot be added as a new field; it has to go into an existing column.
- A successful create returns `201` and, as recorded in `SPK-01-issue-lifecycle.md`, a JSON string; an empty message in the table means the return was not an error object.
- `processName` was not set on purpose (RESEARCH A3): it is a field the SCO analysis workflow may own, and the spike did not want to trigger it.

## Severity and urgency as the Workbench shows them

Each issue created with source `BasketRisk-spike`, read back through `GET /api/SC/scdata/v1/issues/{uid}` (stored value) and `GET http://localhost:3000/api/issues/{uid}` (Workbench read model, the `@@WB` lines). Severity series use urgency unset; urgency series use severity 2.

| Field | Value sent | Stored value (REST and SQL) | Workbench band |
|---|---|---|---|
| severity | 1 | 1 | `Low` |
| severity | 2 | 2 | `Medium` |
| severity | 3 | 3 | `High` |
| severity | 5 | 5 | `High` |
| urgency | 1 | 1 | `Low` |
| urgency | 5 | 5 | `High` |

Pasted read-back lines:

```
@@WB uid=BasketRisk-spike-sev-1 http=200 status=Open severity=Low urgency= dlen=27 ilen=0
@@WB uid=BasketRisk-spike-sev-2 http=200 status=Open severity=Medium urgency= dlen=27 ilen=0
@@WB uid=BasketRisk-spike-sev-3 http=200 status=Open severity=High urgency= dlen=27 ilen=0
@@WB uid=BasketRisk-spike-sev-5 http=200 status=Open severity=High urgency= dlen=27 ilen=0
@@WB uid=BasketRisk-spike-urg-1 http=200 status=Open severity=Medium urgency=Low dlen=27 ilen=0
@@WB uid=BasketRisk-spike-urg-5 http=200 status=Open severity=Medium urgency=High dlen=27 ilen=0
```

Together with 01-01 (severity 4 shows `High`, urgency 2 shows `Medium`), the Workbench bands as observed are: severity 1 `Low`, 2 `Medium`, 3 to 5 `High`; urgency 1 `Low`, 2 `Medium`, 5 `High`. This is what the Workbench display layer does; SCO's own sources disagree on the direction, quoted verbatim:

- `SC.Core.Data.Internal.Issue`: "severity level (the higher the value, the more severe)"
- Workbench backend issue read model: n >= 3 -> High, n = 2 -> Medium, otherwise Low
- KPI skill `kpi-definition.md`: "1 = most critical ... 5 = least"
- `01-CONTEXT.md` D-04 wording: "severity 1-5 where 1 is most critical"

The Workbench band agrees with the class documentation ("the higher the value, the more severe") and not with the KPI skill and D-04 wording. The alert/critical mapping to severity and urgency is not decided here and belongs to Phase 2 discuss (brief decision 4).

## Cleanup state

`SC_Data.Issue` was returned to 0 rows through `DeleteIssue` only (D-01, D-02). Output of `bash build/spike/issue-final-gate.sh` after the last demo issue was deleted:

```
@@SQL prefix=0 source=0 total=0
@@CUBE facts=0
@@RESTLIST source=0 nomatch=0
@@WBCOUNTS total=0
@@CUBE-AFTER-SYNC facts=0
ISSUE-GATE-OK
```

- SQL total 0 and the Workbench `GET /api/issues/counts` total 0 agree.
- The Issue cube fact table (`SC_Core_Analytics_Cube_IssueCube.Fact`) read 5 right after the payload run's 8 test issues were deleted, and 0 immediately after the demo issue was deleted and again after a 75-second wait. As in 01-01, the facts lag the table by about one background cycle and ended at 0. No stale cube facts were left, so there is no open question about resynchronising the cube.
