---
last_mapped_commit: c9333b457eb2c95c0b068a7d8b9735850e7907a9
last_mapped_at: 2026-11-30
---
# Architecture

**Analysis Date:** 2026-11-30
**State:** Nothing implemented. This is the **target** architecture from `CLAUDE.md` and `docs/contest-brief.md`, to be confirmed phase by phase.

## Pattern
InterSystems IRIS interoperability production plus a REST dispatch class and a static web page, all in package `BasketRisk`, running inside the SCO container (namespace `SC`).

## Planned layers
1. **Humidity production** (`BasketRisk.Humidity.Service` → `.Process` → `BasketRisk.Issue.Operation`)
   - Service reads weather (replay by default, live by env var).
   - Process applies zone rules; the RH index is computed in Embedded Python (`BasketRisk.Humidity.Risk`). Alert ≥ 50% RH, critical ≥ 60%, event = 2 h above threshold (adjustable). Business rules live here, not in REST.
   - Operation opens/updates/closes one SCO issue per zone; severity escalates in the same issue.
2. **Impact join**: exposed soft-product lots → baskets (via `BOM`) → open sales orders. Soft components: PART001, PART003, PART004, PART005, PART006.
3. **Lot API** `BasketRisk.API.Lots`: `GET /lots/next?item=`, `GET /baskets/{id}/packable` (good stock only: excludes expired, ≤21 days to expiry, and lots in zones with open issues).
4. **Monday briefing** `web/index.html`: 4 KPIs (on-time by supplier, % expiring, late orders, open issues) linking to affected baskets.
5. **Data**: SC_Data tables from the dataset + synthetic custom objects (zones, sensor readings, lot→zone link).

## Data flow
weather → Service → Process (Python RH index per zone) → threshold/duration check → Operation → SCO issue (lots → baskets → orders). Lot API and briefing read the same tables.

## Constraints
- Decisions (thresholds, durations, zone factors, soft list, KPI definitions) belong to the author; never invent them.
- Parameterized SQL only. "Today" fixed at 2026-12-11, configurable.

## Entry points today
`setup.sh`, `scripts/remap_dataset.py`. No production, no REST, no web.
