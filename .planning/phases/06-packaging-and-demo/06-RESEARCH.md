# Phase 6: Packaging and Demo - Research

**Researched:** 2026-12-07
**Domain:** Docker packaging of an SCO app, IPM, scripted data load, public read-only demo, humidity evaluation
**Confidence:** MEDIUM (repo and image facts HIGH; nothing was tried on a fresh container, with a non-%All user, or on a server)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Install and IPM
- **D-01:** The setup finishes only when the humidity board is complete (replay run at an accelerated pace up to the demo hour). The judge never opens an empty or half-built board.
- **D-02:** SCO Workbench is an optional extra step of the local install. The main commands bring up SCO, webgateway and weather-mock only, so the dataset load must not depend on clicking in the Workbench. The README includes a screenshot of the humidity issue in the Workbench as evidence.
- **D-03:** The IPM package covers the app components (classes, page, in-IRIS setup: production, web apps, KPI and the like). Dataset download/remap and weather-mock stay in scripts. The README shows the IPM install and how to verify it.
- **D-04:** Supported platforms: Linux and WSL2. macOS and Windows without WSL are declared untested.
- **D-05:** The clean-clone test runs on the author's machine: stop the current containers without deleting data, install from a clone in another folder, then bring the current environment back. Ask the author's approval before each run.

#### Online demo
- **D-06:** Host: the author's Hostinger VPS (plan KVM 2; specs to be confirmed on the server). Only the SSH key is configured so far. Developer Cloud is not used.
- **D-07:** Address: `sco.azizcotrim.tech`.
- **D-08:** Publicly reachable: the briefing and the API only, read-only user. Management Portal blocked from outside, port 1972 not exposed, no default password, no Workbench.
- **D-09:** HTTPS must be free of charge (for example Let's Encrypt).
- **D-10:** State: frozen board, replay stopped at 2026-11-26T17:00, "today" 2026-12-11, same figures as the README.
- **D-11:** The author wants as little manual work in Hostinger as possible and a lot of testing: test demo mode locally first; a repeatable deploy script over SSH installs everything, HTTPS included; the author creates the DNS record and approves every deploy; Claude runs the script. Never connect to the server without that approval.
- **D-12:** First publication as soon as the clean-clone install works, then updates. This changes the ROADMAP note that puts DEMO-02 last. DEMO-02 still never blocks the install, README or submission.

#### Evaluation and README
- **D-13:** Humidity scenarios (approved list; existing thresholds and durations, no new rule):
  1. Several hours just below 50% -> no issue
  2. A single hour at 50% or more -> no issue
  3. 2 hours at exactly 50% -> opens as alert
  4. Jump straight to 60% or more for 2 hours -> opens directly as critical
  5. In alert, 2 hours at 60% or more -> the same issue rises to critical
  6. In alert, a single hour at 60% or more -> stays alert
  7. In critical, drop to between 50% and 60% -> lowers to alert at once
  8. In critical, 1 hour below 50% -> stays critical
  9. 2 hours below 50% -> closes
  10. After closing, 2 hours high again -> the same issue reopens
- **D-14:** Scenarios use controlled hourly sequences that go through the production down to the SCO issue, checked by independent SQL, with the expected result committed before running. They must not leave the demo board changed.
- **D-15:** Short README (tagline, TL;DR, "For judges: two minutes", install, demo, evaluation results, criteria -> evidence table, Bonus Table, synthetic data and Open-Meteo notes); detailed rules move to `docs/` with links.
- **D-16:** Claude proposes tagline, TL;DR and demo script in English; the author approves at a checkpoint.
- **D-17:** The author does the Open Exchange publication, the contest submission and making the repo public. The plan delivers a checklist with the texts ready.

#### Deferred items taken into this phase
- **D-18:** Briefing polish: shorten the distance from cards to board (compact cards, keep the block order of Phase 5 D-23); small visual fixes (nested table header weight, disabled buttons, spacing); readable layout below 640px. Source: `05-UI-REVIEW.md`.
- **D-19:** Power BI: the author opens the final `.pbit` once and retakes the screenshots in English reading view. Raw values and formatting stay.
- **D-20:** The two undecided limits (BI views accept untrusted supply rows; "Who to chase" omits a shipment whose supplier has no row) are documented as known limitations, no code change.
- **D-21:** Carried forward (2026-12-05 criterion): only a code error that can show a lot as good is fixed; README wording items (including 03 WR-06, 04 IN-22 and IN-23) are handled in the README rewrite; other open review findings stay as recorded.

### Claude's Discretion
- How the dataset is loaded by script, the replay pace used during setup (and restoring settings), password and user creation, reverse proxy choice, pinned dataset commit, file layout under `docs/`.

### Deferred Ideas (OUT OF SCOPE)
- Replay running in a loop on the online demo: the author may switch to it after everything else is ready. New capability, after the 12-14 feature freeze, would break the match between demo and README figures; needs the author's approval then.
- Screen reader test of the briefing page: stays in backlog 999.1.
- Outside the phases, no choice recorded in the docs although due by 2026-12-06: Community Idea (BON-01) and SCO bug report (BON-02). The Bonus Table depends on both.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description (REQUIREMENTS.md lines 56-74) | Research Support |
|----|-------------|------------------|
| EVAL-01 | About 10 humidity scenarios have the expected result recorded before running and are checked by independent SQL | Pattern 6: temporary eval hosts, exact-threshold inputs, isolation by uid prefix |
| EVAL-03 | Evaluation results are published in the README | Runner emits a results table; lot results already exist in `data/lot-expected.json` |
| PKG-01 | A clean clone on a new container runs end to end with `docker compose up` in at most 3 commands, with no API key. The setup script downloads the CrunchCo dataset from the `sc-developer-contest-setup` GitHub repository at a pinned commit or release (no CSVs in the repo), fixes folder ownership and password expiry, remaps the CSV headers and loads them, generates the own dataset (not versioned) and brings up `weather-mock`; sudo steps and platform requirements are highlighted in the README | Patterns 1 to 3: own compose project, pinned verified download, `LOAD DATA` loader, bootstrap order |
| PKG-02 | README opens with tagline, TL;DR (identical on GitHub and Open Exchange), "For judges: two minutes" and a demo script | Pattern 7, contest rules |
| PKG-03 | README has the criteria → evidence table and the mandatory Bonus Table | Pattern 7; BON-01/BON-02 status is an open question |
| PKG-04 | README declares all new data as synthetic and cites that Open-Meteo free use is non-commercial | Pattern 7 |
| PKG-05 | The app is published on Open Exchange and submitted by 2026-12-18 (internal delivery), with a demo video by 2026-12-19 | Publication facts; human actions (D-17), plan delivers checklist |
| PKG-06 | The app or its SCO components are packaged with IPM (`module.xml`), with a verifiable install | Pattern 4: IPM is not installed in the image; how to get it; module.xml design |
| DEMO-01 | The app runs locally in demo mode (read-only user, replay mode, "today" fixed) and is packaged so it can be moved to a server unchanged | Pattern 5: proxy allow-list, read-only user, passwords |
| DEMO-02 | The demo is deployed to a VPS with its own domain or to InterSystems Developer Cloud, with a read-only user and URL and credentials in the README, sized from `docker stats` measured locally | Pattern 5, sizing data, deploy script |
</phase_requirements>

## Summary

Most of the install already exists as rerunnable scripts and `BasketRisk.Setup.*` classmethods. Four pieces are missing: a dataset loader, a compose project that does not collide with the author's running one, an IPM manifest, and a demo overlay. The dataset load is simpler than expected. The Workbench "Load sample data" is plain SQL `LOAD DATA FROM FILE` into the existing `SC_Data` tables, and the instance's `%SQL_Diag` history shows the 17 statements, their order and full row counts [VERIFIED: `%SQL_Diag.Result` on the running instance]. The pinned dataset commit downloads without login and is byte-identical to the local `dataset/` [VERIFIED: download and `cmp` this session].

IPM is **not** installed in the SC namespace of the mandatory image [VERIFIED: `zpm "version"` answers "IPM is not installed. No namespace found with IPM enabled."]. The bootstrap has to install a pinned IPM first. The manifest cannot be a plain list of classes: `BasketRiskFront` must be mapped to `IRISLOCALDATA` before it is compiled, and several setup steps need loaded data.

The largest unknowns are all things never exercised: a fresh container with an empty durable directory, a user without `%All` against `/basketrisk/data`, license consumption with several concurrent visitors (the image license has 8 units), and IPM running our setup methods inside its install transaction. Each needs an early spike with the author's approval, before the README and the deploy depend on it. D-12 (publish early) makes this ordering matter more.

**Primary recommendation:** own root compose project (distinct name, named volume, no fixed `container_name`, same mandatory image) plus `scripts/bootstrap.sh`; app components installed through `zpm load` and data-dependent steps in one second-stage classmethod; Caddy with a two-path allow-list for the demo.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Dataset download, checksum, header remap, sensor generation | Host scripts | none | D-03 keeps these in scripts |
| Dataset load into `SC_Data` | Database / IRIS (ObjectScript + `LOAD DATA`) | Host script triggers | Brief: Python only for the RH index; loader is ObjectScript |
| App components (classes, role, web apps, page, production, KPI) | IRIS (IPM + `BasketRisk.Setup.*`) | none | D-03; setup classes are the single source of truth |
| Data-dependent steps (zones, lot links, cube, views, enable replay) | IRIS (second-stage classmethod) | Host script triggers | Need loaded rows |
| TLS, path and method allow-list | Reverse proxy | none | The web gateway serves every IRIS web app (`<Location /> CSP On`) |
| Read-only authorization | IRIS roles and SQL privileges | Reverse proxy (GET only) | Proxy filtering alone is not authorization |
| Humidity evaluation | IRIS interoperability production | Host script (independent SQL) | D-14 |
| Briefing polish | Browser (`web/index.html`) | none | 06-UI-SPEC.md is the contract |

## Project Constraints (from CLAUDE.md)

- Mandatory image `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`, never changed; namespace `SC`.
- Never edit files inside `sco-ce-setup/`, `sco-workbench/`; never edit `dataset/` contents (removing the tracked CSVs from the repo is part of PKG-01).
- Decisions belong to the human author: no new or changed thresholds, durations, zone factors, soft-product list or KPI definitions.
- Package `BasketRisk` in `src/`, one `.cls` per class, path mirrors package; interop naming `.Service` / `.Process` / `.Operation`.
- Code, comments, README and commit messages in English; Conventional Commits, one logical change per commit.
- Parameterized SQL only; business rules in Process/service classes, not in REST.
- Embedded Python only for the RH index; everything else ObjectScript.
- Always compile after changing a class and read the output.
- Read the relevant Workbench `SKILL.md` before using SCO APIs. `manage-production` says: add hosts disabled, enable only after the user says yes, edit through the `Ens.Config` object API, never recompile the production class.
- Keep the solved gotchas in the bootstrap: password expiry (`Security.Users.UnExpireUserPasswords("*")` in `%SYS`), data directory owned by `51773:51773`, header remap.
- README opens with tagline, identical TL;DR, "For judges: two minutes", criteria to evidence table, mandatory Bonus Table. Repo private until the contest starts.
- GSD workflow for repo edits. Deadlines (ET): feature freeze 12-14, internal delivery 12-18, last commit 2026-12-20 23:59.

No project skills directory exists (`.claude/` holds only `settings.local.json`).

## Standard Stack

No application library is added. External artifacts:

| Artifact | Version / pin | Purpose | Notes |
|----------|---------------|---------|-------|
| SCO CE image | `2026.1-1.7.3`, digest `sha256:b3f81d4a530251b9ed937125599b5f9c1fbde8f9b965b1a9f2098ec1febf6197` | IRIS + SCO | amd64, 5.74 GB; anonymous pull works [VERIFIED: anonymous registry token, manifest HTTP 200] |
| `containers.intersystems.com/intersystems/webgateway` | `2026.1` (local digest `sha256:f0b949c1...0c578`) | Web server | Same as the template compose |
| `python:3.12-alpine` | local digest `sha256:c5ba3dee...d6dd89` | weather-mock | Already used |
| IPM (zpm) | `0.10.7`, installer sha256 `4c458edbf0de0c61042bc3cf1fe6623e08dc3252a3a8f7e042c098419cc81996` (1,535,310 bytes) | PKG-06 | From `https://pm.community.intersystems.com/packages/zpm/0.10.7/installer`; registry latest is 0.10.11; install not yet tried |
| Caddy (Docker official image) | `2.11.x`, pin by digest at execution (latest GitHub release v2.11.9, 2026-11-05) | TLS and allow-list for the demo | Free Let's Encrypt / ZeroSSL automatically [CITED: caddyserver.com/docs/automatic-https] |
| Dataset | `isc-chlangle/sc-developer-contest-setup` commit `90f15b90705043aab2cd79092db925acc3604a62` | 17 CSVs, 4.5 MB | `https://codeload.github.com/isc-chlangle/sc-developer-contest-setup/tar.gz/<sha>` |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Caddy | nginx + certbot, or Traefik | More moving parts (renewal job, or label configuration) |
| Own compose | Template `sco-ce-setup/docker-compose.yml` + overrides | Same project name and `container_name: webgateway` as the author's environment; `ports` from several files are concatenated, so 1972 cannot be removed without `!override`/`!reset` [CITED: docs.docker.com/reference/compose-file/merge/] |
| Host bootstrap script | `iris-main --after` hook inside the SCO container | One literal command and no host python, but hidden progress, runs at every start, healthcheck must be replaced |

## Package Legitimacy Audit

This phase installs no npm, PyPI or crates package, so the registry seam does not apply. IPM comes from the InterSystems community registry named in the official IPM README [CITED: github.com/intersystems/ipm]; verify the sha256 above before loading it. Caddy is a Docker official image [CITED: hub.docker.com/_/caddy]. Packages removed: none. Packages flagged: none.

## Architecture Patterns

### System Architecture Diagram

```
LOCAL INSTALL (judge)
 git clone -> docker compose up -d --wait -> bash scripts/bootstrap.sh
                  |                               |
        init: chown volume 51773          1 download pinned tarball -> sha256 check
        sco | webgateway | weather-mock   2 remap headers, generate sensor readings
                                          3 unexpire passwords
                                          4 install IPM (pinned) -> zpm load  (app components, hosts disabled)
                                          5 load SC_Data (17 files, FK order) -> count check
                                          6 stage 2: zones, lot links, cube, views, CallInterval, Enable
                                          7 wait: board complete AND lastHour = 2026-11-26T17:00
                                          8 check_humidity / check_lots / check_briefing -> URL printed

ONLINE DEMO (server): same files + demo overlay
 Internet --443--> Caddy --allow-list, GET only--> webgateway:80 --1972 (internal)--> sco
                     |  /  -> redirect to /basketrisk/index.html
                     |  /basketrisk/*, /api/SC/basketrisk/v1/*  -> forwarded (IRIS asks for login)
                     +  everything else -> 404
 No host port for sco or webgateway. weather-mock internal only.
```

### Recommended Project Structure
```
compose.yaml              # name: basket-risk-board; sco, webgateway, weather-mock, volume init
compose.local.yaml        # (or defaults) published ports, configurable
compose.demo.yaml         # caddy only; no other published port
module.xml
deploy/Caddyfile
deploy/CSP.conf, CSP.ini.template
data/dataset.sha256       # 17 checksums of the pinned CSVs
scripts/bootstrap.sh, fetch_dataset.sh, check_demo.sh, deploy_demo.sh, workbench_up.sh, run_eval.sh
src/BasketRisk/Setup/Dataset.cls, Install.cls, DemoUser.cls
build/                    # gitignored: downloaded CSVs, remapped CSVs, rendered CSP.ini
docs/                     # detailed rules moved out of README
```

### Pattern 1: Own compose project
**What:** root `compose.yaml` with `name: basket-risk-board`, no `container_name`, named volume for `ISC_DATA_DIRECTORY`, a one-shot service that runs `chown 51773:51773` on the volume before `sco` starts (no host sudo), webgateway config rendered into `build/` from a template.
**Why:** the template compose has `container_name: webgateway` and project name `sco-ce-setup`; a clean clone using it would recreate the author's containers. The gateway may write to `CSP.ini`, so do not bind-mount a tracked file. [ASSUMED for the write-back; the template has a `webgateway/durable/` directory created at first start]
**Needs:** every script must take the container name from `SCO_CONTAINER`. `iris.sh`, `compile.sh`, `setup_zones.sh`, `setup_briefing.sh`, `run_tests.sh` already do; `scripts/weather_up.sh` line 13 hardcodes `CONTAINER=sco-ce-setup-sco-1` and lines 19-22 hardcode `sco-ce-setup/docker-compose.yml` [VERIFIED: scripts/weather_up.sh:13-22]. The new default container name changes, so pick the default once (project-derived name such as `basket-risk-board-sco-1`, or resolve with `docker compose ps -q sco`) and keep the author's current environment usable through `SCO_CONTAINER`.
**Ports:** the optional Workbench container reaches SCO through `host.docker.internal` on 52773 and 1972 (`sco-workbench/.env.example`), so binding both to 127.0.0.1 would break the Workbench step. Keep the template's binding locally, make the host ports variables, and never publish them in the demo overlay.
**3 commands:** `git clone ... && cd ...`, `docker compose up -d --wait`, `bash scripts/bootstrap.sh`.
**Template `setup.sh`:** it stays unedited but would start a conflicting stack. The README must not point to it. The optional Workbench step should clone `sco-workbench` at commit `552b3cc1b62d53aa243974c37907c635479b2d9f` and start only the Workbench.
**License of vendored config:** `sco-community-setup-example` is MIT (Copyright InterSystems Developer Community), so copying `CSP.conf`/`CSP.ini` with attribution is allowed.

### Pattern 2: Dataset fetch and load
1. Download the tarball for the pinned commit into `build/`, extract `dataset/`, verify with a committed `sha256sum -c` manifest of the CSVs (not of the tarball; GitHub archive bytes are not guaranteed stable [ASSUMED]).
2. `python3 -I scripts/remap_dataset.py <downloaded dataset> build/sco-data`.
3. `docker cp` into the container and run a new `BasketRisk.Setup.Dataset` classmethod: for each table, `LOAD DATA FROM FILE` in the proven order, then compare `COUNT(*)` with the CSV row count.

Proven order and counts [VERIFIED: `%SQL_Diag.Result`, all "Complete"]: Carrier 3, Location 17, Customer 10, Product 24, BOM 39, DemandPlan 38, InventoryThreshold 24, ProductInventory 120, SalesOrder 3620, SalesOrderLine 7161, SalesShipment 4204, SalesShipmentLine 6625, Supplier 6, PurchaseOrder 1510, PurchaseOrderLine 2974, SupplyShipment 1777, SupplyShipmentLine 2786.

Statement form that worked:
```sql
LOAD DATA FROM FILE '<path>' INTO SC_DATA."CARRIER" ("UID","NAME","TYPE","STATUS")
VALUES ("UID","NAME","TYPE","STATUS") USING {"from":{"file":{"header":"1"}}}
```
Every remapped file's first header is `ID`; the column is `uid`, so the loader (or the staged copy) must rename it. The remap drops `products.ImageUrl` and the order `Type` column and converts BOM `isAlternate` YES/NO to 1/0 [VERIFIED: scripts/remap_dataset.py:25-32, 56-61, 93-95: `"Type": None,  # SC_Data.SalesOrder has no order type column`, `"ImageUrl": None,`, `("BOM", "isAlternate"): {"YES": "1", "NO": "0", "": ""},`].
**Rules:** idempotent (table already at expected count: skip; partial count: fail loudly, never append); `LOAD DATA` can report Complete with rejected rows, so the count check is the success test. The `data-integration` skill builds continuous interop pipelines and is not needed for a one-time sample load.
**Removing the CSVs:** `scripts/test_weather_data.py` line 22 reads `ROOT / "dataset" / "locations.csv"` (grep); point it at the downloaded copy or give it a small committed expectation. `scripts/record_weather.py` takes the path as an argument. The CSVs remain in git history (open question 9).

### Pattern 3: Bootstrap order and finishing condition
- Fresh durable only: wait healthy, then wait until `iris session` answers; the image healthcheck only checks that the instance is running.
- Unexpire passwords before any HTTP check.
- Ensure the production `SC.Core.BP.SCDefaultProduction` is **running**. `BasketRisk.Setup.Production.Apply()` returns OK and does nothing when it is not [VERIFIED: src/BasketRisk/Setup/Production.cls:137-146: `if '..IsRunning() quit $$$OK`]. The current instance has `^Ens.AutoStart` set; whether a fresh image does is unknown (Wave 0).
- Data load before `setup_zones` (lot links need lots) and before the cube build (`setup_briefing.sh` requires cube and view counts above 0).
- Set the replay pace **before** enabling the hosts, in one save. Defaults are [VERIFIED: src/BasketRisk/Setup/Production.cls:37]: `Today 2026-12-11`, `ReplayUntil 2026-11-26T17:00`, `LivePollSeconds 3600`, `Adapter CallInterval 30`.
- **Do not restore `CallInterval` to 30 afterwards.** Changing any Service setting restarts the Service, which restarts the replay [VERIFIED: src/BasketRisk/Setup/Production.cls:165-167: "Changing a Service setting restarts that Service, which restarts the replay"]. A container or server restart does the same [VERIFIED: src/BasketRisk/Humidity/Service.cls:131: `set ..Cursor=0,..NeedsReset=1,...`]. The replay is 162 hours: about 81 min at 30 s, about 5 to 6 min at 2 s, about 3 min at 1 s. Recommendation: install with `CallInterval` 2 (the value the author already runs) and leave it; `Defaults()` stays 30. This is within discretion but state it in the README.
- Finish only when `BasketRisk_Humidity.BoardState` for the Service shows complete and `lastHour=2026-11-26T17:00` (or `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait`). `--wait` assumes an interval of 1 per the README, so check its timeout at 2.
- Print step markers and elapsed time; rerunning must be safe.

### Pattern 4: IPM
**Getting it:** download the pinned installer on the host, check sha256, `docker cp`, then in `SC`: `do $system.OBJ.Load("/tmp/zpm-0.10.7.xml","ck")`. This avoids configuring TLS inside IRIS. IPM 0.9+ installs per namespace, and no registry is needed to `load` a local directory without dependencies [CITED: github.com/intersystems/ipm]. The image has stubs from IPM use at build time (a `ZLANG` routine, an `ipm` wrapper) but no `%IPM` classes in SC; test that the stubs do not disturb the install.

**Manifest facts** (IPM wiki and v0.10.7 source):
- `<SourcesRoot>src</SourcesRoot>` works with the current layout: the processor tries `src/cls/` and falls back to `src/` when `Directory` is not set [VERIFIED: IPM v0.10.7 `ResourceProcessor/Default/Document.cls` lines 72-127].
- `<Invoke>` default phase is `Configure`, which `Activate` runs, so `zpm load` executes it [CITED: IPM wiki 00.-Concepts, phase table]. A method returning `%Status` has its status checked [VERIFIED: IPM v0.10.7 `Storage/InvokeReference.cls` `doInvoke`].
- `<FileCopy>` runs at the start of `Activate`, before those invokes [CITED: IPM wiki 03]. Files must be listed to be included in a published package [ASSUMED].
- Do **not** use `<WebApplication>`: it modifies an existing application (`Security.Applications.Modify`), while our setup classes deliberately refuse to rewrite.
- Listing `BasketRisk.PKG` would ship `Test` and `TestSupport`. List sub-packages.
- `BasketRiskFront` must **not** be a `Resource`. `InstallFront(source)` maps the package and then compiles [VERIFIED: src/BasketRisk/Setup/Briefing.cls:113-128: "a class compiled before the mapping would be stored in the SC database, where no request can load it before its login"].

Sketch [syntax CITED from the wiki; not run]:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<Export generator="Cache" version="25">
  <Document name="basket-risk-board.ZPM">
    <Module>
      <Name>basket-risk-board</Name>
      <Version>1.0.0</Version>
      <Packaging>module</Packaging>
      <SystemRequirements Version=">=2026.1" Interoperability="enabled"/>
      <SourcesRoot>src</SourcesRoot>
      <Resource Name="BasketRisk.API.PKG"/>
      <Resource Name="BasketRisk.Briefing.PKG"/>
      <Resource Name="BasketRisk.Humidity.PKG"/>
      <Resource Name="BasketRisk.Issue.PKG"/>
      <Resource Name="BasketRisk.Lot.PKG"/>
      <Resource Name="BasketRisk.Setup.PKG"/>
      <FileCopy Name="web/index.html" Target="${dataDir}basketrisk-module/index.html"/>
      <FileCopy Name="src/BasketRiskFront/Briefing.cls" Target="${dataDir}basketrisk-module/Briefing.cls"/>
      <Invoke Class="BasketRisk.Setup.Install" Method="App" CheckStatus="true">
        <Arg>${dataDir}basketrisk-module/</Arg>
      </Invoke>
    </Module>
  </Document>
</Export>
```
**Two stages.** `Install.App(dir)` (needs no data): data model objects, role, front class, both web apps, page, production hosts added disabled, KPI definition. `Install.AfterData()`: zone data and lot links, cube build, BI views. Enabling the hosts stays a separate explicit call, per `manage-production`. The existing `Briefing.Install()` bundles KPI and cube build [VERIFIED: src/BasketRisk/Setup/Briefing.cls:359-380], so call its steps individually. Defaults that point to `/tmp` (`InstallFront`, `InstallPage` sources; `ZoneData` `Parameter DATADIR = "/tmp/basketrisk-data/";` [VERIFIED: src/BasketRisk/Setup/ZoneData.cls:10]) either get an argument or the script keeps staging there. Web apps hardcode `NameSpace="SC"` [VERIFIED: src/BasketRisk/Setup/WebApp.cls:17], so the README says install into `SC`.

**Use it in the bootstrap** so every clean-clone run tests PKG-06. **Verify** with `zpm "list"` (module and version) plus the `@@...-OK` markers and the HTTP checks.

**Risk:** IPM wraps the whole load in a transaction by default [CITED: IPM wiki 00.-Concepts, `-DNoTransaction=1`]; our invokes change `%SYS` security items, compile data model classes and save the production. Spike early; the fallback flag `-DNoTransaction=1` leaves a failed install partially applied, so every setup step must stay rerunnable.

### Pattern 5: Demo mode and online demo
**Proxy (allow-list, deny by default):**
```
# Source: caddyserver.com/docs/caddyfile/matchers (matcher syntax); not run
{$DEMO_ADDRESS} {
    redir / /basketrisk/index.html
    @app {
        method GET HEAD
        path /basketrisk/* /api/SC/basketrisk/v1/*
    }
    handle @app {
        reverse_proxy webgateway:80
    }
    handle {
        respond 404
    }
}
```
Matching is exact unless `*` is used and is case-insensitive; paths are normalized before matching [CITED: same page]. Persist `/data` (certificates). Locally use a `localhost` address (Caddy's own CA, browser warning expected) or plain HTTP on 127.0.0.1; test with the Let's Encrypt staging CA first on the server to avoid rate limits [CITED: caddyserver.com/docs/automatic-https]. DNS must point to the server and 80/443 be reachable before first start [CITED: same].

**Why the allow-list is mandatory** [VERIFIED: `Security.Applications.Get` on the running instance]: `/csp/sys` allows unauthenticated access, `/api/monitor` is unauthenticated with a `%DB_IRISSYS` role, `/api/atelier`, `/api/mgmnt`, `/api/SC/scdata|scbi|scmodel/v1` exist, and the template `CSP.ini` has `System_Manager=*.*.*.*` (gateway management page).

**Ports:** publish only 80/443. Docker published ports bypass ufw ("Packets are routed before the firewall rules can be applied") [CITED: docs.docker.com/engine/network/packet-filtering-firewalls/], so the demo overlay must contain no `ports` for sco or webgateway.

**Passwords:** `iris-main --password-file` changes the password of all enabled accounts with a role and then `CSPSystem` [VERIFIED: `/usr/irissys/dev/Container/changePassword.sh` in the image; CITED: docs.intersystems.com KEY=ADOCK]. A writable file is deleted and a `.done` sentinel created; a read-only file is reapplied at every start. Consequences: generate the password on the server (never in git), render the same value into the gateway's `CSP.ini`, keep the unexpire step (the doc says a first login may still require a change), and use it for demo only; the local install keeps the documented `superuser`/`SYS`.

**Read-only user** (never tested with a non-`%All` user):
- Both web apps allow password only (`AutheEnabled=32`) and add roles conditionally. Briefing [VERIFIED: src/BasketRisk/Setup/Briefing.cls:22-29]: `ROLENAME = "BasketRiskBriefingRead"`, `RESOURCE = "%DB_SC:R"`, `MATCHROLES = ":BasketRiskBriefingRead,SC_SC_API_RO:SC_SC_Dictionary_Select,SC_SC_API_Analytics:SC_SC_KPI_Select"`. Lot API [VERIFIED: src/BasketRisk/Setup/WebApp.cls:21]: `"SC_SC_API_RO:SC_SC_Dictionary_Select"`.
- Start the spike with `SC_SC_API_RO` + `SC_SC_KPI_Select`. Avoid `SC_SC_API_Analytics`: it includes `%DB_SC:RW` [VERIFIED: role query on the instance], so it is not read-only.
- The data request reads `SC_Data` BOM, BasketRiskLotZone, BasketRiskSensorReading, BasketRiskZone, Customer, Issue, Product, ProductInventory, SalesOrder, SalesOrderLine, Supplier, SupplyShipment, SupplyShipmentLine, plus the board state, the production config and the KPI API. The KPI engine may need more privileges. Do not fix a failure by granting `%All` or write access without the author.
- Create it with a rerunnable classmethod, `PasswordNeverExpires=1`.
- Lockout: the instance has `InvalidLoginLimit` 5 [VERIFIED: security settings query]; with published credentials any visitor can disable the demo user (open question 4).

**License:** 8 units, Community, concurrent user, expires 2027-09-15 [VERIFIED: license query on the instance]. IRIS counts inbound REST requests [CITED: intersystems.com advisory on license enforcement for REST and SOAP]; a sessionless REST call holds a unit about 10 s [CITED: InterSystems docs and community, via search, LOW]. How one shared demo user behind a proxy is counted is [ASSUMED] unknown: load-test locally with parallel requests from several clients and read license usage before publishing.

**Server and sizing:** KVM 2 is 2 vCPU, 8 GB, 100 GB NVMe [CITED: hostinger.com/vps-hosting; confirm on the server, D-06]. Idle `docker stats` here: sco 867 MiB, webgateway 128 MiB, weather-mock 11 MiB; images about 6.4 GB; durable 835 MB. Peak during load and replay is unmeasured: capture it in the first clean install.

**Deploy script (`scripts/deploy_demo.sh`)**, run only after approval each time (D-11): check OS, docker and compose, RAM, disk, free 80/443; send a committed ref with `git archive | ssh` (works while the repo is private, no GitHub credential on the server); generate secrets once; `compose up`; run the same `bootstrap.sh` on the server (it needs bash, python3, curl, flock there); create the demo user; run `check_demo.sh` from the author's machine. Rerun must update code without regenerating passwords. Installing Docker on the server, if missing, is a separate approved step.

### Pattern 6: Humidity evaluation through the production
**Rule as implemented** [VERIFIED: src/BasketRisk/Humidity/Rule.cls:25, 45-59]: `GRACE = "keep"`; `rh>=alertTh` / `rh>=critTh` (equality counts); `hc>=hours` critical, else `ha>=hours` alert, else close when `level'=""` and `hb>=hoursToClose`, else keep. Process settings [VERIFIED: src/BasketRisk/Humidity/Process.cls:44-53]: `AlertThreshold 50`, `CriticalThreshold 60`, `ConsecutiveHours 2`, `HoursToClose 2`. Issue values [VERIFIED: src/BasketRisk/Issue/Operation.cls:38-49]: `UIDPREFIX = "BasketRisk-humidity-"`, `SOURCE = "BasketRisk-humidity"`, severity/urgency alert 2/2, critical 3/3.

**Controlled inputs.** DOCK [VERIFIED: data/zones.csv:2]: `DOCK,Dock,14,5,0.8,1,,`. Inside IRIS embedded Python, outside dew point `3.419842062572079` gives exactly 50 and `6.694246219560152` exactly 60 for DOCK [VERIFIED: pure `Risk.Rh` calls this session, also after `$double`]. Existing tests use dew 3 (48.83), 6 (57.74), 7 (61.02). The chosen numbers go into the committed key for author approval.

**Message** [VERIFIED: src/BasketRisk/Humidity/Sample.cls:8-23]: `Hour`, `TempOut`, `DewPointOut`, `Reset`, `AsOf`, `Mode` (`,replay,live`).

**Recommended method:** temporary production items, real classes underneath.
- `Eval.Process` extends `BasketRisk.Humidity.Process`: override `ClassMethod ZoneInputs` (DOCK constants under a test state key), `ResetState` (delete only that row) and map the request zone to `DOCK`. `BasketRisk.TestSupport.RetryProcessProbe` is the precedent [VERIFIED: src/BasketRisk/TestSupport/RetryProcessProbe.cls:24-41]. The real `ResetState` is `%DeleteExtent` of all zone state [VERIFIED: src/BasketRisk/Humidity/Process.cls:239-242], so never feed the demo Process.
- `Eval.Operation` extends `BasketRisk.Issue.Operation`: `UIDPREFIX` such as `BasketRisk-test-eval-` and its own `SOURCE`. The prefix must start `BasketRisk-`, end with `-`, length at least 12. `reset` deletes only issues with that prefix [VERIFIED: src/BasketRisk/Issue/Operation.cls:440-464], which gives per-scenario start and final cleanup.
- An adapterless driver service sends one `Sample` per hour (`Ens.Director.CreateBusinessService`, then `ProcessInput`) [ASSUMED API usage; spike].
- Each scenario starts with `Reset=1`. After each hour, independent SQL on `SC_Data.Issue` (uid, status, severity, urgency, creation time) from the host. "Same issue" = same uid and same creation time.
- Key `data/humidity-scenarios.json` committed in its own commit before the runner is first executed (existing pattern).

**Side effects to handle:** the briefing open-issues card counts every non-closed `SC_Data.Issue`, so eval issues show while a run is active; `Production.Report()` lists `BasketRisk.Issue.Request` messages since the last reset whatever the target, so `check_humidity.sh` can fail after an eval run until it filters by target or the replay restarts. Adding and removing items changes a running production: author approval; never run it on the public demo. Run the eval on a local instance, then run `check_humidity` and `check_briefing` to prove the board is unchanged.

### Pattern 7: README and publication
- Order: tagline, TL;DR, "For judges: two minutes" (demo URL and read-only credentials), install, demo script, evaluation results, criteria to evidence table (Complexity, Clarity of Instructions, Developer Experience, Applicability, Usability), Bonus Table, synthetic data and Open-Meteo non-commercial notes, platform requirements and host prerequisites, known limitations (D-20), links into `docs/`.
- Contest rules [CITED: community.intersystems.com/post/intersystems-programming-contest-holiday-rush-supply-chain]: fully functional, open source, mandatory image, English README with step by step, TL;DR at the top of every README and consistent, video or description, Bonus Table, judges run a clean clone in a fresh container, highlight sudo and platform needs, dataset download pinned, keep CSVs out, deadline Dec 20 11:59 PM ET, publish on Open Exchange and then apply.
- Open Exchange / IPM [CITED: docs.openexchange.intersystems.com/apps/ipm]: public repo, `module.xml` in the root with semantic version, test with `zpm "load"`, tick "Publish in Package manager" to publish to the community registry. Approval takes review time, so the repo must be public well before 12-18.
- Existing README is about 40 KB; move rules to `docs/` and keep links from `check_*` descriptions accurate.

### Anti-Patterns to Avoid
- Proxy block-list ("deny `/csp/sys`"): new or unnoticed paths stay open.
- Calling the clean-clone test done on the author's durable directory or old `/tmp` files.
- Copying host CSVs into `dataset/` or committing downloaded or rendered files.
- Recompiling the production class, or enabling hosts silently inside IPM install.
- Restoring Service settings after the replay finished.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| TLS certificates and renewal | certbot scripts | Caddy automatic HTTPS | Issuance, renewal, redirect built in |
| CSV import | Row-by-row parser/inserter | `LOAD DATA FROM FILE` + count check | What SCO's own sample loader does |
| First-start passwords | Own password loop | `iris-main --password-file` | Also handles `CSPSystem` |
| Package install lifecycle | Custom installer XML | IPM `module.xml` calling existing setup classes | Bonus requirement; verifiable |
| Humidity logic for eval | A second rule implementation | Real Process/Operation via subclass seams | D-14 requires the production path |
| Install verification | New checkers | `check_humidity.sh`, `check_lots.sh`, `check_briefing.sh`, `run_tests.sh` | Already compare with committed keys and SQL |

## Common Pitfalls

1. **Clean clone destroys the author's environment.** Same compose project or container name recreates it, and the scripts default to `sco-ce-setup-sco-1`, so a check in the clone could silently test the old instance. Use a distinct project, pass `SCO_CONTAINER` everywhere, print which container each step targets.
2. **Production not running on a fresh instance.** Setup succeeds, board stays empty. Check and start explicitly.
3. **`LOAD DATA` "Complete" with rejected rows.** Count every table. Rejected rows also make the load very slow.
4. **Replay restarts** on Service setting change, container restart or server reboot; the demo is incomplete for the replay duration. At 30 s that is over an hour.
5. **`BasketRiskFront` compiled before the mapping** (by `LoadDir` of all `src/`, or as an IPM resource): anonymous requests then get no login challenge. `compile.sh` excludes it today. It lives in the system database `IRISLOCALDATA`, which a container recreation with durable data keeps; verify on the fresh install.
6. **Non-`%All` user fails only on `/data`.** The checks run as `superuser` by default (`BASKETRISK_API_USER`/`PASSWORD`); the demo check must run as the demo user.
7. **Gateway password drift.** `--password-file` changes `CSPSystem`; a `CSP.ini` with the old password makes every request fail.
8. **License exhaustion** shows as intermittent errors only under several visitors.
9. **Healthy is not ready.** The image healthcheck passes before any setup; first start also needs time before `iris session` and web requests work.
10. **Stale health of the superserver:** once, a healthy SCO container was not listening on 1972 after a restart; `docker restart -t 120` fixed it (project memory). Add a port probe to the bootstrap and the deploy check.
11. **Path tricks against the proxy:** test `..`, `%2e%2e`, `%2F`, double slashes and `;` on the live proxy, not just the happy paths.
12. **Community Edition license expiry and image pull size** on the server: 6 GB of images, allow time in the first deploy.

## Code Examples

### Pinned download with verification
```bash
SHA=90f15b90705043aab2cd79092db925acc3604a62
curl -fsSL -o build/dataset.tar.gz "https://codeload.github.com/isc-chlangle/sc-developer-contest-setup/tar.gz/$SHA"
tar -xzf build/dataset.tar.gz -C build/download --strip-components=1 "sc-developer-contest-setup-$SHA/dataset"
(cd build/download/dataset && sha256sum -c ../../../data/dataset.sha256)
```
(Download and archive layout verified this session; the manifest file is new.)

### Fresh instance password gotcha
```
; namespace %SYS (CLAUDE.md)
do ##class(Security.Users).UnExpireUserPasswords("*")
```

### Replay pace before enabling
```
; one save, one restart [signature VERIFIED: src/BasketRisk/Setup/Production.cls:177]
do ##class(BasketRisk.Setup.Production).SetSettings("BasketRisk.Humidity.Service",$lb($lb("Adapter","CallInterval","2")))
do ##class(BasketRisk.Setup.Production).Enable(1)
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `<CSPApplication>` in module.xml | `<WebApplication>` (not needed here) | IPM 0.9.0 | Do not copy old manifests |
| One IPM for the instance | Per-namespace IPM, community registry not enabled by default | IPM 0.9 | Install into `SC` |
| REST not counted for licensing | REST counted | IRIS 2022.3 | Matters for the public demo |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Fresh image: `SC_Data` empty, `LOAD DATA` works without extra Java setup, production running | Patterns 2, 3 | Bootstrap needs extra steps |
| A2 | Our setup methods work inside IPM's load | Pattern 4 | Need `-DNoTransaction=1` or move steps out |
| A3 | IPM install works despite the image's leftover IPM stubs | Pattern 4 | PKG-06 delayed |
| A4 | Read roles are enough for the demo user | Pattern 5 | New role design, author decision |
| A5 | License counting for a shared user behind a proxy is acceptable | Pattern 5 | Demo errors during judging |
| A6 | `Ens.Director.CreateBusinessService` driver works for temporary eval items | Pattern 6 | Use another message injection |
| A7 | Server is Linux x86-64, ports 80/443 open, Docker installable | Pattern 5 | Extra manual work for the author |
| A8 | Gateway may rewrite a mounted `CSP.ini` | Pattern 1 | Only affects where it is rendered |
| A9 | Named volume plus chown replaces the `external/` bind mount for durable data | Pattern 1 | Fall back to bind mount with sudo |
| A10 | Community Edition license terms permit a public contest demo | Pattern 5 | Author should confirm |
| A11 | Files must be listed in module.xml to ship in a published package | Pattern 4 | Registry install misses files |

## Open Questions (RESOLVED)

1. **"`docker compose up` in at most 3 commands".** Recommendation: clone, `docker compose up -d --wait`, `bash scripts/bootstrap.sh`. Confirm this reading satisfies PKG-01.
   RESOLVED by D-22: the three commands are `git clone`, `docker compose up -d --wait`, `bash scripts/bootstrap.sh`.
2. **Replay pace left at 2 s** after install and on the demo. Recommended; confirm.
   RESOLVED by D-23: the replay stays at 2 s per simulated hour after install and on the demo; `CallInterval` is not restored.
3. **Eval method** (temporary items on a running local production, versus a disposable instance) and the exact input values for "just below 50", "50 or more", "high again". Author approves the key.
   RESOLVED by D-24 and D-30: temporary production items on real classes with their own issue prefix, run on the production of the disposable development instance, cleaned up, never on the public demo. The exact input values are approved by the author at the 06-03 Task 2 checkpoint, before the key is committed.
4. **Demo user:** name, published password, and the 5-wrong-passwords lockout. Options: raise or disable `InvalidLoginLimit` on the demo server only (security setting, author decision), or a scheduled re-enable.
   RESOLVED by D-26 for the lockout: the reverse proxy checks the published password and forwards an internal one, so wrong passwords never reach IRIS; `InvalidLoginLimit` is not changed. The user name and published password are chosen by the author at the 06-07 Task 2 checkpoint.
5. **Proxy methods and extras:** GET/HEAD only is derived from D-08; should `docs/openapi.json` be public too? Not recommended without a request.
   RESOLVED by D-08: the public surface is the briefing and the API only, read-only (GET and HEAD under the two prefixes in 06-07); `docs/openapi.json` is not served, as there is no request for it.
6. **IPM:** publish to the community registry (checkbox) or only ship `module.xml`? Should install leave hosts disabled with a README step to enable (recommended, follows `manage-production`)?
   RESOLVED by D-27: published to the community registry through Open Exchange (the author ticks the box); an IPM install leaves the production hosts disabled with a documented step to enable them, and the bootstrap enables them after the data load.
7. **Bonus Table:** state of BON-01 and BON-02.
   RESOLVED by plan checkpoint: the author gives the status of BON-01 and BON-02 at the 06-13 Task 2 checkpoint; a row without a status is shown as not claimed.
8. **Server facts:** actual specs, OS, existing services on 80/443, DNS record; confirm before the first deploy.
   RESOLVED by plan checkpoint: the author creates the DNS record and gives the SSH target at the 06-12 Task 2 checkpoint, and the approved preflight (06-10 tool, 06-12 run) reads OS, Docker, Compose, memory, disk and listeners on 80 and 443 before any deploy.
9. **Going public:** `.planning/` is tracked and the CSVs stay in git history. Is either a problem? Do not rewrite history without an explicit decision. Scan for secrets and personal data before publishing.
   RESOLVED by D-28: git history is not rewritten (`.planning/` and past CSVs become public); a scan for secrets and personal data runs before publishing (06-14).
10. **Template `setup.sh`** stays in the repo (unedited) or is removed to avoid judges running it?
   RESOLVED by D-29: `setup.sh` stays unedited; the README points judges to `bootstrap.sh` and mentions `setup.sh` only for the optional Workbench.
11. **Parallel disposable instance for development:** may a second project on other ports run next to the current one (about 6.4 GiB available) to iterate without stopping it? D-05 still governs the official clean-clone test.
   RESOLVED by D-25, D-31 and D-32: a second disposable instance on other ports may run next to the author's stack; at most one at a time (the development instance is stopped before the local demo instance starts); spikes and tests on disposable instances need no per-run approval, while D-05 still governs each clean-clone run.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Docker / Compose | all | yes | 29.9.3 / v5.7.1 | none |
| git, curl, tar, sha256sum, openssl, flock | scripts | yes | git 2.53.0 | none |
| python3 | remap, generator, checks | yes | 3.14.4 | none |
| ssh, scp | deploy | yes | not used in research | none |
| RAM / disk | second instance | 9.7 GiB total, 6.4 available / 927 GB free | | stop current containers |
| Browser for UI acceptance | D-18 checks | no chromium on host | | author checkpoint or browser tool |
| IPM in image | PKG-06 | **no** | | download pinned installer |
| pm.community.intersystems.com, github.com from container | optional | yes (HTTP 200) | | host download + `docker cp` |
| VPS, DNS | DEMO-02 | not probed (D-11) | | DEMO-02 never blocks |

**Blocking without fallback:** none locally.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | IRIS `%UnitTest` (`src/BasketRisk/Test`), Python `unittest` (`scripts/test_*.py`), shell checkers with answer keys |
| Config file | none; runners are `scripts/run_tests.sh` and `unittest discover` |
| Quick run command | `python3 -I -m unittest discover -s scripts -p 'test_*.py'` |
| Full suite command | the quick command, then `bash scripts/run_tests.sh`, `check_humidity.sh`, `check_lots.sh`, `check_briefing.sh` |

All IRIS commands need `SCO_CONTAINER` when the instance is not `sco-ce-setup-sco-1`.

### Phase Requirements to Test Map
| Req ID | Behavior | Test Type | Automated Command | Exists? |
|--------|----------|-----------|-------------------|---------|
| PKG-01 | Clean clone to complete board; 17 table counts; rerun is safe | end to end | `bash scripts/bootstrap.sh` ending in a `BOOTSTRAP-OK` marker | Wave 0 |
| PKG-01 | Checksum manifest rejects a changed CSV; loader refuses partial table | unit | `unittest` + `run_tests.sh DatasetTest` | Wave 0 |
| PKG-06 | Module installs on a fresh instance; `BasketRiskFront` in the right database; anonymous 401 with challenge | smoke | `scripts/check_ipm.sh` | Wave 0 |
| DEMO-01 | Allowed paths 401 anonymous / 200 demo user; all others 404; POST/PUT/DELETE refused; traversal probes; demo user cannot write via SQL or REST; `SYS` password fails | integration | `scripts/check_demo.sh --base <url>` | Wave 0 |
| DEMO-01 | Existing figures read as the demo user | integration | `check_lots.sh --base ...`, `check_briefing.sh --base ...` with `BASKETRISK_API_USER` | exists (may need adapting; `check_briefing` also calls endpoints the proxy blocks, so run it against the internal URL) |
| DEMO-02 | Same, from outside; 1972 and 52773 closed; valid certificate | smoke (after approved deploy) | `scripts/check_demo.sh --base https://sco.azizcotrim.tech --external` | Wave 0 |
| EVAL-01 | 10 scenarios match the committed key; demo board unchanged | integration | `bash scripts/run_eval.sh`, then `check_humidity.sh` | Wave 0 |
| EVAL-03, PKG-02..04 | Required README sections and statements in order; TL;DR equals the Open Exchange text file; links resolve | static | `scripts/test_readme.py` | Wave 0 |
| PKG-05 | Published, submitted, video | manual | checklist (D-17) | manual only |
| D-18 | UI-SPEC AC-1..AC-22 | manual + unit | `scripts/test_preview_briefing.py`, `preview_briefing.py --state ok`, `setup_briefing.sh`, `check_briefing.sh` | exists; visual checks manual |

### Sampling Rate
- **Per task commit:** quick command (under 30 s); compile output read for class changes.
- **Per wave merge:** full suite on the development instance.
- **Phase gate:** one approved clean-clone run from scratch (D-05) plus `check_demo.sh`.
- No long waits: use the accelerated replay in every test.

### Wave 0 Gaps (superseded by D-32: spikes on disposable instances need no per-run approval; changes to the author's environment, clean-clone runs and VPS connections still do)
- [ ] Fresh-instance spike: A1, password-file and `CSP.ini`, named volume, peak `docker stats`
- [ ] IPM spike: A2, A3
- [ ] Read-only user spike: A4 against `/basketrisk/data` and the Lot API
- [ ] License spike: A5 with parallel clients
- [ ] Eval injection spike: A6
- [ ] New files: `data/dataset.sha256`, `data/humidity-scenarios.json` (before the runner), `check_ipm.sh`, `check_demo.sh`, `run_eval.sh`, `test_readme.py`

### Suggested slice order
Spikes -> bootstrap and compose (PKG-01) with IPM inside it (PKG-06) -> official clean-clone run -> demo mode local (DEMO-01) -> first deploy (DEMO-02, D-12) -> eval (EVAL-01) -> briefing polish before the 12-14 freeze and before any screenshot -> README (PKG-02..04, EVAL-03, D-19..D-21) -> final clean-clone run and redeploy -> publication checklist (PKG-05, 12-18).

## Security Domain

`security_enforcement` true, ASVS level 1, block on high.

### Applicable ASVS Categories
| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | yes | IRIS password auth; generated server passwords; no default; lockout decision |
| V3 Session Management | limited | Basic over HTTPS only; no app sessions added |
| V4 Access Control | yes | Read-only role + proxy allow-list, GET/HEAD only |
| V5 Input Validation | yes | Existing API validation and parameterized SQL; loader uses constant table names and paths |
| V6 Cryptography | yes | TLS by Caddy; never hand-rolled |
| V14 Configuration | yes | No published internal ports; secrets outside git; pinned and checksummed downloads |

### Known Threat Patterns
| Pattern | STRIDE | Mitigation |
|---------|--------|------------|
| Management Portal, Atelier, monitor or gateway manager reached from internet | Elevation / Information disclosure | Allow-list; `check_demo.sh` probes each |
| Default password on any account | Spoofing | `--password-file` before exposure; check that `SYS` fails |
| Published 1972 bypassing the host firewall | Elevation | No `ports` for sco in demo overlay; external port check |
| Public demo credentials used to write | Tampering | Role without write; GET only; negative tests |
| Demo user locked by wrong passwords | Denial of service | Open question 4 |
| License units exhausted | Denial of service | Load test; document the limit |
| Tampered download (dataset, IPM) | Tampering | Commit pin + sha256 |
| Secrets in repo or logs (`CSP.ini`, password file) | Information disclosure | Render into `build/`, gitignored; do not echo |

`05-SECURITY.md` accepted risks T-05-03, T-05-11, T-05-12 and T-05-44 are conditional on "Local development only. A public demo must not use the default password, must not expose 1972 and must use HTTPS." All three conditions need an automated check. Anonymous `OPTIONS` returns 200 today; the proxy's method filter removes it.

## Sources

### Primary
- Repository files read this session (cited inline with line ranges); read-only probes of the running containers and IRIS instance
- IPM source tag v0.10.7 and IPM wiki (github.com/intersystems/ipm)
- `changePassword.sh` inside the SCO image
- https://docs.intersystems.com/supplychain20261/csp/docbook/DocBook.UI.Page.cls?KEY=ADOCK
- https://github.com/intersystems/ipm
- https://caddyserver.com/docs/automatic-https and https://caddyserver.com/docs/caddyfile/matchers
- https://docs.docker.com/engine/network/packet-filtering-firewalls/ and https://docs.docker.com/reference/compose-file/merge/
- https://docs.openexchange.intersystems.com/apps/ipm
- https://community.intersystems.com/post/intersystems-programming-contest-holiday-rush-supply-chain

### Secondary / Tertiary
- https://www.intersystems.com/sg/product-alerts-advisories/advisory-license-enforcement-changes-rest-and-soap
- https://docs.intersystems.com/irislatest/csp/docbook/DocBook.UI.Page.cls?KEY=GSA_LICENSE (search summary only, LOW)
- https://www.hostinger.com/vps-hosting.md (search summary, LOW until confirmed on the server)
- https://hub.docker.com/_/caddy

## Metadata

**Confidence breakdown:**
- Dataset fetch and load: HIGH for source, order and counts; MEDIUM for a fresh instance
- IPM: HIGH that it is absent and for manifest mechanics; LOW-MEDIUM that the install works first time
- Compose and bootstrap: MEDIUM (design, not run)
- Demo security: HIGH on exposure facts; LOW on read-only role sufficiency and license behaviour
- Evaluation: HIGH on rule and inputs; MEDIUM on the injection mechanism

**Not done by design:** no remote server contacted, `sco.azizcotrim.tech` not probed, no container, IRIS data, setting, user or code changed, nothing installed.

**Research date:** 2026-12-07
**Valid until:** 2026-12-20
