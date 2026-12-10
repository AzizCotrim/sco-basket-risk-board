---
phase: 04-lot-api
reviewed: 2026-12-10T12:00:00Z
depth: standard
files_reviewed: 14
files_reviewed_list:
  - README.md
  - docs/openapi.json
  - src/BasketRisk/API/Lots.cls
  - src/BasketRisk/Humidity/Exposure.cls
  - src/BasketRisk/Humidity/Impact.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Lot/Stock.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Setup/WebApp.cls
  - src/BasketRisk/Test/LotApiTest.cls
  - src/BasketRisk/Test/LotServiceTest.cls
  - src/BasketRisk/Test/PipelineTest.cls
  - src/BasketRisk/Test/ZoneTest.cls
findings:
  critical: 0
  warning: 5
  info: 5
  total: 10
  necessity: 1
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-10T12:00:00Z
**Depth:** standard
**Files Reviewed:** 14
**Status:** issues_found

## Summary

All 14 files were read in full. To follow the call chains of the two Lot API endpoints I also read `BasketRisk.Lot.Next`, `BasketRisk.Lot.Packable`, `BasketRisk.Issue.Details` and `BasketRiskFront.Lots` (read only, not part of the scope list). The necessity reference file `necessity-review.md` was not loaded; the one necessity finding rests on repo evidence only (constant and missing directory).

This is a review of Phase 4 files after the changes of phases 5 to 7. Nothing was run: the checks below are by reading the source.

**Phase 4 behaviour has not regressed.**
- `GET /lots/next` and `GET /baskets/{id}/packable` still go through `Stock.Context` -> `Next`/`Packable` -> `Stock.HoldsAndBoard` -> `Stock.ItemLots`.
- Every query is bound: `ResolveItem`, `ResolveBasket`, `Components`, `ItemLots`, `Holds`, `ExposedLots`, `Chain`, `Orders` and the `Production.DoReport` queries.
- A failed read is an error, never "no hold". The 400/404/503/500 mapping of `Lots.Problem` matches `docs/openapi.json` and the front class.
- `Stock.Settings` and `Impact.WindowEnd`/`Orders` (added for the briefing) keep the same 1 to 999 validation.
- The REST layer holds no rule (the CLAUDE.md rule holds).
- The defaults in `Production.Defaults` and `Process` (50/60/2/2, window 7 and 21, SYNCTIMEOUT 30, APPLYUPDATETIMEOUT 120, ReplayUntil, Today) all trace to author decisions named in the comments; no invented threshold, duration or zone factor was found.

What remains is one conflicting claim in the README, one status-handling mismatch in the Operation, dead setup code, an exposure default in the install, and live-table writes in tests.

## Warnings

### WR-01: README Bonus Table says the Online Demo is "Not claimed / Not deployed" while the same README links the live demo

**File:** `README.md:220` (against `README.md:11` and `README.md:280`)
**Issue:** The "For judges" paragraph (line 11) sends judges to `https://sco.azizcotrim.tech/basketrisk/index.html` and "Known limitations" (line 280) says "The online demo runs on one small server". The mandatory Bonus Table (line 220) says `Online Demo | 2 | Not claimed | Not deployed`. `docs/submission-checklist.md:34` records a passing `CHECK-DEMO-OK base=https://sco.azizcotrim.tech` on 2026-12-09, and the checklist (line 96) asks for exactly this row to be updated. A judge reading the table scores the bonus as absent, and the README contradicts itself on a mandatory section. Either the claim or the table is wrong.
**Fix:** Decide the claim with the author (Online Demo is one of his decisions) and make the row match it, for example:
```markdown
| Online Demo | 2 | Claimed | https://sco.azizcotrim.tech/basketrisk/index.html, read-only login in [Local demo mode](#local-demo-mode); `CHECK-DEMO-OK` in [docs/submission-checklist.md](docs/submission-checklist.md) |
```
If it is deliberately not claimed, remove "The online demo is at" from line 11 and the matching sentence on line 280.

### WR-02: A level change resets any non-"open" status of the issue to "open" and clears its resolution fields, not only "closed"

**File:** `src/BasketRisk/Issue/Operation.cls:228-235`
**Issue:** `set reopen=(issue.%Get("status")'="open")` treats every status that is not exactly `open` as "closed, reopen it". The comments (line 194 "reopening it when it is not open", line 122 "reopened when it is closed") and decision D-04 (`02-CONTEXT.md:24`: a zone that normalised and becomes humid again reopens the issue) describe the closed case only. But `Stock.Holds` and D-35 (`04-CONTEXT.md:95`) state that an issue can carry a workflow status (`workflow*` or an empty status) and still hold its lots. If Sam or the Workbench moves a humidity issue into a workflow status, the next raise or lower rewrites `status` to `open`, blanks `resolutionNote` and `resolutionType`, and so drops his workflow state in SCO. The reopen test (`PipelineTest.TestPeakAndEpisodesReachTheIssue`) only covers `closed`, so nothing would catch it. I could not check which statuses the SCO API accepts from here, so this is a Warning; it needs the author's answer on what an in-progress issue should do at the next level change.
**Fix:** Reopen only when the issue is closed and update the other fields in place for every other status:
```objectscript
set reopen=(issue.%Get("status")="closed")
```
and add a test that opens an issue, sets its status to a workflow value, raises it and asserts the status is unchanged.

### WR-03: [necessity] The documentation-database branch of `WebApp` cannot run: `DOCSDATABASE` is `""` and `docs-src/` does not exist

**File:** `src/BasketRisk/Setup/WebApp.cls:24`, `:100-135`, `:144-151`
**Category:** necessity
**Issue:** `Parameter DOCSDATABASE = ""` (line 24) is a class constant, and the comment says the spike decided `SC` (DOCS-STORAGE: SC in `07-NOTES.md`). Because of that:
- `EnsureDocsMapping` returns `$$$OK` on its first line (line 105).
- `DocsDatabaseDirectory` is called only inside the `..#DOCSDATABASE'=""` branch of `EnsureDocsClasses` (lines 144-151), which is never taken.
- That branch loads `root_"docs-src/"`; the directory does not exist in the repository, and a grep over `*.cls`, `*.sh`, `*.md` and `*.xml` finds no other use of the three members and no test of them.

That is about 45 lines of setup code for a configuration that was evaluated and rejected, unreachable and untested. It is generality without an instance, and the unused branch is the only place that does a `LoadDir` at install time.
**Fix:** Delete `DOCSDATABASE`, `EnsureDocsMapping`, `DocsDatabaseDirectory` and the true branch of `EnsureDocsClasses`, keep the `else` branch, and say in the class comment that the documentation classes live in the SC database with the other BasketRisk packages. Add them back when a second storage is actually needed.

### WR-04: The install publishes the superserver and web port on all host interfaces while `superuser` / `SYS` is the login

**File:** `README.md:45` and `README.md:278` (the cause is in `compose.yaml:42` and `compose.yaml:75`)
**Issue:** The README states that ports 52773 and 1972 are "published on all host interfaces with that default password". `compose.yaml` maps `"${BASKETRISK_SUPERSERVER_PORT:-1972}:1972"` and `"${BASKETRISK_WEB_PORT:-52773}:80"`, which bind `0.0.0.0`. A judge who runs the three commands on a laptop on a shared network exposes an IRIS superserver and the Management Portal with a known superuser password (`SYS`) to that network, with the data and an interactive SQL/ObjectScript surface behind it. The README discloses it, but the disclosure does not reduce the exposure, and a loopback binding costs nothing for the documented usage (everything in the README uses `localhost`). The same holds for the demo port 8080 (`README.md:143`), though that one only forwards the briefing and the Lot API.
**Fix:** Bind to loopback by default and let the user opt out:
```yaml
ports:
  - "${BASKETRISK_BIND:-127.0.0.1}:${BASKETRISK_SUPERSERVER_PORT:-1972}:1972"
  - "${BASKETRISK_BIND:-127.0.0.1}:${BASKETRISK_WEB_PORT:-52773}:80"
```
Then change the two README sentences to say "published on 127.0.0.1 only".

### WR-05: Tests change live tables inside transactions that other processes can read, while the production may be running

**File:** `src/BasketRisk/Test/LotServiceTest.cls:211`, `:246`, `:302`, `:345`, `:546`, `:574` (via `AssertBadBom`)
**Issue:** `TestLinkIncomplete`, `TestPackableLinkIncomplete`, `TestDuplicateZoneLink`, `TestSecondZoneLink`, `TestTieAndNoStock`, `TestPackableNoStock` and `TestPackableBadBom` delete, insert or update rows of the live `SC_Data.BasketRiskLotZone`, `SC_Data.ProductInventory` and `SC_Data.BOM`, and roll back afterwards. IRIS SQL runs at READ UNCOMMITTED by default, so the humidity Process (`Exposure.CheckLinks` preflight, `Impact.Chain` through the Operation) and the live Lot API see the changed rows until the rollback. Consequences: a replay hour can fail its preflight, or, worse, the Operation can build and write an issue description and `issueData` from the temporarily wrong lots and units, and that text persists in SCO after the rollback. The class header only asks the operator to run these tests "while no check script runs and the replay is not advancing"; nothing enforces it. `ZoneTest` was already moved to a private copy of the link table for this reason (`BasketRisk.TestSupport.LinkScratch`, review WR-03); the lot tests were not given the same treatment.
**Fix:** Apply the `ZoneTest` approach: run the services against a private copy of the three tables through a test double of the class parameter, as `LinkScratch` and `ExposureProbe` already do for the link table. If that is too large for the time left, make `OnBeforeAllTests` fail fast when the Service is enabled and the board is not complete:
```objectscript
// refuse to run while the production can read the rows being changed
if ##class(BasketRisk.Setup.Production).IsRunning() quit $$$ERROR($$$GeneralError,"stop the humidity production before running LotServiceTest")
```

## Info

### IN-01: `PipelineTest.Clean` and `Feed` dereference `""."window_days"` when the zone key has no run for the test date

**File:** `src/BasketRisk/Test/PipelineTest.cls:60`, `:92` (`ZoneRun` at `:64-72`)
**Issue:** `ZoneRun()` returns `""` when `data/zone-expected.json` has no run whose `today` is `ASOF`. `..ZoneRun()."window_days"` then fails with an object reference error inside `OnBeforeAllTests`, which stops the whole class with no message that names the missing key entry. `LotServiceTest.OrderWindow` handles the same case by returning `""`, which surfaces as a clear `invalid order window` failure.
**Fix:** Read the window once in a helper and assert it: `set run=..ZoneRun()  if '$isobject(run) quit $$$ERROR($$$GeneralError,"no run for "_..#ASOF_" in "_..#ZONEKEY)` and pass `run."window_days"`.

### IN-02: `docs/openapi.json` marks `BriefingData` keys as required and says unbuilt keys are left out, and points at an internal plan

**File:** `docs/openapi.json:551-552`, `:591`
**Issue:** The `BriefingData` description says "A key that is not built yet is left out of the body", while the same schema lists all eight keys under `required`. Phase 5 built them all, so the sentence is stale and a generated client would treat the contract as both. The `thisWeek` description ends with "Rules: thisWeek in the interfaces of plan 05-05", a reference to a planning file that is not in the published documentation or in the Swagger UI the Lot API now serves.
**Fix:** Remove the "not built yet" sentence and replace the plan reference with the rule itself (or a link to `docs/guide.md`).

### IN-03: `Lots.Problem` accepts `subject="basket"` for `badRequest` and answers with the item text

**File:** `src/BasketRisk/API/Lots.cls:96-98`
**Issue:** The `badRequest` branch ignores `subject` and always says "query parameter item is required". The basket route cannot produce this kind today (`ResolveBasket` maps a blank text to `notFound`), and `LotApiTest.AssertProblem` only checks the `item` subject. If `Packable` ever returns `badRequest`, the client gets a message about a parameter that does not exist on that route.
**Fix:** Either branch on `subject` like the `notFound` case, or document that `badRequest` belongs to `item` only and drop the unused combination from the contract.

### IN-04: `ItemLots` looks up holds by exact case, while `CheckLinks` joins zones by SQL equality

**File:** `src/BasketRisk/Lot/Stock.cls:255` (against `src/BasketRisk/Humidity/Exposure.cls:29`)
**Issue:** `Holds` keys `holds(zone)` by the stored `SC_Data.BasketRiskZone.uid`; `ItemLots` tests `$data(holds(zone))` with the `zoneId` of the link row. `CheckLinks` accepts a link when `b.uid = z.zoneId` as SQL equality, which ignores case and trailing blanks under the default collation. A link row whose `zoneId` differs from the zone uid only by case or a trailing blank passes the check, then never matches a hold, so a soft lot in an open-issue zone reads as good, the unsafe side. `zoneId` is a plain `String` column with the foreign key only in the description (`DataModel.cls:45`), and `Setup.LotZone` writes the uid it read, so no current data path produces such a row. It is a latent gap, not a live one.
**Fix:** Select the stored zone uid in the same query (`LEFT OUTER JOIN SC_Data.BasketRiskZone b ON b.uid = z.zoneId`, read `b.uid`) and use that for `holds(zone)` and for the output.

### IN-05: `CheckLinks` builds its SQL by concatenating a class parameter

**File:** `src/BasketRisk/Humidity/Exposure.cls:29` (seam used by `Process.LinkCheck`, `Process.cls:133-136`)
**Issue:** `...FROM "_..#LINKTABLE_" z JOIN...` puts a table name into the statement text. The value is a constant, never input, so there is no injection path, but it is the only concatenation in the checked SQL and it exists to let a test double swap the table. CLAUDE.md says "Parameterized SQL only, no string concatenation with input"; this stays inside the letter of that rule, but a later change that makes `LINKTABLE` configurable would break it without any query changing.
**Fix:** Leave it with a comment that the value must stay a literal, or move the seam to a method the test double overrides and keep the SQL text a single literal per table.

---

_Reviewed: 2026-12-10T12:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
