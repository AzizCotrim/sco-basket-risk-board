# Phase 5 deferred items

## From 05-11 (2026-12-07), pre-existing, not fixed

- `BasketRisk.Briefing.Data.SuppliersBlock` (05-04) builds "Who to chase" from the rows of `SC_Data.Supplier`.
  A shipment whose supplier has no row there is not listed, so its overdue and promised late POs are missing
  from the table although the late card counts them. The loaded data has no such shipment: the answer key
  oracle stops on an unknown supplier, and `check_briefing.sh` passes. The This week supplier sentence has a
  guard for the zero case only.
