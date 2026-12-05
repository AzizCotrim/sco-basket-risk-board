---
phase: 04-lot-api
plan: 18
subsystem: api
tags: [openapi, readme, verification, humidity-board, live-mode, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-14, 04-15, 04-16 and 04-19 board rule code and tests; 04-17 restart on that code (VERIFIED-RULE-RESTART=1)"
provides:
  - "docs/openapi.json HumidityBoard.complete states the replay rule, the live rule of D-42, the count restarts of D-43 (9) and D-44 and the double board read of D-43 (7)"
  - "README Lot API Humidity board rule rewritten for Sam"
  - "04-NOTES.md Board rule verification (VERIFIED-BOARD-RULE=1)"
  - "CR-01, WR-03, WR-04, WR-05, IN-08 and IN-09 recorded as fixed (open: 9)"
affects: [lot-api, briefing, packaging]

# Actuals (#2632)
actuals:
  tokens: 3757
  tasks: 2
  commits: 2
plan_head_before: bc6a08852779ac7d7c40525471800551c72740e2
plan_head_after: 8453133496c9b7338017fbd5c5f08ef93897b275

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - docs/openapi.json
    - README.md
    - .planning/phases/04-lot-api/04-NOTES.md
    - .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md

key-decisions:
  - "No new business rule, threshold, duration or setting: the openapi text and the README document D-41 (1), D-42, D-43 and D-44 as recorded"
  - "No production host was restarted, enabled or disabled and no setting was changed"

patterns-established: []

requirements-completed: [LOT-03, LOT-04, EVAL-02]

coverage:
  - id: D1
    description: "On the restarted production the full suite passes, the 13 lot cases hold three ways and the openapi file matches the key bodies"
    requirement: EVAL-02
    verification:
      - kind: integration
        ref: "bash scripts/run_tests.sh (All PASSED, 16 classes, 176 methods)"
        status: pass
      - kind: e2e
        ref: "bash scripts/check_lots.sh (CHECK-LOTS-OK cases=13)"
        status: pass
      - kind: integration
        ref: "python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json (OPENAPI-KEYS-OK cases=13)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The openapi HumidityBoard.complete description states the new board rule; info.version stays 1"
    requirement: LOT-04
    verification:
      - kind: other
        ref: "acceptance greps of Task 1 (ConsecutiveHours 1, new evaluated samples 1, keeps its last saved value 1, old live clause 0, info.version 1)"
        status: pass
    human_judgment: true
    rationale: "The greps prove the phrases and that the old clause is gone; whether the prose matches the code in every sentence needs a reader"
  - id: D3
    description: "The README Humidity board rule tells Sam when the numbers are complete in replay and in live mode and when to check again"
    requirement: LOT-03
    verification:
      - kind: manual_procedural
        ref: "04-UAT.md test 11: read the Humidity board rule and the Try it outputs as Sam"
        status: unknown
      - kind: manual_procedural
        ref: "04-UAT.md test 12: read the README Lot API section as Sam and run the first curl command"
        status: unknown
    human_judgment: true
    rationale: "Whether Sam understands the rule and would act on the answers is a human check (UAT tests 11 and 12)"
  - id: D4
    description: "The four README Try it outputs equal a run on the restarted production"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "the four Try it commands extracted from README.md, run and compared with the printed blocks: all equal"
        status: pass
    human_judgment: false
  - id: D5
    description: "The evidence is recorded and exactly the six decided findings are fixed"
    requirement: EVAL-02
    verification:
      - kind: other
        ref: "Task 2 gates (VERIFIED-BOARD-RULE=1 once; disposition count 13; IN-10 and WR-02 still open)"
        status: pass
    human_judgment: false

# Metrics
duration: 4min
completed: 2026-12-04
status: complete
---

# Phase 4 Plan 18: Board Rule in the Contract, the README and the Evidence Summary

**The openapi contract and the README now say when `humidityBoard.complete` is true in replay and in live mode, proven on the restarted production by the full suite (176 methods), the 13 lot cases and the openapi check, with six review findings recorded as fixed**

## Performance

- **Duration:** about 4 min from the recorded start (taken after the context reading)
- **Started:** 2026-12-05T01:29:30Z
- **Completed:** 2026-12-05T01:33Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments

- `docs/openapi.json`: the `HumidityBoard.complete` description replaces the old live clause of D-38 with the D-42 rule, the count restarts of D-43 (9) and D-44 and the double read of D-43 (7). `info.version` stays "1".
- README "Lot API": the Humidity board rule is a short list (replay, live, a sample that fails, a live hour with no sample, two reads, after a live start, rebuild window).
- UAT gaps G-04-9 and G-04-10: evidence in `04-NOTES.md` (`VERIFIED-BOARD-RULE=1`); CR-01, WR-03, WR-04, WR-05, IN-08 and IN-09 set to fixed, `open: 9`.

## Test results

`bash scripts/run_tests.sh` exited 0: `All PASSED`, 16 classes, 176 methods, no method failed.

`bash scripts/check_lots.sh` and `check_openapi.py`:

```
CHECK-LOTS-OK cases=13
OPENAPI-KEYS-OK cases=13
```

The tracer gate ran the three commands a second time after the Task 1 commit, with the same results.

README commands rerun (next lot PART004, packable PROD002, packable PROD999, no credentials): each output equals the block already in the README, so no output block changed.

Read only after the second suite run: replay complete, board row `1 2026-11-26T17:00`, three humidity issues open (DOCK and RECEIVING critical, STORAGE alert), `@@OTHER 0`, `CallInterval=2`, no Event Log row from the BasketRisk hosts after 2026-12-05 01:27:30.

## Disposition changes

| Finding | Before | After |
|---|---|---|
| CR-01 | open | fixed |
| WR-03 | open | fixed |
| WR-04 | open | fixed |
| WR-05 | open | fixed |
| IN-08 | open | fixed |
| IN-09 | open | fixed |

`open` went from 15 to 9. Every other finding, IN-10 and WR-02 included, is unchanged.

## Task Commits

1. **Task 1: Tracer: full suite, lot check, openapi check and the contract text** - `50a4add` (docs)
2. **Task 2: README board rule, verification notes and review dispositions** - `8453133` (docs)

## Files Created/Modified

- `docs/openapi.json` - `HumidityBoard.complete` description.
- `README.md` - "Humidity board" rule of the Lot API section.
- `.planning/phases/04-lot-api/04-NOTES.md` - "Board rule verification (G-04-9, G-04-10)".
- `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md` - six findings fixed.

## Decisions Made

None beyond the plan.

## Deviations from Plan

No auto-fixed issues. Differences in wording and procedure:

- The README rule is a nested list instead of one long bullet. Beyond the sentences the plan lists, it says that a live poll finding the same hour again does not count (D-43 (1)), that `lastHour` shows how old the value kept during a weather outage is, and it adds the flickering zone half of D-43 (8).
- In the kept rebuild window text, "the replay rebuilds them" became "the following samples rebuild them", and the measured rebuild times are now introduced by "In replay", because a live start rebuilds from live samples. The measured times are unchanged (the 04-17 restart took 01:21:33 to 01:27:00 UTC).
- The openapi description carries no decision ids, as the rest of the file, and says "the last sample sent was evaluated with nothing pending", so that a failed send is covered.
- The plan asks to run the three checks once; the tracer feedback gate ran them a second time. The notes quote the first run.

## Issues Encountered

None.

## Observations for the author and the verifier (read from the code, not run)

- While board saves keep failing, the row keeps its last saved value, which can be complete (D-43 (6)). As planned, this is stated in the Service header only, not in the README or the openapi text.
- 04-15: an owed evaluated save followed by a failed send before it succeeds leaves `lastHour` at the earlier hour. `complete` stays on the safe side.
- 04-19: when a sample skips an hour with no earlier failure, the row keeps its previous value, possibly complete, while that sample is in flight (at most `SYNCTIMEOUT`).
- Live polls are at least `LivePollSeconds` apart, counted from the end of the previous send, and the adapter adds up to a `CallInterval`. With `LivePollSeconds` 3600 the poll minute therefore drifts later and from time to time a whole hour gets no poll; by D-44 the count then restarts and the board reads incomplete until the next new sample. This is the "no poll landed in it" case of the decision; nothing was changed.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Human checks still open: 04-UAT.md tests 11 and 12 (the README read as Sam).
- The live rule was not exercised on the running production, which stays in replay mode; its evidence is the live cycle tests. The "about one hour" after a live start in the README follows from the defaults and was not measured.

## Self-Check: PASSED

The four modified files and this summary exist, commits `50a4add` and `8453133` are ancestors of HEAD, the Task 2 gates printed 3 (`ConsecutiveHours` lines), 0 (old clause), 1 (`VERIFIED-BOARD-RULE=1`) and 13 (dispositions), and `data/lot-expected.json` is unchanged since `541eee1`.

---
*Phase: 04-lot-api*
*Completed: 2026-12-04*
