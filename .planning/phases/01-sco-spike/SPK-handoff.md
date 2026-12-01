# Phase 1 handoff: SCO spike findings and open questions

Written at the end of plan 01-05. It indexes the evidence for Phases 2 to 6 and lists what only the author can answer. Nothing here decides anything: thresholds, mappings, KPI definitions and the bootstrap stay with the author. Spike scripts and logs live in gitignored `build/` (D-09); the committed evidence is the notes files below.

## Index of findings

| File | What it answers |
|---|---|
| `SKELETON.md` | The thinnest end-to-end slice through the stack (ObjectScript call, SCO issue, SCO REST and Workbench read, delete) and the architectural facts it rests on. |
| `SPK-01-issue-lifecycle.md` | Tracer, API surface, create, update, sync, close routes, reopen, delete, background-task effects, Issue cube lag, gaps per rung (D-01). |
| `SPK-01-issue-fields.md` | The 21 columns of `SC_Data.Issue` (D-04), which fields create accepts, severity and urgency bands as the Workbench shows them, cleanup state. |
| `SPK-01-issue-payload.md` | Size limits of `description`, `issueData`, `resolutionNote`, the 8861-character payload built from `SC_Data`, JSON round trip, evidence for ISS-03 (D-03). |
| `SPK-02-lots-bom.md` | Lots and BOM read from ObjectScript with bound SQL, counts against the CSVs, the D-11 integrity report, facts for Phases 3 and 4. |
| `SPK-spike-notes.md` | Embedded Python runs in the container (D-10). |
| `SPK-03-remap-verify.md` | Verifier against the live `SC_Data` schema, drops list, `HEADER_MAP` status, loader facts, load path, wipe decision (D-05 to D-08). |

Corrected D-11 wording (`SPK-02-lots-bom.md`): the BOM has 39 rows over 8 baskets and 16 components, each basket using 4 to 7 of them. "8 baskets x 16 components" in CONTEXT D-11 would be 128 rows; it is a wording slip, not a data problem. CONTEXT.md was not edited.

STATE.md concern "Embedded Python is unverified in the SCO CE image" now has evidence in `SPK-spike-notes.md`: Python 3.12.3 imports `sys` and `math` and returns a value to ObjectScript. STATE.md was not edited by this task.

## For Phase 2 (issue design, brief decision 4)

All from `SPK-01-issue-lifecycle.md` unless noted.

- **API calls, rung 1, from `iris session iris -U SC`:** create `SC.Core.API.Data.IssueApiImpl.CreateIssue(body)`; update `UpdateIssue(uid, body)`; full replace `SyncIssue(uid, body)`; delete `DeleteIssue(uid)`; read `GetIssueById(uid, .code)`; close `SC.Core.API.KPI.IssueApiImpl.CloseIssue(uid, body, .code)`. No raw `SC.Data.Issue` write was needed (D-01).
- **Identifier:** every one of these takes the issue `uid`, not the numeric `ID`. `CloseIssue` answered 200 with the uid.
- **Stubs:** `%request` and `%response` must exist before each call (`##class(%CSP.Request).%New()`, `##class(%CSP.Response).%New()`).
- **Return shapes:** success of create, update and sync returns a string holding the issue JSON; failures and delete/close return a `%DynamicObject`. Test `$isobject(r)` first. HTTP-style code is in `%response.Status`.
- **Create requirements:** `uid`, plus `impactedObjectType` and `impactedObjectId` naming an object that exists in `SC_Data`; otherwise 404. Unknown JSON fields are refused with 400. A `triggerType` outside the value list (`Weather`) is refused with 400. `source`, `urgency`, `issueData`, `issueCategory`, `issueRegion`, `resolution*` and `closeTime` are all accepted on create (`SPK-01-issue-fields.md`).
- **Update semantics:** `UpdateIssue` is partial (only the fields sent change). `SyncIssue` is a full replace of an existing issue, needs the uid in the body, is not an upsert (404 on an absent uid), and clears every omitted field including `status`.
- **Close:** `CloseIssue` fixes `resolutionType` at `manual`, stores the comment in `resolutionNote`, sets `status=closed`, and does not set `closeTime` or `resolutionUser`. `UpdateIssue` with `status=closed` can record `noLongerValid`; `UpdateIssue` can also set `closeTime`.
- **Reopen:** `UpdateIssue(uid, {"status":"open"})` moves a closed issue back to open with the same uid and ID. `UpdateIssue` is also accepted on a closed issue. Close data (`resolutionType`, `resolutionNote`) is not cleared on reopen.
- **Delete:** `DeleteIssue` removes the row whatever its status; an absent uid gives 404. `SC_Data.Issue` ended at 0 rows (D-02).
- **Background tasks:** in 75-second windows after create, update and close, no column of any issue changed without a call of ours. Closed issues were not removed within about 150 seconds of closing. Behavior after a longer age (`CleanUpIssues`) was not observed.
- **Issue cube:** its fact count lagged the table by about one background cycle and ended at 0 after every delete (`SPK-01-issue-lifecycle.md`, `SPK-01-issue-fields.md`).
- **Field limits (`SPK-01-issue-payload.md`):** `description` 128, `issueData` 512, `resolutionNote` 512. Over-limit values are refused with 400 `ERROR #9406` naming the field, never truncated. `CloseIssue` with a comment of 513 or 600 characters answers 200 "Successfully closed" but leaves the issue `open`; with 500 or 512 characters it closes.
- **Severity and urgency bands (Workbench read model):** severity 1 `Low`, 2 `Medium`, 3 to 5 `High`; urgency 1 `Low`, 2 `Medium`, 5 `High`. The sources disagree on direction; they are quoted in `SPK-01-issue-fields.md`.
- **Marker used (D-02):** `source = BasketRisk-spike`, with uids prefixed `BasketRisk-spike-`. The REST list filter `?source=` honours it. `processName` was never set.
- **Embedded Python (`SPK-spike-notes.md`):** works in the container; Python 3.12.3. Compiling a `[ Language = python ]` class through `LoadDir`, passing dynamic objects into Python and importable third-party packages were not tested.
- **Terminal privileges (`SPK-01-issue-lifecycle.md`):** direct ClassMethod calls skip the `SC_Data_API:WRITE` and `SC_BI_API:WRITE` checks that the REST routes enforce.

## For Phase 3 (impact list, ISS-03)

Evidence from `SPK-01-issue-payload.md`; the options are listed there and no choice is made here.

- The payload of lots, baskets and order lines for five soft items was 8861 characters (40 lots, 12 item-to-basket pairs, 5 distinct baskets, 50 order lines). The largest of the three text columns holds 512 characters, and an over-limit value is refused outright.
- A JSON string in `issueData` of 110 characters round-tripped exactly through SQL, SCO REST and the Workbench read model; the reader has to parse the string a second time.
- Over-limit updates leave the issue unchanged, and the refusal names the field but not the limit, so any cutting has to happen before the call.
- The Workbench Issue Management page was not looked at: how it wraps or cuts a 500-character `issueData` is still unseen (open question 8 below).

## For Phase 4 (lots and BOM)

Evidence from `SPK-02-lots-bom.md`.

- **Read pattern:** bound SQL through `%SQL.Statement` `%Prepare` and `%Execute`. Lots: `SELECT uid, productId, siteLocationId, quantity, quantityUom, expirationDate FROM SC_Data.ProductInventory WHERE productId = ? ORDER BY expirationDate`. BOM: `SELECT productId, itemId, quantity, unitOfMeasure FROM SC_Data.BOM WHERE productId = ?`.
- **D-11 facts:** 120 inventory rows, 39 BOM rows, 8 baskets (`PROD###`), 16 components (`PART###`). No BOM component without inventory, no BOM basket missing from `Product`, no inventory product missing from `Product`, no basket without BOM rows. `ParentItemId` is empty in all 39 rows, so the BOM is one level deep.
- **Lot identity:** the dataset has no `lotNumber` (0 of 120) and no `status`; the GUID `uid` is the only lot identifier. `expirationDate` is never NULL.
- **Zero-quantity lot:** PART001 has one (`3a96c0df-...`, expires 2028-08-23), so its 8 lots total 70 units, not 80.
- **Unit spelling:** BOM `unitOfMeasure` is `EACH`, inventory `quantityUom` is `Each`. SQL collation is case-insensitive; a string comparison in ObjectScript or Python would not match without normalising case.
- **Expiry versus today:** all PART001 expiration dates lie in 2028; whether any lot is expired or near expiry at 2026-12-11 was not computed.

## For Phase 6 (load path)

Evidence from `SPK-03-remap-verify.md`. The bootstrap itself stays undecided, pending the author's community question.

- **Override path:** `build/workbench.override.yml` (gitignored) sets `SAMPLE_DATA_DIR: /sample-data` and binds `<repo>/build/sco-data` read-only to `/sample-data`, with an absolute host path. Applied with `docker compose -f sco-workbench/docker-compose.yml -f build/workbench.override.yml up -d --no-build workbench`. Project name `sco-workbench` and volume `sco-workbench_workbench-data` were reused.
- **Fallback not needed:** `docker cp build/sco-data/basketrisk sco-workbench-workbench-1:/app/SampleData/` (writable layer, lost on recreate) was not exercised.
- **Gate result:** 17 files `ok=True`, no ignored header, no orphan rows, verifier `VERIFY-OK tables=17`, `sco-workbench` clone unchanged in `git status`.
- **Not exercised:** a load into empty `SC_Data`. `HEADER_MAP changed: no`, so no wipe ran (D-08) and every row of the load was skipped because its `uid` already existed. The load path is proven, an insert from `build/sco-data` is not.
- **Side effect of the override:** with `SAMPLE_DATA_DIR` set, the Workbench lists only `basketrisk`; the image's `CrunchCo Holiday Rush` set is no longer offered.
- **Token handling:** the load script fetches the bearer token from `/config.json` per run and never prints or stores it.
- **Clone untouched:** `sco-workbench/` and `sco-ce-setup/` were not edited; the remap output goes to `build/sco-data/basketrisk`.

## Open questions for the author

1. Severity direction: the Workbench bands 3 to 5 as `High` and the class documentation says "the higher the value, the more severe", while the KPI skill and the D-04 wording say "1 is most critical"; which direction should Phase 2 use when mapping humidity alert and critical to severity and urgency? (`SPK-01-issue-fields.md`, section on severity and urgency.)
2. `ImageUrl` in `products.csv` holds `USD` in all 24 rows: keep it dropped, or map it to `Product.costCurrency`? (`SPK-03-remap-verify.md`, Drops list.) Related: confirm that dropping `Type` (always `Sales`) from `salesOrders.csv` is acceptable.
3. Under D-09, are one-line ObjectScript calls and pasted outputs inside committed notes acceptable while the script files stay uncommitted? This handoff and the SPK notes already contain them. (`01-RESEARCH.md` Open Question 5.)
4. How should ISS-03 store the lots to baskets to orders list, given that `description` holds 128 characters, `issueData` 512, `resolutionNote` 512, and an over-limit value is refused? (`SPK-01-issue-payload.md`, Evidence for ISS-03.)
5. Should the load into an empty `SC_Data` from `build/sco-data` be exercised now (a wipe in the foreign-key order from `01-RESEARCH.md`, then a reload), or left to Phase 6's bootstrap? No wipe ran in this phase because `HEADER_MAP` did not change. (`SPK-03-remap-verify.md`, Wipe and reload.)
6. Keep the Workbench compose override active or revert it? While active, the Workbench lists only `basketrisk` and no longer offers the `CrunchCo Holiday Rush` set; the revert command is in `SPK-03-remap-verify.md`, Load path.
7. For re-alerting a zone (ISS-04): reopen works and close data is not cleared on reopen, but `CloseIssue` cannot record `noLongerValid`, neither close route sets `closeTime`, and the behavior of `CleanUpIssues` on older closed issues was not observed. Should Phase 2 reopen the same issue or raise a new one, which close route should it use, and should it clear `resolutionType` and `resolutionNote` and set `closeTime` itself? (`SPK-01-issue-lifecycle.md`, Close routes compared and Update and reopen after close.) The Issue cube ended at 0 facts after each delete, so no cube question remains.
8. The visual part of the payload check was not done: how does the Workbench Issue Management page show a 500-character `issueData` (wrapping, scrolling, cuts)? The demo is reproduced by the steps in `SPK-01-issue-payload.md`, section How to view it in the Workbench.
9. `CreateIssue` requires an impacted object that exists in `SC_Data`, and a warehouse zone is not one. What is a humidity issue's impacted object (a product, a `Location` row, something else), and which existing column carries the zone id, since an unknown field such as `zoneId` is refused? (`SPK-01-issue-lifecycle.md`, Tracer; `SPK-01-issue-fields.md`, Field acceptance on create.)
10. `CloseIssue` with a comment over 512 characters reports success but leaves the issue open. How should Phase 2 handle the case where a close reports success and the issue stays open? (`SPK-01-issue-payload.md`, Size cases.)
11. `SyncIssue` clears every omitted field including `status`. May Phase 2 use it at all, given that `UpdateIssue` is partial? (`SPK-01-issue-lifecycle.md`, Create, update, sync.)
12. PART001 has a zero-quantity lot. Does a zero-quantity lot count as a lot for exposure and for `packable`? (`SPK-02-lots-bom.md`, Facts for Phases 3 and 4.)
13. Can the CONTEXT D-11 wording "8 baskets x 16 components" be corrected to the measured 39 BOM rows over 8 baskets and 16 components? (`SPK-02-lots-bom.md`, D-11 integrity report.)
14. Several values were never exercised: `triggerType` `KPI`, `externalEvent`, `BPL`; `resolutionType` `bpl`; the workflow `status` values; `processName`; the 32-character limit of `issueRegion`. Does Phase 2 need any of them, or are they out of scope? (`SPK-01-issue-fields.md`.)
15. Embedded Python was proven only with `sys` and `math`. Compiling a `[ Language = python ]` class through `LoadDir` and the importable third-party packages are untested; when and by whom should they be checked? (`SPK-spike-notes.md`, last paragraph.)
