---
last_mapped_commit: a0272bcd269124ef10195c72333246ee118aa53f
last_mapped_at: 2026-11-30
---
<!-- refreshed: 2026-11-30 -->
# Architecture

**Analysis Date:** 2026-11-30

**Status:** The repository is early-stage. No application code exists yet (no `src/`, no `web/`, no `BasketRisk` classes). This document separates **Existing** (present on disk) from **Planned** (specified in `CLAUDE.md` and `docs/contest-brief.md`, not yet written). Planned items must not be read as implemented.

## System Overview

Existing, as of this analysis:

```text
┌───────────────────────────────────────────────────────────────────┐
│                 Developer workstation (Docker)                     │
├──────────────────────────┬────────────────────────────────────────┤
│  setup.sh (bootstrap)    │  scripts/remap_dataset.py (ETL prep)    │
│  `setup.sh`              │  `scripts/remap_dataset.py`             │
└──────────┬───────────────┴───────────────────┬────────────────────┘
           │ clones + docker compose up        │ writes SC_Data-named CSVs
           ▼                                   ▼
┌──────────────────────────────┐   ┌──────────────────────────────────┐
│ SCO Community Edition (IRIS) │   │ Workbench sample-data folder     │
│ `sco-ce-setup/` (gitignored) │◄──│ `sco-workbench/SampleData/...`   │
│ ports 52773 / 1972, NS `SC`  │   │ (gitignored, loaded via UI)      │
└──────────────────────────────┘   └──────────────────────────────────┘
           ▲
           │ (SC_Data.* tables, Workbench UI on :3000)
┌──────────┴───────────────────────────────────────────────────────┐
│ SCO Workbench `sco-workbench/` (gitignored, third-party clone)   │
└──────────────────────────────────────────────────────────────────┘
```

Planned (not yet present): an ObjectScript package `BasketRisk` in `src/` running inside the SCO IRIS instance, exposing a Lot API and a static briefing page.

## Pattern Overview

**Overall (planned):** Interoperability production inside SCO. Each feature is a chain of Ensemble-style business hosts following the `.Service` → `.Process` → `.Operation` naming convention, with calculation logic delegated to Embedded Python.

**Key Characteristics (existing):**
- The repo itself is a thin wrapper: shell bootstrap, one Python data-prep script, a dataset, and docs. It contains no runtime service of its own.
- All runtime components (IRIS, SCO, Workbench) come from external images or clones that are gitignored and must not be edited.
- Data is the contract: the CSVs in `dataset/` are the source of truth, and `scripts/remap_dataset.py` adapts their headers to the `SC_Data` schema.

**Key Characteristics (planned, per `CLAUDE.md`):**
- Single package `BasketRisk`, one `.cls` per class, path mirrors package (`src/BasketRisk/Humidity/Service.cls` style).
- Business rules live in Process and Service classes, not in the REST layer.
- Parameterized SQL only.
- Embedded Python is restricted to the zone humidity index (`BasketRisk.Humidity.Risk`). Everything else is ObjectScript.
- Replay mode is the default data source for humidity; live forecast is opt-in by environment variable.

## Layers

**Bootstrap layer (existing):**
- Purpose: stand up SCO CE and the Workbench on a developer machine.
- Location: `setup.sh`
- Contains: Bash; clones `sco-ce-setup/` and `sco-workbench/`; `docker compose up`.
- Depends on: Docker, git, external GitHub repos (`intersystems-community/...`).
- Used by: developers on first run (`README.md` "Dev setup").

**Data-preparation layer (existing):**
- Purpose: rewrite contest CSV headers into `SC_Data` column names so the Workbench loader accepts them.
- Location: `scripts/remap_dataset.py`
- Contains: Python 3, stdlib `csv`, `pathlib`; mapping dicts `HEADER_MAP`, `SHIPMENT`, `ORDER`, `order_line()`, `shipment_line()`.
- Depends on: `dataset/*.csv` (read-only input).
- Used by: developers before "Load sample data" in the Workbench.

**Dataset layer (existing):**
- Purpose: the CrunchCo snapshot as of 2026-12-11 (per the contest brief, the file set is 17 CSVs; the Sam scenario is documented in `CONTEST_DESCRIPTION.md`).
- Location: `dataset/`
- Contains: `BOM.csv`, `products.csv`, `productInventory.csv`, `inventoryThresholds.csv`, `salesOrders.csv`, `salesOrderLines.csv`, `supplyShipments.csv`, `purchaseOrders.csv`, and others.
- Depends on: nothing. Must never be edited (`CLAUDE.md`).
- Used by: the remap script and, after remap, the SCO loader.

**Platform layer (external, existing):**
- Purpose: IRIS + SCO runtime, data tables `SC_Data.*`.
- Location: `sco-ce-setup/` (`docker-compose.yml` service `sco`, image `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`; service `webgateway`).
- Contains: IRIS namespace `SC`, durable data under `sco-ce-setup/external/`.
- Depends on: Docker.
- Used by: everything above; the planned `BasketRisk` package.
- Constraint: never edit files in this directory.

**Workbench layer (external, existing):**
- Purpose: SCO UI for loading sample data and running the AI Assistant (optional).
- Location: `sco-workbench/` (`backend/`, `frontend/`, `SampleData/`).
- Depends on: the SCO platform layer.
- Constraint: never edit files in this directory.

**BasketRisk application layer (planned, absent):**
- Purpose: Humidity risk pipeline, issue management, Lot API, Monday briefing.
- Planned location: `src/BasketRisk/` (ObjectScript), `src/` (Embedded Python module `BasketRisk.Humidity.Risk`), `web/index.html` (briefing), `data/zones.csv`, `data/sensor-readings.csv`, generator in `scripts/`.
- Depends on: SCO `SC_Data.*` tables, SCO KPI/issue APIs, Open-Meteo history/forecast (no API key).

## Data Flow

### Existing: dataset preparation

1. Developer runs `python3 scripts/remap_dataset.py dataset "sco-workbench/SampleData/CrunchCo Holiday Rush"` (`scripts/remap_dataset.py`, usage in its docstring).
2. Each CSV is read, headers renamed via `HEADER_MAP` / `SHIPMENT` / `ORDER` mappings, and columns with `None` dropped.
3. Output is written to the Workbench sample folder.
4. Developer loads it through Workbench → Load sample data into `SC_Data.*`.

### Existing: environment bootstrap

1. `setup.sh` clones or updates `sco-ce-setup/` and runs `docker compose -f sco-ce-setup/docker-compose.yml up -d` (`sco-ce-setup/docker-compose.yml`).
2. Clones/updates `sco-workbench/`, copies `.env.example` to `.env` if missing, runs `docker compose up -d --build` there (or installs from source with `--dev`).
3. Management Portal at `localhost:52773`, Workbench at `localhost:3000`.

### Planned: humidity alert (replay default)

1. `BasketRisk.Humidity.Service` reads a weather series: recorded Open-Meteo history (replay, default) or live forecast when an environment variable says so.
2. `BasketRisk.Humidity.Process` computes, per zone, the estimated relative humidity via `BasketRisk.Humidity.Risk` (Embedded Python), using outside dew point, zone temperature and draft factor.
3. Process applies the decided rule: alert at ≥ 50% RH, critical at ≥ 60%, an event being 2 consecutive hours above the limit.
4. `BasketRisk.Issue.Operation` opens, updates severity in place (alert → critical), or closes one issue per zone in SCO.
5. Impact: the issue lists exposed soft-product lots → dependent baskets (`BOM.csv`) → open sales orders.

### Planned: lot and packable queries

1. `GET /lots/next?item=` → `BasketRisk.API.Lots` → SQL over `SC_Data` for the earliest-expiring usable lot (excludes expired and lots expiring within 21 days, per the brief's decision 7 for `packable`).
2. `GET /baskets/{id}/packable` → BOM lookup → per-component best lot and the number of baskets buildable today.

### Planned: Monday briefing

1. `web/index.html` served by IRIS, four KPIs (on-time supplier delivery, share of stock expiring, late orders, open issues), each linking to affected baskets.

**State Management:**
- Existing: none in the repo. State lives in the SCO/IRIS database and in `sco-ce-setup/external/` (durable data).
- Planned: issue state (open/severity/closed) is stored in SCO issues, not in a separate store. "Today" is a configurable constant defaulting to 2026-12-11.

## Key Abstractions

**Dataset CSV contract:**
- Purpose: the bridge between contest data and SCO schema.
- Examples: `dataset/BOM.csv`, `dataset/salesOrders.csv`
- Pattern: source files are immutable; a remapped copy is generated.

**Header mapping tables:**
- Purpose: declarative renames and drops per file.
- Examples: `scripts/remap_dataset.py` (`HEADER_MAP`, `SHIPMENT`, `ORDER`)
- Pattern: dict of `{contest header: SCO column | None}`.

**Interop host triplet (planned):**
- Purpose: separate inbound data, business rule and outbound action.
- Examples (planned): `BasketRisk.Humidity.Service`, `BasketRisk.Humidity.Process`, `BasketRisk.Issue.Operation`
- Pattern: `.Service` ingests, `.Process` decides, `.Operation` acts on SCO.

**Embedded Python calculator (planned):**
- Purpose: the zone humidity index, the only Python in the runtime.
- Examples (planned): `BasketRisk.Humidity.Risk`
- Pattern: pure function of dew point, zone temperature and draft factor; called from ObjectScript.

## Entry Points

**`setup.sh` (existing):**
- Location: `/home/aziz/projects/sco-basket-risk-board/setup.sh`
- Triggers: developer run `./setup.sh` or `./setup.sh --dev`.
- Responsibilities: bootstrap SCO CE and Workbench.

**`scripts/remap_dataset.py` (existing):**
- Location: `scripts/remap_dataset.py`
- Triggers: manual, before loading sample data.
- Responsibilities: produce SCO-compatible CSVs.

**Management Portal and SQL endpoint (existing, external):**
- Location: `http://localhost:52773/csp/sys/...?$NAMESPACE=SC`, superserver `localhost:1972`.
- Triggers: developer or judge.

**Planned:** `BasketRisk.API.Lots` REST endpoints (`/lots/next`, `/baskets/{id}/packable`), `web/index.html` briefing, `BasketRisk.Humidity.Service` (scheduled production host).

## Architectural Constraints

- **Threading:** Not applicable in the repo. Planned: IRIS interop production handles concurrency; no custom threads.
- **Global state:** None in the repo. Planned: "today" constant must be a single configurable value, not duplicated.
- **Circular imports:** Not applicable (no code).
- **Language split:** Embedded Python only for the humidity index. Do not move other logic into Python (`CLAUDE.md`, brief section 6).
- **Immutable inputs:** `dataset/` and `sco-ce-setup/`, `sco-workbench/` must not be edited.
- **No API keys:** everything must run without a key (brief section 6).
- **Synthetic data:** new zone and sensor data is synthetic and must be declared in the README.

## Anti-Patterns

### Editing vendored or cloned runtime code

**What happens:** Changes would go into `sco-ce-setup/` or `sco-workbench/`.
**Why it's wrong:** Both are gitignored clones recreated by `setup.sh`; changes are lost and break the mandated image setup.
**Do this instead:** Put all project code at the repo root under `src/`, `web/`, `scripts/`, `data/`.

### Business rules in the REST layer

**What happens (planned risk):** Lot selection or packable logic written inside the `BasketRisk.API.Lots` handler.
**Why it's wrong:** Violates the `CLAUDE.md` convention and cannot be reused by the briefing or issue flows.
**Do this instead:** Put the rule in a Process or helper class; the REST class only maps HTTP to calls.

### Hard-coded thresholds in Python or ObjectScript

**What happens (planned risk):** 50 / 60 % or the 21-day window repeated as literals.
**Why it's wrong:** The thresholds are author decisions (brief section 5) that may change; duplicated literals drift.
**Do this instead:** Define each threshold once, with the decision reference in a comment.

## Error Handling

**Strategy (existing):** `setup.sh` runs with `set -e` and exits early on missing Docker or git. `remap_dataset.py` relies on Python exceptions.

**Patterns (planned):**
- Process classes decide the issue action; Operation classes only call SCO and return status.
- Missing weather data falls back to replay, never to a failed build.

## Cross-Cutting Concerns

**Logging:** Not detected in the repo. Planned: use SCO/Ensemble logging through the production.
**Validation:** Existing: header validation only through the remap mapping. Planned: parameterized SQL for all input (`item=`, `{id}`).
**Authentication:** Existing: none in the repo. SCO login `superuser` / `SYS` is a local development default documented in `README.md`. Planned: read-only user and replay mode for the online demo (brief decision 9).

---

*Architecture analysis: 2026-11-30*
