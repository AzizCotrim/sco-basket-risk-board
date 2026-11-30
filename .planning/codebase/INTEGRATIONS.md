---
last_mapped_commit: c9333b457eb2c95c0b068a7d8b9735850e7907a9
last_mapped_at: 2026-11-30
---
# External Integrations

**Analysis Date:** 2026-11-30
**State:** Environment integrations are running; none of our own code integrates with them yet.

## SCO (InterSystems Supply Chain Orchestrator CE)
- Data tables `SC_Data.*` (`ProductInventory`, `BOM`, `SupplyShipment`, ...) in namespace `SC`.
- Login `superuser` / `SYS`. Container password defaults expire; fix with `Security.Users.UnExpireUserPasswords("*")` in `%SYS` (see `CLAUDE.md`).
- Planned use: create/update/close one issue per zone via `BasketRisk.Issue.Operation`; custom data-model objects for zones/readings (create-only `scmodel` API); a Business KPI + cube for on-time supplier delivery. Not started (phase 1 "SCO spike" is first).
- SCO-specific skills to read before coding: `sco-workbench/backend/.claude/skills/{manage-production,data-model,kpi,cube,data-integration,compile-class}/SKILL.md`.

## SCO Workbench
- Cloned by `setup.sh`, used to load the remapped CSVs (Load sample data). Not edited.

## Open-Meteo
- Planned weather source (no key). Default is a recorded replay (20/11–11/12/2026, Harrisburg PA 40.264070, -76.795410); live mode by env var. Free tier is non-commercial; README must say so.

## Data loading path
`dataset/*.csv` (friendly headers) → `scripts/remap_dataset.py` → `sco-workbench/SampleData/CrunchCo Holiday Rush/` → Workbench "Load sample data" → `SC_Data.*`.

## Auth / webhooks / DB
- None of our own. Only the SCO login above.
