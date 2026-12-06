# API Coverage — SCO Business KPI and Analytics API, Power BI over ODBC

> Full coverage by default. Opt-outs are explicit, reasoned decisions.

| capability | decision | reason |
|---|---|---|
| kpi.create-definition | INTEGRATE | 05-02 EnsureKpi creates BasketRiskSupplierLate when absent (in-process, REST POST fallback) |
| kpi.get-definition-by-name | INTEGRATE | 05-02 setup compares the stored definition; 05-04 reads thresholds and status from it |
| kpi.get-value | INTEGRATE | 05-04 engine call for the total; 05-07 check reads GET /kpi/values |
| kpi.get-value-expand-dimension | INTEGRATE | 05-04 and 05-07 read the supplier dimension rows |
| kpi.update-definition | OPT-OUT | setup never rewrites the author's KPI; it reports differences instead (T-05-09) |
| kpi.delete-definition | OPT-OUT | the page and setup are read only toward the KPI; deleting would remove the author's KPI |
| kpi.list-definitions | OPT-OUT | one KPI is read by its name; a list adds nothing to the briefing |
| kpi.raise-issues | OPT-OUT | D-08: the KPI raises no issues (issueKpi false) |
| cube.build | INTEGRATE | 05-02 BuildCube builds SupplyShipmentCube in the idempotent setup |
| cube.define-own | OPT-OUT | D-05: the built-in SupplyShipmentCube is used, no own cube |
| odbc.import-views | INTEGRATE | 05-12 views imported by Power BI Desktop in 05-13 (D-32) |
| odbc.direct-query | OPT-OUT | D-32: Power BI imports the views |
| powerbi.service-publish | OPT-OUT | D-34: the deliverable is a .pbit without data, connection steps and screenshots |
