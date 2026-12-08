# Basket Risk Board

Tagline: pending the author's approval.

## TL;DR

Pending the author's approval.

## For judges: two minutes

The two minute route through the app: what to open and what to look at.

## Install

Supported: Linux and WSL2. macOS and Windows without WSL are untested. The host needs git, Docker with Compose 2.24 or later, `python3`, `curl`, `tar`, `sha256sum` and `flock`. No API key is needed. Nothing below needs `sudo` when your user can run `docker`; the data lives in a named Docker volume, so no step changes the owner of a host folder. Ports 52773 and 1972 must be free (`BASKETRISK_WEB_PORT` and `BASKETRISK_SUPERSERVER_PORT` choose others; set them for both Docker Compose and the scripts).

```bash
git clone https://github.com/AzizCotrim/sco-basket-risk-board.git && cd sco-basket-risk-board
docker compose up -d --wait
bash scripts/bootstrap.sh
```

Measured on a clean clone on 2026-12-08 (6 CPUs, 9.7 GiB of memory): `docker compose up -d --wait` took 34 s and `bash scripts/bootstrap.sh` 407 s, about 7 minutes, of which about 5.5 are the replay. The images were already on that machine, so the first download is **not** included (they take about 6.3 GB on disk), and the clone was made from a local path.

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

**a. Install the package.** It adds the classes, the front class, both web applications, the page, the KPI and the three production hosts, disabled. Once it is published (it is not yet), in namespace `SC`: `zpm "install basket-risk-board"`. From the clone:

```bash
bash scripts/install_ipm.sh
bash scripts/install_app.sh     # stages the module into the container and runs zpm "load"
```

On the mandatory image IPM does not install as it is: `install_ipm.sh` redirects the `%IPM.*` routine mapping of `SC` described above. Anyone installing IPM on this image without that change meets `ERROR #5770`. An install from the registry has not been tested.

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

On an instance started from this repository's `compose.yaml`, which brings the `weather-mock` service that the script reads, `SCO_CONTAINER=<its sco container> bash scripts/bootstrap.sh` runs c and d exactly (an installed IPM 0.10.7 is left in place and the module is loaded again from the clone). An instance started any other way runs c and d by hand, as above.

## Demo script

Sam's December morning: the question, what Sam checks and the decision.

## Evaluation results

The results of the humidity scenarios and of the lot answer key.

## Criteria and evidence

Each judging criterion with the file, image or command that shows it.

## Bonus Table

The claimed contest bonuses, each with its evidence.

## Data

Files under `data/` whose origin this section describes: `briefing-expected.json`, `dataset.sha256`, `humidity-expected.json`, `humidity-scenarios.json`, `item-zones.csv`, `lot-expected.json`, `sensor-model.json`, `weather-replay.json`, `zone-expected.json` and `zones.csv`.

## Platform and prerequisites

Supported platforms, tools, memory and disk.

## Known limitations

What the app does not do.

## More documentation

- [docs/guide.md](docs/guide.md): rules of the humidity pipeline, zones and impact, Lot API, Monday briefing and Power BI.
- [docs/evaluation.md](docs/evaluation.md): the humidity scenarios, hour by hour.
- [docs/openapi.json](docs/openapi.json): the REST routes (OpenAPI 3.0.3).
- [docs/development.md](docs/development.md): working on the code.
- [CONTEST_DESCRIPTION.md](CONTEST_DESCRIPTION.md): the challenge.
