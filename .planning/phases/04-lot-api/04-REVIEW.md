---
phase: 04-lot-api
reviewed: 2026-12-05T11:29:38Z
depth: standard
files_reviewed: 7
files_reviewed_list:
  - README.md
  - docs/openapi.json
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Lot/Stock.cls
  - src/BasketRisk/Test/LotServiceTest.cls
  - src/BasketRisk/Test/ReplayRetryTest.cls
  - src/BasketRisk/TestSupport/RetryServiceProbe.cls
findings:
  critical: 0
  warning: 2
  info: 9
  total: 11
  necessity: 2
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-05T11:29:38Z
**Depth:** standard
**Files Reviewed:** 7
**Status:** issues_found

## Summary

This review covers the changes since `25c290e` (gap G-04-17, plans 04-20 to 04-24): the refusal of a second zone link row, the owed board hour carried into a newer not-complete save, the new live poll gate with its restart warning, their tests, and the README and OpenAPI text. Called code (`Process`, `BoardState`, `Weather`, `Exposure`, `Impact`, `Next`, `Packable`, `API/Lots`, `Setup/Production`, `Setup/LotZone`, the test probes) was read to trace the behaviour.

No blocker was proven. One new defect comes from the new live poll gate: a wall clock that is set back across an hour boundary now makes the Service send and count an earlier hour (WR-08). The previous gate blocked this by accident. One new necessity warning concerns a redundant condition in the same line (WR-09). Two new info items are IN-14 and IN-15.

Verdicts on the earlier findings, by reading:

| Finding | Verdict |
|---|---|
| WR-02 | Closed as D-45 and D-46 (5) describe it. `ItemLots` refuses the second row of a lot; both tests exercise it through the services and the replies. The pipeline limitation stated in the README matches `Exposure.ExposedLots` and `Impact.Chain`. |
| WR-06 | Closed. No path was found that leaves an invalid owed hour or carries an owed hour across a start. |
| WR-07 | Closed for a forward-moving clock. The new gate applies `LivePollSeconds` only to the answered hour, so a value above 3600 can no longer make hours be skipped. |
| IN-12 | Closed by the rewritten Service header (`Service.cls:10-14`), apart from the WR-08 case. Its ledger row still reads `open`; the disposition is the author's. |

With the new gate a repeated poll of the answered hour only fetches the weather and discards it. D-46 (2) decides exactly that, so it is not reported.

IN-01, IN-02, IN-03, IN-07, IN-10, IN-11 and IN-13 are still present and keep their ids. IN-04, IN-05 and IN-06 concern files outside this scope (`API/Lots.cls`, `scripts/check_lots.sh`) and stay in the ledger.

Checks run: `scripts/check_openapi.py` (`OPENAPI-KEYS-OK cases=13`) and two read-only SQL queries in namespace `SC` (`SC_Data.Issue.issueData` is `varchar(512)`; 120 zone link rows for 120 distinct lots). The ObjectScript test classes and `check_lots.sh` were not run. WR-08 follows from reading the code and was not reproduced. No source file was changed, nothing was compiled and no host or setting was touched.

## Narrative Findings (AI reviewer)

## Warnings

### WR-08: A clock set back across an hour boundary makes the live Service send and count an earlier hour

**File:** `src/BasketRisk/Humidity/Service.cls:153` (with `Service.cls:194`, `Service.cls:213-223`, `Service.cls:247`, `Service.cls:254-257`, `Humidity/Process.cls:168-175`)

**Issue:** The new gate and the repeated-hour check both test equality with `LastLiveHour` only. If the clock hour is earlier than the last answered hour (the host clock is corrected backwards shortly after an hour boundary):

1. The gate does not hold, because `clockHour` differs from `LastLiveHour`.
2. Neither restart rule acts, because both need a later hour.
3. The earlier hour is sent. `Process.Step` saves nothing for an hour that is not later than the zone's last hour, and the answer is OK with nothing pending.
4. The Service counts it (`SamplesSinceReset+1`), moves `LastHour`, `LastLiveHour` and `LastSentLiveHour` backwards and saves that earlier hour as the board.
5. When the clock reaches the later hour again, it differs once more, so an hour already answered is sent and counted a second time.

With `ConsecutiveHours` 2, right after a start: hour H is answered (count 1), the clock steps back to H-1, and the board turns `complete: true` although the zones evaluated one hour only. Soft lots can then read as good. This contradicts D-43 (1) ("a sample counts once") and the header sentence "an answered hour is not sent again". The gate at the diff base (`LastLiveCall` age below `LivePollSeconds`) stayed closed here, because the age was negative. The trigger is rare (a backward step larger than the time elapsed since the boundary), but the failure is in the unsafe direction. No test covers it.

**Fix:** D-45 says the Service polls when the clock hour "differs", so confirm the rule for an earlier hour with the author. The conservative option adds no number: do not send or count an hour earlier than the last answered one, write a warning, and save the board incomplete so that a clock that stays behind is visible.
```objectscript
// an hour before the last answered one is not a new hour: the clock was set back
if (..LastLiveHour'="")&&(..LastLiveHour]clockHour) {
    $$$LOGWARNING("BasketRisk humidity live clock hour "_clockHour_" is before the last answered hour "_..LastLiveHour)
    do ..LogBoardError(..SaveBoard("",0))
    quit $$$OK
}
```
Add a live test: `LiveCycle(LiveAt(2))`, then `LiveCycle(LiveAt(1))`; assert one send, `SamplesSinceReset` 1 and a board that is not complete with `lastHour` `LiveAt(2)`.

### WR-09: Impossible-state guard: `LastLiveCall'=""` in the live poll gate

**File:** `src/BasketRisk/Humidity/Service.cls:153`
**Category:** necessity

**Issue:** The guarded state (`clockHour=LastLiveHour` with an empty `LastLiveCall`) cannot occur. `clockHour` is never empty, so the first condition implies a non-empty `LastLiveHour`. `LastLiveHour` is written in one place only, together with `LastLiveCall` (`Service.cls:254-255`); both are cleared together in `OnInit` (`Service.cls:126`); the only other writer (`Service.cls:195`) sets `LastLiveCall` alone. No test or probe assigns `LastLiveHour`. The condition is left over from the previous gate, where it was the first-poll check.

**Fix:** Reduce the line to the two conditions that can differ:
```objectscript
if (clockHour=..LastLiveHour)&&((..Now()-..LastLiveCall)<..LivePollSeconds) quit $$$OK
```

## Info

### IN-01: Any `level` text in `issueData` is passed through to the API

**File:** `src/BasketRisk/Lot/Stock.cls:186-202`

**Issue:** Still present. `Level` returns whatever `issueData.level` holds, while `docs/openapi.json` promises `alert`, `critical` or empty.

**Fix:** `if (level="alert")||(level="critical") quit level`, otherwise fall through to the severity mapping.

### IN-02: Impossible-state guard: stream handling of `issueData` in `Level`

**File:** `src/BasketRisk/Lot/Stock.cls:192-195`
**Category:** necessity

**Issue:** Still present. The stream branch cannot be taken on the current SCO model: `INFORMATION_SCHEMA.COLUMNS` of the running instance reports `SC_Data.Issue.issueData` as `varchar(512)` (checked now). The evidence comes from the live schema of the pinned image, hence Info.

**Fix:** Drop the `$isobject(data)` branch and the "a stream or a string" wording, or record why it is kept.

### IN-03: No test shows that the `issueData` level takes precedence over the severity

**File:** `src/BasketRisk/Test/LotServiceTest.cls:153-186`

**Issue:** Still present. In every case the `issueData.level` and the severity describe the same level, so a `Level` that never read `issueData` would pass.

**Fix:** Inside the rolled-back transaction set `issueData` to `{"level":"critical"}` while the severity stays at the alert value, and assert `held critical`.

### IN-07: In live mode the API date and the pipeline date differ, and the Service comment says otherwise

**File:** `src/BasketRisk/Humidity/Service.cls:8-9`, `Service.cls:198`, `src/BasketRisk/Lot/Stock.cls:19-25`

**Issue:** Still present. The comment says "Today stays the business date of every sample either way", but a live sample gets `asOf` from the date of the real UTC hour, while `Stock.Context` always uses the `Today` setting (D-04).

**Fix:** Limit the sentence to replay, and note the difference next to the live mode text of the README or confirm with the author.

### IN-10: `TestContext` cannot tell whether `Context` returns the saved board

**File:** `src/BasketRisk/Test/LotServiceTest.cls:371-382`

**Issue:** Still present. The test only asserts that `ValidBoard` accepts the two outputs. A `Context` that always returned `0` and `""` would pass.

**Fix:**
```objectscript
set sc=##class(BasketRisk.Humidity.BoardState).Read(##class(BasketRisk.Lot.Stock).#SERVICE,.complete,.hour)
do $$$AssertEquals(boardComplete,complete,"complete is the saved value")
do $$$AssertEquals(boardHour,hour,"lastHour is the saved value")
```

### IN-11: A live sample that skips an hour restarts the count in memory only, so the board can read complete while it is in flight

**File:** `src/BasketRisk/Humidity/Service.cls:210-230`

**Issue:** Still present. When D-43 (9) or D-44 sets `SamplesSinceReset=0`, a warning is now written, but no board value is saved before the send. The row keeps its previous value, possibly `complete: true`, until the answer or the send failure, at most `SYNCTIMEOUT` (30 s). D-43 (7) does not catch it, since both reads see the same row.

**Fix:** With the author's agreement, save the board incomplete where the warning is written:
```objectscript
if reason'="" {
    $$$LOGWARNING("BasketRisk humidity live sample count restarts at "_hour_": "_reason)
    do ..LogBoardError(..SaveBoard("",0))
}
```

### IN-13: No test fails if the REST methods stop passing the board source

**File:** `src/BasketRisk/Test/LotServiceTest.cls:624-760` (with `src/BasketRisk/API/Lots.cls:31`, `Lots.cls:69` and the `boardSource = ""` defaults of the services)

**Issue:** Still present. The second board read reaches clients only because `Next()` and `Packable()` of the REST class pass `Stock.#SERVICE` as the last argument. The default `""` silently skips the second read. The tests call the services and the `...Reply` methods with their own source or none, so dropping the argument would reopen the earlier WR-03 unnoticed.

**Fix:** Add a test that calls the REST methods through `%request` stubs with a seam that changes the board between the two reads, or move context, holds and second read into one method that the REST layer cannot call without the source.

### IN-14: `OnProcessInput` has grown to about 120 lines with interleaved replay and live rules

**File:** `src/BasketRisk/Humidity/Service.cls:141-259`

**Issue:** One method holds the owed save, the live poll gate, the fetch, the end-of-replay resend and completion, the live hour lookup, the reset save, both count restart rules with their warning, the send, the failure handling and the bookkeeping, with `mode` tested in five places. WR-08 and IN-11 are both cases where the order of these steps matters and is hard to see.

**Fix:** Extract the end-of-replay branch (`Service.cls:162-183`) and the live restart block (`Service.cls:210-229`) into their own methods, without changing behaviour.

### IN-15: The documented causes of a skipped live hour leave out a weather answer without the current hour

**File:** `README.md:169`, `docs/openapi.json:269` (with `src/BasketRisk/Humidity/Service.cls:189-193`)

**Issue:** The changed text names two causes of an hour with no sample: "every weather fetch of the hour failed, or the Service ran no cycle in it". There is a third path in the code: the fetch succeeds but the answer does not contain the current hour, the Service logs an error and sends nothing. The next sample sent then restarts the count too. An operator reading the parenthesis would not expect it.

**Fix:** Add "or the weather answer did not contain it" to both parentheses.

---

_Reviewed: 2026-12-05T11:29:38Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
