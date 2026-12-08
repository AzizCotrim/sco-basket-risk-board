---
phase: 06-packaging-and-demo
plan: 06
subsystem: infra
tags: [bootstrap, docker-compose, install, idempotency, locking, dataset]

requires:
  - phase: 06-packaging-and-demo
    provides: "06-01 compose.yaml, fetch_dataset.sh and the first bootstrap steps; 06-02 the polished briefing; 06-04 install_ipm.sh and install_app.sh"
provides:
  - "bootstrap.sh as the complete third command: it ends on a complete humidity board with passing lot and briefing checks"
  - "Rerun, interruption and concurrency guarantees of bootstrap.sh"
  - "A repository without the 17 CrunchCo CSVs; quick tests that run without them"
  - "Briefing answer key that matches a script-loaded and a Workbench-loaded instance"
affects: [06-09, 06-13, 06-15]

actuals:
  tokens: 6658
  tasks: 3
  commits: 5
plan_head_before: 4c0bcae8003455c58081c15a84ed18f6248c5cb3
plan_head_after: aa31ed660b607306088c571b3957ff23dc43a192

tech-stack:
  added: []
  patterns:
    - "A loader that outlives its docker exec client takes an IRIS lock; the caller waits for it before replacing the staged files"
    - "Oracle dumps are ordered by content, never by row ID"

key-files:
  created: []
  modified:
    - scripts/bootstrap.sh
    - scripts/iris.sh
    - src/BasketRisk/Setup/Dataset.cls
    - scripts/briefing_oracle.py
    - data/briefing-expected.json
    - scripts/test_weather_data.py
    - scripts/record_weather.py
    - .gitignore

key-decisions:
  - "Author, 2026-12-08 ('A: ordenar'): the briefing oracle orders the shipment line and order line dumps by content, and data/briefing-expected.json is regenerated with only inputs.dump_sha256 changed; an approved exception to the 05-05 'never regenerate' note"
  - "Author, 2026-12-08: the sentence wording of the humidity issue Details is approved (verbatim in deferred-items.md); a separate task builds it"
  - "Author, 2026-12-08: AC-22 (final briefing look) approved"
  - "Executor choice, not an author rule: with live weather the board step fails at once with an explanation"
  - "Executor choice, not an author rule: a rerun keeps filled zone tables; after a partial run only the disabled hosts are enabled; the replay is kept when the Service is enabled"
  - "Executor choice, not an author rule: BOOTSTRAP-HINT is printed for failed steps, not for an interruption or a missing target"

patterns-established:
  - "One dataset load at a time: lock ^BasketRisk.DatasetLoad"

requirements-completed: []

coverage:
  - id: D1
    description: "From a clean clone, docker compose up -d --wait and bash scripts/bootstrap.sh end with BOOTSTRAP-OK on a complete board, lot and briefing checks passing"
    requirement: PKG-01
    verification:
      - kind: e2e
        ref: "clean clone of aa31ed6, project basket-risk-proof: BOOTSTRAP-OK (12 steps, 401 s), CHECK-HUMIDITY-OK transitions=19 issues=3, CHECK-LOTS-OK cases=13, CHECK-BRIEFING-OK (9 checks)"
        status: pass
    human_judgment: false
  - id: D2
    description: "A second run for the same container is refused with exit 2; a rerun skips the 17 tables and keeps the replay, also mid-replay"
    requirement: PKG-01
    verification:
      - kind: integration
        ref: "flock-held run prints BOOTSTRAP-LOCKED exit 2; two real runs, second refused; rerun mid-replay on basket-risk-t2: replay kept, same job ids, one Service start line, BOOTSTRAP-OK"
        status: pass
    human_judgment: false
  - id: D3
    description: "An interrupted run resumes and no row is loaded twice; a partly loaded table stops the run with its name and the reset command"
    requirement: PKG-01
    verification:
      - kind: integration
        ref: "SIGINT during the load and SIGTERM during the board wait (exit 130), reruns resume; 17 tables with 30938 rows and none differing; one Carrier row removed gives BOOTSTRAP-FAIL dataset"
        status: pass
      - kind: unit
        ref: "BasketRisk.Test.DatasetTest (All PASSED)"
        status: pass
    human_judgment: false
  - id: D4
    description: "The 17 CSVs are untracked and ignored, the author's files are unchanged, and the quick tests pass with and without the download"
    requirement: PKG-01
    verification:
      - kind: unit
        ref: "python3 -I -m unittest discover -s scripts -p 'test_*.py' (325 OK; without the download 325 OK, 1 skipped)"
        status: pass
      - kind: other
        ref: "bash scripts/fetch_dataset.sh --verify dataset data/dataset.sha256 (FETCH-DATASET-VERIFY-OK files=17); git ls-files dataset empty"
        status: pass
    human_judgment: false

duration: about 55min wall clock from the plan start, including the wait for the author's answer
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 6: Complete bootstrap and no CSVs in the repository Summary

**`bootstrap.sh` takes a fresh instance to a complete, checked humidity board, can be rerun after a failure or interruption without loading a row twice, and the CrunchCo CSVs left the repository.**

## Performance

- **Started:** 2026-12-08T16:11:58Z
- **Completed:** 2026-12-08
- **Tasks:** 3
- **Files modified:** 8 code and data files, plus the 17 CSVs removed from the index

## Accomplishments

- Steps `weather`, `zone-data`, `replay`, `board` and `checks` complete the third install command. `CallInterval` 2 is set before the hosts are switched on and is not restored.
- A failed step prints a hint, an interrupted run exits 130, a parallel run is refused, and `iris.sh` says which variable to export when the container does not exist.
- The 17 CSVs are untracked and ignored; the author's `dataset/` folder is byte for byte the same.
- The `checks` step passes `check_briefing.sh` in full, `page` included, on instances where the package installed the page (live half of 06-02's AC-21).

## Task Commits

1. **Author's decision on the briefing key (before Task 1 could pass)** - `0ebf116` (fix)
2. **Task 1: the complete chain** - `8ebc727` (feat)
3. **Author's answers, record only** - `bbfea85` (docs)
4. **Task 2: rerun, interruption and concurrency** - `300ad1a` (feat)
5. **Task 3: the CSVs leave the repository** - `aa31ed6` (chore; 17 intentional deletions from the index)

## Step timings (seconds)

| Step | First fresh run (basket-risk-t1) | Clean clone proof (basket-risk-proof) |
|------|------|------|
| `docker compose up -d --wait` | 47 | 17 |
| ready | 1 | 0 |
| passwords | 0 | 0 |
| production | 1 | 0 |
| dataset-fetch | 1 (cached) | 1 (downloaded) |
| ipm | 39 | 28 |
| app | 17 | 13 |
| dataset | 15 | 12 |
| weather | 0 | 0 |
| zone-data | 5 | 4 |
| replay | 0 | 0 |
| board | 333 | 334 |
| checks | stopped at the oracle (see below) | 8 |
| bootstrap total | - | **401** |

A rerun on a complete instance takes 17 to 18 s. Images were already on the machine, so no pull time is included.

**Peak `docker stats` during load and replay** (6 cores):

| Container | Run 1 | Clean clone proof (79 samples) |
|------|------|------|
| sco | 1419 MiB, 467% CPU | 1255 MiB, 381% CPU |
| webgateway | 43 MiB | 37 MiB |
| weather-mock | 15 MiB | 13 MiB |

## Decisions Made

### Author-approved exception: the briefing answer key was regenerated

On the first fresh run every briefing check passed except `oracle`. The oracle dumped `SupplyShipmentLine` and `SalesOrderLine` ordered by row ID, which depends on the load order, so a script load and the Workbench load of the same rows gave different dumps.

The 05-05 note says the key is never regenerated to match IRIS output. The author chose, on 2026-12-08, "A: ordenar (Recommended)": order the two queries by content and regenerate the key so that only `inputs.dump_sha256` changes. Done in `0ebf116`:

- `dump_sha256` `ebe34f96...` became `62ee4651...`; no other line of the key changed.
- The new hash is the same on a script-loaded instance and on the author's instance (read-only dump, constant SELECTs), where `key --check` answers `BRIEFING-ORACLE-MATCH`.

### Other answers of the author (no code here)

Recorded in `deferred-items.md`: the approved wording of the issue Details, verbatim; AC-22 approved (also closed in `WINDOWS.md` entry 11 and the 06-05 summary); the modified `.pbit` was discarded by the orchestrator with the author's approval.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing critical functionality] A second dataset loader could run beside the first**
- **Found during:** Task 2, interrupting a run during the load
- **Issue:** Killing the `docker exec` client does not stop IRIS: with no client attached, `SalesOrder` went from 0 to 3620 rows. A rerun would load beside that process, or replace the CSVs it was still reading.
- **Fix:** `Dataset.Load` takes the lock `^BasketRisk.DatasetLoad`, and the `dataset` step waits for it before staging the files.
- **Files modified:** `src/BasketRisk/Setup/Dataset.cls` (not in the plan's file list), `scripts/bootstrap.sh`
- **Verification:** an immediate rerun after an interrupted load found all 17 tables complete, 30938 rows; with the lock held by another session the step waited 24 s; `DatasetTest` passes.
- **Commit:** `300ad1a`

**2. [Rule 4, decided by the author] Briefing oracle ordering** - see "Decisions Made".

### Other differences from the plan text

- No `docker compose down -v` was run. The plan's verify commands name `basket-risk-dev`; new compose project names were used instead, as the orchestrator required.
- Tracer gate: after `8ebc727` the chain was re-run on the same instance (all twelve steps), not on a new one. The from-scratch run came after Task 3, from the clean clone.

## Issues Encountered

None open from this plan's own changes.

## Behaviour to know

- Ctrl-C stops at once. A signal sent to the script alone is handled when the command it waits for ends (up to 900 s during the board wait).
- A rerun recompiles the app classes. Running hosts keep the previous code and log "has been recompiled; continuing to run using code from previous version".
- `replay kept` is decided by the Service's Enabled flag alone.
- Only the dataset load is protected against work left running by an interrupted run. An interrupted `app` or `zone-data` step also goes on inside the container; this was not tested.
- The duplicate load itself was not reproduced; what was observed is the loader going on after the interruption.

## Not checked

- `bootstrap.sh` with live weather (`BASKETRISK_WEATHER_URL` set).
- Ctrl-C from a real terminal; the signals were sent to the process group by a script.
- A run on another machine or without cached images. The official run is 06-09.

## Requirements

PKG-01 stays **pending**: its README part (sudo steps, platform requirements) and the official run are in later plans (06-09, 06-15 also carry it).

## For later plans and the author

- **Before merging into `main`:** `main` still tracks the CSVs. Switching to `main` and back, or merging, deletes the local `dataset/` folder (checked in a scratch clone). See `deferred-items.md`.
- `README.md` line 6 and the dataset note in `CLAUDE.md` still point to `dataset/`.
- 06-13: the README should state about 7 minutes for the bootstrap, 5.5 of them waiting for the replay.
- Disposable instances left behind are listed in `deferred-items.md`.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

The clean-clone path works on the development machine. The issue Details sentences are the next task the author asked for, before the 2026-12-14 freeze.

## Self-Check: PASSED

The five commits and the nine files listed were found; `git ls-files dataset` is empty and 17 CSVs remain on disk.
