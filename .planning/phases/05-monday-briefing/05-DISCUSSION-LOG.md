# Phase 5: Monday Briefing - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md; this log preserves the alternatives considered.

**Date:** 2026-12-05
**Phase:** 5-monday-briefing
**Areas discussed:** Late supply KPIs, Supplier on time, Expiring stock and open issues, KPI to baskets, Briefing page, Serving and authentication, Power BI, Answer key and cuts

---

## Late supply KPIs

| Question | Options | Selected |
|---|---|---|
| Base of promised late / overdue | Supplier shipments (recommended); Store orders; Both, supplier highlighted | Supplier shipments |
| Headline unit | POs with units below (recommended); Shipment count only; Units as headline | POs with units below |
| Overlap of the two | Count in both and say so (recommended); Promised late only if not overdue; Count in both, no note | Count in both and say so |
| Date boundary | Calendar day (recommended); Timestamp | Calendar day |

---

## Supplier on time

| Question | Options | Selected |
|---|---|---|
| Cube | Built-in SupplyShipmentCube (recommended); Own BasketRisk cube | Built-in cube |
| Period | All history (recommended); Last 30 days; History plus 30-day column | All history |
| Thresholds on % late | 35 / 40 (recommended); 20 / 30; None | 35 / 40 |
| KPI raises issues | No (recommended); Yes, on warning | No |

---

## Expiring stock and open issues

| Question | Options | Selected |
|---|---|---|
| Expiring share | Over all stock (recommended); Over non-expired stock; Expired inside expiring | Over all stock |
| Expiring card detail | Units, lots and item table (recommended); Share and units only; Add value in US$ | Units, lots and item table |
| Open issue | Every not-closed issue (recommended); BasketRisk humidity only; Status open only | Every not-closed issue |
| Incomplete humidity board | Number with warning (recommended); Hide the number; Only the last hour | Number with warning |

---

## KPI to baskets

| Question | Options | Selected |
|---|---|---|
| Affected basket | BOM plus impact size (recommended); Only components below minimum; Only the limiting component | BOM plus impact size |
| Presentation | One board of 8 baskets (recommended); List inside each card; Both | One board |
| Held lots | Show both packable numbers (recommended); Good stock only; No packable | Both numbers |
| Store orders | Same rule as the issue (recommended); OPEN plus PARTIALSHIP; All open, no window | Same rule as the issue |
| Baskets of the on-time card | By supplier of each component (recommended); Only the worst supplier's baskets; Weighted average per basket | By supplier of each component |
| Baskets of the issues card | Held units per basket (recommended); Store orders at risk; Gain if released | Held units per basket |

---

## Briefing page

| Question | Options | Selected |
|---|---|---|
| Layout | This week, cards, board (recommended); Cards then board; Board first | This week, cards, board |
| Drill-down | Expand the row (recommended); Summary row only; Row plus Workbench links | Expand the row |
| Supplier table order | Most overdue POs first (recommended); Worst on-time first; Click to sort | Most overdue POs first |
| Front end | One dependency-free HTML (recommended); Vendored Chart.js; CDN library | Dependency-free HTML |
| On-time headline | Overall plus worst supplier (recommended); All 6 on the card; Overall only | Overall plus worst supplier |
| Default board order | Fewest packable first (recommended); Most orders at risk first; Basket code | Fewest packable first |
| This week sentences | One per theme (recommended); Only problems; With recommended actions | One per theme |

---

## Serving and authentication

| Question | Options | Selected |
|---|---|---|
| Login | One login for page and data (recommended); Open page, data with login; Anonymous read only | One login |
| Source of on-time value | SCO KPI (recommended); SQL with KPI beside it; KPI with SQL fallback | SCO KPI |
| Failures | Error in the affected block (recommended); Whole page fails | Affected block only |
| Refresh | On open plus button (recommended); Every 60 s | On open plus button |

---

## Power BI

| Question | Options | Selected |
|---|---|---|
| Availability | Install and test early (recommended); Already installed; Cut the bonus | Install and test early |
| Data access | SQL views, import (recommended); SC_Data tables with DAX; DirectQuery | SQL views, import |
| Report size | One interactive page (recommended); Two pages; Three pages | One page |
| What goes to the repo | .pbit plus images (recommended); .pbix with data; Power BI Service | .pbit plus images |

---

## Answer key and cuts

| Question | Options | Selected |
|---|---|---|
| Proof | Oracle before code (recommended); Unit tests only; Manual check | Oracle before code |
| Build order | Thin page first (recommended); Power BI first; One KPI at a time | Thin page first |
| Cut order after Power BI | Summary then detail (recommended); Detail then summary; Supplier table first | Summary then detail |
| Gap round criterion | Same as Phase 4: unsafe-side code error (recommended); Also any wrong number; Close every finding | Unsafe-side code error |

---

**Notes:** the author asked for a very complete discussion with recommendations, selected all 8 areas and chose the recommended option in every question.

## Claude's Discretion

Class, route and JSON names, number of endpoints, how the static file is served, visual style, script that creates the KPI, view names.

## Deferred Ideas

Supplier issues raised by the KPI, Power BI trend page, 30-day on-time column, value at risk, Workbench links.
