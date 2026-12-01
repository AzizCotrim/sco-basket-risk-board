/// Which lot a humidity issue is about, until Phase 3 links lots to zones.
///
/// The author's LOT rule (02-NOTES.md, "Author decisions", LOT=today): the impacted object of every
/// zone's issue is the earliest-expiring soft-list lot (PART001, PART003, PART004, PART005, PART006)
/// with quantity above 0 and expirationDate on or after the Today setting; same lot for every zone.
/// The soft list is brief decision 2.
///
/// zoneId is the Phase 3 seam: today it is ignored, Phase 3 replaces this rule with the zone-to-lot
/// link and keeps the signature.
Class BasketRisk.Humidity.Exposure Extends %RegisteredObject
{

/// Soft products of brief decision 2, comma separated (five items).
Parameter SOFTPRODUCTS = "PART001,PART003,PART004,PART005,PART006";

/// Sets lotUid to the uid of the earliest-expiring soft lot that is still in stock on or after
/// refDate (yyyy-mm-dd). Error status when no lot qualifies. The query is bound, never concatenated.
ClassMethod MostExposedLot(zoneId As %String, refDate As %String, Output lotUid As %String) As %Status
{
    set lotUid=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT TOP 1 uid FROM SC_Data.ProductInventory WHERE productId IN (?,?,?,?,?) AND quantity > ? AND expirationDate >= ? ORDER BY expirationDate, uid")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute($piece(..#SOFTPRODUCTS,",",1),$piece(..#SOFTPRODUCTS,",",2),$piece(..#SOFTPRODUCTS,",",3),$piece(..#SOFTPRODUCTS,",",4),$piece(..#SOFTPRODUCTS,",",5),0,refDate_" 00:00:00")
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"MostExposedLot SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if 'rs.%Next() quit $$$ERROR($$$GeneralError,"no soft lot in stock on or after "_refDate)
    set lotUid=rs.%Get("uid")
    quit $$$OK
}

}
