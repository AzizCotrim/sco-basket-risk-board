# Phase 6 notes

## Clean-clone run 1

### Preparation (2026-12-08, before anything was stopped)

- Commit: `afe55e104fc71f54335fcaad090ffd488bb6b1f3`, cloned by local path into
  `../basket-risk-board-cleanclone` (the folder did not exist before).
- The clone has no `dataset/` and no `build/`; `docker compose config -q` passes.
- Compose project of the clone: `basket-risk-board` (the `name:` of `compose.yaml`; `COMPOSE_PROJECT_NAME`
  not set). Its volumes would be `basket-risk-board_durable` and `basket-risk-board_webgateway-durable`.
- Before the run there was no container, volume or network of that project, so every one that exists
  afterwards is created by this run.
- Default ports: web 52773, superserver 1972.

**Plan of the run**

1. Stop, without removing, the containers below.
2. In the clone: `docker compose up -d --wait`, `bash scripts/bootstrap.sh`, then
   `SCO_CONTAINER=basket-risk-board-sco-1 bash scripts/check_ipm.sh`, sampling `docker stats` every 10 s.
3. Record the figures, then `docker compose down -v` inside the clone.
4. `start` the author's containers again and check the board.

**Containers to stop**

| Container | Compose project | Host ports | Restart policy |
|-----------|-----------------|------------|----------------|
| `sco-ce-setup-sco-1` | `sco-ce-setup` | 1972 | unless-stopped |
| `webgateway` | `sco-ce-setup` | 52773 | unless-stopped |
| `sco-ce-setup-weather-mock-1` | `sco-ce-setup` | none | unless-stopped |
| `sco-workbench-workbench-1` | `sco-workbench` | 3000 | unless-stopped |

No test instance was running: `basket-risk-dev` (52774, 1973), `basket-risk-details`, `basket-risk-proof`,
`basket-risk-t1` to `t3` and `basket-risk-clean` were already stopped.

**Machine:** 6 CPUs, 9.7 GiB of memory (6.2 GiB available), 918 GB of disk free. The images of the three
services were already on the machine, so the run includes no image pull.

**Author's environment before the run:** `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00`
OK (19 transitions, 3 issues), briefing page 200 signed in and 401 anonymous, Workbench 200.

### Approval (D-05)

Asked on 2026-12-08, relayed to the executor by the orchestrator: "May I stop these containers, install in the
clone, remove the clone's own volumes and bring your environment back now? (run, or later with a time)", with
the steps above and about 20 to 30 minutes of unavailability. The author's reply, verbatim: "agora sim ficou
bom, e pode rodar agora" (the first part is about the issue Details text). The time of the reply was not passed
to the executor; the run began at 2026-12-08T18:28Z.

### Result: passed

Commit `afe55e104fc71f54335fcaad090ffd488bb6b1f3`, project `basket-risk-board`, default ports, no variable set.

| Event (UTC, 2026-12-08) | Time | Duration |
|-------------------------|------|----------|
| Stop of the author's containers | 18:28:46 to 18:30:49 | 123 s |
| `docker compose up -d --wait` | 18:30:58 to 18:31:32 | 34 s |
| `bash scripts/bootstrap.sh` | 18:31:32 to 18:38:19 | 407 s |
| `bash scripts/check_ipm.sh` | 18:38:19 | under 1 s |
| `docker compose down -v` in the clone | ended 18:39:02 | - |
| Author's containers started | 18:39:06 to 18:39:08 | healthy at 18:39:13 |
| Author's board back | 18:44:45 | 337 s after the start |

The author's environment was unavailable from 18:28:46 to 18:44:45, about 16 minutes. Most of the stop time is
the 120 s grace period given to `docker compose stop`: `weather-mock` did not end on the signal and was killed
(exit 137). `sco-ce-setup-sco-1` ended with exit 0.

**BOOTSTRAP-STEP times (seconds):** ready 1, passwords 0, production 0, dataset-fetch 1, ipm 31, app 13,
dataset 14, weather 0, zone-data 4, replay 0, board 336, checks 7.

**Result lines**

```text
FETCH-DATASET-OK files=17 commit=90f15b9
INSTALL-IPM-OK version=0.10.7
INSTALL-APP-OK module=basket-risk-board version=1.0.0
@@DATASET-OK tables=17 loaded=17 skipped=0 rows=30938
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
CHECK-LOTS-OK cases=13
CHECK-BRIEFING-OK (checks=oracle,service,rest,kpi,sql,auth,page,openapi,bi)
BOOTSTRAP-OK steps=ready,passwords,production,dataset-fetch,ipm,app,dataset,weather,zone-data,replay,board,checks elapsed=407s
CHECK-IPM-OK module=basket-risk-board version=1.0.0 checks=10
```

Logs on the author's machine (not versioned): `build/cleanclone-run1.log`, `build/cleanclone-run1-stats.txt`.

**Peak `docker stats`** (36 samples from 18:31:08 to 18:38:14, one about every 12 s; 6 CPUs)

| Container | Peak memory | Peak CPU |
|-----------|-------------|----------|
| `sco` | 1213 MiB | 184% |
| `webgateway` | 33 MiB | 1% |
| `weather-mock` | 13 MiB | under 1% |

Sizing: peak memory sco 1213 MiB, webgateway 33 MiB, weather-mock 13 MiB (1259 MiB together at 18:38:14).

The CPU peak is lower than in the 06-06 runs (381% and 467%). Samples this far apart can miss short peaks, so
the higher figures are the safer ones for sizing.

**Disk** (`docker system df -v` and `docker ps -s`, before `down -v`)

| What | Size |
|------|------|
| Image `supplychainorchestrator-community:2026.1-1.7.3` | 5.74 GB |
| Image `webgateway:2026.1` | 481 MB |
| Image `python:3.12-alpine` | 74.8 MB |
| Volume `basket-risk-board_durable` | 623 MB |
| Volume `basket-risk-board_webgateway-durable` | 7.7 kB |
| Writable layer of `sco` | 641 MB |
| Clone folder after the run | 43 MB |

Images, volumes and the `sco` layer add up to about 7.6 GB.

**Not covered by this run:** the image pull (the three images were already on the machine), a clone from the
GitHub URL (the repository is private; the clone was made from the local path), another machine, live weather.

**Problems met:** none in the install. No step was retried and no file was changed.

**Cleanup and restore**

- Before `down -v`: the project resolved to `basket-risk-board`, its four containers had the clone as working
  directory, and its two volumes were created at 18:30:58, the start of this run. Afterwards no container or
  volume of the project was left; the volumes of the other projects are still listed.
- The author's four containers were started with `start`, have the same container IDs as before and keep the
  restart policy `unless-stopped`.
- After the restore: `check_humidity.sh` OK (19 transitions, 3 issues), `check_lots.sh` OK (13 cases), briefing
  page and `/data` answer equal to the ones saved before the run, anonymous 401, Workbench 200, production items
  and settings unchanged, the three issue texts have the same lengths as applied before (484, 171, 430).
  `check_briefing.sh` was not run on the author's instance.
- The clone folder `../basket-risk-board-cleanclone` is left on disk.

## Demo mode (06-07)

**Author's decisions (2026-12-08, question dialog, relayed to the executor by the orchestrator)**

| Question | Reply |
|----------|-------|
| Demo KPI | "A: cache no temporário (Recommended)": demo mode only, `^DeepSee.Cache.*` of SC mapped to IRISTEMP; no new privilege |
| No-write check | "Aceitar IRISTEMP (Recommended)": Verify refuses write on any `%DB_` resource except `%DB_IRISTEMP` |
| Published login | "sam (Recommended)": user `sam`, password in `deploy/demo.env`, public by design |
| UnknownUser | "Trocar (Recommended)": demo mode only, a random password that is not stored |

**Obligation for 06-13 (README):** say that demo mode keeps the Analytics result cache of namespace SC
(`^DeepSee.Cache.*`) in the temporary database IRISTEMP, so that the read-only account can compute the
supplier KPI. A normal install has no such mapping.

**For 06-08**

- `check_demo.sh` should try a login in the query string (`IRISUsername`, `CacheUsername`) and in a form
  body: the Caddyfile refuses the first and relabels the body.
- Observed in the first session of 06-07: HEAD is forwarded and answers 405;
  `/csp/sys/%2e%2e/%2e%2e/basketrisk/index.html` answers 200 and serves the allowed page.
- Not tested: that the demo login still works after a restart without rerunning `demo_up.sh`; a first
  install on an empty volume with the final script (the cache mapping and the account proofs were added to
  an existing demo instance); several visitors at once.
- Accounts of earlier demo logins stay in the instance (the demo volume holds one `tracer...` account of the
  test runs besides `sam`): same two read roles, not reachable through the proxy.

## Local demo checks (06-08)

Instance `basket-risk-demo` on the author's machine (6 CPUs, 9.7 GiB), next to the author's own stack, board
frozen at 2026-11-26T17:00. `bash scripts/check_demo.sh --base http://localhost:8080`:
`CHECK-DEMO-OK base=http://localhost:8080 checks=42 ca=none`.

### Sizing: local demo load

2026-12-08T19:32Z, 50 GET requests, 10 in parallel, one published login, half briefing data and half
`lots/next` (the size is a test choice, not a product limit):
`SCO_CONTAINER=basket-risk-demo-sco-1 bash scripts/check_demo.sh --base http://localhost:8080 --load 50 10`

```text
CHECK-DEMO-LICENSE max_units=1 of=8
CHECK-DEMO-LOAD-OK requests=50 errors=0
```

`docker stats --no-stream` (memory, CPU):

| Container | Before | During (19:32:18) | During (19:32:20) | After |
|-----------|--------|-------------------|-------------------|-------|
| `basket-risk-demo-sco-1` | 675.2 MiB, 1.69% | 759.1 MiB, 136.68% | 758.8 MiB, 2.41% | 759.1 MiB, 4.63% |
| `basket-risk-demo-webgateway-1` | 33.71 MiB, 0.10% | 39.18 MiB, 2.43% | 39.11 MiB, 0.09% | 38.97 MiB, 0.07% |
| `basket-risk-demo-caddy-1` | 11.68 MiB, 0.00% | 14.46 MiB, 1.65% | 14.11 MiB, 0.00% | 14.11 MiB, 0.00% |
| `basket-risk-demo-weather-mock-1` | 9.73 MiB, 0.03% | 9.73 MiB, 0.02% | 9.73 MiB, 0.02% | 9.73 MiB, 0.02% |

**How to read the license figure.** The one unit includes the session that reads it. Right after requests the
license manager listed that terminal session only (`CSPUsers()` 0, `MaxCSPUsers()` 0), and
`LUMaxConsumed()`, the high-water mark since the instance started, was 1. So no unit was seen taken for the
visitors' web requests. Why is not known; the research expected REST requests to be counted. This is what
this instance reported, not a guarantee for the server.

A second, separate run fetched the briefing data 50 times, 10 in parallel: 50 bodies, all sections equal to
`data/briefing-expected.json` (no answer degraded under parallel requests).

### Restart of the SCO container

`docker compose -p basket-risk-demo restart sco`, without rerunning `demo_up.sh`.

| Event (UTC, 2026-12-08) | Time |
|-------------------------|------|
| Restart command | 19:33:23 |
| Container started again | 19:33:30 |
| Briefing data answers again, board not complete, at 2026-11-20T00:00 | 19:33:33 |
| Board complete at 2026-11-26T17:00 | 19:39:01 |
| `CHECK-HUMIDITY-OK`, then `CHECK-DEMO-OK` with the same published login | 19:39:08, 19:39:10 |

- Rebuild time: 338 s from the restart command to the complete board. During it the page is served with a
  board that is not complete; the data request answered 500 for a few seconds at the start.
- The first-start password file was not reapplied (log: `Sentinel file
  /durable/first-start/admin-password.done found; skipping`). `DemoUser.Verify` and `CheckDefaults` still pass.

### Not covered here

- Visitors from several machines, a longer or larger load, load during the rebuild, a 2 vCPU server.
- A first install on an empty demo volume with the final scripts.
- `--external` and `--ca-file` against a real server: they were exercised against a local stand-in in an
  isolated network namespace.

## Deploy 1

**Ref:** `08e5abc91ba14769355c2bdf976acadaf5f7f67f` (HEAD of branch `gsd/phase-06-packaging-and-demo` on 2026-12-09).
The clean-clone run of 06-09 was on `afe55e1`. Files outside `.planning/` that changed between `afe55e1` and
this ref: `CLAUDE.md`, `LICENSE`, `README.md`, `compose.demo-server.yaml`, `compose.demo.yaml`,
`deploy/Caddyfile`, `deploy/demo.env`, `deploy/letsencrypt-staging-roots.pem`, `docs/deploy.md`,
`docs/development.md`, `docs/evaluation.md`, `docs/guide.md`, `docs/openexchange.md`, `scripts/bootstrap.sh`,
`scripts/check_demo.sh`, `scripts/demo_up.sh`, `scripts/deploy_demo.sh`, `scripts/run_eval.sh`,
`scripts/test_deploy_demo.py`, `scripts/test_readme.py`, `src/BasketRisk/Setup/DemoUser.cls`,
`src/BasketRisk/Setup/Production.cls`, `src/BasketRisk/Test/DemoUserTest.cls`,
`src/BasketRisk/TestSupport/Eval*.cls` (06-06 to 06-13, the demo, deploy, evaluation and README work).

**Local rehearsal (2026-12-09, nothing sent to a server)**

- Development instance: none was running (D-31). The author's four containers stayed up.
- Dry run, from a clean clone of the ref (the working tree has an uncommitted `.planning/STATE.md`, which
  `deploy_demo.sh` refuses): `DEPLOY-DRYRUN-OK ref=08e5abc91ba14769355c2bdf976acadaf5f7f67f files=433`
  (`commands.txt` holds `demo_up.sh --server` once).
- Local demo from the tracked files of the ref (tree equal to the ref outside `.planning/`):
  `COMPOSE_PROJECT_NAME=basket-risk-demo DEMO_HTTP_PORT=8080 bash scripts/demo_up.sh --local` ended in
  `DEMO-UP-OK address=http://localhost:8080 user=sam`; its bootstrap took 334 s (`BOOTSTRAP-OK ... elapsed=334s`).
- Check: `CHECK-DEMO-OK base=http://localhost:8080 checks=42 ca=none` (run again after the start).
- The demo containers were stopped afterwards (`docker compose -p basket-risk-demo stop`, volumes kept).

**Connections the author is asked to approve** (printed by the DEPLOY-PLAN connect lines of `deploy_demo.sh
preflight`, `deploy --staging` and `deploy --production`; each run needs `DEPLOY_APPROVED=yes` on its command
line and, without it, exits 3 before connecting; the host is given on the command line only)

1. Preflight: one SSH session, read-only (OS, Docker, Compose, memory, disk, listeners, tools).
2. Staging deploy (`--staging`, ACME `https://acme-staging-v02.api.letsencrypt.org/directory`):
   - SSH session: preflight, read-only
   - SSH session: upload and unpack the archive into `/opt/basket-risk-board-releases/<sha>`, point
     `/opt/basket-risk-board` at it
   - SSH session: `demo_up.sh --server`
   - SSH session: mounted files and `docker stats --no-stream`, read-only
   - From this machine: `https://sco.azizcotrim.tech`, external check (HTTPS and HTTP requests, TCP probes of
     1972 and 52773), trusting only the roots of `deploy/letsencrypt-staging-roots.pem`
3. Production deploy (`--production`, ACME `https://acme-v02.api.letsencrypt.org/directory`): the same four SSH
   sessions and the same external check, trusting the system trust store. Its preflight accepts 80 and 443
   held by the staging demo's own Caddy.

No other ssh and no separate `check_demo.sh --external` run. Task 2 of 06-12 (approval) is open.

### Deploy 1 outcome (2026-12-09)

Approval: option "all", given by the author in the conversation. Runs made: (1) preflight, (2) staging deploy. Run (3) was not made.

- Preflight: `PREFLIGHT-OK os="Ubuntu 24.04.5 LTS" compose=5.8.1 port80=demo port443=demo`. Server: Docker 29.10.1, RAM 7940 MiB total (6398-6410 available), disk 89077 MiB free. A demo of 4 containers (1045 MiB) was already running and holds 80 and 443.
- Staging: preflight OK, then `mkdir: cannot create directory '/opt/basket-risk-board-releases': Permission denied`, `DEPLOY-FAIL upload ssh exit 1`. The SSH user cannot create directories in /opt. No `DEMO-UP`, `DEPLOY-MOUNTS` or `DEPLOY-STATS` lines exist.
- Connections made: the preflight session (run 1), the preflight session and the upload session (run 2). Nothing else.
- Fix needs a server change (create the release directory and its link path owned by the SSH user, or deploy under a path that user can write), which was not approved. 06-15 deploys the final commit.

Retry (2026-12-09, at the author's request after a permission change on the server): preflight OK again, then `ln: failed to create symbolic link '/opt/basket-risk-board': Permission denied`, `DEPLOY-FAIL upload ssh exit 1`. The release directory could now be created; the link path under /opt still cannot.

Retry 2 (2026-12-09, after /opt was made writable): upload and unpack passed. `demo_up.sh --server` stopped with `DEMO-UP-FAIL secrets the demo data exists but /opt/basket-risk-board-secrets/admin-password does not`. A demo of an earlier run (Compose project basket-risk-demo, 4 containers) already has data on the server, but its secrets file is missing. Needs the author: restore the file, or remove that demo (`docker compose -p basket-risk-demo down -v`, destroys its data). Not done here.

Retry 3 (2026-12-09): the author approved removing the earlier demo of the server (`docker compose -p basket-risk-demo down -v`, one extra SSH session approved by the author; it removed 4 containers, 4 volumes and the network). Then:

- Staging: `PREFLIGHT-OK ... port80=free port443=free`; `DEMO-UP caddy ca=https://acme-staging-v02.api.letsencrypt.org/directory host=sco.azizcotrim.tech`; `DEPLOY-MOUNTS ok release=08e5abc91ba14769355c2bdf976acadaf5f7f67f containers=4`; `CHECK-DEMO-OK base=https://sco.azizcotrim.tech checks=46 ca=file`; `DEPLOY-OK ... ca=file`.
- Production: `PREFLIGHT-OK os="Ubuntu 24.04.5 LTS" compose=5.8.1 port80=demo port443=demo`; `DEMO-UP caddy ca=https://acme-v02.api.letsencrypt.org/directory host=sco.azizcotrim.tech`; `DEPLOY-MOUNTS ok release=08e5abc91ba14769355c2bdf976acadaf5f7f67f containers=4`; `DEPLOY-OK ... ca=system`.
- Server: Ubuntu 24.04.5 LTS, Docker 29.10.1, Compose 5.8.1, RAM 7940 MiB, disk about 89 GB free.
- DEPLOY-STATS after the production deploy: caddy 14.11MiB, webgateway 32.28MiB, sco 1.044GiB, weather-mock 12.03MiB (of 7.755GiB).

Outcome: live CHECK-DEMO-OK base=https://sco.azizcotrim.tech checks=46 ca=system

## Clean-clone run 2

### Preparation (2026-12-09, before anything was stopped; 06-15 Task 1)

- Commit under test: `fdd7d016a7d62027bd7a63e1d1ad11e2203fbf76` (HEAD after 06-14). It holds the final code, scripts,
  README and docs of the phase; the only commits after it before the run are of `.planning/` (this section).
  A commit cannot hold its own hash, so the clone and the deploy ref are the HEAD at the time of the run: the
  checkpoint report and the run log give that hash, and `git diff --stat fdd7d01 <that HEAD>` lists
  `.planning/` files only. Run 1 was on `afe55e1`; Deploy 1 on `08e5abc`.
- Local checks on that commit, nothing stopped: `python3 -I -m unittest discover -s scripts -p 'test_*.py'` ran
  390 tests, OK; `bash scripts/scan_publish.sh` ended `SCAN-PUBLISH-OK findings=0 accepted=32`.
- Clone: `../basket-risk-board-cleanclone` existed from run 1 (origin is this repo path) and held `build/` from
  that run's bootstrap, so it is removed and cloned again from HEAD by local path. Same project name
  `basket-risk-board`, same volumes (`basket-risk-board_durable`, `basket-risk-board_webgateway-durable`); no
  container, volume or network of that project exists now.
- Default ports: web 52773, superserver 1972. The images of the three services are on the machine, so the run
  includes no image pull (as in run 1).
- Machine: 6 CPUs, 9.7 GiB of memory (7.1 GiB available), 917 GB of disk free.

**Plan of the run (06-09 Task 3 steps verbatim)**

1. Stop, without removing, the containers below.
2. In the clone: `docker compose up -d --wait`, `bash scripts/bootstrap.sh` (output in
   `build/cleanclone-run2.log`, not versioned), then `SCO_CONTAINER=basket-risk-board-sco-1 bash scripts/check_ipm.sh`,
   sampling `docker stats` every 10 s.
3. Record the figures, then `docker compose down -v` inside the clone (its own project and volumes only).
4. `start` the author's containers again and check the board with `check_humidity.sh`.

**Containers to stop** (stop only, never removed; all four are running now)

| Container | Compose project | Host ports | Restart policy |
|-----------|-----------------|------------|----------------|
| `sco-ce-setup-sco-1` | `sco-ce-setup` | 1972 | unless-stopped |
| `webgateway` | `sco-ce-setup` | 52773 | unless-stopped |
| `sco-ce-setup-weather-mock-1` | `sco-ce-setup` | none | unless-stopped |
| `sco-workbench-workbench-1` | `sco-workbench` | 3000 | unless-stopped |

No test instance is running: `basket-risk-demo`, `basket-risk-dev`, `basket-risk-details`, `basket-risk-proof`,
`basket-risk-t1` to `t3`, `basket-risk-clean` and `basket-risk-eval` are all already stopped. Expected
unavailability of the author's environment: about 16 to 30 minutes (run 1: 16 minutes, most of it the 120 s
grace period of the stop and the replay rebuild after the restart).

**VPS connections to approve** (copied from the DEPLOY-PLAN connect lines of `bash scripts/deploy_demo.sh deploy
--production --host demo@example.invalid --ref fdd7d016a7d62027bd7a63e1d1ad11e2203fbf76`, run without
`DEPLOY_APPROVED`: it printed the plan and `DEPLOY-REFUSED not approved`, exit 3, nothing connected; the real
host is given on the command line at the run only, and is not written in any file)

Deploy 1 has an `Outcome: live ... ca=system` line, so no staging run is listed. One production deploy, four
connections:

1. SSH session: preflight, read-only (OS, Docker, Compose, memory, disk, listeners, tools). It accepts 80 and 443
   held by the running demo's own Caddy (Compose project `basket-risk-demo`, service `caddy`) and fails on any
   other holder.
2. SSH session: upload and unpack the archive into `/opt/basket-risk-board-releases/<HEAD sha>`, point
   `/opt/basket-risk-board` at it.
3. SSH session: `demo_up.sh --server` from that release directory (ACME directory
   `https://acme-v02.api.letsencrypt.org/directory`, address `sco.azizcotrim.tech`). It recreates the demo
   containers that mount checkout files; when `sco` is recreated its replay restarts and the deploy's outside
   check waits up to 900 s for the complete board.
4. SSH session: mounted files (`DEPLOY-MOUNTS`) and `docker stats --no-stream`, read-only.
5. From this machine, no ssh: `https://sco.azizcotrim.tech`, external check (HTTPS and HTTP requests, TCP probes
   of 1972 and 52773), trusting the system trust store (`ca=system`).

No other ssh and no separate `check_demo.sh --external` run. The demo on the server is replaced in place; its
data volumes stay (no `down -v`).

### Approval (D-05, D-11)

Asked on 2026-12-09 with the containers to stop and the five VPS connections above. The author's reply, verbatim:
"both", then, when the host was asked for, the SSH target (not recorded here; it was passed on the command line
only). Option: both. The executor of 06-15 would not take the answer relayed by the orchestrator, so the
orchestrator ran Task 3 itself, on the author's own messages in the conversation.

### Result

**Clean-clone run (commit `15925b88dc3b8f1f704ae75a6a0af32103ffb822`, clone at the same commit)**

- Containers stopped 2026-12-09T23:59:41Z (stop finished 2026-12-10T00:01:42Z), clone run ended 00:09:02Z, the
  author's four containers started again 00:09:32Z: about 10 minutes of unavailability.
- Steps: ready 1s, passwords 0s, production 0s, dataset-fetch 1s, ipm 28s, app 12s, dataset 12s, weather 0s,
  zone-data 4s, replay 1s, board 340s, checks 11s.
- Final line: `BOOTSTRAP-OK steps=ready,passwords,production,dataset-fetch,ipm,app,dataset,weather,zone-data,replay,board,checks elapsed=410s`.
- `CHECK-IPM-OK module=basket-risk-board version=1.0.0 checks=10`.
- Peak `docker stats` (sampled every 10 s): sco 1914 MiB (70 % CPU at the peak), webgateway 39 MiB, weather-mock 13 MiB.
- `docker compose down -v` ran in the clone only; the author's environment came back:
  `CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3`.
- Log: `build/cleanclone-run2.log` (not versioned).

Outcome: clone BOOTSTRAP-OK steps=ready,passwords,production,dataset-fetch,ipm,app,dataset,weather,zone-data,replay,board,checks elapsed=410s

**Deploy 2 (production, over the demo already running, ref `15925b88dc3b8f1f704ae75a6a0af32103ffb822`)**

- `PREFLIGHT-OK os="Ubuntu 24.04.5 LTS" compose=5.8.1 port80=demo port443=demo` (demo using 1034 MiB, 4 containers)
- `DEMO-UP caddy ca=https://acme-v02.api.letsencrypt.org/directory host=sco.azizcotrim.tech`
- `DEMO-UP-OK address=https://sco.azizcotrim.tech user=sam`
- `DEPLOY-MOUNTS ok release=15925b88dc3b8f1f704ae75a6a0af32103ffb822 containers=4`
- `DEPLOY-STATS`: caddy 10.75 MiB, weather-mock 12.04 MiB, webgateway 23.95 MiB, sco 972 MiB (of 7.755 GiB)
- `DEPLOY-OK ref=15925b88dc3b8f1f704ae75a6a0af32103ffb822 address=https://sco.azizcotrim.tech ca=system`
- Connections made: the four SSH sessions and the outside check of the approved list, nothing else.
- README "For judges" and docs/openexchange.md now give the demo URL and the published login; the Bonus Table
  row "Online Demo" stays "Not claimed" (the author decides the claim).

Outcome: deploy live CHECK-DEMO-OK base=https://sco.azizcotrim.tech checks=46 ca=system

## Phase 7 interleave: deploy ref rule (07-01)

PHASE7-BASE: 6c98d6270e0ece04a0aa30528cf417367d4dfa2a
PHASE7-GREEN: d6650b61e8f32d42698cd71489bb0be0573952c8

- From PHASE7-BASE on, Phase 7 commits land on this branch. Until plan 07-05 is green, a tree that contains some of
  them installs a Lot API web application pointing at a dispatch class that IPM and bootstrap do not yet install.
- A ref used to deploy, rehearse or install (06-12, `demo_up.sh`, `install_app.sh`, `bootstrap.sh`) is either at or
  before PHASE7-BASE (`git merge-base --is-ancestor <ref> <PHASE7-BASE>` exits 0; the 06-09 clean-clone commit
  qualifies), or at or after the `PHASE7-GREEN:` line that 07-05 appends here (`git merge-base --is-ancestor
  <PHASE7-GREEN> <ref>` exits 0), or at or after a `PHASE7-REMOVED:` line. Never a ref in between, and never one
  between the first revert of a removal and PHASE7-REMOVED.
- 06-12 never waits for Phase 7: PHASE7-BASE is always available (D-12).
- Once PHASE7-GREEN exists, the local `basket-risk-demo` volumes hold the upgraded application; a rehearsal of a ref at
  or before PHASE7-BASE then starts from `docker compose -p basket-risk-demo down -v` (disposable, per the header of
  `scripts/demo_up.sh`).
- Between the first 07-02 code commit and `SETUP-LOTS-OK` of 07-03, nobody runs `scripts/compile.sh` against the
  author's instance (its Lot API would stop answering until the setup runs).
