---
phase: 04-lot-api
reviewed: 2026-12-04T00:35:57Z
depth: standard
files_reviewed: 20
files_reviewed_list:
  - README.md
  - data/lot-expected.json
  - docs/openapi.json
  - scripts/check_lots.sh
  - scripts/lot_oracle.py
  - scripts/test_lot_oracle.py
  - src/BasketRisk/API/Lots.cls
  - src/BasketRisk/Humidity/BoardState.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Lot/Next.cls
  - src/BasketRisk/Lot/Packable.cls
  - src/BasketRisk/Lot/Stock.cls
  - src/BasketRisk/Test/LotApiTest.cls
  - src/BasketRisk/Test/LotRuleTest.cls
  - src/BasketRisk/Test/LotServiceTest.cls
  - src/BasketRisk/Test/ReplayRetryTest.cls
  - src/BasketRisk/Test/ServiceTest.cls
  - src/BasketRisk/TestSupport/MarkErrorProbe.cls
  - src/BasketRisk/TestSupport/RetryServiceProbe.cls
  - src/BasketRisk/TestSupport/StepErrorProbe.cls
findings:
  critical: 1
  warning: 3
  info: 3
  total: 7
  necessity: 0
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-04T00:35:57Z
**Depth:** standard
**Files Reviewed:** 20
**Status:** issues_found

## Summary

This review covers the gap closure plans 04-08 to 04-13 (changes since `a195437`): the persisted humidity board state, the `humidityBoard` field in both lot answers, the summary warning, the new tests and probes, the regenerated answer key, the check script, the OpenAPI file and the README. Called code (`Process`, `Rule`, `Weather`, `Operation`, `ZoneState`, `Exposure`, `Setup/Production`) was read to trace the board state.

The default replay path behaves as D-38 to D-41 describe. The live path does not deliver the guarantee the field exists for: after every Service start in live mode the board reads `complete: true` while no zone can yet have an issue (CR-01). This confirms the open point recorded in `04-13-SUMMARY.md`. The code follows the letter of D-41 (3), so the fix needs the author's decision. Three warnings cover other ways `complete` can be wrong.

Checks run: `scripts/test_lot_oracle.py` (48 tests, OK), `scripts/check_openapi.py` (`OPENAPI-KEYS-OK cases=13`), `scripts/check_lots.sh` on the running board (`CHECK-LOTS-OK cases=13`), two pure class methods evaluated in namespace `SC` and two production settings read (see CR-01). The ObjectScript test classes were not run. No source file was changed, nothing was compiled and no host or setting was touched.

Findings of the previous review that are still `open` in `04-REVIEW-DISPOSITION.md` (WR-02, IN-01 to IN-07) are tracked there and are not repeated here. Their code is still present (for example the unguarded join at `Lot/Stock.cls:186`). New findings are numbered after the old ones (WR-03 onward, IN-08 onward) so that no recorded id is reused.

## Narrative Findings (AI reviewer)

## Critical Issues

### CR-01: In live mode the board reads `complete: true` right after a Service start, when no zone can have an issue yet

**File:** `src/BasketRisk/Humidity/Service.cls:181` and `src/BasketRisk/Humidity/Service.cls:199-202` (with `Service.cls:81`, `Service.cls:152-160`, `Process.cls:67-82`, `Rule.cls:45-59`)

**Issue:** Confirmed. The chain on the first live sample after any Service start:

1. `OnInit` sets `NeedsReset=1` (`Service.cls:81`) and marks the board incomplete (`Service.cls:82`).
2. The first live cycle sends the current hour with `Reset=1` (`Service.cls:139-150`, `Service.cls:160`).
3. The Process has the Operation delete every `BasketRisk-humidity-` issue (`Process.cls:67-76`, `Operation.cls:94-95`, `Operation.cls:440-464`) and deletes every `ZoneState` row (`Process.cls:77`, `Process.cls:235-238`).
4. Each zone is then stepped from empty counters (`Process.cls:80-82`, `Process.cls:163-176`). One sample makes `ha` and `hc` at most 1. `ConsecutiveHours` is 2 (`Process.cls:48`, `Setup/Production.cls:40`), so `Rule.Evaluate` returns the old level, which is empty (`Rule.cls:55-59`), even at 99% RH.
5. `Action("","")` is empty (`Rule.cls:68`, `Process.cls:190-193`), so nothing is sent and the answer has `Pending=0`.
6. The Service saves `BoardEvaluated(hour, CompleteAfter("live",0))`, and `CompleteAfter` returns 1 (`Service.cls:181`, `Service.cls:201`).
7. `Holds` finds no issue and holds nothing (`Lot/Stock.cls:144-155`). `Summary` adds no warning (`Lot/Packable.cls:134`).

The next live sample comes no earlier than `LivePollSeconds` later (`Service.cls:101`, `Service.cls:179`; default 3600, `Service.cls:50`). So for at least one hour after every start (host or container restart, a Service setting change, a switch from replay to live with `weather_up.sh`), both endpoints say the board is complete while the issues have just been deleted and cannot yet be rebuilt. Soft lots in a zone that has been humid for days read as good, `packable` is too high and no warning is shown. A host that restarts more often than the poll interval never rebuilds an issue and always reads complete. With a larger `ConsecutiveHours` the window grows to `ConsecutiveHours - 1` polls.

Evidence beyond reading: in namespace `SC`, `Rule.Evaluate(99,"",ha=0,hc=0,hb=0,50,60,2,2,"keep")` returned `""` with `ha=1`, `hc=1`; `Service.CompleteAfter("live",0)` returned `1`; the running production has `ConsecutiveHours=2` and `LivePollSeconds=3600`. A live cycle itself was not executed, because it needs the container recreated.

This is the silent "free stock" reading that gap G-04-2 was opened to remove. The README says that until the board is complete a zone not yet evaluated again holds nothing and that `complete` is `false` during the rebuild (`README.md:161`), and `docs/openapi.json:269` implies the same. Neither holds in live mode. The code follows D-41 (3) literally, and D-38 and D-41 are the author's rules, so the rule must not be changed without asking. Live mode is opt-in; the default replay is not affected.

**Fix:** Ask the author to choose. Option 1 (recommended), which adds no new number because it reuses `ConsecutiveHours`: a live board is complete only once the Process has had at least `ConsecutiveHours` answered samples since the last reset.
```objectscript
// BasketRisk.Humidity.SampleResponse
Property HoursNeeded As %Integer;

// Process.OnRequest
set pResponse.HoursNeeded=..ConsecutiveHours

// Service: Property Evaluated As %Integer [ InitialExpression = 0 ]; reset it in OnInit,
// add 1 after every answered new sample
ClassMethod CompleteAfter(mode As %String, pending As %Boolean, evaluated As %Integer, needed As %Integer) As %Boolean
{
    quit (mode="live")&&(pending=0)&&(needed>0)&&(evaluated>=needed)
}
```
`SendSample` has to hand `HoursNeeded` back with `pending`. Add a test for the first live sample after a start, and update D-41 (3), the README rule and the OpenAPI description. Option 2: keep the rule and state in the README, the OpenAPI description and the class comment that in live mode `complete: true` does not mean the holds are rebuilt for the first `ConsecutiveHours - 1` polls after a start. Option 2 leaves the API answer unsafe.

## Warnings

### WR-03: The board state is read before the holds, so a restart in between yields "complete" with deleted issues

**File:** `src/BasketRisk/Lot/Stock.cls:37` (with `src/BasketRisk/API/Lots.cls:29-31`, `API/Lots.cls:67-69`, `Lot/Next.cls:31-37`, `Lot/Packable.cls:74-80`)

**Issue:** `Context` reads `BoardState` once. The issues are read later by `Holds`, after item or basket resolution and the link check, with no transaction or re-read. The Service takes care to save "incomplete" before the Reset sample deletes the issues (`Service.cls:152-159`), but a request that read `complete=1` just before that can read the issue table during or after the delete (`Operation.cls:448-461` deletes one issue at a time). It then answers 200 with `complete: true` and some or all holds missing. The window is narrow and was not reproduced.

**Fix:** Read the board again after `Holds` and report complete only when both reads agree:
```objectscript
// after Stock.Holds, in the code that builds the answer for the running production
set sc=##class(BasketRisk.Humidity.BoardState).Read(##class(BasketRisk.Lot.Stock).#SERVICE,.after,.afterHour)
if $$$ISERR(sc) quit sc
if ('after)||(afterHour'=boardHour) set boardComplete=0
```
Because the services take the board as arguments, the simplest shape is one `Stock` method that does read board, read holds, read board, and returns both results.

### WR-04: A failed board save is only logged, so a live board can stay `complete: true` after a pending or failed sample

**File:** `src/BasketRisk/Humidity/Service.cls:168`, `src/BasketRisk/Humidity/Service.cls:181`, `src/BasketRisk/Humidity/Service.cls:127-133`, `src/BasketRisk/Humidity/Service.cls:205-210`

**Issue:** Only the save before a Reset sample blocks the cycle. Elsewhere `LogBoardError` logs and goes on.

- Live mode, unsafe direction: the previous sample left `complete=1`. The new sample is answered with `Pending=1` (an action was not applied), or the send fails. If `BoardEvaluated(hour,0)` (line 181) or `BoardIncomplete()` (line 168) then fails to save, the row keeps `complete=1`, and the API contradicts D-38. After line 181 `LastLiveCall` is already set, so nothing writes the row again for at least `LivePollSeconds`.
- Replay, safe but permanent: `ReplayDone=1` is set (line 127) before the completion save (line 132). If that save fails, line 99 returns on every later cycle, so the board stays incomplete, with the warning on every packable summary, until someone restarts the Service, which deletes the issues and replays everything.

`04-10-PLAN.md` records "logged and the cycle goes on" for the save after an answered sample, so confirm any behaviour change with the author. Retrying the save changes no rule.

**Fix:** Remember the board value that is still owed and write it at the top of every cycle, before the `ReplayDone` and `LivePollSeconds` early returns:
```objectscript
// when a save fails
set ..OwedHour=hour,..OwedComplete=complete,..SaveOwed=1

// first lines of OnProcessInput
if ..SaveOwed {
    set sc=..BoardEvaluated(..OwedHour,..OwedComplete)
    if $$$ISERR(sc) { do ..LogBoardError(sc) } else { set ..SaveOwed=0 }
}
```
Handle the owed `BoardIncomplete` the same way, and add a probe seam that fails `BoardEvaluated`.

### WR-05: A zone hour lost to a failed `Step` is forgotten by the next answer, and the replay board still turns complete

**File:** `src/BasketRisk/Humidity/Service.cls:172-176` (with `src/BasketRisk/Humidity/Process.cls:82-87`, `Process.cls:104`)

**Issue:** When a zone's `Step` fails, the Process answers OK with `Pending=1`. The Service treats the sample as done: it advances the cursor and overwrites `Pending` with the next answer. Nothing resends that hour unless it was the stop hour. A failed `Step` saves no `ZoneState`, so the hour is skipped for that zone and its streak counters are wrong from then on. Example: a zone whose RH first reaches 50% in the hour before the stop hour. If that `Step` fails, the stop hour counts as its first hour, no issue opens, the answer has nothing pending, and the replay saves `complete=1` (lines 130-132) with that zone's soft lots free. A failed Operation call heals itself, because the action is recomputed from the applied level; a failed evaluation does not. The trigger is rare (a failed state save).

**Fix:** Let the answer distinguish "zone not evaluated" from "action not applied", and keep the cursor in the first case. Repeating the hour is already safe, since `Step` ignores zones whose `LastHour` is that hour (`Process.cls:166-171`):
```objectscript
// Process, in the Step error branch
set pResponse.NotEvaluated=1
// Service: when the answer says NotEvaluated, handle it like a failed send
// (mark the board incomplete, do not advance the cursor)
```
This changes when the replay advances, so confirm it with the author.

## Info

### IN-08: The Service class comment now contradicts itself about failed sends

**File:** `src/BasketRisk/Humidity/Service.cls:14-15` and `src/BasketRisk/Humidity/Service.cls:22-24`

**Issue:** Lines 14-15 say "A failed fetch or a failed send is logged and changes nothing". Lines 22-24 and the code at lines 121 and 168 say a failed send marks the persisted board incomplete.

**Fix:** Reword lines 14-15, for example "A failed fetch changes nothing; a failed send moves no cursor and marks the board incomplete."

### IN-09: No test runs a live-mode Service cycle

**File:** `src/BasketRisk/Test/ServiceTest.cls:56-62`, `src/BasketRisk/Test/ReplayRetryTest.cls:121-125`, `src/BasketRisk/Humidity/Service.cls:97`

**Issue:** The live rules of D-41 (3) are covered only by the pure `CompleteAfter`. Every cycle test requires replay mode, because `OnProcessInput` calls `Weather.Mode()` directly and there is no seam. The live write points, and the first live sample after a reset (CR-01), are never exercised.

**Fix:** Add a `Mode()` method on the Service that returns `Weather.Mode()`, override it (and the current hour) in `RetryServiceProbe`, and test: the first sample after a start, a pending answer, a lost send and a failed fetch.

### IN-10: `TestContext` cannot tell whether `Context` returns the saved board

**File:** `src/BasketRisk/Test/LotServiceTest.cls:262-273`

**Issue:** The test only asserts that `ValidBoard` accepts the two board outputs. A `Context` that ignored `BoardState` and always returned `0` and `""` would pass. Only `check_lots.sh` compares against the saved row, and only on a complete state A board.

**Fix:** Also read the row and compare:
```objectscript
set sc=##class(BasketRisk.Humidity.BoardState).Read(##class(BasketRisk.Lot.Stock).#SERVICE,.complete,.hour)
do $$$AssertEquals(boardComplete,complete,"complete is the saved value")
do $$$AssertEquals(boardHour,hour,"lastHour is the saved value")
```

---

_Reviewed: 2026-12-04T00:35:57Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
