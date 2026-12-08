---
phase: 06-packaging-and-demo
plan: 01
subsystem: infra
tags: [docker-compose, web-gateway, load-data, sha256, bootstrap, iris]

requires:
  - phase: 01-sco-spike
    provides: header remap (scripts/remap_dataset.py) and the proven table load order
  - phase: 02-humidity-pipeline
    provides: weather-mock service definition
provides:
  - "compose.yaml (project basket-risk-board): sco, webgateway, weather-mock, one-shot volume owner fix"
  - "scripts/bootstrap.sh with the steps ready, passwords, production, dataset-fetch, classes, dataset"
  - "Pinned, checksummed CrunchCo download (scripts/fetch_dataset.sh, data/dataset.sha256)"
  - "BasketRisk.Setup.Dataset: 17 SC_Data tables, 30938 rows, skip complete, refuse partial"
affects: [06-04, 06-06, 06-07, 06-09, 06-11, 06-13]

actuals:
  tokens: 8995
  tasks: 3
  commits: 6
plan_head_before: e972ef254cb2894534c3ae4f2226374aa10df6e9
plan_head_after: 5175837384ca59fb835d1403b991a241d79e5552
commits: 6

tech-stack:
  added: []
  patterns:
    - "Named volume owned by 51773 through a one-shot compose service, no host bind mount and no sudo"
    - "Bootstrap steps print BOOTSTRAP-STEP/BOOTSTRAP-FAIL markers and are safe to rerun"
    - "Downloaded data is accepted only by a committed per-file sha256 manifest and an exact file set"

key-files:
  created:
    - compose.yaml
    - deploy/webgateway/CSP.conf
    - deploy/webgateway/CSP.ini
    - deploy/webgateway/LICENSE
    - scripts/bootstrap.sh
    - scripts/fetch_dataset.sh
    - scripts/test_fetch_dataset.py
    - data/dataset.sha256
    - src/BasketRisk/Setup/Dataset.cls
    - src/BasketRisk/Test/DatasetTest.cls
  modified: []

key-decisions:
  - "Volume owner method: the one-shot durable-init service; docker compose up -d --wait accepts its exit, the fallback was not needed"
  - "LoadTable takes an optional fifth argument dir (default DATADIR), so the test reads its own CSV files"
  - "The image health check was not changed; the certificate alert caused by BasketRisk.OpenMeteo is recorded in deferred-items.md for the author"

patterns-established:
  - "Every command against a second instance carries COMPOSE_PROJECT_NAME and the two port variables"

requirements-completed: [PKG-01]

coverage:
  - id: D1
    description: "A fresh instance starts from the root compose file next to the author's stack and answers through its own gateway"
    requirement: PKG-01
    verification:
      - kind: integration
        ref: "docker compose up -d --wait (project basket-risk-dev); curl -u superuser:SYS http://localhost:52774/api/atelier/ = 200"
        status: pass
    human_judgment: false
  - id: D2
    description: "The pinned CrunchCo dataset is downloaded, checked file by file and remapped; changed, missing or extra files are refused"
    requirement: PKG-01
    verification:
      - kind: unit
        ref: "scripts/test_fetch_dataset.py (7 tests)"
        status: pass
      - kind: integration
        ref: "bash scripts/fetch_dataset.sh -> FETCH-DATASET-OK files=17 commit=90f15b9; 0 differences against dataset/"
        status: pass
    human_judgment: false
  - id: D3
    description: "The 17 SC_Data tables hold the 30938 rows; a rerun skips them and a partial table is refused"
    requirement: PKG-01
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/DatasetTest.cls (6 methods)"
        status: pass
      - kind: integration
        ref: "independent SQL count = 30938; second bootstrap run loaded=0 skipped=17"
        status: pass
    human_judgment: false
  - id: D4
    description: "bootstrap.sh prints its target, prepares the instance and ends with BOOTSTRAP-OK"
    requirement: PKG-01
    verification:
      - kind: integration
        ref: "bash scripts/bootstrap.sh -> BOOTSTRAP-OK steps=ready,passwords,production,dataset-fetch,classes,dataset"
        status: pass
    human_judgment: false

duration: 33min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 01: Fresh instance and pinned dataset Summary

**A root compose project starts a new SCO instance without sudo, and bootstrap.sh downloads the CrunchCo CSVs at commit 90f15b9, checks each sha256 and loads 30938 rows into the 17 SC_Data tables without the Workbench.**

## Performance

- **Duration:** 33 min (about 20 of them waiting on health and certificate alert observations)
- **Started:** 2026-12-08T11:10:43Z
- **Completed:** 2026-12-08T11:43:43Z
- **Tasks:** 3
- **Files created:** 10

## Accomplishments

- Cold install on the disposable instance: `up -d --wait` 22 s, then `bootstrap.sh` 20 s.
- The content of all 17 tables hashes the same as on the author's instance (loaded through the Workbench in Phase 1), system columns excluded.
- `bootstrap.sh` also ran from a throwaway clone with `dataset/` deleted and no `sco-ce-setup/`.
- The web gateway reads the vendored config from a read-only mount; `deploy/` stays unchanged in git.

## Bootstrap step times (cold instance, download not cached)

| Step | Seconds |
|------|---------|
| ready | 0 |
| passwords | 0 |
| production | 0 |
| dataset-fetch | 1 |
| classes | 1 |
| dataset | 17 |
| total | 20 |

A separate cold run of `fetch_dataset.sh` alone took 7 s, so the download time depends on the network.
`ready` is 0 s because `up -d --wait` already waited.

## Container usage after the load (`docker stats --no-stream`)

| Container | CPU | Memory |
|-----------|-----|--------|
| basket-risk-dev-sco-1 | 0.71% | 817.7 MiB |
| basket-risk-dev-webgateway-1 | 0.03% | 23.83 MiB |
| basket-risk-dev-weather-mock-1 | 0.01% | 12.02 MiB |

A sample taken a few seconds after an earlier load showed sco at 100% CPU and 878.3 MiB. The peak during
the load itself was not measured.

## Task Commits

1. **Task 1: fresh instance and first bootstrap steps** - `92b0d2e` (feat)
2. **Task 2: pinned dataset download** - `18047b0` (test), `7efda46` (feat)
3. **Task 3: dataset loader** - `0872206` (test), `2294964` (feat)
4. **Follow-up: fail at once on a missing container** - `5175837` (fix)

## Flagged assumptions, as found

- **A1:** on a fresh image the SC_Data tables were empty, the production `SC.Core.BP.SCDefaultProduction` was already running with autostart, and LOAD DATA needed no extra setup.
- **A8:** the gateway did not write into `deploy/webgateway/`.
- **A9:** the named volume with the one-shot owner service works.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing check] bootstrap.sh waited 600 s for a container that does not exist**
- **Found during:** checks after Task 3
- **Fix:** `docker container inspect` before the lock; `BOOTSTRAP-FAIL target no such container`.
- **Committed in:** `5175837`

**2. [Rule 2 - Robustness] dataset staging and namespace**
- **Found during:** Task 3
- **Fix:** the staging directory in the container is removed before each copy and made readable (`chmod -R a+rX`), and `bootstrap.sh` sets `IRIS_NS=SC` so an exported value cannot redirect a step.
- **Committed in:** `2294964`

Small additions inside the planned files: `--verify` refuses a manifest line that is not `<sha256>  <name>.csv`
(so no line can point outside the directory); `LoadTable` checks the directory name before it goes into SQL.

**Total deviations:** 2 auto-fixed (both Rule 2). **Impact on plan:** none on scope.

## TDD Gate Compliance

- Task 2: RED `18047b0` before GREEN `7efda46`; `check tdd-red-evidence` returned `RED_EVIDENCE_OK` (target `test_matching_files_pass`, failed because the script did not exist).
- Task 3: RED `0872206` before GREEN `2294964`. The RED commit holds the test and a signature-only class; all 6 methods failed on their assertions. Judged by hand: IRIS %UnitTest output has no machine RED proof (same limit as 03-02).
- No refactor commit.

## Issues Encountered

**Expired root certificate alert (not fixed, author decision needed).** The author's container was
`unhealthy` from 11:00 to 11:31 UTC after an expired-certificate alert. A fresh instance does not raise it.
It appears once the TLS config `BasketRisk.OpenMeteo` exists (reproduced on the disposable instance, which
was then rebuilt). This plan does not install that config, so its checks are not affected; a later plan that
installs the app can be. Evidence, options and a suggestion are in `deferred-items.md`.

## Threat Flags

| Flag | File | Description |
|------|------|-------------|
| threat_flag: management page | deploy/webgateway/CSP.ini | The vendored template sets `System_Manager=*.*.*.*`, so by configuration the gateway management page is open to any client of the web port. Not probed. The demo (06-07) must not ship it. |
| threat_flag: default credentials on all interfaces | compose.yaml | The default install publishes the web port and the superserver on all host interfaces, with the default passwords unexpired by bootstrap.sh. Same as the template; T-06-03 accepted this for the development instance only. |

## Environment left behind

- The development instance `basket-risk-dev` is running (web 52774, superserver 1973), freshly built with the dataset loaded.
- The author's containers were not stopped, restarted or changed; only read-only queries and log reads ran against them.
- `build/sco-data/` on the host now also holds the 17 remapped CSVs at its top level. The Workbench override mounts that folder read only.

## User Setup Required

None.

## Next Phase Readiness

- The fresh instance, the pinned dataset and the bootstrap skeleton are ready for the next plans.
- Decide the certificate alert question before the app install enters `bootstrap.sh` (06-04).

## Self-Check: PASSED

The 10 created files exist and the 6 task commits are ancestors of HEAD. PKG-01 stays open in REQUIREMENTS.md: later plans of this phase declare it too.
