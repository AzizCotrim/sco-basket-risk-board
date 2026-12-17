# Basket Radar

Which gift baskets and store orders are at risk this week, and why.

## TL;DR

Basket Radar helps Sam, the warehouse manager of CrunchCo Distribution, see which gift baskets and which store orders are at risk this week, and why, on InterSystems Supply Chain Orchestrator. It follows the bill of materials from three problems (warehouse humidity, expiring lots and late suppliers) to the baskets and the open orders they touch. A humidity production keeps one SCO issue per warehouse zone, a Lot API says which lot to use next and how many baskets can be packed today, and a one page briefing shows four KPIs and one row per basket. It installs from a clean clone with three commands and no API key, and runs on recorded 2025 weather replayed as 2026 with synthetic zone and sensor data.

## Demo

Demo video: https://youtu.be/PGkb_XK4Zw0

The online demo is at https://sco.azizcotrim.tech/basketrisk/index.html. It opens without a login and serves read requests only. To run the same read-only demo on your machine, `bash scripts/demo_up.sh --local` starts it at http://localhost:8080 (details in the [README, Local demo mode](https://github.com/AzizCotrim/sco-basket-risk-board#local-demo-mode)).

## Articles

- [From a Humid Dock to a Late Store Order](https://community.intersystems.com/post/humid-dock-late-store-order-following-bill-materials-supply-chain-orchestrator)
- [Portuguese translation](https://pt.community.intersystems.com/post/de-uma-doca-%C3%BAmida-um-pedido-de-loja-atrasado-seguindo-lista-de-materiais-no-supply-chain)

## Install

Three commands from a clean clone on Linux or WSL2: [README, Install](https://github.com/AzizCotrim/sco-basket-risk-board#install). The app's page on Open Exchange: https://openexchange.intersystems.com/package/sco-basket-risk-board

## IPM

The package `basket-risk-board` is published to the InterSystems community registry, version 1.0.2. IPM installed by `scripts/install_ipm.sh` has no repository configured, so in namespace `SC` run `zpm "repo -reset-defaults"` and then `zpm "install basket-risk-board"`. The package carries the app components only (no data, production hosts disabled); the remaining steps come from the repository: [README, Install with IPM](https://github.com/AzizCotrim/sco-basket-risk-board#install-with-ipm). On the mandatory SCO image IPM does not install as it is: the routine mapping `%IPM.*` of namespace `SC` points to `IRISSYS` and has to be redirected to `SC` first (the repository's `scripts/install_ipm.sh` does it), otherwise the installer fails with `ERROR #5770`.

## Data

All data the project adds is synthetic or derived, except the weather replay: recorded Open-Meteo history with dates shifted from 2025 to 2026. Open-Meteo free use is non-commercial. The CrunchCo dataset is downloaded at setup and is not part of the repository.
