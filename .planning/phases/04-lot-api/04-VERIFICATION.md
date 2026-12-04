---
phase: 04-lot-api
verified: 2026-12-04T00:41:08Z
status: human_needed
score: 36/38 must-haves verified
covered_files:
  - .planning/phases/04-lot-api/04-01-PLAN.md
  - .planning/phases/04-lot-api/04-01-SUMMARY.md
  - .planning/phases/04-lot-api/04-02-PLAN.md
  - .planning/phases/04-lot-api/04-02-SUMMARY.md
  - .planning/phases/04-lot-api/04-03-PLAN.md
  - .planning/phases/04-lot-api/04-03-SUMMARY.md
  - .planning/phases/04-lot-api/04-04-PLAN.md
  - .planning/phases/04-lot-api/04-04-SUMMARY.md
  - .planning/phases/04-lot-api/04-05-PLAN.md
  - .planning/phases/04-lot-api/04-05-SUMMARY.md
  - .planning/phases/04-lot-api/04-06-PLAN.md
  - .planning/phases/04-lot-api/04-06-SUMMARY.md
  - .planning/phases/04-lot-api/04-07-PLAN.md
  - .planning/phases/04-lot-api/04-07-SUMMARY.md
  - .planning/phases/04-lot-api/04-08-PLAN.md
  - .planning/phases/04-lot-api/04-08-SUMMARY.md
  - .planning/phases/04-lot-api/04-09-PLAN.md
  - .planning/phases/04-lot-api/04-09-SUMMARY.md
  - .planning/phases/04-lot-api/04-10-PLAN.md
  - .planning/phases/04-lot-api/04-10-SUMMARY.md
  - .planning/phases/04-lot-api/04-11-PLAN.md
  - .planning/phases/04-lot-api/04-11-SUMMARY.md
  - .planning/phases/04-lot-api/04-12-PLAN.md
  - .planning/phases/04-lot-api/04-12-SUMMARY.md
  - .planning/phases/04-lot-api/04-13-PLAN.md
  - .planning/phases/04-lot-api/04-13-SUMMARY.md
  - README.md
  - data/lot-expected.json
  - docs/openapi.json
  - scripts/check_lots.sh
  - scripts/check_openapi.py
  - scripts/lot_oracle.py
  - scripts/test_lot_oracle.py
  - src/BasketRisk/API/Lots.cls
  - src/BasketRisk/Humidity/BoardState.cls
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
  - src/BasketRisk/Test/ServiceTest.cls
  - src/BasketRisk/Test/ZoneTest.cls
  - src/BasketRisk/TestSupport/MarkErrorProbe.cls
  - src/BasketRisk/TestSupport/RetryProcessProbe.cls
  - src/BasketRisk/TestSupport/RetryServiceProbe.cls
  - src/BasketRisk/TestSupport/StepErrorProbe.cls
covered_digest: "v4:sha256:b3e01fcc5e56166b08f1e31de35fb5d502831583b39f0978ab32c31abb5971a8"
behavior_unverified: 1
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: 21/22
  gaps_closed:
    - "G-04-8: Process.OnRequest answers Pending 1 when a zone's Step fails and when MarkApplied fails (two tests, passed)"
    - "G-04-2: both lot answers expose the persisted humidity board, as defined by D-38 to D-41 (the live mode consequence of D-41 (3) is open, see human_verification)"
  gaps_remaining: []
  regressions: []
behavior_unverified_items:
  - truth: "04-10: in live mode a newly answered sample makes the board complete exactly when nothing is pending (D-38)"
    test: "Run a Service cycle in live mode through a probe: one answered sample with nothing pending, one with an action pending, and one failed send"
    expected: "The probe board row reads complete 1, then complete 0, then complete 0, each with the right lastHour"
    why_human: "CompleteAfter is tested as a pure method and the write line is exercised in replay mode only; OnProcessInput calls Weather.Mode() directly, so no test runs a live cycle (04-REVIEW IN-09)"
human_verification:
  - test: "Decide on 04-REVIEW CR-01: in live mode, every start of the humidity Service deletes the humidity issues and zone counters, the first sample cannot open any zone (ConsecutiveHours 2), and the board is still saved complete 1. Triage WR-03, WR-04 and WR-05 at the same time"
    expected: "The author chooses: change D-41 (3) so a live board is complete only after enough answered samples (gap closure), or keep the rule and say so in README and openapi.json (accept, with override), and records dispositions in 04-REVIEW-DISPOSITION.md"
    why_human: "The code follows D-38 and D-41 (3) literally; changing or keeping the rule is the author's decision"
  - test: "Live mode board transition (behavior-unverified truth 29): add a live cycle test or accept it by override"
    expected: "The three live cases have behavioral evidence, or an accepted override is recorded"
    why_human: "No test runs a live Service cycle"
  - test: "04-13-PLAN human-check: Read the new \"Humidity board\" rule and the Try it outputs as Sam on a December Monday: confirm you would understand from humidityBoard and the summary when the numbers are complete and when to check again before shipping."
    expected: "The rule and outputs are clear enough to act on"
    why_human: "Usability judgment. The README sentence 'During that window complete is false' does not hold in live mode (CR-01)"
  - test: "04-07-PLAN human-check: Read the README \"Lot API\" section as Sam on a December Monday: run the first curl command and confirm the answer names the lot to use, its zone and the humidity flag in a way you would act on; confirm the packable example and its summary sentence read clearly."
    expected: "Passed in UAT test 1 on 2026-12-03; the section changed since (board rule and outputs), so one confirmation closes both reads"
    why_human: "Usability judgment"
  - test: "Judgment prohibition 04-10: 'The running production is not restarted by this plan; the restart is the author's decision in 04-11'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (Event Log at 00:09:30 UTC still reports the Service running the previous code; the restart is recorded at 00:14:30 UTC after the author's reply)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-13: 'README outputs are copied from a run in this plan; no value is typed or adjusted by hand'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (5 of 5 README command blocks reproduce the printed output)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-13: 'The key is never edited to make check_lots.sh pass; mutation runs use temporary copies'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (data/lot-expected.json has two commits, 4f1677a and 2d6ce3a; a fresh dump gives LOT-ORACLE-MATCH)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Acknowledge the 6 test-tier prohibitions of plans 04-08, 04-09 (two), 04-10, 04-11 and 04-13 listed in the report section 'Prohibitions'"
    expected: "Accept the verifier evidence per item, or ask for a wired enforcement check"
    why_human: "unverified-prohibition: none carries a wired check descriptor, so each is flagged fail-closed even where checks passed"
---

# Phase 4: Lot API Verification Report

**Phase Goal:** As Sam, I want to ask which lot to use next and how many baskets I can pack today, so that I ship good stock first.
**Verified:** 2026-12-04T00:41:08Z
**Status:** human_needed
**Re-verification:** Yes, after gap closure plans 04-08 to 04-13 (UAT gaps G-04-8 and G-04-2)

The previous report had no `gaps:` section; the gaps come from 04-UAT.md. All truths were checked again on this pass.

## Note on MVP mode

`user-story.validate` rejects the goal because it reads "As Sam, ..." instead of "As a ...". As in the previous pass, the verification was not refused: role, capability and outcome are all present. To follow the rule strictly, run `/gsd-mvp-phase 4`.

## User Flow Coverage

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Sam asks which lot is next | The FEFO lot, its zone and any humidity flag | All components recomputed from the contest CSVs match REST | pass |
| Sam asks how many baskets he can pack | Count, limiting components, sentence | All 8 baskets recomputed: 0, 0, 126, 0, 1270, 980, 0, 0 | pass |
| Sam sees which lots each component uses | Lots and quantities | usedLots equal the recomputation (empty when the count is 0, D-36) | pass |
| Sam knows whether the humidity holds are complete | humidityBoard in both answers, warning when incomplete | `complete: true`, `lastHour: 2026-11-26T17:00` on the running board; incomplete cases proven by tests | pass in replay mode; live mode open (CR-01) |
| Outcome: "so that I ship good stock first" | Expired, expiring and held stock never counts | 24 REST requests against an independent recomputation, 0 differences | pass on the default replay board |

## Goal Achievement

### Observable Truths

Truths 1 to 5 are the ROADMAP success criteria; 6 to 22 are carried from the first pass; 23 to 38 come from the gap closure.

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | SC1: `/lots/next` returns the earliest-expiring lot, skipping expired and expiring lots | VERIFIED | Independent recomputation of every component; `TestDayBoundaries` in the passing suite |
| 2 | SC2: `packable` returns the lots used and the baskets that can be assembled today | VERIFIED | Recomputation of all 8 baskets: counts, usedLots, excludedLots, limiting, summary |
| 3 | SC3: expired, expiring and humidity-held lots are not packable | VERIFIED | Same recomputation; `TestPackableStateA`, `TestPackableReleaseOnClose` passed |
| 4 | SC4: service classes and REST agree; SQL characters are data | VERIFIED | `CHECK-LOTS-OK cases=13`; SQL-text item and basket answer 404; prepared SQL with `?` |
| 5 | SC5: about 10 lot queries written before running, equal to independent SQL | VERIFIED | 13 cases; fresh dump gives the same key; bound SQL layer passed |
| 6 | 04-01: unlinked soft lot fails the preflight and changes nothing | VERIFIED | `ZoneTest`, `MissingReadingTest` passed; 120 links after the suite |
| 7 | 04-01: soft list bound whole; WR-03 and WR-05 of Phase 3 fixed | VERIFIED | `ImpactTest` passed |
| 8 | 04-02: refused or unanswered action is Pending 1; repeated hour re-emits only the unapplied action | VERIFIED | `PipelineTest` passed |
| 9 | 04-02 and G-04-8: Pending 1 also when Step or MarkApplied fails | VERIFIED | `TestStepErrorAnswersPending`, `TestMarkAppliedErrorAnswersPending` passed; `Process.cls` unchanged since b80f702 |
| 10 | 04-02: the Service resends the stop hour until applied, then logs replay complete | VERIFIED | `ReplayRetryTest` passed |
| 11 | 04-03: `ExpiryWindowDays` setting, default 21 | VERIFIED | `Status()` shows 21; `ProductionTest` passed |
| 12 | 04-03: restart approved; hosts run the code; board in state A | VERIFIED | `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3`; 47 classes in IRIS equal to `src/` (Storage blocks ignored) |
| 13 | 04-04: stdlib oracle, approved cases and boundaries | VERIFIED | `test_lot_oracle.py` 48 OK |
| 14 | 04-05: web application idempotent, password only, GET only | VERIFIED | `TestWebAppIdempotent`, `TestUrlMapGetOnly`; POST, PUT, DELETE 405; anonymous 401 |
| 15 | 04-05: Today and window from settings, no URL override | VERIFIED | `Stock.Context` |
| 16 | 04-05: held soft lots flagged, not skipped; closing releases | VERIFIED | `LotServiceTest` passed |
| 17 | 04-05: 400/404, id resolution, FEFO order | VERIFIED | REST edge requests; `LotServiceTest` |
| 18 | 04-05: missing soft link 503; bad context or failed read 500 | VERIFIED | `TestLinkIncomplete`, `TestBadContext`; read-failure branches by inspection |
| 19 | 04-06: per-component rules, sums, ties, independence | VERIFIED | Tests and recomputation |
| 20 | 04-06: cases 8 to 13, release, errors never give a count | VERIFIED | `LotServiceTest` passed |
| 21 | 04-07: `check_lots.sh` passes, fails on a changed key, proves 401 | VERIFIED | Run by the verifier, before and after the suite |
| 22 | 04-07: README "Lot API", `openapi.json`, notes | VERIFIED | 5 of 5 README command blocks reproduce; `OPENAPI-KEYS-OK cases=13` |
| 23 | G-04-2: both endpoints expose the board state, so an incomplete board is never read silently as free stock | UNCERTAIN (warning, decision requested) | Field and warning exist and work in replay mode. In live mode the board reads complete right after a start although no zone can have an issue yet (CR-01, reproduced below). WR-03, WR-04 and WR-05 are narrower paths to the same reading |
| 24 | 04-09: oracle places humidityBoard in 200 bodies only, warns when incomplete, gives both states the finished board (D-38 to D-40) | VERIFIED | Host tests; 10 boards in 13 cases |
| 25 | 04-09: key regenerated by the oracle, nothing else changed | VERIFIED | Structural guard against b80f702 prints 1; commit 2d6ce3a holds only the key and precedes the lot code of 6eb2b74 |
| 26 | 04-09: `openapi.json` HumidityBoard in both responses | VERIFIED | `OPENAPI-KEYS-OK cases=13` |
| 27 | 04-10: board persisted per Service host and readable by the API | VERIFIED | Row `BasketRisk.Humidity.Service 1 2026-11-26T17:00`; a name without a row reads complete 0, empty hour |
| 28 | 04-10: replay board complete only at replay complete with the last hour at the stop hour | VERIFIED | `TestBoardFollowsTheReplay`, `TestDoneWithoutTheStopHourStaysIncomplete` passed |
| 29 | 04-10: live board complete exactly when the answered sample left nothing pending | PRESENT_BEHAVIOR_UNVERIFIED | `Service.cls` lines 181 and 199 to 202 present and wired; `TestCompleteAfter` is pure; no live cycle test. The failed-send write (line 168, mode independent) is tested |
| 30 | 04-10: a start marks the board incomplete and keeps lastHour; the Reset sample waits for that save | VERIFIED | `TestOnInitMarksIncomplete`, `TestResetWaitsForTheBoard` passed |
| 31 | 04-10: test probes write only their own row | VERIFIED | Production snapshot identical before and after the full suite |
| 32 | 04-11: author reply recorded, state A rebuilt, persisted board complete, CallInterval 2 | VERIFIED | `APPROVED_BOARD_RESTART=yes`, `VERIFIED-BOARD-RESTART=1`; row and setting read by the verifier |
| 33 | 04-12: both endpoints carry humidityBoard after expiryWindowDays, read per request | VERIFIED | `Stock.Context` called in both routes; REST bodies carry it; key comparison OK |
| 34 | 04-12: incomplete board appends the D-40 warning; complete board unchanged | VERIFIED | `TestIncompleteBoard`, `TestSummaryWarning` passed |
| 35 | 04-12: never evaluated board is false and null; invalid board or failed read is 500 | VERIFIED | `TestNeverEvaluatedBoard`, `TestBadBoard` passed; the failed-read branch (`Stock.cls` 37 to 38, `Lots.cls` 33 to 34) by inspection |
| 36 | 04-12: rule stays in `BasketRisk.Lot`; full suite passes | VERIFIED | `API/Lots.cls` holds no query; 16 classes, 159 methods passed |
| 37 | 04-13: `check_lots.sh` compares the board, stops on another board, reports a changed one | VERIFIED | OK cases=13; copy with complete false gives `CHECK-LOTS-PRECONDITION` (exit 2); copy with changed lastHour gives `DIFF 1` (exit 1) |
| 38 | 04-13: README board rule, rebuild window and warning; Phase 4 WR-01 recorded fixed | VERIFIED | `README.md` line 161 and Try it outputs; disposition row `WR-01 fixed`. The rebuild-window text describes replay; see CR-01 |

**Score:** 36/38 truths verified (1 present, behavior-unverified; 1 uncertain). None FAILED.

## Weighing CR-01

Reproduced inside a rolled-back transaction with the existing Process probe (Operation scripted, TESTZONE only):

```
@@FIRST ok=1 pending=0 sent=1 first=[reset  ]      first live sample with Reset, RH 61.0
@@STATE rh=61.018 level=[] applied=[]
@@COMPLETEAFTER-live=1
@@SECOND pending=0 sent=[open 2026-11-26T17:00 critical]
@@TLEVEL=0 testzone=0
```

The first sample is above the critical threshold, nothing opens, nothing is pending, so a live Service saves the board complete. The zone opens only on the next sample, at least `LivePollSeconds` (3600) later. This is a composition of the Process probe and the pure `CompleteAfter`; a full live Service cycle was not run.

- **Against the ROADMAP contract:** no success criterion fails. SC3 speaks of zones with an open issue.
- **Against D-38 to D-41:** the code does what D-41 (3) says: "complete after an answered sample with nothing pending". It is not a deviation by the executor.
- **Against the intent of G-04-2:** the gap was opened so that an incomplete board is not read as free stock. In live mode, after a start, it still is. The planner readings the author accepted did not state this consequence; 04-13-SUMMARY raised it afterwards.
- **Reach:** live mode is opt-in; the default replay, the demo board and the goal's user flow are not affected.
- **Classification:** warning with a decision requested, not a blocker. If the author holds that G-04-2 must be true in live mode too, truth 23 becomes a gap and goes to gap closure. If the author keeps the rule, README line 161 ("During that window `complete` is `false`") and the openapi description should say what holds in live mode, and an override can record it:

```yaml
overrides:
  - must_have: "Both endpoints expose the board state, so an incomplete board is never read silently as free stock"
    reason: "{why complete true right after a live start is acceptable}"
    accepted_by: "{name}"
    accepted_at: "{ISO timestamp}"
```

### Advisory (New Scope, Unevidenced)

None. No new blocker was raised.

### Required Artifacts

`verify.artifacts` on the 13 plans: 59 of 59 passed. `BoardState`, `Service`, `Lot/Stock`, `Lot/Next`, `Lot/Packable`, `API/Lots` and the two new probes were read: substantive and wired.

### Key Link Verification

`verify.key-links`: 28 of 31 verified by the tool. The other three (04-06, 04-08, 04-10) failed only because their patterns (`Case(`, `ClassMethod Step(`, `ReplayStop(`) are not valid RE2; checked by hand and by the passing tests: WIRED.

### Data-Flow Trace (Level 4)

| Data | Source | Real data | Status |
|---|---|---|---|
| Lots, quantities, expiry | `SC_Data.ProductInventory` joined to `BasketRiskLotZone` | yes | FLOWING |
| Basket components | `SC_Data.BOM`, `SC_Data.Product` | yes | FLOWING |
| Holds | `SC_Data.Issue` | yes | FLOWING |
| humidityBoard | `BasketRisk_Humidity.BoardState`, written by the running Service | yes | FLOWING |
| Today and window | production settings | yes | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Full IRIS suite (once) | `bash scripts/run_tests.sh` | 16 classes, 159 methods, `All PASSED` | PASS |
| Host tests | `python3 -I scripts/test_*.py` | 26, 48, 9, 13, 17 OK | PASS |
| Lot check | `bash scripts/check_lots.sh` | `CHECK-LOTS-OK cases=13` before and after the suite | PASS |
| Humidity board | `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` | `CHECK-HUMIDITY-OK` | PASS |
| Independent recomputation | verifier script over `dataset/*.csv` and `data/zone-expected.json` | 24 requests, 0 differences | PASS |
| REST edges | lower case, blanks, 5000 characters, NUL, SQL text, wrong methods, anonymous | contract statuses | PASS |
| First live sample | rolled-back probe run above | complete would be saved 1 with no zone open | confirms CR-01 |

The suite writes test data (and reloads the zone data) as designed. The production report, settings, board row, holds, 120 lot links and 4 zone rows were identical before and after; 0 test issues remained. No host was restarted, enabled or disabled, no setting was changed and no source file was modified.

### Probe Execution

No `scripts/*/tests/probe-*.sh` exists or is declared.

### Test Quality Audit

| Tests | Requirement | Circular | Verdict |
|---|---|---|---|
| `LotServiceTest`, `LotApiTest`, `LotRuleTest` | LOT-01 to LOT-04 | No (key from the Python oracle) | OK. `TestContext` only checks that the board is valid (IN-10); `check_lots.sh` compares the value |
| `ReplayRetryTest`, `ServiceTest` | LOT-03 | No | OK for replay; no live cycle (IN-09) |
| `test_lot_oracle.py`, `check_lots.sh` | EVAL-02 | No | OK. The board in the key is the expected value of D-38 and D-41 (7), not computed from data |

No skipped test found.

### Requirements Coverage

| Requirement | Source plans | Status | Evidence |
|---|---|---|---|
| LOT-01 | 03, 04, 05, 07, 09, 12 | SATISFIED | truths 1, 17, 33 |
| LOT-02 | 04, 06, 07, 09, 12 | SATISFIED | truths 2, 19, 20 |
| LOT-03 | 01 to 06, 08 to 13 | SATISFIED | truths 3, 6, 16; live board decision open (truth 23) |
| LOT-04 | 01, 05, 06, 07, 12, 13 | SATISFIED | truths 4, 14, 36 |
| EVAL-02 | 03, 04, 07, 09, 13 | SATISFIED | truths 5, 13, 25, 37 |

All five IDs appear in plan frontmatter and map to Phase 4 in REQUIREMENTS.md. No orphaned requirement.

### Prohibitions

The 12 test-tier prohibitions of plans 04-01 to 04-06 and the judgment items of 04-04 and 04-07 were resolved by the author in UAT tests 3 to 7. New since then, test tier, flagged `unverified` fail-closed (no wired check descriptor):

| Plan | Prohibition (short) | Evidence seen |
|---|---|---|
| 08 | `Process.cls` not edited to make a test pass | no diff against b80f702 |
| 09 | key written only by the oracle; only board fields differ | `LOT-ORACLE-MATCH` (inside `check_lots.sh`); structural guard 1 |
| 09 | no case added | 13 cases |
| 10 | no threshold or setting added or changed | `SETTINGS` and property settings of the Service unchanged; thresholds read 50, 60, 2, 2 |
| 11 | only the three BasketRisk hosts restarted; no setting or foreign issue changed | 04-NOTES record; `@@OTHER 0`, CallInterval 2 (limited evidence) |
| 13 | `check_lots.sh` only reads | script read in full: PrintContext, Print, SELECT and GET; write grep prints 0 |

The three judgment-tier items of 04-10 and 04-13 are in `human_verification`.

### Decision Coverage

`check.decision-coverage-verify`: 41 of 41 trackable decisions honored.

### Anti-Patterns Found

No `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` or `PLACEHOLDER` in the files of the phase.

| Finding | Where | Verifier reading | Severity |
|---|---|---|---|
| CR-01 | `Service.cls` 181, 199 to 202 | Reproduced; follows D-41 (3) | Warning, decision requested |
| WR-03 | `Stock.cls` 37 vs `Holds` | Confirmed by reading: board read once, before the issues; a reset in between can give complete true with holds missing. Applies to replay too. Narrow, not reproduced | Warning |
| WR-04 | `Service.cls` 121, 133, 168, 181 | Confirmed by reading: a failed board save is only logged | Warning |
| WR-05 | `Service.cls` 172 to 176, `Process.cls` 83 to 87 | Confirmed by reading: a failed Step before the stop hour is forgotten and the replay board can still turn complete. Applies to the default replay; needs a failed state save | Warning |
| WR-02 | `Stock.cls` 186 | Still present; live data has one link per lot | Warning |
| IN-08 | `Service.cls` 14 to 15 vs 22 to 24 | Confirmed: the comment contradicts itself about failed sends | Info |
| IN-09, IN-10, IN-01 to IN-07 | tests and others | IN-09 and IN-10 noted above; the rest not re-assessed | Info |

04-REVIEW-DISPOSITION.md shows 15 findings still open.

### Human Verification Required

1. **CR-01 decision** (with WR-03 to WR-05 triage). See "Weighing CR-01".
2. **Live board transition**: add a live cycle test or accept by override. A change for CR-01 would naturally carry this test.
3. **04-13 human-check**: read the "Humidity board" rule and Try it outputs as Sam.
4. **04-07 human-check**: README "Lot API" read as Sam (passed before the section changed; can be confirmed together with item 3).
5. **Three judgment prohibitions** (04-10, 04-13 twice).
6. **Six test-tier prohibitions** of plans 04-08 to 04-13.

### Gaps Summary

No blocking gap. Both endpoints work on the running board, agree with the answer key, independent SQL and an independent recomputation, and both gap closures are implemented as the author's decisions describe. What remains is the author's: whether the live mode reading of D-41 (3) is acceptable, one untested live transition, the README read and the flagged prohibitions.

---

_Verified: 2026-12-04T00:41:08Z_
_Verifier: Claude (gsd-verifier)_
