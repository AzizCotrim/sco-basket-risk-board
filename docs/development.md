# Development

To install and judge the app, use the three commands of the [README](../README.md). This page is for working on the code.

## A second instance next to an installed one

No service of [`compose.yaml`](../compose.yaml) pins a container name, so a second, disposable instance only needs its own project name and ports. Repeat the same prefix on every command that targets it:

```bash
COMPOSE_PROJECT_NAME=basket-risk-dev BASKETRISK_WEB_PORT=52774 BASKETRISK_SUPERSERVER_PORT=1973 docker compose up -d --wait
COMPOSE_PROJECT_NAME=basket-risk-dev BASKETRISK_WEB_PORT=52774 BASKETRISK_SUPERSERVER_PORT=1973 bash scripts/bootstrap.sh
```

Its SCO container is `basket-risk-dev-sco-1`. `COMPOSE_PROJECT_NAME=basket-risk-dev docker compose down -v` removes it with its data.

## Scripts and tests

The scripts under `scripts/` take the target container from `SCO_CONTAINER` and default to `sco-ce-setup-sco-1`, the container of the stack below. `bash scripts/compile.sh` loads and compiles `src/`, `bash scripts/run_tests.sh` runs the `%UnitTest` classes, `bash scripts/setup_lots.sh` installs the Lot API: the documentation component, the sign-in class `BasketRiskFront.Lots`, the Swagger UI files and the web application (`compile.sh` leaves `src/BasketRiskFront/` out because its package must be mapped first; the documentation classes in `src/BasketRisk/Docs` are compiled in `SC` as usual). `bash scripts/check_docs.sh [--render]` checks `/docs` from outside over HTTP. The host tests run with:

```bash
python3 -I -m unittest discover -s scripts -p 'test_*.py'
```

## Dev setup (contest template stack)

Requires Docker and git. `--dev` mode also requires Node 22 (via [nvm](https://github.com/nvm-sh/nvm)).

```bash
./setup.sh          # SCO Community Edition + SCO Workbench in Docker
./setup.sh --dev    # SCO Community Edition + SCO Workbench from source
```

The script:
1. Clones [sco-community-setup-example](https://github.com/intersystems-community/sco-community-setup-example) into `sco-ce-setup/`, or updates it if it's already there, then starts SCO Community Edition on ports `52773` and `1972`.
2. Clones [SCO Workbench](https://github.com/intersystems-community/sco-workbench) into `sco-workbench/`, or updates it if it's already there.
3. Creates `sco-workbench/.env` from `.env.example` if it doesn't exist yet.
4. Starts the Workbench at http://localhost:3000, or, with `--dev`, installs it from source (start it with `npm run dev`, then open http://localhost:4300).

The default `.env` values are SCO user `superuser` with password `SYS` and namespace `SC`. Check that they match your Community Edition instance. The AI Assistant is optional and needs a Claude provider; see `sco-workbench/.env.example`.

To stop everything:

```bash
docker compose -f sco-ce-setup/docker-compose.yml -f docker-compose.basketrisk.yml down
(cd sco-workbench && docker compose down)
```
