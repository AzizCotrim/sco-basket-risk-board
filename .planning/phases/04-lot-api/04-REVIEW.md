---
phase: 04-lot-api
reviewed: 2026-12-05T01:39:56Z
depth: standard
files_reviewed: 13
files_reviewed_list:
  - README.md
  - docs/openapi.json
  - src/BasketRisk/API/Lots.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Humidity/SampleResponse.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Lot/Next.cls
  - src/BasketRisk/Lot/Packable.cls
  - src/BasketRisk/Lot/Stock.cls
  - src/BasketRisk/Test/LotServiceTest.cls
  - src/BasketRisk/Test/ReplayRetryTest.cls
  - src/BasketRisk/Test/ServiceTest.cls
  - src/BasketRisk/TestSupport/RetryServiceProbe.cls
findings:
  critical: 0
  warning: 3
  info: 9
  total: 12
  necessity: 1
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-05T01:39:56Z
**Depth:** standard
**Files Reviewed:** 13
**Status:** issues_found

## Summary

This review covers the gap closure plans 04-14 to 04-19 (`9175e35..HEAD`): the live sample count, the resend of a not-evaluated hour, the owed board save, the second board read of the REST answers, the count restarts for passed-over live hours, their tests, and the README and OpenAPI text. Called code (`BoardState`, `Weather`, `Rule`, `ZoneState`, `Exposure`, `Operation`, `Setup/Production`, the test probes) was read to trace the behaviour.

No blocker was proven. By reading, CR-01, WR-03, WR-04, WR-05, IN-08 and IN-09 are closed as the decisions D-42 to D-44 describe them. In the traced paths no new way was found for `complete` to turn `true` earlier than those decisions allow, apart from the short window of IN-11. Two new warnings concern a `lastHour` that can be lost after a failed save, and a live poll schedule that is bound to skip hours.

Verdicts on the observations of the plan summaries:

| Observation | Verdict |
|---|---|
| 04-15: an owed board write replaced after a failed send leaves `lastHour` stale | Real defect against D-41 (2). `complete` stays on the safe side. WR-06. |
| 04-19: the board can read complete while a sample that skipped an hour is in flight | Real, but bounded by `SYNCTIMEOUT` and equal to the value D-44 already lets the board keep during an outage. IN-11. |
| 04-18: live polls drift and skip hours | The count restart is correct under D-44. The drift itself is a scheduling defect that makes the skip certain with the defaults. WR-07, needs the author's decision. |
| 04-18: the row can stay complete while board saves keep failing | Accepted by D-43 (6). Not a finding. |

Findings of the disposition ledger that are still open and sit in the reviewed files keep their ids and titles: WR-02, IN-01, IN-02, IN-03, IN-04, IN-07 and IN-10. IN-05 and IN-06 concern `scripts/check_lots.sh`, which is not in this scope; they stay in the ledger. New findings are numbered WR-06, WR-07 and IN-11 to IN-13.

Checks run: `scripts/check_openapi.py` (`OPENAPI-KEYS-OK cases=13`), two read-only SQL queries on the schema and the row counts of `SC_Data` in namespace `SC`, two pure class methods of the Service, and two authenticated GET requests on undeclared routes. The ObjectScript test classes and `check_lots.sh` were not run. WR-06 and WR-07 follow from reading the code and were not reproduced. No source file was changed, nothing was compiled and no host or setting was touched.

## Narrative Findings (AI reviewer)

## Warnings

### WR-02: A second zone link row for a lot silently double counts its stock

**File:** `src/BasketRisk/Lot/Stock.cls:210-239`

**Issue:** Still present. `ItemLots` joins `ProductInventory` to `BasketRiskLotZone` on `lotId` and pushes one lot per joined row. The table has unique indexes on `ID` and `uid` only (checked now), so a second row for the same `lotId` is possible through the data API or a loader. The current data is clean (120 rows, 120 distinct `lotId`). With a duplicate, `packable` adds the quantity twice, and with two different zones the same units can count as good and as held. `CheckLinks` passes.

**Fix:** Refuse the duplicate, as the other untrustworthy inputs are, and add a rolled-back test with a second link row:
```objectscript
while rs.%Next() {
    set uid=rs.%Get("uid"),expires=rs.%Get("expirationDate"),zone=rs.%Get("zoneId")
    if $data(seen(uid)) return $$$ERROR($$$GeneralError,"lot "_uid_" has more than one zone link: run scripts/setup_zones.sh")
    set seen(uid)=""
```

### WR-06: A failed send discards an owed evaluated save, so `lastHour` loses the last answered sample

**File:** `src/BasketRisk/Humidity/Service.cls:280-293` (with `Service.cls:159`, `Service.cls:222`, `Service.cls:297-302`)

**Issue:** `SaveBoard` treats every call as a complete replacement of the owed value. A call with `hour=""` means "not complete, keep the stored hour". Sequence:

1. Hour H is answered and `BoardEvaluated(H,...)` fails. The value `(H, complete)` is owed. The row still holds the earlier hour G.
2. The next sample (or the end-of-replay resend) fails to send, and `SaveBoard("",0)` runs.
3. If that call succeeds, `BoardOwed=0`. If it fails, the owed value becomes `("",0)`. In both cases H is gone, and the row ends as `(0, G)`.

D-41 (2) says `lastHour` is the last new sample answered, and D-43 (4) says a failed send changes neither the count nor the last hour. The class header (`Service.cls:39-40`) also says a value that could not be saved is saved again. `lastHour` stays wrong until another new sample is answered, which in live mode is at least until the next successful poll. The API and the README present it as the age of the kept value. `complete` is not affected in the unsafe direction. It needs intermittent save failures, and no test covers this sequence.

**Fix:** Carry the owed hour into the newer not-complete value. This keeps D-43 (6) ("a newer value replaces the kept one"): the newer flag wins, and a failed send still does not change the hour. Confirm the reading with the author.
```objectscript
Method SaveBoard(hour As %String, complete As %Boolean) As %Status
{
    // an owed evaluated hour is not lost to a newer "not complete, keep the hour"
    if (hour="")&&..BoardOwed&&(..OwedHour'="") set hour=..OwedHour,complete=0
    ...
```
Add a test: `EvaluatedFails=1` on an answered sample, then a "lost" send while it still fails, then saves work; assert `lastHour` is the answered hour and `complete` is 0.

### WR-07: The live poll is timed from the end of the previous send, so with the defaults whole hours are bound to be skipped

**File:** `src/BasketRisk/Humidity/Service.cls:143`, `Service.cls:237`, `Service.cls:205-208` (defaults: `src/BasketRisk/Setup/Production.cls:37`)

**Issue:** A live cycle passes the gate only when `Now()-LastLiveCall >= LivePollSeconds`, and `LastLiveCall` is set after the fetch and the send have finished. Each period is therefore 3600 s plus the fetch time, the send time and the wait for the next adapter cycle (`CallInterval`, default 30 s). The error never cancels out, so the poll minute moves forward until one clock hour receives no poll. How often depends on the overhead per poll: at 15 s it is about once in 240 polls.

Each time this happens:
- that hour of weather is never sent to the Process, whose zone counters then treat the hours on both sides as consecutive;
- D-44 restarts the count, so a healthy system reports `complete: false` and warns in every packable summary until the next new sample, about one hour later;
- nothing is written to the Event Log, so the operator cannot tell why.

The same code gives a worse result for any `LivePollSeconds` above 3600: samples keep skipping hours, and at 7200 or more every sample does, so the board can never become complete with `ConsecutiveHours` 2. The setting is not checked.

D-44 handles "no poll landed in it" correctly. The defect is that the schedule produces that case on its own. The README (`README.md:165`) mentions the case but not that it recurs in normal operation. Replay is not affected.

**Fix:** The poll rule comes from D-19 and D-21, so ask the author. One option that adds no number: in live mode, poll as soon as the clock hour differs from `LastLiveHour`, and use `LivePollSeconds` only to space repeated polls of the same hour. Another: advance `LastLiveCall` by `LivePollSeconds` from the previous schedule instead of setting it to `Now()`, which stops the accumulation but can still miss an hour when the phase sits close to the hour boundary. In both cases log one line when the count restarts, and state or reject values of `LivePollSeconds` above 3600.

## Info

### IN-01: Any `level` text in `issueData` is passed through to the API

**File:** `src/BasketRisk/Lot/Stock.cls:186-202`

**Issue:** Still present. `Level` returns whatever `issueData.level` holds, while `docs/openapi.json` promises `alert`, `critical` or empty.

**Fix:** `if (level="alert")||(level="critical") quit level`, otherwise fall through to the severity mapping.

### IN-02: Impossible-state guard: stream handling of `issueData` in `Level`

**File:** `src/BasketRisk/Lot/Stock.cls:192-195`
**Category:** necessity

**Issue:** Still present. The stream branch cannot be taken on the current SCO model: `INFORMATION_SCHEMA.COLUMNS` of the running instance reports `SC_Data.Issue.issueData` as `varchar(512)` (checked now), and the project writes a string of at most 512 characters (`Issue/Operation.cls`, `Fit`). The evidence comes from the live schema of the pinned image, hence Info.

**Fix:** Drop the `$isobject(data)` branch and the "a stream or a string" wording, or record why it is kept.

### IN-03: No test shows that the `issueData` level takes precedence over the severity

**File:** `src/BasketRisk/Test/LotServiceTest.cls:153-186`

**Issue:** Still present. In every case the `issueData.level` and the severity describe the same level, so a `Level` that never read `issueData` would pass.

**Fix:** Inside the rolled-back transaction set `issueData` to `{"level":"critical"}` while the severity stays 2, and assert `held critical`.

### IN-04: Not every error body is `{error, message}`

**File:** `src/BasketRisk/API/Lots.cls:6-7`

**Issue:** Still present. `GET /lots/next/` and an unknown route under the base URL answer 404 with an empty body (checked now), not the `{error, message}` the class comment promises.

**Fix:** Narrow the comment and the `info.description` of `docs/openapi.json` to the two declared routes.

### IN-07: In live mode the API date and the pipeline date differ, and the Service comment says otherwise

**File:** `src/BasketRisk/Humidity/Service.cls:7-9`, `Service.cls:188`, `src/BasketRisk/Lot/Stock.cls:19-25`

**Issue:** Still present after the header rewrite. The comment says "Today stays the business date of every sample either way", but a live sample gets `asOf` from the date of the real UTC hour, while `Stock.Context` always uses the `Today` setting (D-04).

**Fix:** Limit the sentence to replay, and note the difference next to the live mode text of the README or confirm with the author.

### IN-10: `TestContext` cannot tell whether `Context` returns the saved board

**File:** `src/BasketRisk/Test/LotServiceTest.cls:266-277`

**Issue:** Still present. The test only asserts that `ValidBoard` accepts the two outputs. A `Context` that always returned `0` and `""` would pass.

**Fix:**
```objectscript
set sc=##class(BasketRisk.Humidity.BoardState).Read(##class(BasketRisk.Lot.Stock).#SERVICE,.complete,.hour)
do $$$AssertEquals(boardComplete,complete,"complete is the saved value")
do $$$AssertEquals(boardHour,hour,"lastHour is the saved value")
```

### IN-11: A live sample that skips an hour restarts the count in memory only, so the board can read complete while it is in flight

**File:** `src/BasketRisk/Humidity/Service.cls:200-212`, `Service.cls:239`

**Issue:** When D-44 sets `SamplesSinceReset=0`, no board value is saved before the send. The row keeps its previous value, possibly `complete: true`, until the answer or the send failure, at most `SYNCTIMEOUT` (30 s). D-43 (7) does not catch it, since both reads see the same row. The value is the one D-44 already lets the board keep while fetches fail, so the exposure is short. D-44 says the rule acts "at the next sample sent", which can also be read as acting before the send. `TestLiveUnpolledHourRestartsTheCount` reads the board only after the answer.

**Fix:** With the author's agreement, save the board incomplete when the count restarts, before `SendSample`:
```objectscript
if (..LastSentLiveHour'="")&&(hour]..HourAfter(..LastSentLiveHour)) {
    set ..SamplesSinceReset=0
    do ..LogBoardError(..SaveBoard("",0))
}
```

### IN-12: The Service header still says a live hour is never sent twice and polls are at most one per interval

**File:** `src/BasketRisk/Humidity/Service.cls:10-12` (against `Service.cls:14-17`)

**Issue:** Lines 10-12 say a live Service "polls at most once per LivePollSeconds and never sends the same hour twice". After a failed send or a not-evaluated answer, `LastLiveCall` and `LastLiveHour` do not move, so the next adapter cycle fetches again and sends the same hour (D-43 (4) and (5), and `TestLiveNotEvaluatedResetIsSentAgain`). While the failure lasts, the weather source is called once per `CallInterval`.

**Fix:** Reword: "polls at most once per LivePollSeconds after an answered sample and does not send an answered hour again; a failed fetch or send is retried at the next cycle."

### IN-13: No test fails if the REST methods stop passing the board source

**File:** `src/BasketRisk/API/Lots.cls:31`, `Lots.cls:69` (with the `boardSource = ""` defaults at `Lots.cls:45`, `Lots.cls:83`, `Next.cls:27`, `Packable.cls:70`)

**Issue:** The WR-03 fix reaches clients only because `Next()` and `Packable()` pass `Stock.#SERVICE` as the last argument. The default `""` silently skips the second read. The tests call the services and the `...Reply` methods with their own source or none, and `check_lots.sh` compares over REST on a stable complete board, where both forms answer the same. Dropping the argument would reopen WR-03 unnoticed.

**Fix:** Add a test that calls `Next()` and `Packable()` through `%request` stubs with a seam that changes the board between the two reads, or move `Context`, holds and second read into one method that the REST layer cannot call without the source.

---

_Reviewed: 2026-12-05T01:39:56Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
