# Phase 5 deferred items

## From 05-12 (2026-12-07), limit of the Power BI views, not decided

- The page refuses a supply row it cannot trust and shows `Unavailable` (`BasketRisk.Briefing.Supply.Classify`).
  The `BasketRisk_BI` views have no such rule, and the 05-12 plan gives none. With bad data they would answer
  with a smaller or better figure: an in-transit shipment without a committed or requested day, without lines
  or without a PO id would be missing or undercounted, and a delivered shipment without a committed time would
  count as on time. The views also read the KPI thresholds without the page's check that the definition is
  Active and unchanged. The loaded data has no such shipment (queried 2026-12-07: 0 rows). Whether the views
  should fail instead is the author's decision.

## From 05-11 (2026-12-07), pre-existing, not fixed

- `BasketRisk.Briefing.Data.SuppliersBlock` (05-04) builds "Who to chase" from the rows of `SC_Data.Supplier`.
  A shipment whose supplier has no row there is not listed, so its overdue and promised late POs are missing
  from the table although the late card counts them. The loaded data has no such shipment: the answer key
  oracle stops on an unknown supplier, and `check_briefing.sh` passes. The This week supplier sentence has a
  guard for the zero case only.
