---
phase: 06-packaging-and-demo
plan: 04
subsystem: infra
tags: [ipm, zpm, module-xml, bootstrap, docker-healthcheck, iris, production]

requires:
  - phase: 06-packaging-and-demo
    provides: "compose.yaml and bootstrap.sh of 06-01"
  - phase: 05-monday-briefing
    provides: "BasketRisk.Setup.Briefing, BIViews and the front class"
provides:
  - "IPM module basket-risk-board 1.0.0 (module.xml) with BasketRisk.Setup.Install.App and AfterData"
  - "scripts/install_ipm.sh: pinned IPM 0.10.7 on the mandatory image"
  - "scripts/install_app.sh and scripts/check_ipm.sh"
  - "bootstrap.sh steps ipm and app (classes step removed)"
  - "compose.yaml health check that accepts the alert state"
affects: [06-06, 06-07, 06-09, 06-13, 06-14]

actuals:
  tokens: 6557
  tasks: 3
  commits: 5
plan_head_before: 01a9b0e6da460ebfa675c8328abcf3e1494e1f4f
plan_head_after: bd01c24dbc6ff4c36c3fd0817ed588cd4fc8f687
commits: 5

tech-stack:
  added: ["IPM (zpm) 0.10.7, pinned by size and sha256"]
  patterns:
    - "A package setup step prints created, kept, recompiled or copied and refuses a differing item by name"
    - "A script that changes something outside its own scope detects the exact state first and prints the change"

key-files:
  created:
    - module.xml
    - src/BasketRisk/Setup/Install.cls
    - scripts/install_ipm.sh
    - scripts/install_app.sh
    - scripts/check_ipm.sh
  modified:
    - scripts/bootstrap.sh
    - compose.yaml

key-decisions:
  - "Author (2026-12-08): the sco health check of compose.yaml accepts the alert state (option 1 of deferred-items.md)"
  - "Author (2026-12-08): install_ipm.sh redirects the %IPM routine mapping of SC only in the exact leftover state and says so; the README must state it"
  - "Author (2026-12-08): IPM analytics is turned off right after the install"
  - "06-04 executor choice, not an author rule: module.xml sets NoTransaction=1, because a first-time setup step ends the IPM load transaction"
  - "06-04 executor choice, not an author rule: a production item that has our name with another class stops the install"

patterns-established:
  - "The IPM FileCopy variable is ${dataDir}; package files land in <dataDir>basketrisk-module/"

requirements-completed: [PKG-06]

coverage:
  - id: D1
    description: "IPM 0.10.7 is installed into SC from the pinned file on a fresh instance, the one mapping change is printed, analytics reads back 0, and a rerun skips"
    requirement: PKG-06
    verification:
      - kind: integration
        ref: "bootstrap.sh on a new instance (basket-risk-clean): INSTALL-IPM-OK version=0.10.7, GetAnalyticsAvailable()=0; rerun skipped"
        status: pass
    human_judgment: false
  - id: D2
    description: "zpm load installs basket-risk-board 1.0.0 with every app component; both web apps answer 401 anonymously; the three hosts stay switched off"
    requirement: PKG-06
    verification:
      - kind: integration
        ref: "scripts/check_ipm.sh -> CHECK-IPM-OK checks=10 on basket-risk-dev and basket-risk-clean; Production.Status() enabled=0 for the three hosts"
        status: pass
    human_judgment: false
  - id: D3
    description: "A reinstall changes no role, web app, mapping, TLS config, production item, KPI or zone row; a differing web app, role or production item stops the install and is named"
    verification:
      - kind: integration
        ref: "218-line snapshot identical before and after install_app.sh; three refusal runs on basket-risk-dev, each INSTALL-APP-FAIL with the item name"
        status: pass
    human_judgment: false
  - id: D4
    description: "bootstrap.sh installs the app through IPM on every run"
    requirement: PKG-06
    verification:
      - kind: integration
        ref: "BOOTSTRAP-OK steps=ready,passwords,production,dataset-fetch,ipm,app,dataset (clean run 55 s, rerun 6 s)"
        status: pass
    human_judgment: false
  - id: D5
    description: "The sco health check accepts alert and still fails for a stopped instance"
    verification:
      - kind: manual_procedural
        ref: "commit 2ad50a7: disposable instance with iris qlist stubbed, alert forced, and IRIS stopped"
        status: pass
    human_judgment: false

duration: 75min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 04: IPM package and bootstrap Summary

**`module.xml` installs basket-risk-board 1.0.0 through IPM with all app components and the production hosts switched off, and `bootstrap.sh` now does it on the mandatory image after redirecting one leftover `%IPM` routine mapping.**

## Performance

- **Duration:** about 75 min over two sessions, including the wait for the author; the last session took about 12 min
- **Completed:** 2026-12-08T13:25Z
- **Tasks:** 3
- **Files:** 5 created, 2 modified

## Accomplishments

- A from-scratch run on a new instance ends with `BOOTSTRAP-OK` in 55 s (ipm 27 s, app 15 s, dataset 12 s) after `docker compose up -d --wait`.
- `check_ipm.sh` fails all 10 checks on an instance without the package and passes all 10 after the bootstrap.
- `BasketRisk.Setup.Install.AfterData()` ran by hand on both instances: 120 lot links, 2112 readings, 1777 cube facts, 4 views. The briefing data route then answers 200.

## Task Commits

0. **Before Task 1: health check accepts alert** - `2ad50a7` (fix)
0. **Before Task 1: installer block recorded for the author** - `779ec1b` (docs)
1. **Task 1: pinned IPM and first module load** - `ef06303` (feat)
2. **Task 2: full setup through the package** - `2e76639` (feat)
3. **Task 3: check_ipm.sh and bootstrap steps** - `bd01c24` (feat)

## Records the plan asked for

- **Transaction mode:** no transaction (`<Parameter Name="NoTransaction">1</Parameter>` in `module.xml`). With the default mode the first full load printed every step OK and `Activate SUCCESS`, then failed with `<COMMAND>...^%IPM.Utils.Module.1 *NoTransaction`; the items were all present and a second load passed. Which step ends the transaction was not identified.
- **FileCopy variable:** `${dataDir}` (read in the 0.10.7 source, `%IPM.Utils.Module.%EvaluateSystemExpression`), here `/durable/iris/`. Targets: `${dataDir}basketrisk-module/web/` and `.../front/`.

## Author decisions applied

1. **Health check (`2ad50a7`).** The `sco` service of `compose.yaml` accepts `alert`; verified on a disposable instance by stubbing `iris qlist`, forcing alert and stopping IRIS. **Limit:** it applies to `compose.yaml` only. The author's `sco-ce-setup` stack keeps the image health check, so `scripts/weather_up.sh` can still time out there during an alert.
2. **Routine mapping.** The image maps `%IPM.*` of namespace `SC` to `IRISSYS`, which holds no IPM, so the installer fails with `ERROR #5770`. `install_ipm.sh` points that one mapping to the routine database of `SC`, only when it points to `IRISSYS` and `IRISSYS` holds no `%IPM` routine or class. The mappings of `USER` and `%SYS` stay as they were.
3. **Analytics.** `zpm "config set analytics 0"`, tested; read back with `%IPM.Repo.UniversalSettings.GetAnalyticsAvailable()` = 0. If a run stops between the install and this step, a marker (`^BasketRisk.InstallIPM`) makes the next run finish it (tested). An IPM the script did not install keeps its setting (tested).

**README obligation (06-13, also 06-14):** state the mapping change and the analytics setting. Recorded in `deferred-items.md`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] The image's leftover mapping blocked the installer**
- **Found during:** Task 1. The plan said to stop and report; the author then chose the redirect.
- **Committed in:** `ef06303`

**2. [Rule 1 - Bug] The analytics read-back used the wrong key**
- **Found during:** Task 1. `GetValue("analytics")` is empty; the stored key is `analytics_available`.
- **Fix:** `GetAnalyticsAvailable()`. The first run failed loudly on it.
- **Committed in:** `ef06303`

**3. [Rule 3 - Blocking] The first full load failed on IPM's closing commit**
- **Found during:** Task 2
- **Fix:** `NoTransaction` as a default of `module.xml`, instead of the planned second attempt by `install_app.sh`, so a plain `zpm "load"` by hand works too.
- **Committed in:** `2e76639`

**4. [Rule 2 - Missing check] A production item with another class was kept silently**
- **Found during:** Task 2. The plan's prohibition asks the package to stop and name a differing item; `Production.DoInstall` does not compare the class.
- **Fix:** `Install.CheckHosts`. Settings and the on or off state of an existing item are still left alone (Phase 2 behaviour).
- **Committed in:** `2e76639`

### Differences from the plan text

- On a reinstall the front class is recompiled and the page file copied again (they belong to the package); every other step reports kept or checked.
- `AfterData(dir)` refuses any directory other than `ZoneData`'s fixed one, since the zone loader takes no directory.
- `check_ipm.sh` also makes one signed-in request per web app (10 checks), for the truth "an authenticated one reaches the app".
- The from-scratch proof used a third disposable instance, `basket-risk-clean`, because rebuilding `basket-risk-dev` again would have needed `down -v`.

**Total deviations:** 4 auto-fixed (1 bug, 1 missing check, 2 blocking). **Impact on plan:** no change of scope.

## Issues Encountered

- `basket-risk-dev` was built fresh for this session, but its IPM install and first app loads happened while the scripts were still being fixed. The from-scratch evidence for the committed behaviour is the `basket-risk-clean` run (made with the Task 3 files before their commit, unchanged since).
- Not run: the `%UnitTest` suite (no existing class changed), `check_lots.sh` and `check_briefing.sh` (they need the replayed board, 06-06), a registry install.

## Threat Flags

| Flag | File | Description |
|------|------|-------------|
| threat_flag: system configuration | scripts/install_ipm.sh | Changes one routine mapping in the instance configuration (`%SYS`), on whatever container `SCO_CONTAINER` names, the script default being the author's. |
| threat_flag: third party installer | scripts/install_ipm.sh | The pinned installer runs with analytics on, with a tracking id, and adds shell scripts and Python wheels. Whether it sends data during that run was not checked. |

## Known Stubs

None.

## Environment left behind

- `basket-risk-dev` runs (web 52774, superserver 1973): package installed, data setup done, hosts switched off.
- `basket-risk-clean` is stopped; its volumes remain. Remove with `COMPOSE_PROJECT_NAME=basket-risk-clean docker compose down -v`.
- The author's containers were not touched.
- A report to InterSystems about the leftover mapping is a candidate only; nothing was filed.

## User Setup Required

None.

## Next Phase Readiness

- 06-06 can call `Install.AfterData()` after the dataset step and then switch the hosts on. Note that every bootstrap run recompiles the app classes; running hosts need a restart to take new code.

## Self-Check: PASSED

The 7 files exist and the 5 commits are ancestors of HEAD. The plan's verify commands were rerun on `basket-risk-dev` from the committed tree and gave the expected values. PKG-06 stays open in REQUIREMENTS.md: 06-09 declares it too.
