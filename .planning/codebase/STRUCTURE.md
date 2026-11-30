---
last_mapped_commit: a0272bcd269124ef10195c72333246ee118aa53f
last_mapped_at: 2026-11-30
---
# Codebase Structure

**Analysis Date:** 2026-11-30

**Status:** Early-stage. Only bootstrap, data, docs and one script exist. Directories marked **(planned)** are specified in `CLAUDE.md` and `docs/contest-brief.md` but do not exist yet.

## Directory Layout

```
sco-basket-risk-board/                 [project root, git repo, branch main]
├── .git/                              # git metadata
├── .gitignore                         # ignores sco-workbench/, sco-ce-setup/, .DS_Store, __pycache__/
├── .planning/                         # GSD planning state
│   ├── config.json                    # GSD workflow settings (untracked)
│   └── codebase/                      # codebase map documents (this folder)
├── .vscode/
│   └── settings.json                  # excludes clones from watcher and search
├── CLAUDE.md                          # project instructions for agents (read first)
├── CONTEST_DESCRIPTION.md             # official contest task and rules
├── LICENSE                            # repo license
├── README.md                          # project README (currently the contest index)
├── setup.sh                           # bootstrap: SCO CE + Workbench
├── dataset/                           # CrunchCo CSVs, read-only input (17 files)
├── docs/
│   └── contest-brief.md               # scope, MVP, decisions, deadlines
├── scripts/
│   └── remap_dataset.py               # header remap for SCO loader
├── sco-ce-setup/                      # GITIGNORED clone, do not edit
├── sco-workbench/                     # GITIGNORED clone, do not edit
├── src/                               # (planned) ObjectScript package BasketRisk
├── web/                               # (planned) web/index.html Monday briefing
└── data/                              # (planned) zones.csv, sensor-readings.csv
```

## Directory Purposes

**`.planning/`:**
- Purpose: GSD state, phase discussions, and the codebase map.
- Contains: `config.json` (untracked at analysis time), `codebase/*.md`.
- Key files: `.planning/codebase/ARCHITECTURE.md`, `.planning/codebase/STRUCTURE.md`.
- Committed: `config.json` has `commit_docs: true`, so the planning docs are meant to be committed.

**`docs/`:**
- Purpose: decisions and scope that agents must follow.
- Contains: Markdown in Portuguese (brief) — the brief itself is an input for GSD, the code and README must be English.
- Key files: `docs/contest-brief.md` (MVP list, decisions 1–9, phase table, deadlines).

**`dataset/`:**
- Purpose: CrunchCo Distribution data snapshot as of 2026-12-11, covering 2026-11-20 to 2027-01-31.
- Contains: `BOM.csv`, `carriers.csv`, `customers.csv`, `demandPlan.csv`, `inventoryThresholds.csv`, `locations.csv`, `productInventory.csv`, `products.csv`, `purchaseOrderLines.csv`, `purchaseOrders.csv`, `salesOrderLines.csv`, `salesOrders.csv`, `salesShipmentLines.csv`, `salesShipments.csv`, `suppliers.csv`, `supplyShipmentLines.csv`, `supplyShipments.csv`.
- Key files: `dataset/BOM.csv` (cookbook link between baskets and components), `dataset/productInventory.csv` (lots).
- Committed: yes. Must never be edited; use `scripts/remap_dataset.py` for the SCO copy.
- Note: the files use friendly headers (e.g. `LocationId`, `bomid`) that the SCO loader rejects.

**`scripts/`:**
- Purpose: developer tooling outside the runtime.
- Contains: `remap_dataset.py` (existing). Planned: a synthetic sensor-data generator for the humidity dataset (brief decision 3, MVP item 3).
- Key files: `scripts/remap_dataset.py`.

**`sco-ce-setup/` (gitignored):**
- Purpose: clone of the SCO Community Edition setup example. Provides `docker-compose.yml` (service `sco`, service `webgateway`) and `external/` (durable IRIS data, owned by `51773:51773`).
- Generated: yes, by `setup.sh`.
- Committed: no.
- Rule: never edit files inside.

**`sco-workbench/` (gitignored):**
- Purpose: clone of the SCO Workbench. Contains `backend/` (Node, with JDBC helper, `.claude/skills/` SCO references), `frontend/` (Angular), `SampleData/` (where the remapped CSVs are written), `docker-compose.yml`, `Dockerfile`, `.env.example`.
- Generated: yes, by `setup.sh`.
- Committed: no.
- Rule: never edit files inside. SCO API references are in `sco-workbench/backend/.claude/skills/*/SKILL.md` and must be read before writing SCO code.

**`src/` (planned):**
- Purpose: all ObjectScript (and the one Embedded Python module) for package `BasketRisk`.
- Convention: one `.cls` per class; path mirrors package, so `BasketRisk.Humidity.Service` lives at `src/BasketRisk/Humidity/Service.cls`.
- Loaded by: `docker cp src/. sco-ce-setup-sco-1:/tmp/src` then `$system.OBJ.LoadDir("/tmp/src","ck",.err,1)` (`CLAUDE.md`).

**`web/` (planned):**
- Purpose: the Monday briefing page served by IRIS.
- Key file (planned): `web/index.html`.

**`data/` (planned):**
- Purpose: project-owned synthetic data for the humidity feature.
- Key files (planned): `data/zones.csv`, `data/sensor-readings.csv`, plus the Open-Meteo replay recording used by the replay source.

## Key File Locations

**Entry Points:**
- `setup.sh`: one-step dev bootstrap (SCO CE + Workbench).
- `scripts/remap_dataset.py`: dataset header remap.
- `src/` (planned): production classes and Lot API.

**Configuration:**
- `CLAUDE.md`: project conventions, environment table, commands.
- `.planning/config.json`: GSD workflow settings.
- `.vscode/settings.json`: editor excludes for clones.
- `.gitignore`: excludes clones and caches.
- `sco-workbench/.env.example` and `sco-ce-setup/docker-compose.yml`: external config, read-only from this repo's perspective.

**Core Logic (existing):**
- `scripts/remap_dataset.py`: the only executable project logic.

**Core Logic (planned):**
- `src/BasketRisk/Humidity/Service.cls`, `src/BasketRisk/Humidity/Process.cls`, `src/BasketRisk/Humidity/Risk.py` (Embedded Python; exact name per `BasketRisk.Humidity.Risk`), `src/BasketRisk/Issue/Operation.cls`, `src/BasketRisk/API/Lots.cls`.

**Testing:**
- Not detected. Planned: an evaluation set of about 10 humidity scenarios and 10 lot queries, with expected results recorded before running (brief item 7). No location decided yet.

**Documentation:**
- `README.md`: currently a contest index; must become the judges' README (tagline, TL;DR, "For judges: two minutes", demo steps, criteria table, Bonus Table) per `CLAUDE.md`.
- `CONTEST_DESCRIPTION.md`: official rules.
- `docs/contest-brief.md`: internal scope.

## Naming Conventions

**Files:**
- Root documents: `UPPERCASE.md` for project-level docs (`CLAUDE.md`, `README.md`, `LICENSE`); `CONTEST_DESCRIPTION.md`.
- Planning docs: `UPPERCASE.md` in `.planning/codebase/`.
- Dataset: `camelCase.csv` (e.g. `salesOrderLines.csv`, `productInventory.csv`), except `BOM.csv`.
- Scripts: `snake_case.py` (`remap_dataset.py`), `kebab-case.sh` style not used; the bootstrap is `setup.sh`.
- Planned `.cls` files: `PascalCase.cls` mirroring package path.

**Directories:**
- Repo folders: lowercase, single word (`dataset`, `docs`, `scripts`, `src`, `web`, `data`).
- Vendor clones: `sco-*` prefix, gitignored.

**Classes (planned):**
- Package `BasketRisk`, sub-packages by feature: `Humidity`, `Issue`, `API`.
- Interop hosts: `<Feature>.Service`, `<Feature>.Process`, `<Feature>.Operation`.

**Python identifiers (existing):**
- `remap_dataset.py` uses `UPPER_SNAKE_CASE` for module-level mapping constants (`HEADER_MAP`, `SHIPMENT`, `ORDER`) and `snake_case` functions (`order_line`, `shipment_line`).

## Where to Add New Code

**New humidity behaviour (service, process, operation):**
- Primary code: `src/BasketRisk/Humidity/` (`Service.cls`, `Process.cls`).
- Zone index (Python only): `src/BasketRisk/Humidity/Risk.py` or the Embedded Python module the brief names `BasketRisk.Humidity.Risk`.
- Tests / evaluation: a dedicated folder to be decided in the phase 2 discuss; do not place under `dataset/`.

**New SCO issue logic:**
- Implementation: `src/BasketRisk/Issue/Operation.cls`.
- Business rule (when to open, escalate, close): `src/BasketRisk/Issue/` Process class, not in the operation.

**New REST endpoint:**
- Implementation: `src/BasketRisk/API/Lots.cls` (thin mapping only).
- Rule logic: a Process or helper class in `src/BasketRisk/`, never in the REST class.

**New briefing page content:**
- Primary file: `web/index.html`.

**New synthetic data:**
- Files: `data/zones.csv`, `data/sensor-readings.csv`.
- Generator: `scripts/` (new script, Python or other, documented in README as synthetic).

**New remap rules for dataset headers:**
- Edit `scripts/remap_dataset.py` (`HEADER_MAP`, `SHIPMENT`, `ORDER`). Never edit `dataset/`.

**Utilities:**
- Shared ObjectScript helpers: `src/BasketRisk/` under a feature-neutral sub-package (e.g. `src/BasketRisk/Util/`) when a second feature needs them. None exist yet.

## Special Directories

**`sco-ce-setup/` and `sco-workbench/`:**
- Purpose: external runtime clones.
- Generated: Yes (by `setup.sh`).
- Committed: No (gitignored).

**`sco-ce-setup/external/`:**
- Purpose: durable IRIS data directory, must exist and be owned by `51773:51773` before the first `up` (`CLAUDE.md`).
- Generated: Yes (at runtime).
- Committed: No.

**`sco-workbench/SampleData/CrunchCo Holiday Rush/`:**
- Purpose: destination of `scripts/remap_dataset.py` output.
- Generated: Yes.
- Committed: No (inside gitignored clone).

**`.planning/codebase/`:**
- Purpose: codebase map used by GSD planning and execution.
- Generated: Yes (by `/gsd-map-codebase`).
- Committed: Yes (`commit_docs: true`).

---

*Structure analysis: 2026-11-30*
