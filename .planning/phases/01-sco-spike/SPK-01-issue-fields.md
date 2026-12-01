# SPK-01: Issue fields, severity and urgency bands, payload limits

Observed 2026-12-01 against `sco-ce-setup-sco-1` (IRIS 2026.1, namespace `SC`). Facts only: every cell was read from the output of a run (`build/spike/out/issue-fields.log`, gitignored, D-09). Calls are direct `SC.Core.API.Data.IssueApiImpl.CreateIssue` ClassMethod calls with `%request` / `%response` stubs (rung 1, see `SPK-01-issue-lifecycle.md`).

Base body B used in every case: description `BasketRisk spike field test`, triggerType `API`, triggerObjectId `BasketRisk-spike`, impactedObjectType `Product`, impactedObjectId `PART001`, severity 2, status `open`, plus the `uid` `BasketRisk-spike-<case>`.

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

