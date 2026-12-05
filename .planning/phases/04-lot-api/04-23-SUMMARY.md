---
phase: 04-lot-api
plan: 23
subsystem: infra
tags: [objectscript, iris, interoperability, production-restart, humidity-service, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-20 WR-02 check in the Lot API, 04-21 live poll rule and restart warning, 04-22 owed hour carry (compiled, not yet loaded by the running hosts)"
provides:
  - "The running Service and Process run in jobs started after the 04-22 compile, on the committed 04-21 and 04-22 code"
  - "Author reply APPROVED_REVIEW_RESTART=yes and VERIFIED-REVIEW-RESTART=1 in 04-NOTES.md"
  - "Demo board rebuilt as state A, persisted board complete at 2026-11-26T17:00"
affects: [04-24, humidity-service]

# Actuals (#2632)
actuals:
  tokens: 1700
  tasks: 2
  commits: 1
plan_head_before: 3b0649eaf012d2b046ebc75c9b29136acb8dc2a9
plan_head_after: 777f18a9bf70a6eb70a74fcd3c533690c42c8236

tech-stack:
  added: []
  patterns:
    - "Job numbers recorded after a restart carry the prefix AFTER-RESTART in the notes, so the job gate counts only live @@HOSTJOB output"

key-files:
  created: []
  modified:
    - .planning/phases/04-lot-api/04-NOTES.md

key-decisions:
  - "04-23: the author selected 'Reiniciar agora (Recommended)' (approved): the three BasketRisk hosts were restarted once on the 04-21 and 04-22 code, CallInterval stays 2; state A rebuilt, new jobs for Service and Process, persisted board complete at 2026-11-26T17:00 (VERIFIED-REVIEW-RESTART=1)"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "The author answered the restart question before any production change; the question and reply are recorded verbatim with one APPROVED_REVIEW_RESTART line"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "grep -c '^APPROVED_REVIEW_RESTART=\\(yes\\|no\\)$' .planning/phases/04-lot-api/04-NOTES.md prints 1"
        status: pass
    human_judgment: false
  - id: D2
    description: "The board rebuilt by the 04-21 and 04-22 code is state A and the count of issues that are not ours is unchanged (0)"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0"
        status: pass
    human_judgment: false
  - id: D3
    description: "The Service and the Process run in new jobs and the persisted board of the Service reads complete at 2026-11-26T17:00"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "04-23-PLAN.md task 2 verify: job gate prints 2; bound SQL on BasketRisk_Humidity.BoardState reads 1 2026-11-26T17:00"
        status: pass
    human_judgment: false
  - id: D4
    description: "No setting changed: the Service CallInterval stays 2"
    verification:
      - kind: other
        ref: "Setup.Production.Status() line '@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2'"
        status: pass
    human_judgment: false

duration: 8min
completed: 2026-12-05
status: complete
---

# Phase 4 Plan 23: Restart the BasketRisk hosts on the review fixes Summary

**With the author's approval, the three BasketRisk hosts were restarted once so the humidity Service runs the WR-06 and WR-07 code; the board rebuilt as state A and its persisted state reads complete at 2026-11-26T17:00 (gap G-04-17).**

## Performance

- **Duration:** about 8 min, of which about 5.5 min of replay rebuild
- **Started:** 2026-12-05T11:15:11Z (Task 2, recorded after the context was read)
- **Completed:** 2026-12-05T11:23:00Z (approximate)
- **Tasks:** 2 (Task 1 answered through the orchestrator, Task 2 executed here)
- **Files modified:** 1

## Author reply (Task 1)

Question, verbatim:

> Plano 04-23: posso reiniciar agora os três hosts BasketRisk (Enable 0, depois Enable 1) para o Service de umidade rodar o código dos planos 04-21 e 04-22? Durante ~5,5 min o board fica parcial (complete: false); os issues BasketRisk-humidity- são apagados e reconstruídos; nenhuma configuração muda (CallInterval continua 2).

Reply, verbatim (selected option and its description):

> Reiniciar agora (Recommended)
> A produção passa a rodar o código commitado antes de o 04-24 documentar e registrar as evidências. Corresponde a "approved" no plano.

Recorded as `APPROVED_REVIEW_RESTART=yes`.

## Accomplishments

- Health gate passed before any change: container healthy, weather-mock running, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, `@@COMPLETE 1`, N0 = `@@OTHER` = 0.
- `Enable(0)`, `Enable(1)`, `Status()` once at 11:15:30 UTC, no `@@ENABLE-ERROR` or `@@APPLY-ERROR`. Replay complete at 11:21:00 UTC.
- During the rebuild the board row read incomplete (`0 2026-11-23T22:00` at 11:18:40 UTC).
- After it: DOCK and RECEIVING open critical, STORAGE open alert, no PICKING issue, `@@OTHER 0`. Event Log of the BasketRisk hosts since the restart: 5 information entries, no error, warning or alert.

## Restart Evidence

Jobs before (11:15:23 UTC) and after (11:21:16 UTC); the job gate printed **2**:

```
PRE-REVIEW-RESTART-JOB BasketRisk.Humidity.Process 1058
PRE-REVIEW-RESTART-JOB BasketRisk.Humidity.Service 1059
@@HOSTJOB BasketRisk.Humidity.Process 3854
@@HOSTJOB BasketRisk.Humidity.Service 3855
```

Board check (exit 0):

```
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

Board row of `BasketRisk.Humidity.Service`:

```
@@BOARDROW 1 2026-11-26T17:00
```

Service start line: logged 2026-12-05 **11:15:30.671**, after the last 04-22 compile (**11:09:21**, 04-22-SUMMARY.md):

```
BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
```

CallInterval:

```
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

Plan verifications, run after the notes were written: reply line count 1, board row count 1, job gate 2, CallInterval count 1; acceptance count of `VERIFIED-REVIEW-RESTART=1` or `REVIEW-RESTART-DEFERRED=1` is 1.

## Task Commits

1. **Task 1: author decision** - no commit of its own (checkpoint; the reply is committed with Task 2)
2. **Task 2: restart and verification** - `777f18a` (docs)

## Files Created/Modified

- `.planning/phases/04-lot-api/04-NOTES.md` - author reply, health gate, jobs, restart output, check line, board row, start line, `VERIFIED-REVIEW-RESTART=1`

## Decisions Made

None beyond the author's reply. No threshold, duration or setting was added or changed.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Post-restart job lines recorded with a prefix so the job gate stays able to fail**
- **Found during:** Task 2 (writing the verification section)
- **Issue:** The gate's awk program reads 04-NOTES.md and then the live output, and its `@@HOSTJOB` rule applies to both. `@@HOSTJOB` lines at column 1 below the `PRE-REVIEW-RESTART-JOB` lines would make a later run of the gate print 2 from the notes alone.
- **Fix:** In the notes the lines read after the restart are written as `AFTER-RESTART @@HOSTJOB ...`.
- **Verification:** The gate prints 2 with the live output and 0 on the notes with empty live input.
- **Committed in:** `777f18a`

---

**Total deviations:** 1 auto-fixed (1 bug)
**Impact on plan:** Evidence format only; no production or source change.

## Precondition

Checked read-only, as in 04-11 and 04-17: `compile.sh` and `run_tests.sh` were not run again, because a precondition check must not write to the instance. The 04-21 and 04-22 commits are in HEAD, `src/`, `scripts/` and `data/` are unchanged since `08ab0ea`, 04-22-SUMMARY.md records `@@COMPILE-ERRORS=0` and 48 passing methods, the orchestrator recompiled the whole tree afterwards (0 errors), and the Service, Process and BoardState text held by IRIS equals `src/` apart from blank lines, trailing spaces and generated storage blocks.

## Issues Encountered

The board check ran longer than the shell's foreground limit and was moved to the background by the tool; it finished with exit 0. Nobody waited by hand.

## Not exercised on the running production

The container is in replay mode, so the live poll rule and the live count restart warning (04-21) were not exercised on it, and the owed hour carry (04-22) acts only after a failed board save. Their evidence is the `ReplayRetryTest` methods of those plans.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 04-24 (full suite, lot checks, README, openapi, evidence and the WR-02, WR-06, WR-07 dispositions) on the restarted production.
- LOT-03 is also declared by 04-24.

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*

## Self-Check: PASSED

- FOUND: `.planning/phases/04-lot-api/04-NOTES.md` with `VERIFIED-REVIEW-RESTART=1`
- FOUND commit: `777f18a`
