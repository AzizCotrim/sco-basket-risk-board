/// Which soft lots of a warehouse zone are exposed to its humidity, on the lot to zone link of
/// SC_Data.BasketRiskLotZone.
///
/// A lot is exposed when it is linked to the zone, is a soft-list item (PART001, PART003, PART004,
/// PART005, PART006; brief decision 2), has quantity above 0 and an expirationDate on or after Today
/// (D-18). The most exposed lot of a zone is the one that expires first (D-20). This replaces the
/// Phase 2 rule of one lot for every zone; the date criterion is the same.
Class BasketRisk.Humidity.Exposure Extends %RegisteredObject
{

/// Soft products of brief decision 2, comma separated (five items).
Parameter SOFTPRODUCTS = "PART001,PART003,PART004,PART005,PART006";

/// The table CheckLinks reads the lot to zone link from. A class constant, never input: a test double
/// overrides it with a private copy so a test can show a lot without a link without touching the live
/// table that the production and the Lot API read (review WR-03).
Parameter LINKTABLE = "SC_Data.BasketRiskLotZone";

/// Fails when a soft lot with stock has no zone link: no SC_Data.BasketRiskLotZone row of the lot
/// that joins an existing SC_Data.BasketRiskZone (D-30, D-10). Without its link a lot drops out of
/// ExposedLots in silence and would read as "no exposed soft lots". The Process preflight uses this
/// check, and the Lot API (04-05) uses the same one, so the issue and the API agree. A failed read is
/// an error, never "linked". unlinked is the number of such lots, or "" when the count could not be
/// read: the Lot API answers "link incomplete" only for a counted missing link.
ClassMethod CheckLinks(Output unlinked As %Integer) As %Status
{
    set unlinked=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT COUNT(*) AS n FROM SC_Data.ProductInventory p WHERE p.productId %INLIST ? AND p.quantity > ? AND NOT EXISTS (SELECT 1 FROM "_..#LINKTABLE_" z JOIN SC_Data.BasketRiskZone b ON b.uid = z.zoneId WHERE z.lotId = p.uid)")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute($listfromstring(..#SOFTPRODUCTS),0)
    if (rs.%SQLCODE<0)||'rs.%Next() quit $$$ERROR($$$GeneralError,"CheckLinks SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set unlinked=+rs.%Get("n")
    if unlinked>0 quit $$$ERROR($$$GeneralError,unlinked_" soft lot(s) with stock have no zone link: run scripts/setup_zones.sh")
    quit $$$OK
}

/// Sets lotUid to the uid of the first lot ExposedLots lists for the zone at refDate (yyyy-mm-dd):
/// the earliest-expiring exposed lot (D-20). Error status when the zone has no exposed soft lot.
ClassMethod MostExposedLot(zoneId As %String, refDate As %String, Output lotUid As %String) As %Status
{
    set lotUid=""
    set sc=..ExposedLots(zoneId,refDate,.lots)
    if $$$ISERR(sc) quit sc
    if lots.%Size()=0 quit $$$ERROR($$$GeneralError,"no exposed soft lot in zone "_zoneId_" on or after "_refDate)
    set lotUid=lots.%Get(0).uid
    quit $$$OK
}

/// The exposed lots of a zone at refDate (yyyy-mm-dd): lots linked to the zone that are a soft
/// item, have quantity above 0 and an expirationDate on or after refDate (D-06, D-18). Each element
/// is {uid, item, quantity, expires}, ordered by expirationDate, then uid. A zone without such a
/// lot gives an empty array. The query is bound, never concatenated, and the soft list is bound whole
/// as one %INLIST value, so a change to SOFTPRODUCTS reaches every query (WR-05).
ClassMethod ExposedLots(zoneId As %String, refDate As %String, Output lots As %DynamicArray) As %Status
{
    set lots=[]
    if '##class(BasketRisk.Humidity.Weather).ValidToday(refDate) quit $$$ERROR($$$GeneralError,"the reference date is not a real date (yyyy-mm-dd): "_refDate)
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT l.uid, l.productId, l.quantity, l.expirationDate FROM SC_Data.BasketRiskLotZone z JOIN SC_Data.ProductInventory l ON l.uid = z.lotId WHERE z.zoneId = ? AND l.productId %INLIST ? AND l.quantity > ? AND l.expirationDate >= ? ORDER BY l.expirationDate, l.uid")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(zoneId,$listfromstring(..#SOFTPRODUCTS),0,refDate_" 00:00:00")
    while rs.%Next() {
        set lot={}
        do lot.%Set("uid",rs.%Get("uid"),"string")
        do lot.%Set("item",rs.%Get("productId"),"string")
        do lot.%Set("quantity",+rs.%Get("quantity"),"number")
        do lot.%Set("expires",rs.%Get("expirationDate"),"string")
        do lots.%Push(lot)
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"ExposedLots SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    quit $$$OK
}

}
