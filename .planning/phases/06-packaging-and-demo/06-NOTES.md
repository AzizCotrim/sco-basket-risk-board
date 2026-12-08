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
