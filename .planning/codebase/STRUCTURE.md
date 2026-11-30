---
last_mapped_commit: c9333b457eb2c95c0b068a7d8b9735850e7907a9
last_mapped_at: 2026-11-30
---
# Codebase Structure

**Analysis Date:** 2026-11-30

```
.
├── CLAUDE.md                  # env, commands, conventions (read first)
├── CONTEST_DESCRIPTION.md     # official tasks/rules (53 lines)
├── README.md                  # still the contest template README (31 lines)
├── LICENSE
├── setup.sh                   # starts SCO CE + Workbench (clones both)
├── dataset/                   # 17 contest CSVs, friendly headers; never edit
├── docs/contest-brief.md      # scope MVP/OPTIONAL/OUT, 9 decisions, deadlines (PT-BR)
├── scripts/remap_dataset.py   # rewrites CSV headers to SC_Data column names
├── .planning/                 # GSD (config.json, codebase/)
├── .vscode/settings.json
├── sco-ce-setup/              # gitignored clone, do not edit
└── sco-workbench/             # gitignored clone, do not edit
```

## Not yet created (planned)
`src/BasketRisk/**` (one `.cls` per class, path mirrors package), `web/index.html`, `data/zones.csv`, `data/sensor-readings.csv`, generator in `scripts/`, tests/evaluation, `docker-compose` for our app, `module.xml` (optional).

## Dataset (rows excluding header)
carriers 3 · customers 10 · suppliers 6 · locations 17 · products 24 · BOM 39 · demandPlan 38 · inventoryThresholds 24 · productInventory 120 · salesOrders 3620 · salesOrderLines 7161 · salesShipments 4204 · salesShipmentLines 6625 · purchaseOrders 1510 · purchaseOrderLines 2974 · supplyShipments 1777 · supplyShipmentLines 2786.

## Naming
Package `BasketRisk`; interop classes `.Service` / `.Process` / `.Operation`. Code, comments, README, commits in English.
