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
- ✓ The contest dataset (17 CSVs, snapshot of Friday 2026-12-11, 2026-11-20 to 2027-01-31) is in `dataset/` and `scripts/remap_dataset.py` rewrites its headers to SC_Data names — existing (mapping verified against the live schema in Phase 1). The CSVs are still in the repo; they leave it with the pinned download below
- ✓ Humidity pipeline: `BasketRisk.Humidity.Service` → `.Process` → `BasketRisk.Issue.Operation`; the weather source is external to IRIS and always read over HTTP: the `weather-mock` container (recorded replay, default) or the real Open-Meteo, switched by an environment variable — Phase 2
- ✓ Zone relative-humidity index computed in Embedded Python (`BasketRisk.Humidity.Risk`); alert ≥ 50% RH, critical ≥ 60% RH; an event is 2 consecutive hours above the limit (adjustable) — Phase 2
- ✓ One SCO issue per zone; severity rises in the same issue (alert → critical); the issue lists exposed soft-product lots → baskets (via BOM) → open sales orders — Phases 2 and 3
- ✓ Own synthetic dataset: 3-4 warehouse zones with a draft factor, synthetic sensor readings, lot → zone link (`data/zones.csv`, `data/sensor-readings.csv`, generator in `scripts/`), stored as a custom object in the data model — Phase 3
- ✓ Lot API `BasketRisk.API.Lots`: `GET /lots/next?item=` (earliest-expiring lot that is not expired or expiring within 21 days; a lot held by humidity is returned and flagged) and `GET /baskets/{id}/packable` (lots used per component and how many baskets can be assembled today from good stock); both answers expose the humidity board state, with a 13-query answer key — Phase 4

- ✓ Monday briefing `web/index.html` served by IRIS with 4 KPIs (on-time delivery per supplier via cube + SCO KPI, % of stock expiring, late orders, open issues), each pointing to the affected baskets; below 640px it is cramped (accepted, improvement in Phase 6) and it was not tested with a screen reader (backlog 999.1) — Phase 5
- ✓ "Today" fixed at 2026-12-11, configurable — Phase 5
- ✓ BI Visualization: an interactive Power BI report connected to the SCO data (late suppliers → POs → baskets) — Phase 5

### Active

- [ ] Evaluation with answer key: about 10 humidity scenarios and 10 lot queries, expected results recorded before running and checked by independent SQL; results in the README
- [ ] Install from a clean clone on a new container with `docker compose up` in at most 3 commands, no API key. The setup script downloads the CrunchCo dataset from the `sc-developer-contest-setup` GitHub repository at a pinned commit or release (no CSVs in this repo), covers what the template's `setup.sh` does not (folder ownership, non-expiring default passwords, CSV header remap), generates the own dataset (not versioned) and brings up `weather-mock`; sudo steps and platform requirements are highlighted in the README
- [ ] IPM package (`module.xml`) of the app or its SCO components, with a verifiable install
- [ ] Find a Bug in SCO: report reproducible problems (starting with the setup ones, only if they are SCO's) in github.com/intersystems-community/sco-bug-reports
- [ ] Community Idea: implement a "Community Opportunity" idea from the Ideas Portal, if one fits (choose by 2026-12-06; without a reasonable fit, the 4 points are dropped)
- [ ] Official bonuses: target of all 29 points (table below)
- [ ] Judge-facing README: tagline, TL;DR (identical on GitHub and Open Exchange), "For judges: two minutes", demo script, criteria → evidence table, mandatory Bonus Table
- [ ] Online demo, mandatory (apps without one are not approved by the experts): built and tested locally first (read-only user, replay mode), then moved to a cheap VPS with own domain or to InterSystems Developer Cloud (20 free credits, requested by e-mail to openexchange.team@intersystems.com; decide by 2026-12-05); URL and credentials in the README; it does not need to be public from the start

### Official bonuses (post of 2026-12-04, maximum 29 points)

Claimed only in the README Bonus Table (model in the comments of the post). Code bonuses count only until 12-20. **Author's target: all 29 points.** A bonus that threatens the MVP or the packaging is cut first, because bonuses bring no judge vote.

| Bonus | Pts | How the project earns it | Requirement | Status |
|-------|-----|--------------------------|-------------|--------|
| Build Your Own Dataset | 3 | Zones + sensors on SCO data model objects | ZONE-01 to ZONE-03 | Built (Phase 3) |
| Embedded Python | 3 | `BasketRisk.Humidity.Risk` | HUM-03 | Built (Phase 2) |
| BI Visualization | 3 | Power BI report (SCO connection guide: docs KEY=APOWER) | BRF-06 | Built (Phase 5) |
| Docker | 2 | Docker plus commands to start the app with SCO and test a warehouse task | PKG-01 | Phase 6 |
| IPM | 2 | `module.xml` | PKG-06 | Phase 6 |
| Online Demo | 2 | VPS or InterSystems Developer Cloud | DEMO-01, DEMO-02 | Phase 6 |
| Community Idea | 4 | Idea to be chosen | BON-01 | Choose by 12-06 |
| Find a Bug in SCO | 2 + 1 | sco-bug-reports | BON-02 | Report by 12-06 |
| Video | 3 | Up to 5 min, Monday morning: Sam's question → what Sam checks → decision | PKG-05 | 12-19 |
| Survey | 1 | Contest survey | BON-03 | Voting |
| First Article | 2 | About SCO or the SCO Workbench (EN) | BON-03 | Voting |
| Second Article | 1 | About the project, or a translation (PT-BR) | BON-03 | Voting |

### Out of Scope

- LLM / AI Hub — not needed for the core value and adds risk to the "no API key" rule
- Front end in C#/.NET — the briefing is a static page served by IRIS
- Demand forecasting — outside the three problems Sam has
- Multiple warehouses — the dataset has a single warehouse (`LOC-WARE-001`, Harrisburg, PA)
- Workbench dashboard as the main deliverable — the briefing page is the deliverable
- Real sensors — all new data is synthetic and declared as such in the README
- Optional, only by points per effort: open-PO risk from supplier history, `packable` discounting open orders (IPM, Find a bug, Community Idea and Power BI moved to the MVP on 2026-12-04)

## Context

- Brownfield: the repo started with the environment bootstrap (`setup.sh`), the dataset remap script, the dataset, the contest docs and the codebase map in `.planning/codebase/`; the app classes are in `src/` since Phases 2 to 5
- Scenario: 6 suppliers, all late on 33%-44% of deliveries (worst: North Pole Confections, 135 of 304); 120 lots, all in `LOC-WARE-001`, of which 8 are already expired and 51 expire within 21 days on 12-11; `BOM.csv` links 8 baskets to 16 components with no substitutes; 3,620 sales orders (400 open); no humidity or warehouse zone data exists
- Demo finding: Candy Canes have 70 units in stock against a minimum of 700 in `inventoryThresholds.csv`; the Peppermint Lovers Basket uses 2 per basket, so it is capped at 35 baskets
- InterSystems answers (12-01, 12-02, 12-04): an own dataset may be created or extend CrunchCo's; the weather source must be external to IRIS and a container that simulates it is accepted; the Workbench may be used; 12-11 is "today"; LLM/AI Hub is allowed (still out of scope); judges run from a clean clone on a new container; the README can be edited at any time during the contest; the dataset may be downloaded from the template's GitHub at a pinned commit; the bonus post is out
- Coding before 12-07: the author authorized it on 2026-12-01, at the author's own risk, to be revisited if the organizers say it is not allowed
- SCO APIs must be learned from the Workbench skills listed in `CLAUDE.md` before use; if still unknown, ask instead of inventing

## Constraints

- **Image**: `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3` — mandatory, never change
- **Tech stack**: ObjectScript, package `BasketRisk`, sources in `src/`, `.Service/.Process/.Operation` naming; Embedded Python only for the humidity index calculation — everything else in ObjectScript
- **No API keys**: nothing may need a key to run; Open-Meteo is keyless and its free use is non-commercial (cited in the README)
- **Weather source**: external to IRIS (confirmed by InterSystems on 12-01)
- **Data**: all new data is synthetic and declared in the README; the CrunchCo CSVs are downloaded at setup and not kept in the repo (IPM size); the own dataset is generated, not versioned; `dataset/` is never edited; `sco-ce-setup/` and `sco-workbench/` are never edited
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
| Weather source external to IRIS: `weather-mock` container serving recorded Open-Meteo history (11-20 to 12-11) in the API's format, as default; real Open-Meteo by switching the URL with an env var | Confirmed by InterSystems on 12-01; reproducible demo, no key | — Pending |
| "Today" configurable, default 2026-12-11 | Dataset is a Friday snapshot | — Pending |
| `packable` counts only good stock (not expired, not expiring within 21 days, not in a zone with an open issue); discounting open orders is optional | Matches the Monday-morning question | ✓ Built in Phase 4 |
| KPIs: "promised late" (committed after requested) and "overdue" (committed date passed without delivery); expiring = quantity within 21 days; supplier on time = against committed date | Two distinct late notions | — Pending |
| Online demo is mandatory, not optional: built locally first, deployed later to a VPS (own domain) or to InterSystems Developer Cloud (free alternative, decide by 12-05), sized with `docker stats` locally | Apps without a demo are not approved by the experts; demo is allowed on the CE image | — Pending |
| Both lot answers carry `humidityBoard` (`complete`, `lastHour`); a live board is complete only after `ConsecutiveHours` evaluated samples with nothing pending | An incomplete board must not be read silently as free stock | ✓ Phase 4 |
| New review or verification findings: a code error that can show a lot as good is fixed now; README wording goes to Phase 6; other warnings and infos are accepted or deferred in the review disposition (2026-12-05) | Stops repeated text-only gap rounds; accepted cost: some wording may reach the judges imperfect | — Active |
| The public demo opens without a login. The proxy keeps GET/HEAD only, the path allow-list, the query filter against IRIS/Cache/CSP login parameters and the replaced Authorization of the read-only IRIS account; the local install keeps its IRIS login dialog. This supersedes the published-password part of Phase 6 D-26, and DEMO-02's "credentials in the README" now reads as "no credentials needed" (2026-12-14) | Author's decision at feature freeze (2026-12-14) | ✓ quick 261214-nc7 (server redeploy pending) |
| Display name Basket Radar; identifiers unchanged: package `BasketRisk`, IPM module `basket-risk-board`, `/basketrisk`, repository and Compose project names (2026-12-14) | Author's decision at feature freeze (2026-12-14) | ✓ quick 261214-nc7 |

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
*Last updated: 2026-12-07 after Phase 5*
