# Basket Risk Board

## What This Is

Entry for the InterSystems Programming Contest 50 ("Holiday Rush Supply Chain"), built on the InterSystems Supply Chain Orchestrator (SCO). It is a tool for Sam, the warehouse manager at CrunchCo Distribution (a company that assembles year-end gift baskets). It turns each of Sam's three problems (late suppliers, expiring stock, humidity ruining soft products) into one question: **which gift baskets and which store orders are at risk this week**, linked through `BOM.csv`.

The judges' question is "would Sam use this on a December Monday morning?".

## Core Value

Sam opens one page on a Monday morning and sees which baskets and which open store orders are at risk, and why (humidity, expiring lots, late supply).

## Business Context

- **Customer**: Contest judges and InterSystems experts (the end user in the story is Sam, the warehouse manager)
- **Revenue model**: None. Contest entry. Target nomination is Freshmen (1st place US$ 600)
- **Success metric**: Judges' scores on Complexity, Clarity of Instructions, Developer Experience, Applicability and Usability. Experts can also reject the app for complexity or usefulness, with no appeal
- **Strategy notes**: `docs/contest-brief.md` (scope, phases, decisions). Full analysis and plan: https://claude.ai/artifact/Apw6PBNEykSseZLDCk4msP and https://claude.ai/artifact/Y1PQMR9wA2zLr6fNGj2ogt

## Requirements

### Validated

- ✓ SCO CE 2026.1-1.7.3 and the Workbench run locally through `setup.sh` (namespace `SC`, ports 52773/1972/3000) — existing
- ✓ The contest dataset (17 CSVs, snapshot of Friday 2026-12-11, 2026-11-20 to 2027-01-31) is in `dataset/` and `scripts/remap_dataset.py` rewrites its headers to SC_Data names — existing (mapping not yet verified against the real schema, see `.planning/codebase/CONCERNS.md`)
- ✓ Humidity pipeline: `BasketRisk.Humidity.Service` → `.Process` → `BasketRisk.Issue.Operation`, replay mode ON by default, live Open-Meteo forecast through an environment variable — Phase 2
- ✓ Zone relative-humidity index computed in Embedded Python (`BasketRisk.Humidity.Risk`); alert ≥ 50% RH, critical ≥ 60% RH; an event is 2 consecutive hours above the limit (adjustable) — Phase 2
- ✓ One SCO issue per zone; severity rises in the same issue (alert → critical); the issue lists exposed soft-product lots → baskets (via BOM) → open sales orders — Phases 2 and 3
- ✓ Own synthetic dataset: 3-4 warehouse zones with a draft factor, synthetic sensor readings, lot → zone link (`data/zones.csv`, `data/sensor-readings.csv`, generator in `scripts/`), stored as a custom object in the data model — Phase 3

### Active

- [ ] Lot API `BasketRisk.API.Lots`: `GET /lots/next?item=` (earliest-expiring lot, skipping expired lots and lots expiring within 21 days) and `GET /baskets/{id}/packable` (lot per component and how many baskets can be assembled today)
- [ ] Monday briefing `web/index.html` served by IRIS with 4 KPIs (on-time delivery per supplier via cube + SCO KPI, % of stock expiring, late orders, open issues), each pointing to the affected baskets
- [ ] "Today" fixed at 2026-12-11, configurable
- [ ] Evaluation with answer key: about 10 humidity scenarios and 10 lot queries, expected results recorded before running and checked by independent SQL; results in the README
- [ ] Install from a clean clone with `docker compose up` in at most 3 commands, no API key
- [ ] Judge-facing README: tagline, TL;DR (identical on GitHub and Open Exchange), "For judges: two minutes", demo script, criteria → evidence table, mandatory Bonus Table
- [ ] Online demo, mandatory (apps without one are not approved by the experts): built and tested locally first (read-only user, replay mode), then moved to a cheap VPS with own domain; it does not need to be public from the start

### Out of Scope

- LLM / AI Hub — not needed for the core value and adds risk to the "no API key" rule
- Front end in C#/.NET — the briefing is a static page served by IRIS
- Demand forecasting — outside the three problems Sam has
- Multiple warehouses — the dataset has a single warehouse (`LOC-WARE-001`, Harrisburg, PA)
- Workbench dashboard as the main deliverable — the briefing page is the deliverable
- Real sensors — all new data is synthetic and declared as such in the README
- Optional, only by points per effort: IPM (`module.xml`), Find a bug in SCO or the template, open-PO risk from supplier history, Implement Community Idea

## Context

- Brownfield: the repo has no `src/` yet. It holds the environment bootstrap (`setup.sh`), the dataset remap script, the dataset, the contest docs and the codebase map in `.planning/codebase/`. Coding starts 2026-12-07
- Scenario: 6 suppliers, all late on 33%-44% of deliveries (worst: North Pole Confections, 135 of 304); 120 lots, all in `LOC-WARE-001`, of which 8 are already expired and 51 expire within 21 days on 12-11; `BOM.csv` links 8 baskets to 16 components with no substitutes; 3,620 sales orders (400 open); no humidity or warehouse zone data exists
- Demo finding: Candy Canes have 70 units in stock against a minimum of 700 in `inventoryThresholds.csv`; the Peppermint Lovers Basket uses 2 per basket, so it is capped at 35 baskets
- Contest open questions (no answer as of 2026-11-30): bonus points and final list (13 on Open Exchange vs 4 in `CONTEST_DESCRIPTION.md`), whether an own dataset may extend CrunchCo's, whether the replay weather source is accepted, Workbench use, 12-11 as "today", LLM, whether coding before 12-07 is allowed and which version is judged
- SCO APIs must be learned from the Workbench skills listed in `CLAUDE.md` before use; if still unknown, ask instead of inventing

## Constraints

- **Image**: `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3` — mandatory, never change
- **Tech stack**: ObjectScript, package `BasketRisk`, sources in `src/`, `.Service/.Process/.Operation` naming; Embedded Python only for the humidity index calculation — everything else in ObjectScript
- **No API keys**: nothing may need a key to run; Open-Meteo is keyless and its free use is non-commercial (cited in the README)
- **Data**: all new data is synthetic and declared in the README; `dataset/` is never edited; `sco-ce-setup/` and `sco-workbench/` are never edited
- **Language**: code, comments, README and commit messages in English; Conventional Commits; parameterized SQL only
- **Decisions belong to the author (Aziz)**: thresholds, durations, zone factors, soft-product lists and KPI definitions are never invented or changed by the agent; if the brief or a phase CONTEXT.md does not answer it, ask
- **Timeline (ET)**: coding starts 2026-12-07; MVP end-to-end 12-13; feature freeze 12-14; internal delivery 12-18; video 12-19; **last commit 2026-12-20 23:59 ET**; voting 12-21 to 12-27 (article and video can still be added, code cannot)
- **Repo**: `AzizCotrim/sco-basket-risk-board`, private until the contest starts

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Humidity rule = estimated in-zone RH from outside dew point (Open-Meteo), zone temperature and draft factor; alert ≥ 50%, critical ≥ 60%; event = 2 h above limit | GCCA confectionery storage guidance (preferably 40-50% RH, never above 60%) | — Pending |
| Soft components: PART003 Butter Sugar Cookies, PART004 Gingerbread Cookies, PART005 Gingerbread House Kit, PART006 Shortbread Tin, PART001 Candy Canes | Items that humidity spoils | — Pending |
| 3-4 zones with draft factor; December peak overflow of soft items sits in the most exposed zone (dock) for lack of space; rule documented in the README | Realistic reason for exposure | — Pending |
| One issue per zone, severity rises in the same issue, closes on normalisation (time below limit: to be defined); fields per the Phase 1 spike | Avoids issue spam; Sam sees one thing per zone | — Pending |
| Weather source: recorded replay by default (Open-Meteo history API, 11-20 to 12-11); live forecast via env var | Reproducible demo, no key | — Pending |
| "Today" configurable, default 2026-12-11 | Dataset is a Friday snapshot | — Pending |
| `packable` counts only good stock (not expired, not expiring within 21 days, not in a zone with an open issue); discounting open orders is optional | Matches the Monday-morning question | — Pending |
| KPIs: "promised late" (committed after requested) and "overdue" (committed date passed without delivery); expiring = quantity within 21 days; supplier on time = against committed date | Two distinct late notions | — Pending |
| Online demo is mandatory, not optional: built locally first, deployed to a VPS later (own domain), sized with `docker stats` locally | Apps without a demo are not approved by the experts; demo is allowed on the CE image | — Pending |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-12-03 after Phase 3*
