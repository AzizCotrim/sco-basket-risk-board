---
phase: 04-lot-api
plan: 03
subsystem: infra
tags: [iris, interoperability, production-settings, expiry-window, replay, restart]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-01 (WR-03, WR-05 fixes) and 04-02 (WR-01 fix) compiled but not loaded by the running hosts; 04-04 lot answer key and its host tests"
  - phase: 03-zones-and-impact
    provides: "Production.Install/Enable/Status/Report, scripts/check_humidity.sh, humidity and zone answer keys"
provides:
  - "BasketRisk.Issue.Operation setting ExpiryWindowDays, Basic integer, default 21 (D-05), installed on the running production"
  - "The three BasketRisk hosts restarted on the 04-01 to 04-03 code; demo board (state A) rebuilt and checked against the humidity key"
  - ".planning/phases/04-lot-api/04-NOTES.md: the author's restart decision and the evidence, VERIFIED-RESTART=1"
affects: [04-05, 04-06, 04-07, briefing]

# Actuals (#2632)
actuals:
  tokens: 2514
  tasks: 3
  commits: 3
plan_head_before: 34df18366772a10e638b47c35328ee935372b819
plan_head_after: b693a5054bb0832c0e711371c324d62911b452f4

tech-stack:
  added: []
  patterns:
    - "A setting read by services outside the host that carries it sits on the Operation, so changing it does not reset the replay"

key-files:
  created:
    - .planning/phases/04-lot-api/04-NOTES.md
  modified:
    - src/BasketRisk/Issue/Operation.cls
    - src/BasketRisk/Setup/Production.cls
    - src/BasketRisk/Test/ProductionTest.cls
    - README.md

key-decisions:
  - "Author, 2026-12-03: 'Reiniciar, manter 2 (Recommended)' = restart the three BasketRisk hosts now and keep CallInterval 2 (APPROVED_RESTART=yes, CALL_INTERVAL_AFTER=keep-2); Production.Defaults keeps 30 for fresh installs"
  - "Planner choice, not an author rule: ExpiryWindowDays sits on BasketRisk.Issue.Operation, so changing it restarts only the Operation"

requirements-completed: [LOT-01, LOT-03, EVAL-02]

coverage:
  - id: D1
    description: "ExpiryWindowDays is a Basic integer setting of the Operation with default 21, installed by Production.Defaults and readable through GetModifiedSetting"
    requirement: LOT-01
    verification:
      - kind: unit
        ref: "BasketRisk.Test.ProductionTest#TestExpiryWindowSetting (bash scripts/run_tests.sh)"
        status: pass
      - kind: integration
        ref: "GetModifiedSetting('ExpiryWindowDays') on the Operation item answers 1 21; Status shows @@SETTING BasketRisk.Issue.Operation Host ExpiryWindowDays=21"
        status: pass
    human_judgment: false
  - id: D2
    description: "README Settings row ExpiryWindowDays 21 with the D-01 day-21 boundary"
    requirement: LOT-01
    verification:
      - kind: other
        ref: "grep -c '| `BasketRisk.Issue.Operation` | ExpiryWindowDays | 21 |' README.md prints 1"
        status: pass
    human_judgment: false
  - id: D3
    description: "The restarted hosts rebuilt state A: DOCK and RECEIVING open at severity 3, STORAGE open at severity 2, PICKING not open, other issues unchanged"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0 (CHECK-HUMIDITY-OK transitions=19 issues=3 impact=3)"
        status: pass
    human_judgment: false

# Metrics
duration: 17min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 03: Expiry window setting and host restart Summary

**The 21-day expiry window is now a setting of the humidity issue operation, and the three BasketRisk hosts were restarted on the fixed code with the author's approval, rebuilding the demo board exactly as the humidity key says.**

## Performance

- **Duration:** about 17 min from plan start to summary, including the wait for the author's answer
- **Started:** 2026-12-03T18:29:14Z
- **Completed:** 2026-12-03T18:46Z
- **Tasks:** 3
- **Files modified:** 5

## Accomplishments

- `BasketRisk.Issue.Operation` has the Basic setting `ExpiryWindowDays` (default 21, D-05), listed in `Production.Defaults` next to `OrderWindowDays` 7, pinned by a test and documented in the README.
- Before the restart, with the replay complete: whole tree compiled with 0 errors, 13 IRIS test classes (120 methods) `All PASSED`, 106 host tests in the five `scripts/test_*.py` OK.
- `Install()`, `Enable(0)`, `Enable(1)` on the three BasketRisk hosts: `INSTALL-OK`, three `@@APPLY-OK`, no error. The replay restarted at 18:39:31 UTC and completed at 18:44:58 UTC.
- The board check passed and the count of issues that are not ours stayed at 0.

## Author decision (Task 2)

Reply, the selected label verbatim:

> Reiniciar, manter 2 (Recommended)

It was presented as: restart the three BasketRisk hosts now and keep CallInterval 2. Recorded as `APPROVED_RESTART=yes` and `CALL_INTERVAL_AFTER=keep-2`.

## Restart evidence

```
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

```
@@ISSUE BasketRisk-humidity-DOCK region=DOCK status=open severity=3 urgency=3 source=BasketRisk-humidity lot=7c6c1fec-05e8-4c04-864c-c1be8d6d942e peak=72.3 peakh=2026-11-22T10:00Z ce=3 lots=15 units=11563 orders=29 more=2 dlen=50 jlen=495
@@ISSUE BasketRisk-humidity-RECEIVING region=RECEIVING status=open severity=3 urgency=3 source=BasketRisk-humidity lot=RECEIVING peak=61.6 peakh=2026-11-26T15:00Z ce=1 lots=0 units=0 orders=0 more=0 dlen=46 jlen=234
@@ISSUE BasketRisk-humidity-STORAGE region=STORAGE status=open severity=2 urgency=2 source=BasketRisk-humidity lot=d9abe5f0-6cc5-4c2d-afac-3991f6893ea7 peak=- peakh=- ce=0 lots=23 units=24309 orders=29 more=0 dlen=50 jlen=504
```

These three lines are identical to the ones read before the restart from the board the Phase 3 code had built.

## Task Commits

1. **Task 1: expiry window setting (tracer, TDD)** - `024d4e4` (test, RED), `b2bb7bf` (feat, GREEN)
2. **Task 2: author decision on the restart** - no commit (checkpoint; the reply is committed with Task 3)
3. **Task 3: restart and verify the demo board** - `b693a50` (test)

## TDD evidence (Task 1)

- RED: only `ProductionTest.TestExpiryWindowSetting` failed, on its assertions (`ExpiryWindowDays is a Basic setting`, `the compiled class has the ExpiryWindowDays property`, `Defaults installs ExpiryWindowDays 21`). Judged manually: the evidence classifier has no adapter for IRIS `%UnitTest` output (as recorded in 03-02), and `workflow.tdd_mode` is not enabled.
- GREEN: compile errors 0, `ProductionTest` `All PASSED`, `@@WINDOW 1 21` on the running production before any Install.

## Files Created/Modified

- `src/BasketRisk/Issue/Operation.cls` - setting `ExpiryWindowDays`, default 21
- `src/BasketRisk/Setup/Production.cls` - `Defaults` installs `ExpiryWindowDays` 21 on the Operation
- `src/BasketRisk/Test/ProductionTest.cls` - `TestExpiryWindowSetting`
- `README.md` - Settings row and the day-21 sentence
- `.planning/phases/04-lot-api/04-NOTES.md` - decision and restart evidence

## Decisions Made

- The author's restart answer above. The Service stays at `CallInterval` 2 on the running production; `Production.Defaults` keeps 30 for fresh installs.
- Where the window setting lives (the Operation) is the planner's choice under the D-05 discretion.

## Deviations from Plan

None - plan executed exactly as written. Task 1 has two commits (RED and GREEN) instead of the single `feat` commit its action names, following the TDD flow of `tdd="true"`. The board check ran as a detached process because its 900 s wait is longer than the tool limit, as the plan allows.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 04-05 can start: the running board is in state A, built by the fixed pipeline, and `ExpiryWindowDays` 21 is installed on the Operation.
- `CallInterval` is 2, so a host restart rebuilds the board in about 6 minutes. 04-07 keeps it at 2 (`keep-2`).
- `LOT-01`, `LOT-03` and `EVAL-02` are listed in this plan's frontmatter but later plans of the phase also declare them; the Lot API itself does not exist yet.

## Self-Check: PASSED

- Files found: `Operation.cls`, `Production.cls`, `ProductionTest.cls`, `README.md`, `04-NOTES.md`.
- Commits found on HEAD: `024d4e4`, `b2bb7bf`, `b693a50`.
- Task 3 verify commands and acceptance criteria and the Task 1 grep criteria all printed 1.

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
