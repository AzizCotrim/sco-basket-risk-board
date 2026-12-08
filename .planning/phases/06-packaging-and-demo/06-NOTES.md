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
