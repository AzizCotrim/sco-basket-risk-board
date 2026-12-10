---
phase: 02-humidity-pipeline
reviewed: 2026-12-10T00:00:00Z
depth: standard
files_reviewed: 39
files_reviewed_list:
  - data/humidity-expected.json
  - scripts/check_humidity.sh
  - scripts/check_severity_bands.sh
  - scripts/compile.sh
  - scripts/humidity_oracle.py
  - scripts/iris.sh
  - scripts/record_weather.py
  - scripts/run_tests.sh
  - scripts/test_check_humidity.py
  - scripts/test_weather_data.py
  - scripts/weather_mock.py
  - scripts/weather_up.sh
  - src/BasketRisk/Humidity/BoardState.cls
  - src/BasketRisk/Humidity/Exposure.cls
  - src/BasketRisk/Humidity/Impact.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Humidity/Risk.cls
  - src/BasketRisk/Humidity/Rule.cls
  - src/BasketRisk/Humidity/Sample.cls
  - src/BasketRisk/Humidity/SampleResponse.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Humidity/Weather.cls
  - src/BasketRisk/Humidity/ZoneState.cls
  - src/BasketRisk/Humidity/Zones.cls
  - src/BasketRisk/Issue/Api.cls
  - src/BasketRisk/Issue/Details.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Issue/Request.cls
  - src/BasketRisk/Issue/Response.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Setup/SSL.cls
  - src/BasketRisk/Test/IssueTest.cls
  - src/BasketRisk/Test/PipelineTest.cls
  - src/BasketRisk/Test/ProductionTest.cls
  - src/BasketRisk/Test/RiskTest.cls
  - src/BasketRisk/Test/RuleTest.cls
  - src/BasketRisk/Test/ServiceTest.cls
  - src/BasketRisk/Test/WeatherTest.cls
  - src/BasketRisk/Test/ZoneTest.cls
findings:
  critical: 0
  warning: 4
  info: 9
  total: 13
  necessity: 3
status: issues_found
---

# Phase 02: Code Review Report

**Reviewed:** 2026-12-10
**Depth:** standard
**Files Reviewed:** 39 (the other Test/*.cls classes of the glob were not read; the eight listed in required_reading were)
**Status:** issues_found

## Summary

The humidity pipeline (Weather, Risk, Rule, Process, Service, Operation, Api) is carefully built. All SQL is parameterized,
the TLS config verifies the peer, thresholds and durations match the author's decided values (50 / 60 / 2 / 2, GRACE=keep,
SYNC 30 s, APPLY 120 s, order window 7, expiry window 21) and nothing was invented. The idempotent retry design (applied
level moves only after the Operation answered OK) held up under tracing. I also ran the host tests: `test_check_humidity.py`
(26 tests), `test_weather_data.py` (13 tests) and `humidity_oracle.py --check` (ORACLE-MATCH) all pass, so the oracle and
the answer key agree.

No security vulnerability and no data-loss defect was found. The findings are robustness and quality problems:
unvalidated Portal-editable settings that can turn every zone permanently critical, a reset that a foreign-case uid can
block forever, a test that mutates the live link table while the production runs, one dead guard, and smaller items.

Three claims below were checked against the live SCO container (read-only, pure calls): `Rule.Evaluate` with
`hours=0`, the `$find` action whitelist, and the case-insensitivity of `%STARTSWITH` on `SC_Data.Issue.uid`.

## Warnings

### WR-01: Process settings are not validated; ConsecutiveHours 0 makes every zone critical forever

**File:** `src/BasketRisk/Humidity/Process.cls:37-53` (settings), `src/BasketRisk/Humidity/Rule.cls:55-57` (comparison)
**Issue:** CLAUDE.md and the class doc say thresholds and durations are "host settings, editable in the Portal without
recompiling (D-23)". Nothing checks them. `Rule.Evaluate` does `quit:hc>=hours "critical"`, so any `ConsecutiveHours` of 0
(or empty, or negative) makes `hc>=hours` true on the very first sample. Verified on the live instance:
`Evaluate(40,"",.ha,.hc,.hb,50,60,0,2,"keep")` returns `critical` for an RH of 40%. Every zone would open a critical issue
on the first hour of the next sample, with no error in the Event Log. `HoursToClose` of 0 closes an issue on its first
hour below the alert threshold, and `CriticalThreshold` below `AlertThreshold` makes the "critical" streak easier to hit
than the alert streak. The Portal edit is applied to the running Process with no complaint, and the false issues land in
the board Sam reads.
**Fix:** Validate once per sample in `OnRequest` (or in `OnInit`) and fail the sample with an error status, so the existing
"Service keeps the hour" path applies:
```objectscript
ClassMethod CheckSettings(alert, crit, hours, toClose) As %Status
{
    if ('$isvalidnum(alert))||('$isvalidnum(crit))||(crit<alert) quit $$$ERROR($$$GeneralError,"CriticalThreshold must be a number not below AlertThreshold")
    if (hours'?1.N)||(hours<1)||(toClose'?1.N)||(toClose<1) quit $$$ERROR($$$GeneralError,"ConsecutiveHours and HoursToClose must be whole numbers of 1 or more")
    quit $$$OK
}
```

### WR-02: A foreign-case uid under the prefix blocks the reset, and so the whole replay, forever

**File:** `src/BasketRisk/Issue/Operation.cls:365-381` (with `src/BasketRisk/Issue/Api.cls:90`)
**Issue:** `Api.ListUids` selects with `uid %STARTSWITH ?`. On `SC_Data.Issue.uid` this match is case-insensitive: on the live
instance `%STARTSWITH "basketrisk-HUMIDITY-"` returns the same 3 rows as `"BasketRisk-humidity-"`. `DoReset` then re-checks each
uid with an exact string compare and counts a mismatch as `failed` (line 369-372) without deleting it. Any issue whose uid
differs from the prefix only by case (for example one created by hand in the Workbench) makes `resp.Ok=(failed=0)` false on
every attempt. `Process.OnRequest` turns that into "Issue reset failed", the Service keeps `NeedsReset=1` and resends the
Reset sample every cycle, and the replay never starts. The re-check is meant as a safety guard; counting its rejections as
a failure turns the guard into a permanent stall.
**Fix:** Skip a non-matching uid without counting it as a failed delete, and report it separately:
```objectscript
if $extract(uid,1,$length(uidPrefix))'=uidPrefix {
    set skipped=$get(skipped)+1
    continue
}
...
set resp.Message="deleted "_deleted_", failed "_failed_", skipped "_+$get(skipped)
```
(`IssueTest.TestResetOnlyPrefix` pins the message `deleted 2, failed 0`; update it with the new wording.)

### WR-03: ZoneTest deletes a live lot-to-zone link while the production may be running

**File:** `src/BasketRisk/Test/ZoneTest.cls:52-60, 252-286, 289-311`
**Issue:** `TestMissingLinkFailsLoud` and `TestNonSoftLinkIgnored` run `DELETE FROM SC_Data.BasketRiskLotZone` on the live table,
inside `tstart` and rolled back afterwards. IRIS SQL defaults to READ UNCOMMITTED, so the uncommitted delete is visible to
other jobs for the whole test. While the humidity production is enabled, the Process preflight (`CheckLinks`, called on
every sample) or the Lot API can see a soft lot without a link in that window: the sample fails with "soft lot(s) with
stock have no zone link", the Service logs an error, saves the board incomplete and resends, and the Lot API can answer
"link incomplete". The class comment ("the table is the live one") shows the author knew the table is shared. The test is
also order-dependent on the production being stopped, which `scripts/run_tests.sh` does not check.
**Fix:** Do the check against a copy or a temporary table, or make `CheckLinks` take the lot list as an argument so the test
can feed it a link-less lot without touching data. Failing that, have `run_tests.sh` refuse to run ZoneTest while
`Production.Status()` reports the Service enabled, and document it in the test header.

### WR-04: Already-defended-elsewhere guard: the asOf check in CreateNew cannot fail

**File:** `src/BasketRisk/Issue/Operation.cls:258-262`
**Category:** necessity
**Issue:** `CreateNew` fails when `asOf` does not match `4N-2N-2N`. `CreateNew` has exactly two call sites, both in `Upsert`
(lines 221 and 243, no caller in `src/`), and both run after `Impact.Chain(req.ZoneId,req.AsOf,...)` at line 209 succeeded.
`Chain` rejects any `today` that fails `Weather.ValidToday` (`Impact.cls:29`), whose first test is the same pattern
(`Weather.cls:165`). So a request with a bad `AsOf` is refused at line 210-213 ("impact of ... failed") and this branch is
never taken. `IssueTest.TestIncompleteRequestRefused` ("a new issue without AsOf is refused") passes through the `Chain`
error path, not through this guard.
**Fix:** Remove lines 258-262 and use `req.AsOf` where `asOf` is used (it is only read there), or keep a one-line comment that
`Upsert` has validated `AsOf` through `Chain`.

## Info

### IN-01: Action whitelist is a substring test and accepts "open,raise"

**File:** `src/BasketRisk/Issue/Operation.cls:99`
**Issue:** `$find(",open,raise,lower,close,",","_action_",")=0` is a substring match. Verified: `$find(",open,raise,lower,close,",",open,raise,")`
is 13, not 0. Actions such as `open,raise` or `raise,lower` pass and run through `Upsert` as if they were `open`. The only
sender is the Process, and `Request.Action` has a VALUELIST, so nothing reaches it today, but the check does not do what it
says.
**Fix:** `if '$listfind($listbuild("open","raise","lower","close"),action) { ... }`.

### IN-02: A refused ReplayUntil or Today ends the replay with an INFO "replay complete at " line

**File:** `src/BasketRisk/Humidity/Service.cls:186-194`
**Issue:** When `ReplayIndex` returns 0 because `Today` or `ReplayUntil` is refused at run time (a typo in a Portal edit),
the cycle sets `ReplayDone=1`, ignores the error status of `ReplayStop` (it only uses it to decide the board is not
complete) and logs `BasketRisk replay complete at ` with an empty hour at INFO level. `Production.DoReport` matches the
text prefix `BasketRisk replay complete`, so `@@COMPLETE 1` is printed for a replay that sent nothing. The error is logged
only once, at `OnInit`.
**Fix:** In the `ISERR` case log an error (or warning) with the `ReplayStop` text instead of the "complete" line, and make
the report read the complete marker only when the line carries a non-empty hour.

### IN-03: Zones.Get and Zones.TempAt ignore SQL errors and report them as "unknown zone / no reading"

**File:** `src/BasketRisk/Humidity/Zones.cls:33-35, 47-49`
**Issue:** `List` checks `rs.%SQLCODE<0` ("a fetch error must not look like a shorter zone list"), but `Get` and `TempAt` do not.
A failed query makes `rs.%Next()` return 0, so `ZoneInputsFrom` reports "zone X is not in BasketRiskZone" or "no sensor
reading for X at H" and the operator looks for missing data instead of a database problem. The sample still fails closed,
so this is a diagnostics defect, not a safety one.
**Fix:** After `%ExecDirect`, `if rs.%SQLCODE<0` return 0 with the message in an extra output, or log it, as `List` does.

### IN-04: A reopened issue keeps the impacted object of its first event

**File:** `src/BasketRisk/Issue/Operation.cls:228-251` (Upsert reopen) against `265-271` (CreateNew)
**Issue:** Description and issueData are rewritten on every open, raise, lower and reopen, but `impactedObjectType` and
`impactedObjectId` are set only when the issue is first created. A zone's issue reopened days later keeps the lot it
pointed at on the first event, which may by then be expired, sold out or no longer the earliest-expiring exposed lot,
while the description beside it names the current chain. D-20 only says "a new issue points at ...", so this may be
intended; it is worth an explicit decision because the Workbench shows the two side by side.
**Fix:** Either add `impactedObjectType`/`impactedObjectId` to the reopen body (when `UpdateIssue` accepts them), or record
in the class doc that a reopened issue keeps its first impacted object.

### IN-05: Tests pin the author's current zone numbers while ZoneTest claims none are typed

**File:** `src/BasketRisk/Test/RiskTest.cls:52-73`, `src/BasketRisk/Test/PipelineTest.cls:9-10, 219-220, 375`
**Issue:** `ZoneTest` states "No zone value is typed here: a value change comes from the author's CSV". `RiskTest.TestZoneSanity`
types the RH of all four zones at outside dew points 5 and 8, and `PipelineTest` relies on dew points 3/6/7 giving
48.83/57.74/61.02 for DOCK. Zone numbers are the author's decision and the CSV is expected to change; the next edit to
`data/zones.csv` breaks these tests with no hint that the test, not the code, is stale (the oracle-driven `RuleTest`
follows the data correctly).
**Fix:** Derive the expected RH from `Zones.Get` plus the hand-written Magnus constants in the test, or add a header
comment to both classes naming `data/zones.csv` as a pinned input.

### IN-06: Process waits 30 s for each of up to five Operation calls inside one 30 s Service wait

**File:** `src/BasketRisk/Humidity/Process.cls:74, 94`; `src/BasketRisk/Humidity/Service.cls:394`
**Issue:** The Service gives the Process 30 s for a whole sample. One sample can make a reset call plus one call per zone
(4 zones), each with its own 30 s limit, so a slow SCO can legitimately keep the Process busy for up to 150 s. The Service
then reports "send failed", saves the board incomplete and resends the hour while the first sample is still running. The
design copes (the repeat hour changes no state, the late answer is discarded), but it produces avoidable error lines
and "board incomplete" flicker. Both values are the author's decision (SYNC_TIMEOUT_SECONDS=30), so this is a note, not
a change to make unasked.
**Fix:** Ask the author whether the Service wait should scale with the number of zones, or document the worst case beside
`SYNCTIMEOUT` in both classes.

### IN-07: Generality without instantiation: the "alert" grace mode is never used outside tests

**File:** `src/BasketRisk/Humidity/Rule.cls:38-44, 58`
**Category:** necessity
**Issue:** The author answered `GRACE=keep` (02-NOTES.md line 48) and the Process always passes `Rule.Grace()`, which returns the
class parameter `GRACE = "keep"`. The `alert` branch of `Evaluate` (line 58) and its argument check run in production for
no input, and are exercised only by `RuleTest.TestGraceLevel` and the oracle's `--grace alert` choice. It is a second
behaviour the author did not choose, kept alive by tests. This rests on judgement (the question was open when the code
was written), hence Info.
**Fix:** Leave it if the author may still switch the answer; otherwise remove the branch, the `grace` argument check and
`TestGraceLevel`'s alert assertion, and keep `GRACE=keep` as a recorded fact.

### IN-08: Phantom requirement: the repeat poll of an already answered live hour does nothing

**File:** `src/BasketRisk/Humidity/Service.cls:164, 205-208`
**Category:** necessity
**Issue:** `LivePollSeconds` spaces "repeated polls of the hour already answered". Such a poll runs the whole fetch and validation,
finds `hour=..LastLiveHour`, sets `LastLiveCall` and quits (lines 205-208): it sends nothing and changes no state, so the
only visible effect is a possible fetch error line. With the default 3600 s the repeat poll cannot happen (the next clock
hour is polled first); with a smaller value it is a network call with no consumer. D-45 keeps the setting, so this is a
judgement call, hence Info.
**Fix:** Either drop the repeat poll (return before the fetch when `clockHour=..LastLiveHour`), or state in the class doc what
it is for (for example a liveness check of the weather source).

### IN-09: weather_up.sh ignores SCO_CONTAINER and duplicates Weather.Validate's hour checks elsewhere

**File:** `scripts/weather_up.sh:13, 19`; `src/BasketRisk/Humidity/Weather.cls:144-153` against `170-175`
**Issue:** Every other script honours `SCO_CONTAINER` (`iris.sh`, `compile.sh`, `run_tests.sh`, `check_severity_bands.sh`) and
`iris.sh` even hints at it. `weather_up.sh` hard-codes `sco-ce-setup-sco-1` and `sco-ce-setup/docker-compose.yml`, so on the
second instance running here (`basket-risk-dev-sco-1`) it checks the wrong container or fails with an unrelated message.
In the same pass: `Weather.Validate` re-implements the pattern, real-date and hour-range checks that `ValidHour` already
holds (the same three checks, lines 147-149 and 172-174); a later change to one will not reach the other.
**Fix:** `CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"`; replace lines 147-149 with
`if '..ValidHour(stamp) return $$$ERROR($$$GeneralError,"Weather hour "_i_" is not a valid hour")`.

---

_Reviewed: 2026-12-10_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
