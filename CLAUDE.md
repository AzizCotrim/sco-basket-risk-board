# CLAUDE.md — sco-basket-risk-board

Entry for the InterSystems Programming Contest 50 "Holiday Rush Supply Chain".
Built with GSD. Read this file before planning or writing any code.

## What we are building
**Basket Risk Board**: every one of Sam's problems (CrunchCo Distribution warehouse manager)
becomes "which gift baskets and which store orders are at risk this week", linked through `BOM.csv`.
Judges' question: *would Sam use this on a December Monday morning?*

**Scope, phases and the author's decisions live in `docs/contest-brief.md`** (MVP / OPTIONAL / OUT,
the 9 decisions, deadlines). GSD planning files in `.planning/` record each phase's discuss.
This file only holds the environment, commands and conventions.

Core of the MVP, in one line each:
- Humidity production `BasketRisk.Humidity.Service` → `.Process` → `BasketRisk.Issue.Operation`,
  replay mode ON by default, one SCO issue per zone (alert ≥ 50% RH, critical ≥ 60%).
- Zone RH index in **Embedded Python** (`BasketRisk.Humidity.Risk`); everything else in ObjectScript.
- Issue lists exposed soft-product lots → baskets (via BOM) → open sales orders.
- Lot API `BasketRisk.API.Lots`: `GET /lots/next?item=`, `GET /baskets/{id}/packable`.
- Monday briefing `web/index.html` with 4 KPIs. "Today" = 2026-12-11, configurable.

**Decisions belong to the human author.** Never invent or change thresholds, durations, zone
factors, soft-product lists or KPI definitions. If the brief or the phase CONTEXT.md does not
answer it, ask.

## Environment (already running)
| Thing | Value |
|---|---|
| SCO image (mandatory, never change) | `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3` |
| SCO container | `sco-ce-setup-sco-1` (compose: `sco-ce-setup/docker-compose.yml`) |
| Namespace | `SC` |
| Login | `superuser` / `SYS` |
| Management Portal | http://localhost:52773/csp/sys/%25CSP.Portal.Home.zen?$NAMESPACE=SC |
| Superserver | `localhost:1972` |
| SCO Workbench | http://localhost:3000 (compose: `sco-workbench/docker-compose.yml`) |
| Data tables | `SC_Data.*` (e.g. `SC_Data.ProductInventory`, `SC_Data.BOM`, `SC_Data.SupplyShipment`) |

`sco-ce-setup/` and `sco-workbench/` are clones made by `setup.sh` and are gitignored.
**Never edit files inside them.** Our code lives at the repo root.

### Commands
```bash
# status / logs
docker ps --format "table {{.Names}}\t{{.Status}}"
docker compose -f sco-ce-setup/docker-compose.yml logs sco | tail -50

# ObjectScript terminal (non-interactive)
docker exec -i sco-ce-setup-sco-1 iris session iris -U SC <<'EOF'
write $zv,!
halt
EOF

# run a SQL query
docker exec -i sco-ce-setup-sco-1 iris session iris -U SC <<'EOF'
do ##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) FROM SC_Data.ProductInventory").%Display()
halt
EOF

# load + compile our classes (src/ is NOT mounted in the container, so copy first)
docker cp src/. sco-ce-setup-sco-1:/tmp/src
docker exec -i sco-ce-setup-sco-1 iris session iris -U SC <<'EOF'
do $system.OBJ.LoadDir("/tmp/src","ck",.err,1)
halt
EOF
```
Always compile after changing a class and read the output. Never report success without it.

### Gotchas already solved (keep them in the bootstrap)
- **Password expiry**: the image ships with expired default passwords. Fix, needed on every fresh
  `external/dur`:
  `do ##class(Security.Users).UnExpireUserPasswords("*")` in namespace `%SYS`.
- **Linux data dir permission**: `sco-ce-setup/external` must exist and be owned by `51773:51773`
  before the first `up`, otherwise IRIS cannot write its durable data.
- **Dataset headers**: the contest CSVs are not in the repo. `bash scripts/fetch_dataset.sh` downloads
  them to `build/download/dataset/`; their friendly headers are rejected by the SCO loader, so
  `scripts/remap_dataset.py` rewrites them to SC_Data column names (output in `build/sco-data/`).
  `scripts/bootstrap.sh` loads them. Never edit the downloaded CSVs.

## SCO reference — read before touching SCO APIs
The Workbench ships SCO-specific skills. Read the relevant one before planning code that uses
issues, KPIs, cubes, the data model or the production — do not guess SCO APIs:
- `sco-workbench/backend/.claude/skills/manage-production/SKILL.md` — add/configure/enable hosts (Ens.* APIs)
- `sco-workbench/backend/.claude/skills/data-model/SKILL.md` — custom objects/attributes (scmodel API, create-only)
- `sco-workbench/backend/.claude/skills/kpi/SKILL.md` — Business KPIs, thresholds, issues
- `sco-workbench/backend/.claude/skills/cube/SKILL.md` — Analytics cubes
- `sco-workbench/backend/.claude/skills/data-integration/SKILL.md` — ingestion pipelines
- `sco-workbench/backend/.claude/skills/compile-class/SKILL.md` — Atelier REST compile
- `CONTEST_DESCRIPTION.md` — official tasks and rules

If something about SCO is still unknown after reading these, stop and ask instead of inventing.

## Conventions
- ObjectScript package `BasketRisk`, sources in `src/` (one `.cls` per class, path mirrors package).
- Interop naming: `.Service` / `.Process` / `.Operation`.
- Code, comments, README and commit messages in **English**.
- Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`), one logical change per commit.
- Parameterized SQL only, no string concatenation with input.
- Business rules live in the Process / service classes, not in the REST layer.

## Deadlines (ET)
Coding starts 2026-12-07 · MVP end-to-end 12-13 · feature freeze 12-14 · internal delivery 12-18 ·
**last commit 2026-12-20 23:59 ET**. Repo stays private until the contest starts.
README must open with tagline, identical TL;DR (GitHub = Open Exchange), "For judges: two minutes",
criteria → evidence table and the mandatory Bonus Table.

<!-- GSD:workflow-start source:GSD defaults -->

## GSD Workflow Enforcement

Before using Edit, Write, or other file-changing tools, start work through a GSD command so planning artifacts and execution context stay in sync.

Use these entry points:
- `/gsd-fast` for a trivial task inline, with no subagents and no PLAN.md
- `/gsd-quick` for small fixes, doc updates, and ad-hoc tasks
- `/gsd-debug` for investigation and bug fixing
- `/gsd-execute-phase` for planned phase work

Do not make direct repo edits outside a GSD workflow unless the user explicitly asks to bypass it.
<!-- GSD:workflow-end -->
