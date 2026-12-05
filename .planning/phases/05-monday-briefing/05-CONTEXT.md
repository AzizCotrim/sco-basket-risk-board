# Phase 5: Monday Briefing - Context

**Gathered:** 2026-12-05
**Status:** Ready for planning

<domain>
## Phase Boundary

One Monday briefing page, `web/index.html`, served by IRIS, with 4 KPIs that point to the affected baskets, fed by business logic in service classes, with the on-time KPI coming from an analytics cube and an SCO KPI. Plus one interactive Power BI report (late suppliers → POs → baskets).

Requirements: BRF-01 to BRF-06.

Not in this phase: the read-only demo user, the clean-clone bootstrap, IPM and the demo (Phase 6), discounting open orders from stock (OPT-05), supplier-history risk of open POs (OPT-03), new thresholds or recommended actions beyond the ones below, any write operation from the page.

</domain>

<decisions>
## Implementation Decisions

### Late supply KPIs (BRF-03)
- **D-01:** "Promised late" and "overdue" are computed on **supplier shipments still in transit** (`SC_Data.SupplyShipment` with no `actualTimeOfArrival`). Store orders are not the base; they appear as impact behind the baskets. `PurchaseOrder` has no committed date filled, so it cannot be the base.
- **D-02:** Calendar-day rule. **Overdue** = committed arrival day before today. **Promised late** = committed arrival day after the requested arrival day.
- **D-03:** The large number on the card is **POs**, with the units below. At today 2026-12-11: overdue 22 POs / 12,840 units; promised late 48 POs / 20,562 units (each late shipment maps to a different PO).
- **D-04:** A shipment that is both counts in **both** numbers and the card says how many are in both (9 today), so nobody adds them up.

### On-time delivery per supplier (BRF-02)
- **D-05:** Use the **built-in `SupplyShipmentCube`** (dimension `supplier`, level `name`; dimension `actualVsCommittedDelivery`, members Early / OnTime / Late with a ±8 h tolerance). No own cube. The SCO KPI measures **% late** on delivered shipments only; the page shows on-time = 100 − late. The 8 h tolerance is documented (today it gives the same figures as a day rule).
- **D-06:** Period: **all delivered history** (1,667 shipments).
- **D-07:** SCO KPI thresholds on % late: **watching 35, warning 40** (author's numbers). They colour the suppliers.
- **D-08:** The KPI **raises no issues** (`issueKpi` false).
- **D-09:** The value on the page **comes from the SCO KPI / cube engine**. If it fails the card shows an error; there is no SQL fallback. Independent SQL is used only by the answer key.
- **D-10:** Card headline: **overall % on time plus the worst supplier** (today 59.6%, 994 of 1,667; worst North Pole Confections 55.6%). All 6 suppliers are in the supplier table.

### Expiring stock (BRF-04)
- **D-11:** Share = units expiring within the window (Phase 4 D-01 boundary, window from `ExpiryWindowDays`) over **all units in stock**. Expired units are shown next to it, not inside "expiring". Today about 49.8% expiring, 4.1% expired.
- **D-12:** The card also shows the number of lots (51 expiring, 8 expired today) and a **table per item** ordered by expiring units, with the earliest date.

### Open issues (BRF-04)
- **D-13:** Open = **every SCO issue whose status is not `closed`** (same rule as Phase 4 D-35), split into humidity (BasketRisk) and other.
- **D-14:** When the humidity board is incomplete the number is still shown, with the warning "humidity board incomplete: check again before shipping" and the last evaluated hour (as Phase 4 D-38 to D-44).

### KPI → baskets (BRF-05)
- **D-15:** A basket is affected when its BOM uses a component hit by the KPI. Each basket shows **how big** the hit is and the list is ordered by it. No new threshold.
- **D-16:** One **Basket Risk Board** with all 8 baskets: packable today, store orders at risk, one mark per KPI. Clicking a KPI card filters and orders the board.
- **D-17:** Late POs card: size = late POs and units of the basket's components. Expiring card: size = expiring units of its components.
- **D-18:** On-time card: each basket lists the **suppliers of its components (as seen in supply shipments)** with their on-time %; order = the basket whose worst supplier has the lowest % first, tie by basket code.
- **D-19:** Open issues card: affected = uses a component with a **lot held by humidity**; shows zones and **units held**, ordered by units held. Issues with no basket behind them (RECEIVING today, or issues of other processes) are shown as "no baskets affected".
- **D-20:** Held lots: show **both numbers**, packable today and `packableIncludingHeld` with the zones to clear (reuse the Phase 4 packable result and summary). Basket numbers do not add up (Phase 4 D-14).
- **D-21:** Store orders at risk use the **same rule as the humidity issue** (Phase 3 D-19): status OPEN, requested delivery date before today + `OrderWindowDays` (7), overdue included. PARTIALSHIP stays out.
- **D-22:** Default board order (no card selected): **fewest packable today first**, tie by more store orders at risk, then basket code.

### Page (BRF-01)
- **D-23:** Layout, top to bottom: a short **"This week"** block, the **4 KPI cards**, the **basket board**, the **supplier table** ("who to chase").
- **D-24:** "This week" is **one fixed sentence per theme**, generated on the server: baskets with 0 packable (and what clearing the holds would release); the supplier with the most overdue POs; the item with the most expiring units; the open issues. No recommended actions and no new rule.
- **D-25:** A basket row **expands in place**: components, lot to use, held lots, late POs (supplier and date), stores with orders at risk. No links out to the Workbench.
- **D-26:** Supplier table ordered by **most overdue POs first**, then promised late; the on-time % sits beside it with the D-07 colour.
- **D-27:** **One HTML file with plain HTML, CSS and JavaScript**: no library, no CDN, no build step. Text in English.

### Serving and behaviour
- **D-28:** Page and data both require **user and password, one login**; nothing anonymous (consistent with Phase 4 D-21). GET and read only, so the Phase 6 read-only user can be applied.
- **D-29:** A failing query shows **"unavailable" in the affected block only**, with what to run to fix it; the rest of the page works. An error is never shown as zero or as good.
- **D-30:** Data loads **on open plus a Refresh button**; no timer. The page shows the business "today", the last evaluated humidity hour and when it was loaded.

### Power BI (BRF-06)
- **D-31:** The author installs Power BI Desktop and the IRIS ODBC driver on Windows. The **first Power BI step is only proving the connection** to `localhost:1972`.
- **D-32:** **SQL views versioned in the repo** carry the same rules (today, overdue, promised late); Power BI **imports** them.
- **D-33:** **One interactive page**: supplier ranking (overdue, promised late, % on time) → click filters POs and affected baskets, with units and next date.
- **D-34:** The repo gets a **`.pbit` template without data**, connection steps in the README and screenshots or a GIF. No `.pbix` with CrunchCo data.

### Answer key, order and cuts
- **D-35:** A **stdlib Python oracle** computes the expected results from a raw SQL dump; the JSON is committed **before** the code; `scripts/check_briefing.sh` compares service classes, REST, the SCO KPI and SQL.
- **D-36:** Order: (1) thin end-to-end slice with the 4 numbers on the page; (2) basket board and row detail; (3) Power BI. The ODBC connection test starts early, in parallel.
- **D-37:** Cut order if the window gets tight: **Power BI first**, then the "This week" block, then row expansion, then the per-item expiring table. Never cut: the 4 KPIs, cube + SCO KPI, the basket board, the answer key.
- **D-38:** A new gap round opens **only for a code error on the unsafe side** (something shown as good that is not). Text and polish go to Phase 6.

### Decisions from the UI design contract (author, 2026-12-05, `/gsd-ui-phase 5`)
- **D-39:** When the humidity board state **cannot be read** (not the same as incomplete), packable, the held figures, the open issues card and its view, and the packable and issues sentences of "This week" show **Unavailable**. The banner stays.
- **D-40:** "Units held" in D-19 is the Phase 4 `heldStock` (lots held only by humidity). Accepted consequence: a zone whose soft lots are all expired or expiring shows "no baskets affected" although its issue text lists baskets.
- **D-41:** The late POs view (D-17) orders baskets by **late units**, then more late POs, then basket code. A unit both overdue and promised late counts once, in the order and in the figure shown per basket (Power BI too). The two numbers of the card (D-03, D-04) do not change.
- **D-42:** The "lot to use" of D-25 is the packable `usedLots` (empty when packable is 0).
- **D-43:** Ties: sentences and cards name all that are tied; tables and basket views use the code (supplier, item or basket) as the last key. A basket with no supplier percentage sorts last in the on-time view.
- **D-44:** The Power BI "next date" (D-33) is the earliest committed arrival day, today or later, of an in-transit shipment carrying a component of that basket from the selected supplier; `none` if there is none.
- **D-45:** Power BI % on time uses the same 8-hour tolerance as the cube (D-05) and the D-07 colours.
- **D-46:** (a) The expiring card shows the first 3 items and the full per-item table opens when the card is selected; (b) if packable or store orders is unavailable, the board is ordered by basket code and says so; (c) the packable sentence of "This week" also names the zones to clear; (d) the detail panels and the supplier table have their own zero sentences.

### Decisions from phase research (author, 2026-12-05, `/gsd-plan-phase 5`)
- **D-47:** The briefing web application gets a **new minimal role with `%DB_SC:R` only**, applied unconditionally, so the browser's password dialog appears. The existing `%DB_SC` role is not used. The first task proves it; if it is not enough, ask the author before changing the approach.
- **D-48:** D-07 compares the **exact late share** (engine `rawValue` / `baseValue`) with a **strict `>`**: warning above 40, watching above 35. Displayed percentages come from the same engine counts (D-09), not from the engine's rounded-up integer `value`. Power BI uses the same comparison (D-45).
- **D-49:** Runtime guard against a stale or half-built cube: the page compares the engine's delivered base with a **SQL count of delivered shipments** and shows `Unavailable` when they differ. The SQL figure is never displayed and is no fallback (D-09 stands).
- **D-50:** If a supplier has shipments but none delivered (the engine call raises `<DIVIDE>`), the on-time card and column show `Unavailable`. No special handling. This replaces the UI-SPEC `No delivered shipments` text for that case on the page; a supplier absent from the engine answer may still read it. The Power BI rule (UI-SPEC E8) does not change.

### Claude's Discretion
- Class, route and JSON names; one or several briefing endpoints; how IRIS serves the static file (web application setup must be idempotent ObjectScript, as Phase 4 D-23); visual style; how the KPI definition is created by script; names of the SQL views; adding the new routes to `docs/openapi.json`.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project scope and decisions
- `CLAUDE.md` - environment, commands, conventions; decisions belong to the author; never edit `sco-ce-setup/`, `sco-workbench/`, `dataset/`.
- `docs/contest-brief.md` sections 3 (MVP items 5, 6; bonuses) and 5 (decision 8).
- `CONTEST_DESCRIPTION.md` - official tasks 1 and 4.
- `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md` (BRF-01 to BRF-06), `.planning/PROJECT.md`, `.planning/STATE.md`.

### Previous phases
- `.planning/phases/04-lot-api/04-CONTEXT.md` - D-01 to D-05 (expiry boundary, today, window), D-11 to D-16 (packable), D-20 to D-24 (REST, auth, web app), D-35, D-38 to D-48 (humidity board state).
- `.planning/phases/03-zones-and-impact/03-CONTEXT.md` - D-18, D-19, D-22, D-24 (exposure, order window, impact chain).
- `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md` - open findings, IN-22 and IN-23 deferred to Phase 6.
- `.planning/codebase/CONVENTIONS.md`, `.planning/codebase/TESTING.md`.

### SCO skills (read before planning cube, KPI or issue work)
- `sco-workbench/backend/.claude/skills/kpi/SKILL.md`, `references/kpi-definition.md`, `references/agent-workflow.md` - KPI definition, single-member condition limit in this release, member keys must be read, not guessed.
- `sco-workbench/backend/.claude/skills/cube/SKILL.md`, `references/cube-definition.md`.
- Power BI connection guide: SCO documentation, `KEY=APOWER`.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/BasketRisk/Lot/Stock.cls` - `Context` (today, window, uid prefix, board), `Reason` (expiry classes), `Holds`, `HoldsAndBoard`, `BoardObject`, `ItemLots`.
- `src/BasketRisk/Lot/Packable.cls` - `Packable`, `Summary`, `ResolveBasket`.
- `src/BasketRisk/Humidity/Impact.cls` - basket and order rules (`Chain`; `Orders` is private and per zone chain: the store order rule of D-21 must stay in one place).
- `src/BasketRisk/API/Lots.cls` - `%CSP.REST`, routes `/lots/next` and `/baskets/:id/packable`.
- `src/BasketRisk/Setup/WebApp.cls` - idempotent web application at `/api/SC/basketrisk/v1`, password only, conditional role for SCO reads.
- `scripts/lot_oracle.py`, `scripts/check_lots.sh`, `scripts/check_openapi.py`, `scripts/compile.sh`, `scripts/run_tests.sh` - oracle and check patterns.
- Settings: `Today` on the humidity Service; `ExpiryWindowDays` and `OrderWindowDays` on `BasketRisk.Issue.Operation`.

### Established Patterns
- Package `BasketRisk`, one `.cls` per class; bound SQL; business rules in service classes, REST thin.
- Answer key written before running, checked by independent SQL.

### Integration Points
- `SC_Data.SupplyShipment`, `SupplyShipmentLine` (`purchaseOrderId`, `productId`, `quantityShipped`), `Supplier`, `PurchaseOrder`, `ProductInventory`, `BOM`, `SalesOrder`, `SalesOrderLine`, `Issue`.
- `SC.Core.Analytics.Cube.SupplyShipmentCube` (1,777 facts on 2026-12-05).
- SCO KPI REST API (`/api/SC/scbi/v1/kpi/definitions`); no KPI definition exists in `SC_Core_Analytics_KPI.KpiDefinition` yet.
- `web/` does not exist yet.

### Data facts (loaded data, queried 2026-12-05, today 2026-12-11)
- Supply shipments: 1,667 delivered, 110 in transit. In transit: 48 promised late, 22 overdue (committed days 12-02 to 12-10, none committed on 12-11), 9 both.
- Late vs committed per supplier (delivered): SUP-0001 135/304, SUP-0002 127/292, SUP-0003 91/276, SUP-0004 99/259, SUP-0005 114/267, SUP-0006 107/269.
- Overdue shipments in transit per supplier: SUP-0001 3, SUP-0002 3, SUP-0003 8, SUP-0004 4, SUP-0005 3, SUP-0006 1.
- All 16 components have an overdue or promised late shipment.
- Stock: about 122,783 units, 61,189 expiring, 5,091 expired (summed by hand from a per-item query; the oracle confirms).
- Open issues: DOCK, RECEIVING, STORAGE humidity issues; no other.

### Research items
- The cube's `actualVsCommittedDelivery` uses `getHoursLateWithDefaultActual`: confirm what it does for undelivered shipments (it must not leak the real clock into the KPI) and the member key that restricts the base to delivered ones.
- Confirm that a percentage KPI with a supplier dimension returns the D-05 figures, whether thresholds compare with `>` or `>=`, and that the cube is built after a fresh data load.
- Confirm how IRIS serves a static HTML file behind password authentication in this container.

</code_context>

<specifics>
## Specific Ideas

- The page answers "would Sam use this on a December Monday morning?": "This week" first, then numbers, then which basket, then whom to chase.
- Demo contrast worth showing: Cocoa Ridge has the best history (67.0% on time) but the most overdue POs now (8).
- Peppermint Lovers: "0 today, 35 if the held lots are cleared".

</specifics>

<deferred>
## Deferred Ideas

- SCO KPI that raises supplier issues: out (D-08).
- Monthly trend page in Power BI, recent 30-day on-time column, value at risk in US$, links from the page to the Workbench: not in this phase.
- Read-only demo user, bootstrap of the KPI, views and web app on a clean clone, IPM: Phase 6 (scripts built here must be idempotent).
- Outside the phase, due 2026-12-06: choose the Community Idea (BON-01) and report setup bugs (BON-02).

</deferred>

---

*Phase: 5-Monday Briefing*
*Context gathered: 2026-12-05*
