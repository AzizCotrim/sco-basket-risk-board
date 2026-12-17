# Basket Radar

Which gift baskets and store orders are at risk this week, and why.

## TL;DR

Basket Radar helps Sam, the warehouse manager of CrunchCo Distribution, see which gift baskets and which store orders are at risk this week, and why, on InterSystems Supply Chain Orchestrator. It follows the bill of materials from three problems (warehouse humidity, expiring lots and late suppliers) to the baskets and the open orders they touch. A humidity production keeps one SCO issue per warehouse zone, a Lot API says which lot to use next and how many baskets can be packed today, and a one page briefing shows four KPIs and one row per basket. It installs from a clean clone with three commands and no API key, and runs on recorded 2025 weather replayed as 2026 with synthetic zone and sensor data.

## For judges: two minutes

**[Watch the demo video](https://youtu.be/PGkb_XK4Zw0)**.

The online demo at **https://sco.azizcotrim.tech/basketrisk/index.html** opens without a login and serves read requests only. Or run it from a clone, either installed ([Install](#install): three commands, about 7 minutes plus the first image download) or in [local demo mode](#local-demo-mode) (the same open, read-only demo on http://localhost:8080).

Once the board is complete:

1. Open the briefing: http://localhost:52773/basketrisk/index.html as `superuser` / `SYS`, or in local demo mode http://localhost:8080/basketrisk/index.html (no login).
2. Read **This week** and the four cards: which baskets cannot be packed today, and which humidity issues are open.
3. Open the **Peppermint Lovers Basket** row: the limiting component, the lots held by humidity and the store orders at risk.
4. Look at **Who to chase** for the supplier to call first.
5. Press **Play the week** at the top of the page to watch the zones go from normal to alert and critical, from Nov 21 to Nov 26 17:00, in about 30 seconds. It plays back the history the replay already recorded, not a live calculation. Only the zone timeline moves; the cards and the board keep showing the current state.

The [demo script](#demo-script) gives the figures to expect. Without installing anything, this is the first screen:

![Monday briefing: This week and the four KPI cards](docs/images/briefing-desktop.png)

## Install

Supported: Linux and WSL2. macOS and Windows without WSL are untested. The host needs git, Docker with Compose 2.24 or later, `python3`, `curl`, `tar`, `sha256sum` and `flock`. No API key is needed. Nothing below needs `sudo` when your user can run `docker`; the data lives in a named Docker volume, so no step changes the owner of a host folder. Ports 52773 and 1972 must be free (`BASKETRISK_WEB_PORT` and `BASKETRISK_SUPERSERVER_PORT` choose others; set them for both Docker Compose and the scripts).

```bash
git clone https://github.com/AzizCotrim/sco-basket-risk-board.git && cd sco-basket-risk-board
docker compose up -d --wait
bash scripts/bootstrap.sh
```

Measured on a clean clone on 2026-12-08 (6 CPUs, 9.7 GiB of memory): `docker compose up -d --wait` took 34 s and `bash scripts/bootstrap.sh` 407 s, about 7 minutes, of which about 5.5 are the replay. The images were already on that machine, so the first download is **not** included (they take about 6.3 GB on disk), and the clone was made from a local path, not from the GitHub address above.

`bootstrap.sh` does the rest and prints one `BOOTSTRAP-STEP` line per step:

- clears the expiry of the default passwords the SCO image ships with;
- downloads the CrunchCo CSVs from [sc-developer-contest-setup](https://github.com/isc-chlangle/sc-developer-contest-setup) at the pinned commit `90f15b9`, checks each file against [`data/dataset.sha256`](data/dataset.sha256) and loads them;
- installs IPM 0.10.7 and then the app through IPM. **This changes one setting of the mandatory image:** the routine mapping `%IPM.*` of namespace `SC` points to `IRISSYS`, which holds no IPM, and is redirected to `SC`; without that the IPM installer fails with `ERROR #5770`. IPM analytics is turned off right after the install (the installer itself runs with it on) and the installer also adds the `ipm` and `iriscli` shell scripts and Python wheels;
- generates the project's own synthetic sensor readings and loads the zones, readings and lot links;
- switches on the weather replay at 2 s per simulated hour (the interval is not restored);
- waits for a complete humidity board and checks it, the Lot API and the briefing against their answer keys, ending with `BOOTSTRAP-OK`.

Then open **http://localhost:52773/basketrisk/index.html** and sign in as `superuser` / `SYS`, the local development login. The install publishes ports 52773 and 1972 on all host interfaces with that default password, so keep it on a machine you trust.

A failed run can be repeated; `docker compose down -v` starts over and deletes the data. To run a check by hand, name the container of this install first, because the scripts otherwise target the contest template container:

```bash
export SCO_CONTAINER=basket-risk-board-sco-1
bash scripts/check_lots.sh
bash scripts/check_briefing.sh
```

### Optional: SCO Workbench

The app, its data load and its checks do not need the Workbench. To look at the issues in it:

```bash
bash scripts/workbench_up.sh
```

It clones the Workbench at commit `552b3cc` into `sco-workbench/`, creates its `.env` for this instance if there is none and starts it at http://localhost:3000. Only the `--check` mode of this script (preparation and pin checks) has been run for real; its build and start was exercised with a stand-in for `docker`. The template's `setup.sh` starts a second SCO on the same ports: it is only for a Workbench-only setup, not part of this install.

The DOCK humidity issue in the Workbench:

![DOCK humidity issue in the SCO Workbench](docs/images/workbench-dock-issue.png)

### Install with IPM

The IPM package `basket-risk-board` carries the app components only. It does not load data, it leaves the three production hosts disabled, and the steps after it come from a clone of this repository. The instance needs the SCO production `SC.Core.BP.SCDefaultProduction` running, and every script takes its container from `SCO_CONTAINER`:

```bash
export SCO_CONTAINER=<your sco container>
```

**a. Install the package.** It adds the classes, the front class, both web applications, the page, the KPI and the three production hosts, disabled. The package is published to the InterSystems community registry. IPM installed by `install_ipm.sh` has no repository configured, so set the default one first. In a terminal of namespace `SC`, after `install_ipm.sh`:

```
zpm "repo -reset-defaults"
zpm "install basket-risk-board"
```

The registry has version 1.0.1; this repository is at 1.0.2, with no change to the application code. To install from the clone instead:

```bash
bash scripts/install_ipm.sh
bash scripts/install_app.sh     # stages the module into the container and runs zpm "load"
```

On the mandatory image IPM does not install as it is: `install_ipm.sh` redirects the `%IPM.*` routine mapping of `SC` described above. Anyone installing IPM on this image without that change meets `ERROR #5770`. On 2026-12-16 the registry install of 1.0.1 was run on a new instance, followed by steps b to d by hand: `check_ipm.sh`, the board, the Lot API, the briefing and the API documentation checks passed.

**b. Verify the package.** It ends with `CHECK-IPM-OK` (add `--base http://localhost:<port>` for another web port):

```bash
bash scripts/check_ipm.sh
```

**c. What the package does not carry.** Download the dataset, stage it and load it:

```bash
bash scripts/fetch_dataset.sh
docker exec -u root "$SCO_CONTAINER" rm -rf /tmp/basketrisk-dataset
docker exec -u root "$SCO_CONTAINER" mkdir -p /tmp/basketrisk-dataset
docker cp build/sco-data/. "$SCO_CONTAINER:/tmp/basketrisk-dataset"
docker exec -u root "$SCO_CONTAINER" chmod -R a+rX /tmp/basketrisk-dataset
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Dataset).Load()'
```

The last line is `BasketRisk.Setup.Dataset.Load()`. The replay also needs the weather source: a service named `weather-mock` that the SCO container can reach, as defined in [`compose.yaml`](compose.yaml). Then generate the sensor readings, stage `data/` and run the data setup, once, while the zone tables are still empty:

```bash
python3 -I scripts/gen_sensor_readings.py
docker exec -u root "$SCO_CONTAINER" rm -rf /tmp/basketrisk-data
docker exec -u root "$SCO_CONTAINER" mkdir -p /tmp/basketrisk-data
docker cp data/. "$SCO_CONTAINER:/tmp/basketrisk-data"
docker exec -u root "$SCO_CONTAINER" chmod -R a+rX /tmp/basketrisk-data
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Install).AfterData()'
```

The data setup is `BasketRisk.Setup.Install.AfterData()`. Last, set `CallInterval` 2 on `BasketRisk.Humidity.Service` and enable the three hosts:

```bash
bash scripts/iris.sh \
  'set sc=##class(BasketRisk.Setup.Production).SetSettings("BasketRisk.Humidity.Service",$listbuild($listbuild("Adapter","CallInterval","2")))' \
  'if $system.Status.IsOK(sc) { set sc=##class(BasketRisk.Setup.Production).Enable(1) }' \
  'write !,$select($system.Status.IsOK(sc):"@@REPLAY-OK",1:"@@REPLAY-ERROR "_$system.Status.GetErrorText(sc)),!'
```

**d. Check the board, the Lot API and the briefing** (the first command waits for the replay):

```bash
bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900
bash scripts/check_lots.sh --base http://localhost:52773/api/SC/basketrisk/v1
bash scripts/check_briefing.sh --base http://localhost:52773/basketrisk
```

On an instance started from this repository's `compose.yaml`, which brings the `weather-mock` service that the script reads, `SCO_CONTAINER=<its sco container> bash scripts/bootstrap.sh` runs c and d exactly (an installed IPM 0.10.7 is left in place and the module is loaded again from the clone). An instance started any other way runs c and d by hand, as above. The commands of c and d were run by hand on 2026-12-14, on a new instance started from `compose.yaml`.

### Local demo mode

The same app in demo mode: replayed weather, no login for the visitor, and a proxy that forwards only read requests for the briefing and the Lot API under a read-only IRIS account. From the clone (the host also needs `openssl`):

```bash
bash scripts/demo_up.sh --local
```

Then open **http://localhost:8080/basketrisk/index.html**; no login is asked.

It starts a **separate demo instance**: Compose project `basket-risk-demo` with its own volumes, on http://localhost:8080 (`DEMO_HTTP_PORT` picks another port; the port is published on all host interfaces, so anyone who can reach it reads the demo). It needs memory of its own next to an installed instance: its four containers used about 0.8 GiB with the board built, under a small test load; the peak while it installs was not measured. The installed instance (project `basket-risk-board`) and its data are not changed. To remove the demo and its data:

```bash
docker compose -p basket-risk-demo -f compose.yaml -f compose.demo.yaml down -v
```

Demo mode also keeps the Analytics result cache of namespace `SC` (`^DeepSee.Cache.*`) in the temporary database `IRISTEMP`, so that the read-only account can compute the supplier KPI. A normal install has no such mapping.

The command was run on the author's machine; a first start on an empty demo volume with the final scripts has not been tested.

## Demo script

### Sam on a December Monday morning

The dataset's "today" is Friday 2026-12-11; the script is Sam's Monday routine run on that date. The
humidity board is the replay stopped at Nov 26 17:00, which the page prints under its title.

**Sam's question:** which baskets and which store orders are at risk this week, and why?

**What Sam checks**

1. Open the briefing. "This week" says five baskets cannot be packed today: Winter Wonderland Grand
   Basket, Office Party Sharing Tray, Peppermint Lovers Basket, Gingerbread House Kit Basket and Classic
   Holiday Cookie Basket. Three humidity issues are open: DOCK and RECEIVING critical, STORAGE alert.
2. Read the four cards: suppliers delivered on time 59.6% (994 of 1,667 shipments), the lowest being North
   Pole Confections at 55.6%; 22 overdue supplier POs and 48 promised late (9 are in both); 49.8% of units
   in stock expire within 21 days (61,189 units in 51 lots), plus 5,091 units already expired; 3 open
   issues.
3. Open the Peppermint Lovers Basket row: 0 packable today, limited by Candy Canes. 70 candy canes in 7
   lots are held by humidity (4 lots in STORAGE, 3 in DOCK); 35 baskets could be packed if those lots are
   cleared. 10 store orders of this basket are at risk, from 7 stores, the earliest requested Dec 10.
4. In the same row, a PO of 440 candy canes from Cocoa Ridge Chocolatiers was committed for Dec 9 and has
   not arrived. "Who to chase" puts that supplier first, with 8 overdue POs.

**Sam's decision:** send someone to inspect the 7 held candy cane lots (35 baskets if they are good), and
call Cocoa Ridge Chocolatiers about the overdue candy canes before promising the stores a date.

**Optional, for a judge with a terminal**

```bash
curl -s -u superuser:SYS http://localhost:52773/api/SC/basketrisk/v1/baskets/PROD002/packable
```

Its `summary` reads: `PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are
cleared`.

The Lot API also has interactive documentation at http://localhost:52773/api/SC/basketrisk/v1/docs (same login). Sam does not open it; it is for whoever connects a scanner or a warehouse system to the Lot API and wants to try both calls in a browser.

## Evaluation results

**Humidity rule: 10 of 10 scenarios and 37 of 37 hours as expected.** Ten synthetic scenarios, each with its expected result committed before the code that runs them existed, go hour by hour through the production down to an SCO issue and are checked by SQL. Recorded run of 2026-12-08, code `09caae1`, on a fresh disposable install on the author's machine, last line `RUN-EVAL-OK scenarios=10 hours=37`. The scenarios, the method and what they do not cover are in [docs/evaluation.md](docs/evaluation.md). To repeat it on your install:

```bash
SCO_CONTAINER=basket-risk-board-sco-1 bash scripts/run_eval.sh
```

**Lot API: 13 of 13 cases as expected.** The answer key [`data/lot-expected.json`](data/lot-expected.json) holds the next lot and the packable baskets, unknown ids and a missing parameter included. A Python script ([`scripts/lot_oracle.py`](scripts/lot_oracle.py)) computes it from a dump of the tables, not through the app's classes. [`scripts/check_lots.sh`](scripts/check_lots.sh) first checks that a fresh dump still gives the key, then compares the service classes, REST and independent SQL with it, and that a request without a valid login answers 401. On the clean clone of 2026-12-08 (commit `afe55e1`) it ended in `CHECK-LOTS-OK cases=13`, and it passed again on the fresh install of `09caae1`.

The same clean clone also passed the replay check (`CHECK-HUMIDITY-OK`, 19 transitions, 3 issues) and the briefing check (`CHECK-BRIEFING-OK`).

## Criteria and evidence

| Criterion | Evidence |
|---|---|
| Complexity | An interoperability production, [Service](src/BasketRisk/Humidity/Service.cls) to [Process](src/BasketRisk/Humidity/Process.cls) to [Operation](src/BasketRisk/Issue/Operation.cls), with the zone index in [Embedded Python](src/BasketRisk/Humidity/Risk.cls); SCO issues, [custom data model objects](src/BasketRisk/Setup/DataModel.cls), a Business KPI and two REST applications ([openapi.json](docs/openapi.json)) |
| Clarity of Instructions | Three commands in [Install](#install), the rules in [docs/guide.md](docs/guide.md), and checks that end in one OK or FAIL line (`bash scripts/check_briefing.sh`) |
| Developer Experience | [`scripts/bootstrap.sh`](scripts/bootstrap.sh) prints one line per step and can be repeated; [`module.xml`](module.xml) with [`scripts/check_ipm.sh`](scripts/check_ipm.sh); [`scripts/run_eval.sh`](scripts/run_eval.sh); tests in [docs/development.md](docs/development.md) |
| Applicability | Humidity, expiring lots and late suppliers followed through the bill of materials to baskets and store orders: [demo script](#demo-script), [first screen](docs/images/briefing-desktop.png) |
| Usability | One page that also fits a [phone](docs/images/briefing-phone.png); the [Lot API](docs/guide.md#lot-api) for the floor; the humidity issue [in the SCO Workbench](docs/images/workbench-dock-issue.png) |

## Bonus Table

| Bonus | Points | Status | Evidence |
|---|---|---|---|
| Build Your Own Dataset | 3 | Claimed | Synthetic zones, item placement and sensor readings in SCO custom objects: [zones](data/zones.csv), [item placement](data/item-zones.csv), [reading generator](scripts/gen_sensor_readings.py), [objects](src/BasketRisk/Setup/DataModel.cls) |
| Embedded Python | 3 | Claimed | The zone humidity index: [`BasketRisk.Humidity.Risk`](src/BasketRisk/Humidity/Risk.cls) |
| BI Visualization | 3 | Claimed | Power BI report on which supplier to chase: [template](powerbi/basket-risk-board.pbit), [ranking](powerbi/screenshots/supplier-ranking.png), [supplier selected](powerbi/screenshots/supplier-selected.png), [how to build it](docs/guide.md#power-bi) |
| Docker | 2 | Claimed | [`compose.yaml`](compose.yaml) and [`scripts/bootstrap.sh`](scripts/bootstrap.sh); a warehouse task to try is the `curl` of the [demo script](#demo-script) |
| IPM | 2 | Claimed (version 1.0.1 in the registry) | [`module.xml`](module.xml), [Install with IPM](#install-with-ipm), [`scripts/check_ipm.sh`](scripts/check_ipm.sh) |
| Online Demo | 2 | Claimed | [Online demo](https://sco.azizcotrim.tech/basketrisk/index.html), no login, read requests only; [how it is deployed](docs/deploy.md) |
| Community Idea | 4 | Claimed | [DPI-I-767](https://ideas.intersystems.com/ideas/DPI-I-767): interactive API documentation at /docs for a %CSP.REST class in namespace SC that changes its Extends (prerequisites in the guide); on the Lot API: [API documentation](docs/guide.md#api-documentation), [component](src/BasketRisk/Docs/REST.cls), [check](scripts/check_docs.sh) |
| Find a Bug in SCO | 2 + 1 | Claimed | [#85](https://github.com/intersystems-community/sco-bug-reports/issues/85) and [#86](https://github.com/intersystems-community/sco-bug-reports/issues/86), both on the Scenario Analysis template import |
| Video | 3 | Claimed | [Demo video](https://youtu.be/PGkb_XK4Zw0) |
| Survey | 1 | Claimed | Submitted on 2026-12-17 ([bonus list](CONTEST_DESCRIPTION.md)) |
| First Article | 2 | Claimed | [From a Humid Dock to a Late Store Order](https://community.intersystems.com/post/humid-dock-late-store-order-following-bill-materials-supply-chain-orchestrator) |
| Second Article | 1 | Claimed | [Portuguese translation](https://pt.community.intersystems.com/post/de-uma-doca-%C3%BAmida-um-pedido-de-loja-atrasado-seguindo-lista-de-materiais-no-supply-chain) |

## Data

**CrunchCo dataset.** The contest CSVs are not part of the repository: `bootstrap.sh` downloads them from [sc-developer-contest-setup](https://github.com/isc-chlangle/sc-developer-contest-setup) at the pinned commit `90f15b9` and checks every file.

**The project's own data is synthetic or derived, with one exception: the weather replay.**

| File under `data/` | Nature | What it is |
|---|---|---|
| `weather-replay.json` | Recorded | Open-Meteo history of 2025-11-20 to 2025-12-11 for the warehouse, with the dates shifted from 2025 to 2026 and nothing else changed |
| `zones.csv` | Synthetic | The four zones: temperature, base dew point, draft factor, exposure rank and soft lot slots |
| `item-zones.csv` | Synthetic | The home zone of each item |
| `sensor-model.json` | Synthetic | Parameters of the generated hourly zone readings |
| `humidity-scenarios.json` | Synthetic | Inputs and expected results of the ten humidity scenarios |
| `humidity-expected.json` | Derived | Answer key of the replayed board, computed from the weather replay and the synthetic zone data |
| `zone-expected.json` | Derived | Answer key of zones and impact, from the CrunchCo dataset and the synthetic zone data |
| `lot-expected.json` | Derived | Answer key of the Lot API, from the loaded tables |
| `briefing-expected.json` | Derived | Answer key of the briefing and of the Power BI views, from the loaded tables |
| `dataset.sha256` | Derived | Checksums of the downloaded CrunchCo CSVs |

The hourly zone temperatures (`data/sensor-readings.csv`) are synthetic, generated at setup and not committed. They are not sensor measurements, and no real sensor is involved.

Weather data by [Open-Meteo.com](https://open-meteo.com/), used without an API key. Open-Meteo free use is non-commercial ([terms](https://open-meteo.com/en/terms)).

## Platform and prerequisites

- **Platform:** Linux and WSL2. macOS and Windows without WSL are untested. The measured runs were on one machine, under WSL2.
- **Tools:** git, Docker with Compose 2.24 or later, `python3`, `curl`, `tar`, `sha256sum` and `flock`; `openssl` for demo mode. No API key.
- **Memory:** during the clean-clone install the three containers peaked at about 1.3 GiB together (SCO about 1.2 GiB), on a machine with 9.7 GiB and 6 CPUs. A minimum was not established.
- **Disk:** about 7.6 GB for the images, the data volume and the SCO container layer.
- **Network:** the first run downloads the images, the dataset (GitHub) and the IPM installer (`pm.community.intersystems.com`).
- **`sudo`:** only where your Docker needs it. Running the scripts under `sudo` was not tested.

## Known limitations

**Safety of the lot answers**

- After every start of the SCO container or of the humidity Service the humidity issues are rebuilt hour by hour (about 5.5 minutes at the 2 s per hour the bootstrap sets; about 6 minutes measured for the demo after a restart). Until the board is complete, soft lots can read as good and `packable` can be too high; the page and the API say that the board is incomplete.
- Closing a zone issue by hand in the Workbench releases its lots until the zone changes level again, even if it is still humid ([Lot API rules](docs/guide.md#rules)).
- The humidity is an estimate from outdoor weather and synthetic zone and sensor data, not a measurement inside a warehouse.
- The humidity pipeline does not refuse a lot linked to two zones: it counts it once per link. The setup builds one link per lot, and the Lot API refuses such a lot.

**Figures and texts**

- The Power BI views accept supply rows that the page refuses as untrustworthy. With bad data they would show a smaller or better figure where the page says `Unavailable`, and they do not check that the KPI definition is active and unchanged. The loaded data has no such shipment.
- **Who to chase** omits a shipment whose supplier has no supplier record, although the Late supplier POs card counts it. The loaded data has no such shipment.
- The Details of a humidity issue are one line of labelled parts, not a table. They show the values of the zone's last level change, and rows that do not fit in 512 characters are left out and counted.
- The Power BI screenshots are not fully in English (the filter buttons read "Filtrar (0)"), and the second one shows selection handles around the supplier table.

**Install and demo**

- The install publishes ports 52773 and 1972 on all host interfaces with the default password.
- Installing IPM on this image changes a routine mapping of namespace `SC` ([Install](#install)). IPM analytics is turned off after the install, but the installer runs with it on; what it sends then was not checked.
- The online demo runs on one small server and replays the recorded weather.
- Demo capacity is not established. In a test of 50 requests, 10 in parallel, on the local demo, at most 1 of the 8 license units was seen in use, and that one was the session doing the reading. Why the web requests did not show is not known, so this is not proof of room for several visitors.
- Live weather is opt-in and was not run on this install.

**Not tested**

- A clone from the GitHub address, the first image download (not in the timings), another machine.
- The build and start of the optional Workbench step.
- These commands were not run as written: the by-hand steps of c in [Install with IPM](#install-with-ipm), the clearing and restoring of `ReplayUntil` in [docs/guide.md](docs/guide.md#check), the second instance in [docs/development.md](docs/development.md) and the demo removal command above.

## More documentation

- [Basket Radar on Open Exchange](https://openexchange.intersystems.com/package/sco-basket-risk-board): the app's page.
- [docs/guide.md](docs/guide.md): rules of the humidity pipeline, zones and impact, Lot API, Monday briefing and Power BI.
- [docs/evaluation.md](docs/evaluation.md): the humidity scenarios, hour by hour.
- [docs/openapi.json](docs/openapi.json): the REST routes (OpenAPI 3.0.3).
- [docs/development.md](docs/development.md): working on the code.
- [CONTEST_DESCRIPTION.md](CONTEST_DESCRIPTION.md): the challenge.
