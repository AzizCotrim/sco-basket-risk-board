# Requirements: Basket Risk Board

**Defined:** 2026-11-30
**Core Value:** Sam opens one page on a Monday morning and sees which baskets and which open store orders are at risk, and why.

## v1 Requirements

Requirements for the contest submission (last commit 2026-12-20 23:59 ET). Each maps to a roadmap phase.

### SCO Spike

- [x] **SPK-01**: Developer can create, update and close an SCO issue from ObjectScript code, with the issue fields recorded
- [x] **SPK-02**: Developer can read lots (`SC_Data.ProductInventory`) and the BOM (`SC_Data.BOM`) from ObjectScript code
- [x] **SPK-03**: Dataset loads into SCO with no silent column loss (remap checked against the real `SC_Data` schema, row counts compared with the CSVs)

### Humidity Pipeline

- [x] **HUM-01**: `BasketRisk.Humidity.Service` reads hourly weather over HTTP from a source external to IRIS, by default the `weather-mock` container serving a recorded replay (Open-Meteo history, 2026-11-20 to 2026-12-11) in the API's format
- [x] **HUM-02**: The service can read the live Open-Meteo forecast instead, by switching the URL with an environment variable, with no API key
- [x] **HUM-03**: `BasketRisk.Humidity.Risk` (Embedded Python) returns the estimated in-zone RH from outside dew point, zone temperature and zone draft factor
- [x] **HUM-04**: `BasketRisk.Humidity.Process` flags a zone as alert at RH ≥ 50% and critical at RH ≥ 60% after 2 consecutive hours above the limit (duration adjustable)
- [x] **HUM-05**: "Today" is configurable and defaults to 2026-12-11

### Zones and Data

- [x] **ZONE-01**: A zone dataset (3-4 zones with draft factor) exists as `data/zones.csv` and as a custom object in the SCO data model
- [x] **ZONE-02**: Synthetic sensor readings (`data/sensor-readings.csv`) are produced by a generator in `scripts/` and loaded
- [x] **ZONE-03**: Each lot is linked to a zone; December-peak overflow of soft items sits in the most exposed zone (dock), and the rule is documented
- [x] **ZONE-04**: The soft-product list is PART001, PART003, PART004, PART005, PART006 and is the only set humidity applies to

### Issues and Impact

- [x] **ISS-01**: `BasketRisk.Issue.Operation` opens one SCO issue per zone when that zone is at risk
- [x] **ISS-02**: The issue severity rises in the same issue (alert → critical), never a second issue for the same zone
- [x] **ISS-03**: The issue lists exposed soft-product lots → baskets that depend on them (via BOM) → affected open sales orders
- [x] **ISS-04**: The issue closes when the zone normalises (2 hours below the alert threshold, decided by the author; own setting "hours to close")

### Lot API

- [x] **LOT-01**: `GET /lots/next?item=` returns the earliest-expiring lot for an item, skipping expired lots and lots expiring within 21 days
- [x] **LOT-02**: `GET /baskets/{id}/packable` returns the lot used for each component and how many baskets can be assembled today
- [x] **LOT-03**: `packable` counts only good stock; lots in a zone with an open issue are excluded
- [x] **LOT-04**: Business rules live in service classes, not in the REST layer; SQL is parameterized

### Monday Briefing

- [x] **BRF-01**: `web/index.html` is served by IRIS and shows 4 KPIs
- [x] **BRF-02**: KPI on-time delivery per supplier (against committed date), via an analytics cube and an SCO KPI
- [x] **BRF-03**: KPIs "promised late" (committed after requested) and "overdue" (committed date passed without delivery) are shown as separate numbers
- [x] **BRF-04**: KPI % of stock expiring (quantity within 21 days) and KPI open issues are shown
- [x] **BRF-05**: Each KPI points to the affected baskets
- [x] **BRF-06**: An external BI report in Power BI, connected to the SCO data, is interactive and supports a decision (which supplier to chase): late suppliers → POs → baskets (bonus BI Visualization; `web/index.html` does not count)

### Evaluation

- [ ] **EVAL-01**: About 10 humidity scenarios have the expected result recorded before running and are checked by independent SQL
- [x] **EVAL-02**: About 10 lot queries have the expected result recorded before running and are checked by independent SQL
- [ ] **EVAL-03**: Evaluation results are published in the README

### Packaging and Delivery

- [ ] **PKG-01**: A clean clone on a new container runs end to end with `docker compose up` in at most 3 commands, with no API key. The setup script downloads the CrunchCo dataset from the `sc-developer-contest-setup` GitHub repository at a pinned commit or release (no CSVs in the repo), fixes folder ownership and password expiry, remaps the CSV headers and loads them, generates the own dataset (not versioned) and brings up `weather-mock`; sudo steps and platform requirements are highlighted in the README
- [ ] **PKG-02**: README opens with tagline, TL;DR (identical on GitHub and Open Exchange), "For judges: two minutes" and a demo script
- [ ] **PKG-03**: README has the criteria → evidence table and the mandatory Bonus Table
- [ ] **PKG-04**: README declares all new data as synthetic and cites that Open-Meteo free use is non-commercial
- [ ] **PKG-05**: The app is published on Open Exchange and submitted by 2026-12-18 (internal delivery), with a demo video by 2026-12-19 (up to 5 minutes, app working on a Monday morning: Sam's question → what Sam checks → decision)
- [ ] **PKG-06**: The app or its SCO components are packaged with IPM (`module.xml`), with a verifiable install

### Online Demo

Mandatory: apps without an online demo are not approved by the experts. Built and tested locally first (not public yet), then moved to a VPS or to InterSystems Developer Cloud.

- [ ] **DEMO-01**: The app runs locally in demo mode (read-only user, replay mode, "today" fixed) and is packaged so it can be moved to a server unchanged
- [ ] **DEMO-02**: The demo is deployed to a VPS with its own domain or to InterSystems Developer Cloud, with a read-only user and URL and credentials in the README, sized from `docker stats` measured locally

### Official Bonuses (outside the phases)

Target: all 29 bonus points (table in PROJECT.md). A bonus that threatens the MVP or the packaging is cut first.

- [x] **BON-01**: A "Community Opportunity" idea from ideas.intersystems.com that fits is chosen by 2026-12-06 and implemented by 2026-12-20; without a reasonable fit, the 4 points are dropped
- [ ] **BON-02**: The setup problems that belong to SCO are reported with reproduction steps in github.com/intersystems-community/sco-bug-reports (2026-12-04 to 2026-12-06)
- [ ] **BON-03**: During voting: contest survey, first article (about SCO or the SCO Workbench) and second article (about the project, or a translation)

## v2 Requirements

Deferred. Optional, only by points per effort once the MVP is done. OPT-01 (IPM), OPT-02 (Find a bug) and OPT-04 (Community Idea) moved to v1 on 2026-12-04 as PKG-06, BON-02 and BON-01.

### Optional

- **OPT-03**: Risk of open POs from supplier history
- **OPT-05**: `packable` discounts open sales orders

## Out of Scope

| Feature | Reason |
|---------|--------|
| LLM / AI Hub | Not needed for the core value; adds risk to the "no API key" rule |
| Front end in C#/.NET | The briefing is a static page served by IRIS |
| Demand forecasting | Outside Sam's three problems |
| Multiple warehouses | The dataset has a single warehouse |
| Workbench dashboard as main deliverable | The briefing page is the deliverable |
| Real sensors | All new data is synthetic and declared |

## Traceability

Which phases cover which requirements. Updated during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| SPK-01 | Phase 1 | Complete |
| SPK-02 | Phase 1 | Complete |
| SPK-03 | Phase 1 | Complete |
| HUM-01 | Phase 2 | Complete |
| HUM-02 | Phase 2 | Complete |
| HUM-03 | Phase 2 | Complete |
| HUM-04 | Phase 2 | Complete |
| HUM-05 | Phase 2 | Complete |
| ISS-01 | Phase 2 | Complete |
| ISS-02 | Phase 2 | Complete |
| ISS-04 | Phase 2 | Complete |
| ZONE-01 | Phase 3 | Complete |
| ZONE-02 | Phase 3 | Complete |
| ZONE-03 | Phase 3 | Complete |
| ZONE-04 | Phase 3 | Complete |
| ISS-03 | Phase 3 | Complete |
| LOT-01 | Phase 4 | Complete |
| LOT-02 | Phase 4 | Complete |
| LOT-03 | Phase 4 | Complete |
| LOT-04 | Phase 4 | Complete |
| EVAL-02 | Phase 4 | Complete |
| BRF-01 | Phase 5 | Complete |
| BRF-02 | Phase 5 | Complete |
| BRF-03 | Phase 5 | Complete |
| BRF-04 | Phase 5 | Complete |
| BRF-05 | Phase 5 | Complete |
| BRF-06 | Phase 5 | Complete |
| EVAL-01 | Phase 6 | Gaps Found |
| EVAL-03 | Phase 6 | Gaps Found |
| PKG-01 | Phase 6 | Pending |
| PKG-02 | Phase 6 | Gaps Found |
| PKG-03 | Phase 6 | Gaps Found |
| PKG-04 | Phase 6 | Gaps Found |
| PKG-05 | Phase 6 | Gaps Found |
| PKG-06 | Phase 6 | Gaps Found |
| DEMO-01 | Phase 6 | Gaps Found |
| DEMO-02 | Phase 6 | Pending |
| BON-01 | Outside phases | Complete |
| BON-02 | Outside phases | Pending |
| BON-03 | Outside phases (voting) | Pending |

**Coverage:**
- v1 requirements: 40 total
- Mapped to phases: 37 ✓
- Outside the phases (bonus tasks): 3
- Unmapped: 0

Per phase: Phase 1 = 3, Phase 2 = 8, Phase 3 = 5, Phase 4 = 5, Phase 5 = 6, Phase 6 = 10, outside the phases = 3.

---
*Requirements defined: 2026-11-30*
*Last updated: 2026-12-04 with the brief of 12-04 (official bonuses)*
