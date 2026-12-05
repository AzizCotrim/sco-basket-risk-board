---
phase: 04-lot-api
reviewed: 2026-12-05T12:32:59Z
depth: standard
files_reviewed: 4
files_reviewed_list:
  - README.md
  - docs/openapi.json
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Test/ReplayRetryTest.cls
findings:
  critical: 0
  warning: 1
  info: 5
  total: 6
  necessity: 0
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-05T12:32:59Z
**Depth:** standard
**Files Reviewed:** 4
**Status:** issues_found

## Summary

This review covers the changes since `977b34b` (gaps G-04-22 and G-04-23, plans 04-25 to 04-27): the refusal of a live clock hour before the last answered one, the reduced live poll gate, three new tests, and the README and OpenAPI text. Called code (`Process`, `BoardState`, `Weather`, the test probes) was read to trace the behaviour.

No blocker was proven. The new guard does what D-47 says, but it compares only with the last hour **answered**. An hour that was sent, not answered and possibly evaluated by the Process can still be followed by an earlier one, and the board can then turn complete on two samples that evaluate nothing new (WR-10). The trigger needs two faults together and was not reproduced. Two new info items are IN-16 and IN-17.

Verdicts on the findings addressed by these plans, by reading:

| Finding | Verdict |
|---|---|
| WR-08 | Closed as D-47 describes it (`Service.cls:154-159`). The review's sequence is covered by `TestLiveEarlierHourIsNotSent`, and the complete-board and restart cases by `TestLiveEarlierHourAfterACompleteBoard`. A residual path outside the wording of D-47 is WR-10. |
| WR-09 | Closed. `LastLiveHour` is still written only together with `LastLiveCall`, so the two remaining conditions are enough. |
| IN-12 | The header sentence quoted there is now true: within one run of the host an answered hour is not sent again. The ledger disposition is the author's. |
| IN-15 | Closed. `README.md:171` and `docs/openapi.json:269` name the third cause in the same words. |
| G-04-23 | `TestStartDropsAnOwedBoardValue` would fail if `OnInit` stopped clearing `BoardOwed` before its own save. |

IN-07, IN-11 and IN-14 are still present and keep their ids. IN-01, IN-02, IN-03, IN-04, IN-05, IN-06, IN-10 and IN-13 concern files outside this scope; they are not re-reported and stay in the ledger. `src/BasketRisk/Lot`, `src/BasketRisk/API`, `LotServiceTest.cls` and `scripts/` have no changes since the diff base.

Checks run: `scripts/check_openapi.py` (`OPENAPI-KEYS-OK cases=13`). The ObjectScript test classes and `check_lots.sh` were not run; the results recorded in `04-NOTES.md` were not re-verified. WR-10 follows from reading the code. No source file was changed, nothing was compiled and no host or setting was touched.

## Narrative Findings (AI reviewer)

## Warnings

### WR-10: The clock set back guard ignores an hour that was sent but not answered, so the board can still turn complete on samples that evaluate nothing

**File:** `src/BasketRisk/Humidity/Service.cls:155` (with `Service.cls:222-232`, `Service.cls:247`, `Service.cls:254-256`, `Humidity/Process.cls:168-175`)

**Issue:** The guard compares the clock hour with `LastLiveHour`, the last hour answered. The Process can be ahead of it: a send that times out may still be processed late, and a sample answered `NotEvaluated` has already saved the zones that did not fail. With `ConsecutiveHours` 2:

1. Hour H is answered and the board is complete.
2. No sample is sent in H+1 (for example the fetches fail). At H+2 the count restarts (D-44), the send times out and the Process still evaluates H+2. `LastLiveHour` stays H, `LastSentLiveHour` and `UnevaluatedLiveHour` are H+2.
3. The clock is set back to H+1. The guard passes, because H+1 is later than H. Neither restart rule acts, because both need a later hour.
4. H+1 is sent. For every zone already at H+2, `Process.Step` saves nothing and the answer is OK. The Service counts it (1), clears `UnevaluatedLiveHour` and sets `LastLiveHour` to H+1.
5. The clock reaches H+2 again. H+2 is sent, which is a repeat of the zone's last hour and saves nothing. It is counted (2) and the board turns `complete: true`.

Neither of the two counted samples evaluated a new hour. Since the gap the zones evaluated one hour only, so a zone that became humid at H+2 has no issue yet and its soft lots read as good on a complete board. This is the failure of WR-08 by another path, and it contradicts `README.md:170-171` ("complete again only after `ConsecutiveHours` new evaluated samples"). If the send at H+1 fails too, `Service.cls:247` also replaces `UnevaluatedLiveHour` with the earlier hour, against its description as "the latest" one (`Service.cls:112`).

The trigger is rare: an hour that was passed over, an unanswered later sample that the Process evaluated at least in part, and a backward clock step. No test covers it.

**Fix:** D-47 names the last hour answered, so confirm the change with the author. It adds no number or setting. Compare with the last hour sent, which is never earlier than the last hour answered once the guard holds:
```objectscript
// an hour before the last one sent, answered or not, is not a new sample: the clock was set back
if (..LastSentLiveHour'="")&&(..LastSentLiveHour]clockHour) {
    $$$LOGWARNING("BasketRisk humidity live clock hour "_clockHour_" is before the last sent hour "_..LastSentLiveHour)
    do ..LogBoardError(..SaveBoard("",0))
    quit $$$OK
}
```
Update the warning fragment in the two WR-08 tests and the wording of `Service.cls:13-15` and `README.md:172`. Add a live test: two answered hours, `LiveCycle(LiveAt(4))` answered `"lost"`, then `LiveCycle(LiveAt(3))`; assert three sends, `SamplesSinceReset` 0 and a board that is not complete.

## Info

### IN-07: In live mode the API date and the pipeline date differ, and the Service comment says otherwise

**File:** `src/BasketRisk/Humidity/Service.cls:8-9`, `Service.cls:207`, `README.md:164`

**Issue:** Still present. The comment says "Today stays the business date of every sample either way", but a live sample gets `asOf` from the date of the real UTC hour, while the Lot API uses the `Today` setting (D-04).

**Fix:** Limit the sentence to replay, and note the difference next to the live mode text of the README or confirm with the author.

### IN-11: A live sample that skips an hour restarts the count in memory only, so the board can read complete while it is in flight

**File:** `src/BasketRisk/Humidity/Service.cls:217-239`

**Issue:** Still present. When D-43 (9) or D-44 sets `SamplesSinceReset=0`, a warning is written, but no board value is saved before the send. The row keeps its previous value, possibly `complete: true`, until the answer or the send failure, at most `SYNCTIMEOUT` (30 s). D-43 (7) does not catch it, since both reads see the same row.

**Fix:** With the author's agreement, save the board incomplete where the warning is written:
```objectscript
if reason'="" {
    $$$LOGWARNING("BasketRisk humidity live sample count restarts at "_hour_": "_reason)
    do ..LogBoardError(..SaveBoard("",0))
}
```

### IN-14: `OnProcessInput` has grown to about 120 lines with interleaved replay and live rules

**File:** `src/BasketRisk/Humidity/Service.cls:144-268`

**Issue:** Still present, and the method grew with the clock guard. It holds the owed save, the clock guard, the live poll gate, the fetch, the end-of-replay resend and completion, the live hour lookup, the reset save, both count restart rules with their warning, the send, the failure handling and the bookkeeping, with `mode` tested in five places. WR-10 and IN-11 are both cases where the order of these steps and the choice among four hour variables matter and are hard to see.

**Fix:** Extract the live gate (`Service.cls:151-162`), the end-of-replay branch (`Service.cls:170-193`) and the live restart block (`Service.cls:217-238`) into their own methods, without changing behaviour.

### IN-16: The OpenAPI description of `complete` does not mention a clock set back

**File:** `docs/openapi.json:269`

**Issue:** The description lists the conditions for `complete` and some causes of `false`. With the clock set back, the board reads `false` although enough samples were evaluated and the last one left nothing pending. Only the README explains it. Plan 04-27 left it out on purpose, since "true only when" states necessary conditions and so stays correct; a client that reads only the contract still cannot explain this `false`, which can last until the clock passes the last evaluated hour.

**Fix:** With the author's agreement, add one sentence: "In live mode, false also while the server clock is before the last evaluated hour, until a later hour is evaluated or the humidity Service restarts."

### IN-17: `LastLiveHour` and `LastHour` are documented as "handed to the Process" but are set only on an answered sample

**File:** `src/BasketRisk/Humidity/Service.cls:90-91`, `Service.cls:96-97`

**Issue:** Both properties are written only after a successful send (`Service.cls:259`, `Service.cls:263`). A lost send is also handed to the Process and leaves them unchanged. The new clock guard depends on the "answered" meaning, and `LastSentLiveHour` (`Service.cls:107-110`) is the property that actually records the hour handed over, so the two comments invite using the wrong one.

**Fix:** "Hour of the last answered sample (for the replay complete line)." and "Last live hour answered (D-46 (1))."

---

_Reviewed: 2026-12-05T12:32:59Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
