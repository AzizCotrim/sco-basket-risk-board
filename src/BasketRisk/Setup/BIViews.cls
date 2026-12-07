/// The SQL views Power BI imports (BRF-06, D-32). This class is their versioned source: Install creates
/// or replaces them, so it is safe to rerun. The views carry the rules of the page: the business today of
/// the production, overdue and promised late by calendar day on shipments in transit (D-01, D-02), late
/// delivered when more than 28800 seconds (8 hours) after the committed time (D-05, D-45), the status of
/// the page through BriefingStatus (D-48), the percentage of the page through BriefingPct, and the order
/// of the supplier table (D-26, D-43). They only read: nothing here changes a row of any table.
///
/// A view column has the name the answer key uses (data/briefing-expected.json, section bi). Strings that
/// are grouped or ranked go through %EXACT so that SQL does not upper-case them. The DDL is constant
/// text: no input enters it. The KPI name in it is the one of BasketRisk.Setup.Briefing.
Class BasketRisk.Setup.BIViews Extends %RegisteredObject
{

/// One row: the business today and the thresholds of the stored KPI definition (D-07). No row when the
/// KPI definition is missing.
Parameter CONTEXT = "CREATE OR REPLACE VIEW BasketRisk_BI.Context AS SELECT CAST(BasketRisk_Setup.BusinessToday() AS DATE) AS businessToday, k.watchingThreshold AS watching, k.warningThreshold AS warning FROM SC_Core_Analytics_KPI.KpiDefinition k WHERE k.name = 'BasketRiskSupplierLate'";

/// One row per supplier: overdue and promised late POs, delivered and late delivered shipments, on-time
/// percentage and status (both NULL without a delivery) and the chase rank of the supplier table.
Parameter SUPPLIERRANKING = "CREATE OR REPLACE VIEW BasketRisk_BI.SupplierRanking AS SELECT r.supplier AS supplier, r.name AS name, r.overduePos AS overduePos, r.promisedLatePos AS promisedLatePos, r.delivered AS delivered, r.lateDelivered AS lateDelivered, BasketRisk_Setup.BriefingPct(r.delivered - r.lateDelivered, r.delivered) AS onTimePct, BasketRisk_Setup.BriefingStatus(r.lateDelivered, r.delivered, (SELECT k.watchingThreshold FROM SC_Core_Analytics_KPI.KpiDefinition k WHERE k.name = 'BasketRiskSupplierLate'), (SELECT w.warningThreshold FROM SC_Core_Analytics_KPI.KpiDefinition w WHERE w.name = 'BasketRiskSupplierLate')) AS status, ROW_NUMBER() OVER (ORDER BY r.overduePos DESC, r.promisedLatePos DESC, r.supplier) AS chaseRank FROM (SELECT %EXACT(s.uid) AS supplier, s.name AS name, (SELECT COUNT(DISTINCT %EXACT(ol.purchaseOrderId)) FROM SC_Data.SupplyShipment o JOIN SC_Data.SupplyShipmentLine ol ON ol.supplyShipmentId = o.uid WHERE o.supplierId = s.uid AND o.actualTimeOfArrival IS NULL AND CAST(o.committedTimeOfArrival AS DATE) < CAST(BasketRisk_Setup.BusinessToday() AS DATE)) AS overduePos, (SELECT COUNT(DISTINCT %EXACT(pl.purchaseOrderId)) FROM SC_Data.SupplyShipment p JOIN SC_Data.SupplyShipmentLine pl ON pl.supplyShipmentId = p.uid WHERE p.supplierId = s.uid AND p.actualTimeOfArrival IS NULL AND CAST(p.committedTimeOfArrival AS DATE) > CAST(p.requestedTimeOfArrival AS DATE)) AS promisedLatePos, (SELECT COUNT(*) FROM SC_Data.SupplyShipment d WHERE d.supplierId = s.uid AND d.actualTimeOfArrival IS NOT NULL) AS delivered, (SELECT COUNT(*) FROM SC_Data.SupplyShipment e WHERE e.supplierId = s.uid AND e.actualTimeOfArrival IS NOT NULL AND DATEDIFF('ss', e.committedTimeOfArrival, e.actualTimeOfArrival) > 28800) AS lateDelivered FROM SC_Data.Supplier s) r";

/// One row per purchase order and item of the lines in transit that are overdue or promised late, with
/// the units added, the item name (NULL without a Product row), the two days and the two flags as 1 or 0.
Parameter LATEPOLINE = "CREATE OR REPLACE VIEW BasketRisk_BI.LatePOLine AS SELECT x.po AS po, x.supplier AS supplier, x.item AS item, p.name AS itemName, x.units AS units, x.requested AS requested, x.committed AS committed, CASE WHEN x.committed < CAST(BasketRisk_Setup.BusinessToday() AS DATE) THEN 1 ELSE 0 END AS overdue, CASE WHEN x.committed > x.requested THEN 1 ELSE 0 END AS promisedLate FROM (SELECT %EXACT(n.po) AS po, %EXACT(n.supplier) AS supplier, %EXACT(n.item) AS item, SUM(n.units) AS units, n.requested AS requested, n.committed AS committed FROM (SELECT l.purchaseOrderId AS po, h.supplierId AS supplier, l.productId AS item, l.quantityShipped AS units, CAST(h.requestedTimeOfArrival AS DATE) AS requested, CAST(h.committedTimeOfArrival AS DATE) AS committed FROM SC_Data.SupplyShipment h JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = h.uid WHERE h.actualTimeOfArrival IS NULL) n GROUP BY %EXACT(n.po), %EXACT(n.supplier), %EXACT(n.item), n.requested, n.committed) x LEFT OUTER JOIN SC_Data.Product p ON p.uid = x.item WHERE x.committed < CAST(BasketRisk_Setup.BusinessToday() AS DATE) OR x.committed > x.requested";

/// One row per supplier and basket with late units: the units of the late lines whose item is a component
/// of the basket, each line once (D-41), the late POs, the basket name (NULL without a Product row) and
/// the earliest committed day today or later of a shipment in transit of that supplier carrying a
/// component, or "none" (D-44).
Parameter SUPPLIERBASKET = "CREATE OR REPLACE VIEW BasketRisk_BI.SupplierBasket AS SELECT g.supplier AS supplier, g.basket AS basket, p.name AS basketName, g.lateUnits AS lateUnits, g.latePos AS latePos, COALESCE((SELECT TO_CHAR(MIN(CAST(f.committedTimeOfArrival AS DATE)), 'YYYY-MM-DD') FROM SC_Data.SupplyShipment f JOIN SC_Data.SupplyShipmentLine fl ON fl.supplyShipmentId = f.uid JOIN (SELECT DISTINCT %EXACT(m.productId) AS basket, m.itemId AS item FROM SC_Data.BOM m) k ON k.item = fl.productId WHERE f.supplierId = g.supplier AND k.basket = g.basket AND f.actualTimeOfArrival IS NULL AND CAST(f.committedTimeOfArrival AS DATE) >= CAST(BasketRisk_Setup.BusinessToday() AS DATE)), 'none') AS nextDate FROM (SELECT %EXACT(n.supplier) AS supplier, %EXACT(c.basket) AS basket, SUM(n.units) AS lateUnits, COUNT(DISTINCT %EXACT(n.po)) AS latePos FROM (SELECT l.purchaseOrderId AS po, h.supplierId AS supplier, l.productId AS item, l.quantityShipped AS units FROM SC_Data.SupplyShipment h JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = h.uid WHERE h.actualTimeOfArrival IS NULL AND (CAST(h.committedTimeOfArrival AS DATE) < CAST(BasketRisk_Setup.BusinessToday() AS DATE) OR CAST(h.committedTimeOfArrival AS DATE) > CAST(h.requestedTimeOfArrival AS DATE))) n JOIN (SELECT DISTINCT %EXACT(b.productId) AS basket, b.itemId AS item FROM SC_Data.BOM b) c ON c.item = n.item GROUP BY %EXACT(n.supplier), %EXACT(c.basket) HAVING SUM(n.units) > 0) g LEFT OUTER JOIN SC_Data.Product p ON p.uid = g.basket";

/// The business today of the views, yyyy-mm-dd: the Today setting the page reads. It raises when the
/// setting cannot be read, so a view fails instead of answering with a NULL today and nothing overdue.
ClassMethod BusinessToday() As %String [ SqlName = BusinessToday, SqlProc ]
{
    set sc=##class(BasketRisk.Lot.Stock).Settings(.today,.expiryWindowDays,.orderWindowDays,.uidPrefix)
    quit ..RequireDay(sc,$get(today))
}

/// day when sc is OK and day is not empty; otherwise it raises.
ClassMethod RequireDay(sc As %Status, day As %String) As %String
{
    $$$ThrowOnError(sc)
    if $get(day)="" $$$ThrowStatus($$$ERROR($$$GeneralError,"the business today is empty"))
    quit day
}

/// The one-decimal percentage of the page, or "" (SQL NULL) when den is 0.
ClassMethod BriefingPct(num As %Integer, den As %Integer) As %String [ SqlName = BriefingPct, SqlProc ]
{
    quit ##class(BasketRisk.Briefing.Format).Pct(num,den)
}

/// The supplier status of the page, or "" (SQL NULL) when nothing was delivered. Missing thresholds
/// raise: without them there is no status to show.
ClassMethod BriefingStatus(late As %Integer, delivered As %Integer, watching As %Numeric, warning As %Numeric) As %String [ SqlName = BriefingStatus, SqlProc ]
{
    if +$get(delivered)<1 quit ""
    if '$isvalidnum($get(watching))||'$isvalidnum($get(warning)) $$$ThrowStatus($$$ERROR($$$GeneralError,"the KPI thresholds are not numbers"))
    quit ##class(BasketRisk.Briefing.OnTime).Status(late,delivered,watching,warning)
}

/// Creates or replaces every view of this class, in order, and prints "@@BRIEFING-VIEWS-OK views=<n>"
/// with the number created, or "@@BRIEFING-VIEWS-ERROR <text>" at the first failure.
ClassMethod Install() As %Status
{
    set views=0,sc=$$$OK
    try {
        for name="CONTEXT","SUPPLIERRANKING","LATEPOLINE","SUPPLIERBASKET" {
            set ddl=$parameter($classname(),name)
            continue:ddl=""
            set result=##class(%SQL.Statement).%ExecDirect(,ddl)
            if result.%SQLCODE<0 {
                set sc=$$$ERROR($$$GeneralError,name_" SQLCODE "_result.%SQLCODE_" "_result.%Message)
                quit
            }
            set views=views+1
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISERR(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-VIEWS-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
        quit sc
    }
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-VIEWS-OK views="_views)
    quit $$$OK
}

}
