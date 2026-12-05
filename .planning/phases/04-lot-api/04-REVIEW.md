---
phase: 04-lot-api
reviewed: 2026-12-05T16:40:33Z
depth: standard
files_reviewed: 3
files_reviewed_list:
  - README.md
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Test/ReplayRetryTest.cls
findings:
  critical: 0
  warning: 1
  info: 7
  total: 8
  necessity: 1
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-05T16:40:33Z
**Depth:** standard
**Files Reviewed:** 3
**Status:** issues_found

## Summary

This review covers the changes since `e2bcfe7` (gap G-04-32, plans 04-28 to 04-30, WR-10 option A, D-48): the live clock set back guard now compares with the last hour sent, plus the Service comments, the warning text, one new live test and the README "A clock set back" bullet. Called code (`Process`, `Rule`, `Weather`, `BoardState`, `RetryServiceProbe`) was read to trace the behaviour.

No blocker and no behaviour defect was found in the changed code. The findings are one redundant condition in the guard (WR-11), and text and test accuracy items.

Verdict on WR-10, by reading: **closed.**

- `LastSentLiveHour` is written only before a send (`Service.cls:234`) and cleared only at a start (`Service.cls:132`). `LastLiveHour` takes the hour of an answered sample (`Service.cls:265`). With the guard at `Service.cls:157`, the last sent hour therefore never moves back and is never earlier than the last answered hour, so every clock hour that D-47 refused is still refused.
- The sequence of WR-10 now stops at its third step: the hour between is neither polled, sent nor counted. `UnevaluatedLiveHour` can no longer be replaced by an earlier hour, so its description as "the latest" one holds again.
- Back at the unanswered hour, the retry is counted although the Process may already have evaluated it during the lost attempt (D-43 (4)). A count restart happens before the send, so that hour still belongs to the new count, and no second counted sample can repeat it.
- `TestLiveEarlierHourAfterALostSend` covers the lost send form of the sequence. Remaining test gaps are in IN-20.

IN-07, IN-11, IN-14 and IN-17 are still present and keep their ids. IN-01 to IN-06, IN-10, IN-13 and IN-16 concern files outside this scope; they are not re-reported and stay in the ledger. Note for IN-16: the sentence proposed by the earlier review says "last evaluated hour". If it is taken up, it should now say "last sent hour" (D-48). IN-12 stays as the ledger records it; its disposition is the author's.

Checks run: `scripts/check_openapi.py` (`OPENAPI-KEYS-OK cases=13`) and a read-only evaluation of the ObjectScript `]` operator in the `SC` namespace (used by WR-11). The ObjectScript test classes and `check_lots.sh` were not run, and the results recorded in `04-NOTES.md` were not re-verified. Nothing was compiled, no host or setting was touched and no source file was changed.

## Narrative Findings (AI reviewer)

## Warnings

### WR-11: Impossible-state guard: `LastSentLiveHour'=""` in the clock set back guard

**File:** `src/BasketRisk/Humidity/Service.cls:157`
**Category:** necessity
**Issue:** The first condition cannot change the result. When `LastSentLiveHour` is empty, `..LastSentLiveHour]clockHour` is already false, because in ObjectScript the empty string follows no string (evaluated in the running instance: `""]"2026-11-26T13:00"` is 0 and `""]""` is 0). The guarded state, "nothing sent yet is taken as a later hour", cannot occur. This is the shape of WR-09, which the author removed. The redundancy predates D-48: the D-47 guard had it with `LastLiveHour`, and the fix proposed under WR-10 kept it. It has no effect on behaviour.

The two similar checks below are not redundant and must stay: at `Service.cls:224` and `Service.cls:229` the empty value is on the right of `]`, where the comparison would be true.

**Fix:** Removal is the author's decision. If removed:
```objectscript
// "" follows no hour, so nothing is refused before the first send
if ..LastSentLiveHour]clockHour {
```

## Info

### IN-07: In live mode the API date and the pipeline date differ, and the Service comment says otherwise

**File:** `src/BasketRisk/Humidity/Service.cls:8-9`, `Service.cls:209`, `README.md:164`

**Issue:** Still present. The comment says "Today stays the business date of every sample either way", but a live sample gets `asOf` from the date of the real UTC hour, while the Lot API uses the `Today` setting (D-04).

**Fix:** Limit the sentence to replay, and note the difference next to the live mode text of the README or confirm with the author.

### IN-11: A live sample that skips an hour restarts the count in memory only, so the board can read complete while it is in flight

**File:** `src/BasketRisk/Humidity/Service.cls:219-241`

**Issue:** Still present. When D-43 (9) or D-44 sets `SamplesSinceReset=0`, a warning is written, but no board value is saved before the send. The row keeps its previous value, possibly `complete: true`, until the answer or the send failure, at most `SYNCTIMEOUT` (30 s). D-43 (7) does not catch it, since both reads see the same row.

**Fix:** With the author's agreement, save the board incomplete where the warning is written:
```objectscript
if reason'="" {
    $$$LOGWARNING("BasketRisk humidity live sample count restarts at "_hour_": "_reason)
    do ..LogBoardError(..SaveBoard("",0))
}
```

### IN-14: `OnProcessInput` is about 125 lines with interleaved replay and live rules

**File:** `src/BasketRisk/Humidity/Service.cls:146-270`

**Issue:** Still present. The method holds the owed save, the clock guard, the live poll gate, the fetch, the end-of-replay resend and completion, the live hour lookup, the reset save, both count restart rules with their warning, the send, the failure handling and the bookkeeping, with `mode` tested in five places. The choice among the live hour variables (`LastLiveHour`, `LastSentLiveHour`, `UnevaluatedLiveHour`) was the cause of WR-10 and is hard to see in this layout.

**Fix:** Extract the live gate (`Service.cls:153-164`), the end-of-replay branch (`Service.cls:172-195`) and the live restart block (`Service.cls:221-240`) into their own methods, without changing behaviour.

### IN-17: `LastLiveHour` and `LastHour` are documented as "handed to the Process" but are set only on an answered sample

**File:** `src/BasketRisk/Humidity/Service.cls:91-92`, `Service.cls:97-98`

**Issue:** Still present. Both properties are written only after a successful send (`Service.cls:261`, `Service.cls:265`). A lost send is also handed to the Process and leaves them unchanged. Since D-48 the clock guard depends on the difference: "the last live hour handed to the Process" now describes `LastSentLiveHour` (`Service.cls:108-112`), not `LastLiveHour`.

**Fix:** "Hour of the last answered sample (for the replay complete line)." and "Last live hour answered (D-46 (1))."

### IN-18: The Service header still states the poll rule without the new exception, and "the last live hour" is now ambiguous

**File:** `src/BasketRisk/Humidity/Service.cls:10-11`, `Service.cls:17-18`

**Issue:** Two sentences next to the rewritten one read wrongly now that the header names both an answered and a sent hour.

- Lines 10-11: live mode "polls at the first cycle whose clock hour is later than the last live hour answered". After hour H is answered and H+2 is lost, a clock at H+1 is later than the last hour answered and is not polled.
- Lines 17-18: "A failed fetch or send leaves the last live hour as it is". The sentence before it speaks of the last live hour **sent**, which a failed send does move (`Service.cls:234`). Only the last hour answered stays.

**Fix:** "polls at the first cycle whose clock hour is later than the last live hour answered, unless the clock was set back (below)" and "A failed fetch or send leaves the last live hour answered as it is".

### IN-19: The README says the last sent hour is later than `lastHour` after a lost or not-evaluated answer, which is not always so

**File:** `README.md:172`

**Issue:** "The last sent hour is later than `lastHour` when its answer was lost or said a zone could not be evaluated." After a restart, `lastHour` still holds the hour saved by the previous run (`README.md:175`, `Service.cls:134`). If the Service restarts within the same UTC hour and the first sample is lost or not evaluated, the last sent hour equals `lastHour`. After a restart with the clock behind the stored hour, it is earlier. The rule itself is described correctly; only this comparison is too strong, and a reader could use it to guess the last sent hour from the API answer.

**Fix:** With the author's agreement: "The last sent hour can differ from `lastHour`, for example it is later when an answered run goes on and the next answer is lost or says a zone could not be evaluated."

### IN-20: No test sets the clock back before any answer or after a not-evaluated answer, and one test comment still describes the D-47 rule

**File:** `src/BasketRisk/Test/ReplayRetryTest.cls:694-697`, `ReplayRetryTest.cls:744-794`

**Issue:**

- D-48 also refuses an earlier hour when nothing was answered yet in this run: the first sample, with Reset, is lost and the clock is then set back (`LastLiveHour=""`, `LastSentLiveHour` set). The D-47 guard sent that hour. Every clock set back test answers at least one hour first (`ReplayRetryTest.cls:664`, `:704`, `:755`), so a guard that kept the old `LastLiveHour'=""` condition beside the new comparison would pass them all.
- The new test covers a lost send. The other case named in D-48 and in the README, a later hour answered "not evaluated", has no clock set back test. Both paths set `LastSentLiveHour` at the same line, so the risk is low.
- The comment of `TestLiveEarlierHourAfterACompleteBoard` says a start "clears the last live hour, so the earlier hour is then sent". What lets it be sent is now the cleared last hour **sent**, and the test asserts only `LastLiveHour=""` after the start (`:723`).

**Fix:** Add a live test: `LiveProbe($listbuild("lost","1"))`, `LiveCycle(LiveAt(2))`, then `LiveCycle(LiveAt(1))`; assert one send, one warning and a board that is not complete; then `LiveCycle(LiveAt(2))` and assert a second send with Reset. Reword the comment to "clears the last hour sent" and assert `service.LastSentLiveHour=""` after `OnInit`.

---

_Reviewed: 2026-12-05T16:40:33Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
