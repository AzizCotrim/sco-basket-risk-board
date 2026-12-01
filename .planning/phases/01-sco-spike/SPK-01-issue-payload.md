# SPK-01: Issue payload size and format (D-03)

Observed 2026-12-01 against `sco-ce-setup-sco-1` (IRIS 2026.1, namespace `SC`). Facts only; every number was read from `build/spike/out/issue-payload.log` (gitignored, D-09). Create, update and close are direct `SC.Core.API.Data.IssueApiImpl` / `SC.Core.API.KPI.IssueApiImpl` ClassMethod calls (rung 1). All test issues were deleted through `DeleteIssue` at the end of the run.

Limits of the columns, from the class source: `description` MAXLEN 128, `issueData` MAXLEN 512, `resolutionNote` MAXLEN 512.

## Payload built from SC_Data

Built by parameterized `%SQL.Statement` only (values bound with `?`), for the soft items `PART001`, `PART003`, `PART004`, `PART005`, `PART006`: their lots from `SC_Data.ProductInventory` (ordered by `expirationDate`), the baskets using them from `SC_Data.BOM`, and for each distinct basket the first 10 lines of `SC_Data.SalesOrderLine`. Orders are not filtered by status (what is an open order is Phase 3's to define); the status value is carried for realism.

```
@@PAYLOAD lots=40 baskets=12 orders=50 length=8861
```

- 40 lot entries, 12 item-to-basket pairs (5 distinct baskets), 50 order lines (10 lines for each of the 5 distinct baskets).
- Compact JSON length L = 8861 characters, about 17 times the 512-character limit of `issueData`.
- First 300 characters:

```
{"lots":[{"item":"PART001","lot":"179458b8-4e8d-4c9a-9d5d-e45fe68c8012","qty":10,"exp":"2028-01-14 14:42:00"},{"item":"PART001","lot":"fcfaf48c-bf46-4329-b07e-d81b3103e5c4","qty":10,"exp":"2028-02-10 17:56:00"},{"item":"PART001","lot":"f87343b0-d275-4770-9254-e51b2d37b67b","qty":10,"exp":"2028-04-13
```

One lot entry alone is about 110 characters, so even four lots do not fit in 512 characters.

## Size cases

"Accepted" is the HTTP-style status in `%response.Status` plus a row check. "SCO REST length" and "Workbench length" are the character lengths of the field in `GET /api/SC/scdata/v1/issues/{uid}` and `GET http://localhost:3000/api/issues/{uid}`. `n/a` means no row was stored, so there was nothing to read.

| Case (uid suffix after `BasketRisk-spike-p-`) | Field | Sent length | Accepted | SCO message | Stored length | SCO REST length | Workbench length |
|---|---|---|---|---|---|---|---|
| `desc-120` (create) | description | 120 | yes, 201 | none | 120, same text | 120 | 120 |
| `desc-135` (create) | description | 135 | **no, 400** | `Failed to import json: ERROR #9406: Unexpected format for value of field, description, using class base mapping` | no row | n/a | n/a |
| `desc-1000` (create) | description | 1000 | **no, 400** | same ERROR #9406 for `description` | no row | n/a | n/a |
| `data-500` (create) | issueData | 500 | yes, 201 | none | 500, same text | 500 | 500 |
| `data-520` (create) | issueData | 520 | **no, 400** | `ERROR #9406 ... field, issueData` | no row | n/a | n/a |
| `data-full` (create) | issueData | 8861 | **no, 400** | `ERROR #9406 ... field, issueData` | no row | n/a | n/a |
| `data-json` (create) | issueData | 110 (JSON text) | yes, 201 | none | 110, exact | 110 | 110 |
| `data-update` create | issueData | 500 | yes, 201 | none | 500, same text | 500 | 500 |
| `data-update` then `UpdateIssue` | issueData | 520 | **no, 400** | `ERROR #9406 ... field, issueData` | 500 (unchanged, same text as before) | 500 | 500 |
| `note-500` (create, then `CloseIssue` comment) | resolutionNote | 500 | yes, 200 | `Successfully closed issue with id [...]` | 500, status `closed`, resolutionType `manual` | 500 | 500 |
| `note-512` (same) | resolutionNote | 512 | yes, 200 | `Successfully closed ...` | 512, status `closed`, resolutionType `manual` | 512 | 512 |
| `note-513` (same) | resolutionNote | 513 | **200 and "Successfully closed", but the issue stayed `open`** | `Successfully closed issue with id [...]` | 0, status `open`, resolutionType empty | 0, status `open` | 0, status `Open` |
| `note-600` (same) | resolutionNote | 600 | **200 and "Successfully closed", but the issue stayed `open`** | `Successfully closed issue with id [...]` | 0, status `open`, resolutionType empty | 0, status `open` | 0, status `Open` |

Pasted evidence for the two outcomes that are easy to misread:

```
OBS size BasketRisk-spike-p-desc-135 field=description sent=135 accepted=0 http=400 msg=Failed to import json: ERROR #9406: Unexpected format for value of field, description, using class base mapping stored= same-prefix= op=create
OBS size BasketRisk-spike-p-data-update field=issueData sent=520 accepted=0 http=400 msg=Failed to import json: ERROR #9406: Unexpected format for value of field, issueData, using class base mapping stored=500 same-prefix=1 op=update
OBS size BasketRisk-spike-p-note-600 field=resolutionNote sent=600 accepted=1 http=200 msg=Successfully closed issue with id [BasketRisk-spike-p-note-600].  stored=0 same-prefix=1 op=close
OBS close-state BasketRisk-spike-p-note-600 status=open resolutionType= noteLen=
OBS close-state BasketRisk-spike-p-note-513 status=open resolutionType= noteLen=
OBS close-state BasketRisk-spike-p-note-512 status=closed resolutionType=manual noteLen=512
```

Facts:

- **Over-limit values are rejected, never truncated.** `description` 120 was accepted and 135 refused (128 itself was not tried); `issueData` 500 was accepted and 520 refused; `resolutionNote` 512 was accepted and 513 was not stored (the stated MAXLEN of 512 holds exactly on the close path). No case stored a shortened version of the text sent (`same-prefix` was 1 only where the full text was stored).
- On create and update the rejection is a 400 with `ERROR #9406: Unexpected format for value of field, <name>, using class base mapping`; the message names the field and does not state the limit. A rejected update leaves the issue unchanged.
- **`CloseIssue` with a comment over 512 characters reports success but does not close the issue.** It returned `200` and `Successfully closed issue with id [...]` (the `{"Status":"Success", ...}` object), while the row stayed `open` with an empty `resolutionType` and empty `resolutionNote`. The same call with 500 or 512 characters closed the issue. A caller that trusts the success message would believe an issue is closed when it is not. This was observed on two uids (513 and 600 characters).
- The three columns are limited independently; none of them has room for the lots, baskets and orders payload (8861 characters).

## Format

`data-json`: `issueData` was a compact JSON string of 110 characters, `{"ref":"BasketRisk-spike","lots":40,"orders":50,"baskets":[5 basket ids]}`.

```
OBS size BasketRisk-spike-p-data-json field=issueData sent=110 accepted=1 http=201 msg= stored=110 same-prefix=1 op=create
OBS format uid=BasketRisk-spike-p-data-json sent=110 exact=1 parsed-baskets=5 sent-baskets=5
```

- The stored text equals the text sent character for character (`exact=1`), and parsing the stored value with `%FromJSON` returned the five basket ids again. A JSON string in `issueData` round-trips unchanged through SQL, SCO REST (110 characters) and the Workbench read model (110 characters).
- The REST and Workbench responses return `issueData` as a string field; the JSON is inside the string, so a reader has to parse it a second time.
- The Workbench read model also carries `resolutionNote` (500 and 512 characters were returned in full), `latestAnalysis` and `kpi` keys.

## Evidence for ISS-03 (Phase 3)

- The payload of lots, baskets and open orders for the five soft items was 8861 characters. The largest text any of the three columns holds is 512 characters, and an over-limit value is refused outright, so the whole impact list cannot be stored inline in `description`, `issueData` or `resolutionNote`.
- What does fit: one line of `description` up to 128 characters, and in `issueData` up to 512 characters, enough for a short JSON summary. The 110-character summary with counts and five basket ids round-tripped.
- Options seen, for the author to choose from in Phase 3 (not a choice made here): (a) a short summary in `issueData` (counts, the first few basket ids, a reference such as `BasketRisk-spike`) with the full lots to baskets to orders list kept in a BasketRisk-owned structure that the board and the Monday briefing read; (b) a key in `issueData` (for example a run id) that points to that structure; (c) several issues per zone, each carrying one slice, which the brief's "one issue per zone" decision would have to allow. How each option reads in the Workbench's Issue Management page depends on the checks in the next section.
- Because an over-limit `issueData` update is refused with a message that names the field but not the limit, Phase 2 and 3 code has to cut or summarise before calling, not rely on SCO to truncate.
- Because `CloseIssue` returns success for a comment above 512 characters without closing, Phase 2 should keep the `resolutionNote` at 512 characters or less, and check `status` after a close rather than trusting the message.

## How to view it in the Workbench

End-of-phase human check (D-03: how the SCO UI shows the payload). The demo issue is created by `build/spike/issue-payload-demo.cos` and deleted again by `build/spike/issue-final-gate.sh`.

1. Run `bash build/spike/run-cos.sh build/spike/issue-payload-demo.cos payload-demo`. This creates the issue `BasketRisk-spike-payload-demo` with a 120-character description and a 500-character `issueData` cut from the payload (the longest sizes this spike saw accepted).
2. Open http://localhost:3000 and go to Issue Management. Find `BasketRisk-spike-payload-demo` in the list and open it.
3. Read its description, `issueData` and severity in the list and in the detail pane. Compare the lengths with the table in `## Size cases` (120 and 500 are the longest accepted values observed for these two fields). Note wrapping, scrolling and any cut in the UI.
4. Run `bash build/spike/issue-final-gate.sh` to delete the demo issue and leave `SC_Data.Issue` at 0 rows.

Status of this check in the run that wrote these notes: steps 1 and 4 were run by the executor. Right after step 1 the issue read back through SCO REST and the Workbench API with `dlen=120 ilen=500` and severity `High` (severity 3), matching the table above, and step 4 ended with `ISSUE-GATE-OK` and 0 rows. The visual part (steps 2 and 3: how the Issue Management page wraps, scrolls or cuts a 500-character `issueData`) was **not** looked at by the executor and is still open for the author; the demo issue is gone, so rerun step 1, look, then run step 4.
