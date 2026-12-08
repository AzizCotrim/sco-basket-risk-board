---
phase: 06-packaging-and-demo
plan: 09
subsystem: infra
tags: [clean-clone, install, docker-compose, ipm, sizing]

requires:
  - phase: 06-packaging-and-demo
    provides: "06-01 compose.yaml, 06-04 module.xml and IPM scripts, 06-06 the complete bootstrap.sh"
provides:
  - "First official clean-clone install: BOOTSTRAP-OK and CHECK-IPM-OK on default ports"
  - "Step timings, peak docker stats and disk sizes as the sizing input of the server (06-NOTES.md)"
affects: [06-10, 06-12, 06-13, 06-15]

actuals:
  tokens: 1678
  tasks: 3
  commits: 2
plan_head_before: afe55e104fc71f54335fcaad090ffd488bb6b1f3
plan_head_after: 1ea62d0ba6283e27670a582ccbf2a15cf7b82561

tech-stack:
  added: []
  patterns: []

key-files:
  created:
    - .planning/phases/06-packaging-and-demo/06-NOTES.md
  modified: []

key-decisions:
  - "Author, 2026-12-08: approved the clean-clone run of D-05 ('agora sim ficou bom, e pode rodar agora')"

patterns-established: []

requirements-completed: [PKG-06]

coverage:
  - id: D1
    description: "A clone of the committed HEAD installs with the three commands on the default ports and ends on a checked board"
    requirement: PKG-01
    verification:
      - kind: e2e
        ref: "clone of afe55e1: docker compose up -d --wait, bash scripts/bootstrap.sh -> BOOTSTRAP-OK (12 steps, 407 s)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The IPM package install is verifiable on that clean instance"
    requirement: PKG-06
    verification:
      - kind: e2e
        ref: "SCO_CONTAINER=basket-risk-board-sco-1 bash scripts/check_ipm.sh -> CHECK-IPM-OK checks=10"
        status: pass
    human_judgment: false
  - id: D3
    description: "Sizing figures recorded: peak docker stats, image and volume sizes, step timings"
    requirement: DEMO-02
    verification:
      - kind: other
        ref: "06-NOTES.md 'Clean-clone run 1', from docker stats, docker system df -v and docker ps -s"
        status: pass
    human_judgment: false
  - id: D4
    description: "The author's environment is back after the run"
    verification:
      - kind: integration
        ref: "check_humidity.sh --wait 900 -> CHECK-HUMIDITY-OK; check_lots.sh -> CHECK-LOTS-OK cases=13; briefing page and /data equal to the saved ones; Workbench 200"
        status: pass
    human_judgment: false

duration: 17min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 9: Official clean-clone install Summary

**A clone of `afe55e1` installed on the default ports with the three commands, ended in `BOOTSTRAP-OK` (407 s) and `CHECK-IPM-OK`, and the author's environment was restored with its board unchanged.**

## Performance

- **Duration:** 17 min
- **Started:** 2026-12-08T18:28:11Z
- **Completed:** 2026-12-08T18:45Z
- **Tasks:** 3 (preparation, approval, run)
- **Files modified:** 1 (06-NOTES.md, new)

## The author's approval (Task 2, D-05)

- Asked on 2026-12-08, relayed by the orchestrator: "May I stop these containers, install in the clone, remove
  the clone's own volumes and bring your environment back now? (run, or later with a time)".
- Answer, verbatim: "agora sim ficou bom, e pode rodar agora". The first part is about the issue Details text;
  "pode rodar agora" is the approval to run.
- The time of the reply was not passed to the executor. The run began at 2026-12-08T18:28Z; the first
  container stop was at 18:28:46Z.
- The checkpoint was answered before this executor started, so it did not stop for it.

## Accomplishments

- Clean clone (no `dataset/`, no `build/`, new volumes, dataset from the pinned download) to a checked board:
  `up` 34 s, bootstrap 407 s, `CHECK-HUMIDITY-OK`, `CHECK-LOTS-OK cases=13`, `CHECK-BRIEFING-OK`,
  `CHECK-IPM-OK checks=10`.
- Peak memory: sco 1213 MiB, webgateway 33 MiB, weather-mock 13 MiB. Images, volumes and the `sco` layer take
  about 7.6 GB.
- The clone's containers and its two volumes were removed after checking that they were created by this run.
- The author's four containers run again (same IDs, `unless-stopped`), about 16 minutes after the stop.

The full record is in `06-NOTES.md`, "Clean-clone run 1". The D-33 ceiling (2026-12-12) is met.

## Task Commits

1. **Task 1: clean clone prepared and validated** - `0bcab74` (docs)
2. **Task 2: the author's approval** - no commit; recorded here and in the notes
3. **Task 3: official run, measurements and restore** - `1ea62d0` (docs)

## Decisions Made

None by the executor on thresholds or product behaviour.

## Deviations from Plan

None that changed code or scope. Differences from the plan text:

- The author's containers were stopped with a longer grace period (`stop -t 120`, Workbench `-t 60`) so that
  IRIS could end cleanly. `weather-mock` used the whole period and was killed.
- No development or demo instance was running, so none had to be stopped.
- `docker stats` was sampled with a 10 s pause, about one sample every 12 s.
- A baseline of the author's board was saved before the stop, to compare after the restore.

## Issues Encountered

None in the install or the restore.

## Not checked

- Image pull time: the three images were already on the machine.
- A clone from the GitHub URL (private repository; local path clone, as the plan assumes), another machine,
  live weather.
- `check_briefing.sh` on the author's instance after the restore (it passed on the clean instance).

## For later plans and the author

- `../basket-risk-board-cleanclone` is still on disk (43 MB). 06-15 removes and recreates it.
- 06-13: the 407 s of bootstrap do not include the first image pull (about 6.3 GB of images on disk).
- The stopped disposable instances of earlier plans were not touched (`deferred-items.md`).

## Requirements

- PKG-06: marked complete (06-04 and this plan).
- PKG-01 stays pending: 06-15 also declares it (README part and the repeat run).
- DEMO-02 stays pending: only the sizing figures were recorded here.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

The install proof exists, so the demo plans (06-07 onward) are no longer held by it.

## Self-Check: PASSED

`06-NOTES.md`, this summary, the two run logs under `build/` and the commits `0bcab74` and `1ea62d0` were found.
