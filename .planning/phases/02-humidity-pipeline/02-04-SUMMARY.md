---
phase: 02-humidity-pipeline
plan: 04
subsystem: humidity
tags: [event-rule, answer-key, oracle, objectscript, unit-test]

requires:
  - phase: 02-humidity-pipeline
    provides: Zones.List/Get and Risk.Rh (02-02), compile/test scripts (02-02), recorded weather (02-01), GRACE=keep (02-03)
provides:
  - scripts/humidity_oracle.py (independent stdlib oracle, --out writes and --check re-derives the answer key)
  - data/humidity-expected.json (answer key for Today 2026-11-26 and 2026-12-11, committed before Rule.cls existed)
  - BasketRisk.Humidity.Rule (Evaluate, Action, Grace; pure, every tunable an argument)
  - BasketRisk.Test.RuleTest (answer-key replay plus 11 hand-written edge cases)
affects: [02-05 Operation, 02-07 Process, 02-08 live check, Phase 6 EVAL-01]

plan_head_before: 7d98dd3f30407b0b62677fe9e22fd8b499fae6bf
plan_head_after: 453c432bf8f7459219ac7243c473fcfe488666a0

actuals:
  tokens: 7230    # chars/4 over the 4 files created (28911 chars)
  tasks: 2
  commits: 3      # measured: git rev-list --count 7d98dd3..453c432 (task commits only; the metadata commit follows)

key-files:
  created:
    - scripts/humidity_oracle.py
    - data/humidity-expected.json
    - src/BasketRisk/Humidity/Rule.cls
    - src/BasketRisk/Test/RuleTest.cls
  modified: []

key-decisions:
  - "The oracle measures streaks by looking back over the RH series while Rule keeps running counters, so the two implementations differ in method as well as in language"
  - "Rule.Evaluate throws on a grace value other than keep or alert instead of guessing; GRACE=custom has no implementation because the author answered keep"
  - "Rule.Action reports raise/lower/close/open only; reopening a closed zone is open on the same zone and is left to the Operation (D-04)"

requirements-completed: []

coverage:
  - id: D1
    description: "The answer key was produced by the independent oracle and committed before any IRIS rule code (D-25)"
    requirement: HUM-04
    verification:
      - kind: automated
        ref: "git log --grep '^test(02-04): humidity answer key' touches only humidity-expected.json and humidity_oracle.py (commit d8e43de), Rule.cls arrives in bbc92cb"
        status: pass
      - kind: automated
        ref: "python3 -I scripts/humidity_oracle.py ... --check data/humidity-expected.json -> ORACLE-MATCH"
        status: pass
    human_judgment: false
  - id: D2
    description: "IRIS Zones + Risk + Rule reproduce every transition of the answer key for both Today values"
    requirement: HUM-04
    verification:
      - kind: unit
        ref: "bash scripts/run_tests.sh RuleTest -> TestAnswerKeyReplay passed, All PASSED (2 runs, 16 and 18 transitions, RH within 1E-6)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The rule edge cases of D-10, D-11, D-08 and GRACE hold, and every tunable is an argument"
    requirement: ISS-04
    verification:
      - kind: unit
        ref: "RuleTest: TestBoundaryInclusive, TestDirectCritical, TestCriticalLowersToAlert, TestCloseAfterHoursBelow, TestBelowStreakResets, TestGraceLevel, TestReopenIsOpen, TestHoursAdjustable, TestThresholdsAreArguments, TestHoursToCloseAdjustable, TestActionTable"
        status: pass
    human_judgment: false
  - id: D4
    description: "The test was seen red on a broken rule"
    requirement: HUM-04
    verification:
      - kind: unit
        ref: "scratch Evaluate returning the unchanged level made TestAnswerKeyReplay fail on every transition; restored before the commit"
        status: pass
    human_judgment: false

status: complete
---

# Phase 2 Plan 04: Humidity event rule Summary

**A pure ObjectScript state machine (`BasketRisk.Humidity.Rule`) decides open, raise, lower and close per zone and hour, and it reproduces an answer key written first by an independent Python oracle.**

## Accomplishments

- The oracle `scripts/humidity_oracle.py` computes the RH and the rule on its own and writes or re-checks `data/humidity-expected.json` (D-25). It was committed with the key in `d8e43de`, before `Rule.cls` existed.
- `Rule.Evaluate` holds no threshold or duration of its own (D-23); `Rule.Action` maps (applied, desired) to open, raise, lower, close or nothing. GRACE is `keep`, the author's answer in 02-NOTES.md.
- `RuleTest` replays the 528 recorded hours through `Zones` + `Risk` + `Rule` and compares every transition (hour, zone, action, level, RH within 1E-6) and the final state of each zone for both Today values, then covers 11 edge cases written by hand.

## Oracle summary lines

```
run today=2026-11-26 hours=168 transitions=16 open=DOCK,RECEIVING
run today=2026-12-11 hours=528 transitions=18 open=-
ORACLE-MATCH
```

## Research seed comparison

With GRACE=keep and the default settings (50/60/2/2) the oracle's transitions equal the research seed with no difference at all:
- DOCK: the 10 transitions of the seed, hour for hour (2026-11-21T03:00 open alert through 2026-11-27T01:00 close).
- RECEIVING: 6 transitions. STORAGE: 2 (11-26T17:00 open, 11-26T20:00 close). PICKING: none.
- Today 2026-12-11 totals 18 transitions and every zone is closed or never opened. Today 2026-11-26 ends with DOCK and RECEIVING open at alert, STORAGE closed and PICKING never opened (this exercises the Today cut of HUM-05).

## Red runs

- Scratch edit: `Evaluate` returned the unchanged level (`quit level` ahead of the rule). `TestAnswerKeyReplay` failed on the transition count and every element of both runs. The edit was reverted to the saved good copy before any commit.
- First compile of `RuleTest` failed because ObjectScript does not accept a subscripted variable as a by-reference argument (`.ha(z)`); the test now copies the per-zone counters into three scalars around each call. This was a test authoring slip, not a defect in `Rule.cls`.

## Task 2 defects

None. All eleven hand-computed edge cases passed against `Rule.cls` on the first run, so no change to the rule or the answer key was needed. The oracle `--check` still prints `ORACLE-MATCH` after Task 2.

## Deviations from Plan

None - plan executed as written. The red run was done in the Task 1 flow as specified; the compile slip above was fixed in the test before it was committed.

## Requirements

`HUM-04` and `ISS-04` stay pending on purpose. This plan delivers the rule and its proof; the Process that applies it (02-07) and the Operation that opens, lowers and closes the real issue (02-05, 02-07) are what complete them end to end. `requirements.ready-ids` returned an empty ready list.

## Known Stubs

None.

## Threat Flags

None. The plan added no network endpoint, auth path or schema change.

## Verification output

- `python3 -I scripts/humidity_oracle.py --weather data/weather-replay.json --grace keep --today 2026-11-26 --today 2026-12-11 --check data/humidity-expected.json` printed `ORACLE-MATCH`.
- `bash scripts/compile.sh BasketRisk/Humidity/Rule.cls BasketRisk/Test/RuleTest.cls` printed `@@COMPILE-ERRORS=0`.
- `bash scripts/run_tests.sh RuleTest` exited 0 with `All PASSED`; 13 test methods passed.
- `grep -Ec '%SQL|\^[A-Za-z]|Ens\.' src/BasketRisk/Humidity/Rule.cls` printed 0.

## Commits

- `d8e43de` test(02-04): humidity answer key from an independent oracle
- `bbc92cb` feat(02-04): humidity event rule matching the answer key
- `453c432` test(02-04): hand-written edge cases for the humidity rule

## Self-Check: PASSED
