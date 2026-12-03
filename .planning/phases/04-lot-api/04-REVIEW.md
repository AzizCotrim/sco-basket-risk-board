---
phase: 04-lot-api
reviewed: 2026-12-03T19:16:18Z
depth: standard
files_reviewed: 27
files_reviewed_list:
  - docs/openapi.json
  - scripts/check_lots.sh
  - scripts/check_openapi.py
  - scripts/lot_oracle.py
  - scripts/test_lot_oracle.py
  - src/BasketRisk/API/Lots.cls
  - src/BasketRisk/Humidity/Exposure.cls
  - src/BasketRisk/Humidity/Impact.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Humidity/SampleResponse.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Lot/Next.cls
  - src/BasketRisk/Lot/Packable.cls
  - src/BasketRisk/Lot/Stock.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Setup/WebApp.cls
  - src/BasketRisk/Test/LotApiTest.cls
  - src/BasketRisk/Test/LotRuleTest.cls
  - src/BasketRisk/Test/LotServiceTest.cls
  - src/BasketRisk/Test/MissingReadingTest.cls
  - src/BasketRisk/Test/PipelineTest.cls
  - src/BasketRisk/Test/ProductionTest.cls
  - src/BasketRisk/Test/ReplayRetryTest.cls
  - src/BasketRisk/Test/ZoneTest.cls
  - src/BasketRisk/TestSupport/RetryProcessProbe.cls
  - src/BasketRisk/TestSupport/RetryServiceProbe.cls
findings:
  critical: 0
  warning: 2
  info: 7
  total: 9
  necessity: 1
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-03T19:16:18Z
**Depth:** standard
**Files Reviewed:** 27
**Status:** issues_found

## Summary

The phase adds the read-only Lot API (service classes, thin `%CSP.REST` layer, web application setup, answer key, check script, OpenAPI file) and the three Phase 3 fixes (zone link preflight, retry of the last replay hour, whole soft list binding). No blocker was proven. SQL in the API path is bound, query failures surface as errors, the web application is password only, and the retry path for the last replay hour traces correctly for a refused action, a lost send and a failed state save.

Two warnings concern cases where the API can answer 200 with stock figures that are wrong for Sam: while the humidity board is being rebuilt or was never evaluated, and when a lot has more than one zone link row. The rest are robustness, contract and test coverage notes.

Checks run during this review: `scripts/test_lot_oracle.py` (41 tests, OK), `scripts/check_openapi.py` (`OPENAPI-KEYS-OK cases=13`), read-only HTTP requests against the running API (plus one POST, answered 405) and read-only queries and system class inspection in namespace `SC`. The ObjectScript test classes, `scripts/check_lots.sh` and `scripts/check_humidity.sh` were not run. No source file, setting or host was changed.

The resend of a permanently failing action once per cycle is already accepted as AR-04-01 and is not raised again.

## Narrative Findings (AI reviewer)

## Warnings

### WR-01: A missing issue reads as "stock is free" while the board is being rebuilt or was never evaluated

**File:** `src/BasketRisk/Lot/Stock.cls:115-126` (with `src/BasketRisk/Humidity/Service.cls:75`, `src/BasketRisk/Humidity/Process.cls:67-78`, `src/BasketRisk/Issue/Operation.cls:94-95`, `src/BasketRisk/Issue/Operation.cls:440-464`)

**Issue:** `Holds` treats "no issue row" as "no hold". That state does not only mean the zone is dry:

- Every start of the humidity Service sets `NeedsReset=1`. The first sample then makes the Operation delete all `BasketRisk-humidity-` issues, and they come back only when the replay reaches each transition again. Changing `Today` (the documented way to change the business date) or restarting the container triggers this.
- With the default `CallInterval` of 30 s (`Setup/Production.cls:37`) the default replay needs 162 cycles (stop index 161, `Test/ReplayRetryTest.cls:24`), about 81 minutes. With `CallInterval=2` the recorded restart took about 5 minutes (04-NOTES.md). STORAGE opens only in the last hour (04-CONTEXT D-31), so its soft lots read as good for the whole rebuild.
- The same applies to a fresh install before the first replay, or when the pipeline is halted before it ever wrote an issue (weather source down, D-30 preflight failing).

In those windows both endpoints answer 200: soft lots carry no `zoneIssue` and `packable` counts them (for example, right after the reset PROD002 shows 35 where the finished board shows 0). Nothing in the response or in the README "Lot API" rules says the board is incomplete. D-07 makes the SCO issue the source of truth and the code follows it, but D-10 and the discretion note in 04-CONTEXT ask that unknown state never become "good stock".

**Fix:** This needs the author's decision, since it changes API behaviour. Options:

1. Document it in the README "Lot API" rules: after any restart of the humidity Service the lots read as good until the replay is complete again.
2. Expose the board state in both responses, for example a `humidityBoard` field with the last evaluated hour and a "complete" flag, taken from a persisted value the Service or Process writes.
3. Answer 503 (like `linkIncomplete`) while no sample has completed since the last reset.

### WR-02: A second zone link row for a lot silently double counts its stock

**File:** `src/BasketRisk/Lot/Stock.cls:157-178` (same join shape in `src/BasketRisk/Humidity/Exposure.cls:55-65`)

**Issue:** `ItemLots` does `ProductInventory LEFT OUTER JOIN BasketRiskLotZone ON z.lotId = p.uid` and pushes one lot per joined row. Nothing makes `lotId` unique: the live table has unique indexes on `ID` and `uid` only. `LotZone.Build` happens to write `uid = lotId`, but `SC_Data.BasketRiskLotZone` is an ordinary SCO custom object, so a row with another `uid` can be added through the data API or a loader. The current data is clean (120 rows, 120 distinct `lotId`).

With a duplicate, `packable` adds the lot's quantity twice, lists it twice in `usedLots` or `excludedLots`, and when the two rows name different zones counts the same units as both good and held. `CheckLinks` passes. The sibling case, a component listed twice in the BOM, is explicitly refused (`Packable.cls:165`), and the oracle refuses duplicate links (`lot_oracle.py:211`), but the service does neither. `ExposedLots` would likewise inflate the lot and unit counts written on the issue.

**Fix:** Refuse the duplicate in `ItemLots`, as the other untrustworthy inputs are:
```objectscript
while rs.%Next() {
    set uid=rs.%Get("uid"),expires=rs.%Get("expirationDate"),zone=rs.%Get("zoneId")
    if $data(seen(uid)) return $$$ERROR($$$GeneralError,"lot "_uid_" has more than one zone link: run scripts/setup_zones.sh")
    set seen(uid)=""
    ...
```
Apply the same guard in `ExposedLots`, and add a rolled-back test that inserts a second link row.

## Info

### IN-01: Any `level` text in `issueData` is passed through to the API

**File:** `src/BasketRisk/Lot/Stock.cls:139-144`

**Issue:** `Level` returns whatever `issueData.level` holds. `docs/openapi.json` (`ZoneIssue.level`, `HeldLot.level`) promises `alert`, `critical` or empty. `issueData` is editable by SCO users with write access, so another string would reach the client, and would also win over a valid severity.

**Fix:** Accept only the two known levels and otherwise fall through to the severity mapping:
```objectscript
if (level="alert")||(level="critical") quit level
```

### IN-02: Impossible-state guard: stream handling of `issueData` in `Level`

**File:** `src/BasketRisk/Lot/Stock.cls:135-138`
**Category:** necessity

**Issue:** The branch for a stream `issueData` cannot be taken on the current SCO model: `INFORMATION_SCHEMA.COLUMNS` of the running instance reports `SC_Data.Issue.issueData` as `varchar`, and the project writes it as a string of at most 512 characters (`Issue/Operation.cls:216-222`). The evidence comes from the live schema of the pinned image rather than from a file in the repository, hence Info.

**Fix:** Drop the `$isobject(data)` branch and the "a stream or a string" wording, or record why it is kept.

### IN-03: No test shows that the `issueData` level takes precedence over the severity

**File:** `src/BasketRisk/Test/LotServiceTest.cls:141-172`

**Issue:** In `TestOtherStatusStillHolds` and in every state A case the `issueData.level` and the severity describe the same level (STORAGE alert and 2, DOCK critical and 3). If `Level` stopped reading `issueData` altogether, for example through a parse failure swallowed by its `catch`, all tests would still pass.

**Fix:** Inside the rolled-back transaction, set `issueData` to `{"level":"critical"}` while the severity stays 2, and assert `held critical`.

### IN-04: Not every error body is `{error, message}`

**File:** `src/BasketRisk/API/Lots.cls:6-7`

**Issue:** The class comment says an error body is always `{error, message}`. Observed on the running application: `/lots/next/`, `/baskets//packable` and an unknown route answer 404 with an empty body, POST answers 405 with an empty body, and `/baskets/A%2FB/packable` gets the web server's HTML 404 and never reaches the class. A client that parses every 404 as the `Error` schema fails on these.

**Fix:** Narrow the comment (and the `info.description` of `docs/openapi.json`) to the two declared routes.

### IN-05: `check_lots.sh` does not take the shared container lock

**File:** `scripts/check_lots.sh:33-34`

**Issue:** `compile.sh`, `run_tests.sh` and `setup_zones.sh` serialize on `/tmp/basketrisk-iris.lock`; `check_lots.sh` does not. `LotServiceTest` deletes a lot link and rewrites inventory and BOM rows inside transactions that other readers can see, and its header only asks the operator not to run a check at the same time. A parallel run produces spurious `DIFF` lines or a 503.

**Fix:** Take the same `flock` before the Python block:
```bash
exec 9>/tmp/basketrisk-iris.lock
flock -w 600 9 || { echo "CHECK-LOTS-PRECONDITION could not take /tmp/basketrisk-iris.lock"; exit 2; }
```

### IN-06: The REST password is passed on the `curl` command line

**File:** `scripts/check_lots.sh:148-150`

**Issue:** `-u user:password` is visible in the process list while each request runs. The header states the password is never printed and invites an override through `BASKETRISK_API_PASSWORD`, which may then be a real one.

**Fix:** Feed the credential through stdin with `curl -K -` (a `user = "..."` config line, quotes and backslashes escaped), using the `stdin` argument that `run` already has.

### IN-07: In live mode the API date and the pipeline date differ, and the Service comment says otherwise

**File:** `src/BasketRisk/Humidity/Service.cls:8-10`, `src/BasketRisk/Humidity/Service.cls:136`, `src/BasketRisk/Lot/Stock.cls:15-19`

**Issue:** The class comment says "Today stays the business date of every sample either way", but live mode sets `asOf` to the date of the real UTC hour. `Stock.Context` always uses the `Today` setting (D-04), so in live mode the lots and the open issues can be evaluated at different dates. Replay, the demo default, is not affected.

**Fix:** Correct the comment, and note the difference next to the live mode section of the README or confirm with the author which date the API should use in live mode.

---

_Reviewed: 2026-12-03T19:16:18Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
