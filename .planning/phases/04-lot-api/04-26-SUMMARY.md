---
phase: 04-lot-api
plan: 26
subsystem: infra
tags: [iris, interoperability-production, humidity-service, restart, board-state, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-25 clock set back rule (WR-08), reduced live poll gate (WR-09) and the compile and regression evidence"
provides:
  - "The running humidity production runs the 04-25 Service code; the demo board was rebuilt and is state A, complete at 2026-11-26T17:00"
  - "Author reply APPROVED_CLOCK_RESTART=yes and VERIFIED-CLOCK-RESTART=1 in 04-NOTES.md (UAT gap G-04-22)"
affects: [04-27, humidity-service, lot-api]

# Actuals (#2632)
actuals:
  tokens: 1567
  tasks: 2
  commits: 1
plan_head_before: 778d35725100608fa233dfdd6499e758dda39ccc
plan_head_after: 8a39e56ef44c18d0229229dcda575ed6f2bcafcf

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - .planning/phases/04-lot-api/04-NOTES.md

key-decisions:
  - "Author, 2026-12-05: restart the three BasketRisk hosts now so the humidity Service runs the 04-25 code (\"Reiniciar agora (Recommended)\", APPROVED_CLOCK_RESTART=yes)"
  - "No setting changed: the Service CallInterval stays 2"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "The author answered the restart checkpoint before any production change; the reply is in 04-NOTES.md verbatim with one APPROVED_CLOCK_RESTART line"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "grep -c '^APPROVED_CLOCK_RESTART=\\(yes\\|no\\)$' 04-NOTES.md prints 1"
        status: pass
    human_judgment: false
  - id: D2
    description: "After Enable(0) and Enable(1) of the three BasketRisk hosts the rebuilt board is state A and the count of issues that are not ours is unchanged"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0"
        status: pass
    human_judgment: false
  - id: D3
    description: "The Service and the Process run in new jobs, the persisted board reads complete at 2026-11-26T17:00 and the Service start line is later than the 04-25 compile"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "04-26-PLAN.md Task 2 job gate (prints 2) and board row gate (prints 1); bound query on Ens_Util.Log"
        status: pass
    human_judgment: false
  - id: D4
    description: "The Service CallInterval is still 2"
    verification:
      - kind: integration
        ref: "Production.Status() line '@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2'"
        status: pass
    human_judgment: false

duration: 7min
completed: 2026-12-05
status: complete
---

# Phase 4 Plan 26: Restart the BasketRisk hosts on the clock fix Summary

**With the author's approval the three BasketRisk hosts were disabled and enabled, so the running humidity Service now runs the 04-25 code; the replay board rebuilt in about 5.5 minutes to state A, complete at 2026-11-26T17:00, with new jobs for the Service and the Process and no setting changed.**

## Performance

- **Duration:** about 7 min (continuation after the checkpoint)
- **Started:** 2026-12-05T12:19:00Z
- **Completed:** 2026-12-05T12:26:00Z
- **Tasks:** 2
- **Files modified:** 1 (`04-NOTES.md`)

## Author Decision (Task 1)

Reply, verbatim (option selected in the question dialog): "Reiniciar agora (Recommended)". The question is recorded verbatim in 04-NOTES.md, "Author decision: restart for the clock fix (G-04-22)".

`APPROVED_CLOCK_RESTART=yes`

## Restart Evidence (Task 2)

Health gate before the restart: SCO container healthy, `weather-mock` running, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, `@@COMPLETE 1`; N0 (`@@OTHER`) = 0. Restart at 12:19:36 UTC with no `@@ENABLE-ERROR` or `@@APPLY-ERROR`; replay complete at 12:25:04 UTC.

Job lines and job gate (result `2`):

```
PRE-CLOCK-RESTART-JOB BasketRisk.Humidity.Process 3854
PRE-CLOCK-RESTART-JOB BasketRisk.Humidity.Service 3855
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Process 10302
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Service 10303
```

Board check:

```
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

Board row (`BasketRisk_Humidity.BoardState`, Complete and LastHour):

```
@@BOARDROW 1 2026-11-26T17:00
```

Newest Service start line: logged **2026-12-05 12:19:37.082**, after the 04-25 compile at **2026-12-05 12:14:22** (UTC).

```
BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
```

CallInterval:

```
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

After the check: `@@COMPLETE 1`, `@@OTHER 0`, no `@@DUP`; DOCK and RECEIVING open critical, STORAGE open alert. The Event Log of the BasketRisk hosts since the restart has 5 information entries and no error, warning or alert.

## Accomplishments

- The running production and the committed Service code are the same again, so 04-27 documents and verifies what is running.
- The demo board is state A and complete at 2026-11-26T17:00 on the 04-25 code.

## Task Commits

1. **Task 1: author decision (checkpoint:decision, blocking-human)** - no commit of its own; the reply is recorded in the Task 2 commit
2. **Task 2: restart and verify** - `8a39e56` (docs)

## Files Created/Modified

- `.planning/phases/04-lot-api/04-NOTES.md` - author decision, pre-restart jobs and restart verification for the clock fix

## Decisions Made

None beyond the author's reply above. The approval covered only the restart of Task 2.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None. The tool moved the `check_humidity.sh --wait 900` run to the background after 180 s; it finished there with exit code 0.

## Limits of this verification

The running container is in replay mode. The live clock rule (WR-08, D-47) was not exercised on the running production, and the reduced poll gate (WR-09) acts only in live mode; their evidence is the `ReplayRetryTest` methods of 04-25. `compile.sh` and `run_tests.sh` were not run in this plan, because the precondition check must not write to the instance.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 04-27 (README and `docs/openapi.json` text, evidence, review dispositions) on a production that runs the 04-25 code.

## Self-Check: PASSED

- FOUND: `.planning/phases/04-lot-api/04-NOTES.md`
- FOUND commit: `8a39e56`

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*
