---
phase: 04-lot-api
plan: 24
subsystem: docs
tags: [readme, openapi, humidity-board, lot-api, review-disposition, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-20 WR-02 check in the Lot API, 04-21 live poll rule and restart warning, 04-22 owed hour carry, 04-23 restart of the BasketRisk hosts on that code"
provides:
  - "README states the live poll rule, the live rebuild time in UTC hours, the count restart warning and the D-46 (5) known limitation"
  - "docs/openapi.json humidityBoard.complete names the skipped-hour causes in the README wording"
  - "04-NOTES.md evidence with VERIFIED-REVIEW-FIXES=1; WR-02, WR-06 and WR-07 recorded as fixed"
affects: [humidity-service, lot-api, packaging, readme]

# Actuals (#2632)
actuals:
  tokens: 2126
  tasks: 2
  commits: 2
plan_head_before: de1b3ef1bf182b896d2fc2279be7aeabccabd60a
plan_head_after: 35fca7e4f80abfe918af33f882c43aa0179ae505

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - README.md
    - docs/openapi.json
    - .planning/phases/04-lot-api/04-NOTES.md
    - .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md

key-decisions:
  - "04-24: gap G-04-17 documented and verified on the restarted production (184 methods, CHECK-LOTS-OK cases=13, OPENAPI-KEYS-OK cases=13, VERIFIED-REVIEW-FIXES=1); WR-02, WR-06 and WR-07 fixed, 11 findings open, LivePollSeconds above 3600, IN-11 and IN-12 stay undecided"

patterns-established: []

requirements-completed: [LOT-03, LOT-04, EVAL-02]

coverage:
  - id: D1
    description: "README states the live poll rule, the live rebuild time in UTC hours, the Event Log count restart warning and the D-46 (5) known limitation; Try it outputs and the LivePollSeconds setting row unchanged"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "04-24-PLAN.md task 1 acceptance greps on README.md (old wording 0, new wording 1 or more, outputs and setting row unchanged)"
        status: pass
    human_judgment: true
    rationale: "The plan's human check: the author reads the new live poll paragraph and the Live and 'A live hour with no sample' bullets as Sam and confirms they are understandable; greps prove only that the sentences exist"
  - id: D2
    description: "docs/openapi.json humidityBoard.complete names the two skipped-hour causes in the README wording, info.version stays 1"
    requirement: LOT-04
    verification:
      - kind: integration
        ref: "python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json (OPENAPI-KEYS-OK cases=13)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The running production passes the full suite and the 13 lot cases"
    requirement: EVAL-02
    verification:
      - kind: e2e
        ref: "bash scripts/run_tests.sh (16 classes, 184 methods, All PASSED, run twice)"
        status: pass
      - kind: e2e
        ref: "bash scripts/check_lots.sh (CHECK-LOTS-OK cases=13)"
        status: pass
    human_judgment: false
  - id: D4
    description: "04-NOTES.md holds the evidence with VERIFIED-REVIEW-FIXES=1 and the known limitation; WR-02, WR-06 and WR-07 are fixed with the author's decisions and open is 11"
    verification:
      - kind: other
        ref: "04-24-PLAN.md task 2 verify: VERIFIED-REVIEW-FIXES count 1, disposition gate 7"
        status: pass
    human_judgment: false

duration: 3min
completed: 2026-12-05
status: complete
---

# Phase 4 Plan 24: Document and record the review fixes Summary

**The README and openapi now state the live poll rule of D-45, the running production passed the full suite (184 methods), the 13 lot cases and the openapi check, and WR-02, WR-06 and WR-07 are recorded as fixed (gap G-04-17).**

## Performance

- **Duration:** about 3 min after the context was read
- **Started:** 2026-12-05T11:23:28Z
- **Completed:** 2026-12-05T11:25:35Z (last task commit and metrics)
- **Tasks:** 2
- **Files modified:** 4

## Verification

Full suite, `bash scripts/run_tests.sh`, exit 0, run twice (once in the tracer task, once at the tracer feedback gate after commit `5817a98`): 16 classes, 184 methods passed, none failed, `BasketRisk/Test passed`, `All PASSED`.

`bash scripts/check_lots.sh` and `check_openapi.py`, both runs:

```
CHECK-LOTS-OK cases=13
OPENAPI-KEYS-OK cases=13
```

Production read after the second run: `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, `@@COMPLETE 1`, `@@OTHER 0`, DOCK and RECEIVING open critical, STORAGE open alert, `CallInterval=2`.

## README sentences changed

- **Replay and live** (new paragraph): "In live mode the Service polls at its first cycle in every new UTC hour. `LivePollSeconds` only spaces repeated polls of an hour that was already evaluated. A failed weather fetch or send is retried at the next cycle."
- **Humidity board, Live** (replaced sentence): "So after every live start it stays incomplete until `ConsecutiveHours` - 1 more UTC hours have begun and been polled: with the default 2, until the first poll of the next UTC hour."
- **Humidity board, A live hour with no sample:** the second cause is now "or the Service ran no cycle in it"; new sentence: "Each time the count starts again in live mode, after a failed or skipped hour, the Service writes one warning to the Event Log that names the hour sent and the hour passed over."
- **Zones and impact** (new paragraph "One link row per lot"): "Each lot needs exactly one zone link row. The Lot API refuses a lot with stock that has more than one: it answers 500 and writes the detail to the application error log. The humidity pipeline does not refuse it, which is a known limitation: the humidity issue of a zone counts such a soft lot once per link row, and a lot linked to two zones appears in the issues of both zones. Rerunning `setup_zones.sh` rebuilds one row per lot."

"A lot with stock" follows the wording of D-46 (5). No Try it output block and no setting row changed; no new number appears.

`docs/openapi.json`: in `HumidityBoard.complete` the second cause of a skipped hour is "or the Service ran no cycle in it". Nothing else changed, `info.version` stays "1".

## Disposition changes

| Finding | Before | After | Plans |
|---------|--------|-------|-------|
| WR-02 | open | fixed (Lot API only; pipeline double count is a known limitation) | 04-20 |
| WR-06 | open | fixed | 04-22 |
| WR-07 | open | fixed (option A) | 04-21, 04-23, 04-24 |
| IN-12 | open | open; source note that 04-21 reworded the quoted sentence | - |

`open` went from 14 to 11, `total` stays 21. IN-11 and every other finding are unchanged. `LivePollSeconds` above 3600 stays undecided.

## Accomplishments

- G-04-17 documented for Sam and the operator, and proven on the production restarted in 04-23.
- 04-NOTES.md section "Review fixes verification (G-04-17)" with the `KNOWN LIMITATION (D-46 (5)):` line and `VERIFIED-REVIEW-FIXES=1`.

## Task Commits

1. **Task 1: tracer, full suite, lot and openapi checks, README and openapi text** - `5817a98` (docs)
2. **Task 2: verification notes and dispositions** - `35fca7e` (docs)

Tracer feedback gate: interactive run, `end-of-phase`, automated verify only; the four verify commands passed again after `5817a98`, so no checkpoint was raised.

## Files Created/Modified

- `README.md` - live poll rule, live rebuild time, count restart warning, one link row per lot
- `docs/openapi.json` - skipped-hour cause in `HumidityBoard.complete`
- `.planning/phases/04-lot-api/04-NOTES.md` - evidence of the gap closure
- `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md` - WR-02, WR-06, WR-07 fixed; IN-12 source note

## Decisions Made

None new. The text and the dispositions record D-45 and D-46.

## Deviations from Plan

None - plan executed as written.

## Open human check (end of phase)

Read the new live poll paragraph in "Replay and live" and the **Live** and **A live hour with no sample** bullets of the Humidity board rule as Sam on a December Monday: confirm it is clear when a live board turns complete after a start and what the Event Log warning tells you.

## Not exercised on the running production

The container is in replay mode, so the live poll rule and the live count restart warning were not exercised on it; their evidence is the `ReplayRetryTest` methods of 04-21.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 24 is the last plan of phase 04; the phase is ready for verification and the end-of-phase human check above.
- Still open in 04-REVIEW-DISPOSITION.md: 11 info findings.

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*

## Self-Check: PASSED

- FOUND: `README.md`, `docs/openapi.json`, `.planning/phases/04-lot-api/04-NOTES.md`, `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md`
- FOUND commits: `5817a98`, `35fca7e`
