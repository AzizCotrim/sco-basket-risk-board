---
last_mapped_commit: a0272bcd269124ef10195c72333246ee118aa53f
last_mapped_at: 2026-11-30
---
# Technology Stack

**Analysis Date:** 2026-11-30

## Status Note

The repository is early-stage. No ObjectScript (`src/`), Embedded Python, or `web/` code exists yet. Items below are marked **[Existing]** (present in the repo or environment now) or **[Planned]** (specified in `CLAUDE.md` and `docs/contest-brief.md`, not yet written).

## Languages

**Primary:**
- ObjectScript - **[Planned]** all application logic in package `BasketRisk` under `src/` (one `.cls` per class; path mirrors package). Business rules go in `*.Process` / `*.Service` classes, not the REST layer.
- Embedded Python - **[Planned]** only the zone humidity index in `BasketRisk.Humidity.Risk`. Everything else stays in ObjectScript (`CLAUDE.md`, `docs/contest-brief.md` section 6).

**Secondary:**
- Python 3 - **[Existing]** `scripts/remap_dataset.py` (CSV header remapping for the SCO loader, stdlib only: `csv`, `sys`, `pathlib`). **[Planned]** synthetic sensor/zone data generator in `scripts/`.
- Bash - **[Existing]** `setup.sh` (clones and starts SCO CE and the Workbench; requires `docker` and `git`).
- HTML/JavaScript - **[Planned]** Monday briefing `web/index.html`, served by IRIS.
- Markdown - **[Existing]** `README.md`, `CONTEST_DESCRIPTION.md`, `CLAUDE.md`, `docs/contest-brief.md`.
- Data files - **[Existing]** 17 CSVs in `dataset/` (contest snapshot, read-only; never edit). **[Planned]** `data/zones.csv`, `data/sensor-readings.csv`.

## Runtime

**Environment:**
- InterSystems IRIS, shipped inside the SCO Community Edition image `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3` (mandatory; never change). **[Existing: environment]**
- Namespace `SC`. Data tables `SC_Data.*`.
- Embedded Python runs in the IRIS runtime. Version is whatever the pinned SCO image ships; verify with `write $zv` and a `python` probe before relying on it. Not yet verified in this repo.
- Node.js 22 (`sco-workbench/.nvmrc`), used only by the Workbench, not by this project. **[Existing: environment]**

**Package Manager:**
- None for this project. No `package.json`, `requirements.txt`, or `module.xml` exists yet. The IPM `module.xml` is OPTIONAL per the brief.
- Lockfile: Not applicable.
- The Workbench (`sco-workbench/`, gitignored clone) uses npm workspaces with a `package-lock.json`. Do not modify it.

## Frameworks

**Core:**
- SCO (Supply Chain Orchestrator) 2026.1-1.7.3 - supply chain data model, Business KPIs, Issues, Analytics cubes, Data Integration pipelines, production hosts. **[Existing: environment]**
- Interoperability (Ens.* productions) - `.Service` / `.Process` / `.Operation` naming for the humidity pipeline. **[Planned]**
- IRIS REST API (`%CSP.REST` or equivalent) - Lot API `GET /lots/next?item=` and `GET /baskets/{id}/packable`. **[Planned]**
- Analytics cube and Dashboard - Monday briefing KPIs. **[Planned]**

**Testing:**
- Not detected. No test framework configured. Planned: a scored evaluation of about 10 humidity scenarios and about 10 lot queries, with expected results recorded before running and checked against independent SQL (`docs/contest-brief.md` item 7). Format not yet decided.

**Build/Dev:**
- Atelier REST compile - **[Planned]** via `sco-workbench/backend/.claude/skills/compile-class/SKILL.md`.
- Compile/load in the container: `$system.OBJ.LoadDir("/tmp/src","ck",.err,1)` after `docker cp src/. sco-ce-setup-sco-1:/tmp/src` (`CLAUDE.md`). **[Existing: documented]**
- Docker Compose - runs SCO CE and the Workbench. **[Existing]** `sco-ce-setup/docker-compose.yml` (cloned), `sco-workbench/docker-compose.yml` (cloned).

## Key Dependencies

**Critical (project-level, planned):**
- SCO data model - custom objects and attributes via the scmodel API (create-only). Reference: `sco-workbench/backend/.claude/skills/data-model/SKILL.md`. **[Planned]**
- Business KPIs and Issues - reference: `.../kpi/SKILL.md`. **[Planned]**
- Analytics cubes - reference: `.../cube/SKILL.md`. **[Planned]**
- Data Integration - reference: `.../data-integration/SKILL.md`. **[Planned]**
- Production management (Ens.* APIs) - reference: `.../manage-production/SKILL.md`. **[Planned]**

**Infrastructure (environment, [Existing]):**
- `sco-ce-setup` image `intersystems/webgateway:2026.1` - exposes the Management Portal and REST on port 52773.
- SCO Workbench (Docker image `sco-workbench:mvp`, built from `sco-workbench/Dockerfile`) - Ubuntu 24.04, Node 22.20.0, Express 5, Angular 21, `better-sqlite3`, `pg`, `@intersystems/intersystems-iris-native`, and a JDK for JDBC helpers. Clone only; not part of this repo's code.

**Data sources (planned, no API key):**
- Open-Meteo - historical archive API used for the replay file (20/11–11/12/2026), and the forecast API for live mode via an environment variable. No key; free use is non-commercial (`docs/contest-brief.md` decision 5). **[Planned]**

## Configuration

**Environment:**
- No `.env` is committed. `.gitignore` excludes `sco-workbench/`, `sco-ce-setup/`, `.DS_Store`, and `__pycache__/`.
- The SCO CE compose sets `ISC_DATA_DIRECTORY=/external/dur` and mounts `./external` (inside `sco-ce-setup/`). Host directory must be owned by `51773:51773` before first `up`.
- Planned env vars (names not yet fixed): live weather mode toggle; "today" date override (default `2026-12-11`, decision 6). Nothing may require an API key to run.
- Default SCO login is `superuser` (see `CLAUDE.md`, Environment table). One-time fix on fresh `external/dur`: `do ##class(Security.Users).UnExpireUserPasswords("*")` in `%SYS`.

**Build:**
- `setup.sh` - root orchestration. Flags: none (Docker Workbench) or `--dev` (source install, Node 22 via nvm).
- `.vscode/settings.json` - excludes `sco-ce-setup/external/**` and `sco-workbench/**` from watchers and search.
- No `.editorconfig`, linter, or formatter config detected.

## Platform Requirements

**Development:**
- Docker (with `compose`) and git, both required by `setup.sh`.
- Node 22 only for `./setup.sh --dev`.
- Linux note: `sco-ce-setup/external` needs ownership `51773:51773`.
- Hardware sizing: planned to be determined with `docker stats` on the local environment (decision 9).

**Production (planned):**
- Demo host: a cheap VPS with an own domain, running the same SCO CE image and a read-only demo user with replay mode (`docs/contest-brief.md` decision 9). Online demo is OPTIONAL; if no server by 15/12 it drops.
- Repository: `AzizCotrim/sco-basket-risk-board`, private until submission.

---

*Stack analysis: 2026-11-30*
