---
last_mapped_commit: c9333b457eb2c95c0b068a7d8b9735850e7907a9
last_mapped_at: 2026-11-30
---
# Technology Stack

**Analysis Date:** 2026-11-30
**State:** Pre-implementation. No ObjectScript, Python-in-IRIS or web code exists yet; this document records the fixed environment and the planned stack.

## Languages
| Language | Where | Status |
|---|---|---|
| ObjectScript | `src/BasketRisk/**` (package `BasketRisk`) | Planned, `src/` does not exist yet |
| Embedded Python | `BasketRisk.Humidity.Risk` only (zone RH index) | Planned |
| Python 3 (stdlib only) | `scripts/remap_dataset.py` | Done (142 lines) |
| Bash | `setup.sh` (56 lines) | Done |
| HTML/JS | `web/index.html` (Monday briefing, served by IRIS) | Planned, `web/` does not exist yet |

## Runtime / platform
- InterSystems SCO Community, image `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3` (mandatory, never change).
- Container `sco-ce-setup-sco-1`, namespace `SC`, superserver 1972, portal 52773. Also a `webgateway` container.
- SCO Workbench at http://localhost:3000 (container `sco-workbench-workbench-1`). Node 22 only needed for `./setup.sh --dev`.
- Docker + git are the only host prerequisites.

## Dependencies
- No package manifest in the repo (no package.json, requirements.txt, module.xml). `scripts/remap_dataset.py` imports only `csv`, `sys`, `pathlib`.
- Planned optional: IPM `module.xml` (OPTIONAL scope in `docs/contest-brief.md`).

## External data
- Open-Meteo (no API key): replay recorded from the history API is the default; live forecast API selected by environment variable. See `INTEGRATIONS.md`.

## Configuration
- `.planning/config.json` (GSD; profile `balanced`, `commit_docs: true`). Note `claude_md_path` is `./.claude/CLAUDE.md` but the real file is `CLAUDE.md` at the repo root.
- `.vscode/settings.json` excludes `sco-ce-setup/` and `sco-workbench/` from watching, search and git scan.
- `.gitignore`: `sco-workbench/`, `sco-ce-setup/`, `.DS_Store`, `__pycache__/`.
- "Today" = 2026-12-11, to be configurable (not implemented).
