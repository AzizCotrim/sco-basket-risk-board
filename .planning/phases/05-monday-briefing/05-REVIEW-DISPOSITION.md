---
phase: 05
review: 05-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "Open issues are read after the last humidity board check"
  - id: WR-02
    severity: warning
    disposition: deferred
    title: "An OPEN store order without a requested date is silently \"not at risk\""
  - id: WR-03
    severity: warning
    disposition: deferred
    title: "A split purchase order makes the whole late PO section Unavailable"
  - id: WR-04
    severity: warning
    disposition: fixed
    title: "Power BI \"Affected baskets\" has no supplier column, so rows can merge"
  - id: WR-05
    severity: warning
    disposition: deferred
    title: "The \"whole number\" guard on shipped units accepts fractions"
  - id: WR-06
    severity: warning
    disposition: deferred
    title: "Impossible-state guard - empty view DDL skip, which also weakens the setup check"
  - id: IN-01
    severity: info
    disposition: deferred
    title: "Store orders match basket ids differently from the other columns"
  - id: IN-02
    severity: info
    disposition: deferred
    title: "An unexpected exception in the check discards the differences already found"
  - id: IN-03
    severity: info
    disposition: deferred
    title: "The page request has no timeout"
  - id: IN-04
    severity: info
    disposition: deferred
    title: "\"within 1 days\" on the expiring card"
  - id: IN-05
    severity: info
    disposition: deferred
    title: "OpenAPI omits error answers and carries internal notes"
  - id: IN-06
    severity: info
    disposition: deferred
    title: "Test header claims HTTP coverage that does not exist"
  - id: IN-07
    severity: info
    disposition: deferred
    title: "A share just under 100% prints as 100.0"
  - id: IN-08
    severity: info
    disposition: deferred
    title: "Repeated helpers and a second late read"
open: 0
total: 14
recorded: 2026-12-07T11:55:14.000Z
---

# Phase 05: Code Review Disposition

The author answered "report saved filter=ok coluna=fornecedor, plano-b, corrigir WR-01" to a
recommendation to fix WR-01 and record the other findings as accepted or deferred, under the author's
gap-round criterion (05-CONTEXT.md D-38). `deferred` below stands for "accepted or deferred": the ledger
has no separate `accepted` value.

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | fixed | Author approved the fix on 2026-12-07; commit a4501ab: the humidity board is read again after the open issues |
| WR-02 | warning | deferred | Author's gap-round criterion, 2026-12-07; the review counts it on the unsafe side, but only for a data shape the loaded data does not have; nothing changed |
| WR-03 | warning | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| WR-04 | warning | fixed | Author's decision on 2026-12-07 to add the supplier column; commit da26595: `SupplierRanking[name]` = supplier is the last column of "Affected baskets" in the committed template and in README.md, and `supplier-selected.png` and `supplier-ranking.png` show it; 05-UI-SPEC.md lists it too. The final committed `.pbit` has not been opened in Power BI Desktop (05-HUMAN-CHECKS.md) |
| WR-05 | warning | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| WR-06 | warning | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| IN-01 | info | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| IN-02 | info | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| IN-03 | info | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| IN-04 | info | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| IN-05 | info | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| IN-06 | info | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| IN-07 | info | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
| IN-08 | info | deferred | Author's gap-round criterion, 2026-12-07; nothing changed |
