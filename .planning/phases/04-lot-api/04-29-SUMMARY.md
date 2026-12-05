---
phase: 04-lot-api
plan: 29
subsystem: infra
tags: [objectscript, iris, humidity-service, production-restart, board-state, gap-closure]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-28 clock set back guard on the last hour sent (D-48) and its live cycle tests; 04-26 restart procedure and job gate"
provides:
  - "The author's approved restart of the three BasketRisk hosts: the running humidity Service and Process were started after the 04-28 compile"
  - "State A rebuilt on the 04-28 code and the persisted board complete at 2026-11-26T17:00 (VERIFIED-WR10-RESTART=1)"
affects: [04-30, humidity-service]

# Actuals (#2632): chars/4 over the lines added by the task commit
actuals:
  tokens: 1657
  tasks: 2
  commits: 1
plan_head_before: e82a467847968b432f147c14934debc1badf001a
plan_head_after: d99dca21caebb328684d231010755c1aa6d75cad

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - .planning/phases/04-lot-api/04-NOTES.md

key-decisions:
  - "The author selected 'Reiniciar agora (Recomendado)' (APPROVED_WR10_RESTART=yes): Enable(0) and Enable(1) of the three BasketRisk hosts only, once; no setting change (CallInterval stays 2), no container recreation, no SCO host touched"

patterns-established: []

requirements-completed: [LOT-03]

coverage:
  - id: D1
    description: "The author's restart question and reply are recorded verbatim in 04-NOTES.md with APPROVED_WR10_RESTART=yes, before any production change"
    requirement: LOT-03
    verification:
      - kind: other
        ref: "grep -c '^APPROVED_WR10_RESTART=\\(yes\\|no\\)$' .planning/phases/04-lot-api/04-NOTES.md (1)"
        status: pass
    human_judgment: false
  - id: D2
    description: "After the restart the Service and the Process run in new jobs, the board is state A again with the count of issues that are not ours unchanged, the persisted board is complete at 2026-11-26T17:00 and CallInterval is 2"
    requirement: LOT-03
    verification:
      - kind: e2e
        ref: "bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0 (CHECK-HUMIDITY-OK)"
        status: pass
      - kind: other
        ref: "job gate of 04-29-PLAN.md (2), board row gate (1), CallInterval guard (1)"
        status: pass
    human_judgment: false

# Metrics
duration: 7min
completed: 2026-12-05
status: complete
---

# Phase 04 Plan 29: Restart on the sent hour fix Summary

**With the author's approval the three BasketRisk hosts were restarted once on the 04-28 code; the replay rebuilt state A, the persisted board reads complete at 2026-11-26T17:00 and CallInterval stays 2 (VERIFIED-WR10-RESTART=1).**

## Performance

- **Duration:** about 7 min (continuation, Task 2), of which about 5.5 min were the replay rebuild
- **Started:** 2026-12-05T16:25:45Z
- **Completed:** 2026-12-05T16:33:00Z
- **Tasks:** 2 (Task 1 answered before this continuation)
- **Files modified:** 1

## Author Decision (Task 1)

Asked by the orchestrator on 2026-12-05 in Portuguese through an interactive question, with the options "Reiniciar agora (Recomendado)" and "Agora não":

> Plano 04-29: posso reiniciar agora os três hosts BasketRisk (Enable 0 e depois Enable 1) para o Service de umidade rodar o código do 04-28? Nele, em modo live, uma hora do relógio anterior à última hora enviada, respondida ou não, não é enviada nem contada, e o aviso no Event Log passa a citar a última hora enviada. O container está em modo replay, então o quadro de demonstração e as duas respostas da API ficam iguais com qualquer resposta. O restart apaga só os issues BasketRisk-humidity- e os reconstrói em cerca de 5,5 minutos; nesse intervalo o quadro fica incompleto e o summary do packable mostra o aviso. Nenhuma configuração muda (CallInterval continua 2), nenhum container é recriado e nenhum host do SCO é tocado. Recomendo reiniciar agora: assim o 04-30 documenta e verifica o código que está de fato rodando, como nas rodadas anteriores, e o custo são só esses minutos de quadro incompleto.

Reply, verbatim: **"Reiniciar agora (Recomendado)"** (restart / approved), recorded as `APPROVED_WR10_RESTART=yes`.

## Restart Evidence (Task 2)

Health gate before any change: `sco-ce-setup-sco-1` healthy, `sco-ce-setup-weather-mock-1` running, `@@RUNNING 1`, `@@NEEDSUPDATE 0`, `@@JOBS-MISSING 0`, `@@COMPLETE 1`, N0 (`@@OTHER`) = 0.

Jobs before (read 16:26:01Z) and after (read 16:31:59Z):

```
PRE-WR10-RESTART-JOB BasketRisk.Humidity.Process 1061
PRE-WR10-RESTART-JOB BasketRisk.Humidity.Service 1062
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Process 6959
AFTER-RESTART @@HOSTJOB BasketRisk.Humidity.Service 6960
```

Job gate result: **2**.

Restart at 16:26:11Z: `@@APPLY-OK` twice, no `@@ENABLE-ERROR` or `@@APPLY-ERROR`. Board row during the rebuild (16:26:12Z): `@@BOARDROW 0 2026-11-20T00:00`. Replay complete at 16:31:39Z.

```
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
@@BOARDROW 1 2026-11-26T17:00
@@SETTING BasketRisk.Humidity.Service Adapter CallInterval=2
```

Newest Service start line: logged **2026-12-05 16:26:12.072**, after the 04-28 compile (**16:19:58**):

```
BasketRisk weather source: mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00
```

After the check: `@@COMPLETE 1`, `@@OTHER 0`, no `@@DUP`; DOCK and RECEIVING open critical, STORAGE open alert. Event Log of the BasketRisk hosts since 16:26:10Z: 5 information entries, no error, warning or alert.

## Accomplishments

- The running production now runs the committed 04-28 code, which 04-30 documents and verifies.
- State A was rebuilt and matches the answer key; the issues that are not ours stayed at 0.

## Task Commits

1. **Task 1: author decision (checkpoint)** - no commit of its own; the question and reply are recorded in the Task 2 commit
2. **Task 2: restart and verification** - `d99dca2` (docs)

## Files Created/Modified

- `.planning/phases/04-lot-api/04-NOTES.md` - author decision, pre-restart jobs and restart verification for G-04-32

## Decisions Made

None beyond the author's approval of the restart.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None. The board check outlasted the tool's foreground window and finished in the background (exit 0); no second copy was run.

## Limits of this Evidence

The running container is in replay mode, so the D-48 guard (WR-10) was not exercised on the running production; its evidence is the live cycle tests of 04-28. `compile.sh` and `run_tests.sh` were not run in this plan: the precondition is read only.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 04-30: README "A clock set back" bullet, evidence and WR-10 disposition, on the restarted production.
- The Service CallInterval is still 2.

## Self-Check: PASSED

- FOUND: `.planning/phases/04-lot-api/04-29-SUMMARY.md`, `.planning/phases/04-lot-api/04-NOTES.md`
- FOUND commit (ancestor of HEAD): `d99dca2`; measured commits since `e82a467`: 1
- Plan verify commands after the restart: 1, 1, 2, 1 (expected 1, 1, 2, 1); acceptance grep: 1

---
*Phase: 04-lot-api*
*Completed: 2026-12-05*
