/// The lot to zone link in SC_Data.BasketRiskLotZone (D-02 to D-05), compared with the answer key
/// data/zone-expected.json written by scripts/zone_oracle.py before the IRIS code (D-28).
/// Run scripts/setup_zones.sh first. run_tests.sh copies data/ into the container. Two methods
/// rebuild the links; no test writes another table beyond what the zone data setup reloads.
Class BasketRisk.Test.LotZoneTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/zone-expected.json";

/// The zone data reload ends with the lot links in place, so a rerun of the setup (or of
/// ZoneDataTest) never leaves them empty (D-05, D-17b).
Method TestReloadBuildsLinks()
{
    do $$$AssertStatusOK(##class(BasketRisk.Setup.ZoneData).Install(),"the zone data reload succeeds")
    do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone"),120,"120 lot links after the reload")
}

/// Every lot has exactly one link and every link has its lot (ZONE-03).
Method TestEveryLotLinkedOnce()
{
    do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.ProductInventory"),120,"lots")
    do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone"),120,"links")
    do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.ProductInventory p WHERE NOT EXISTS (SELECT 1 FROM SC_Data.BasketRiskLotZone z WHERE z.lotId = p.uid)"),0,"lots without a link")
    do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone z WHERE NOT EXISTS (SELECT 1 FROM SC_Data.ProductInventory p WHERE p.uid = z.lotId)"),0,"links without a lot")
    do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM (SELECT lotId FROM SC_Data.BasketRiskLotZone GROUP BY lotId HAVING COUNT(*) > 1) d"),0,"lots with more than one link")
    do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone WHERE uid <> lotId"),0,"links whose uid is not the lot uid")
}

/// Zone, rank and placement of every row equal the key's lot of the same uid.
Method TestRowsEqualKey()
{
    set sc=..ReadKey(.key)
    do $$$AssertStatusOK(sc,"the answer key is readable")
    return:$$$ISERR(sc)
    set iterator=key."lot_zones".lots.%GetIterator()
    while iterator.%GetNext(.i,.lot) {
        set expected(lot.uid)=lot.zone_" "_lot.rank_" "_lot.placement
    }
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT lotId, zoneId, lotRank, placement FROM SC_Data.BasketRiskLotZone ORDER BY lotId")
    do $$$AssertTrue(rs.%SQLCODE'<0,"the link query runs")
    set rows=0,different=0,first=""
    while rs.%Next() {
        set rows=rows+1
        set uid=rs.%Get("lotId")
        set row=rs.%Get("zoneId")_" "_rs.%Get("lotRank")_" "_rs.%Get("placement")
        if $get(expected(uid))'=row {
            set different=different+1
            if first="" set first=uid_" stored "_row_" expected "_$get(expected(uid))
        }
        kill expected(uid)
    }
    do $$$AssertEquals(rows,key."lot_zones".lots.%Size(),"as many rows as lots in the key")
    do $$$AssertEquals(different,0,"rows that differ from the key, first "_first)
    do $$$AssertEquals($order(expected("")),"","no lot of the key is missing")
}

/// Lots per zone equal the key.
Method TestCountsPerZone()
{
    set sc=..ReadKey(.key)
    do $$$AssertStatusOK(sc,"the answer key is readable")
    return:$$$ISERR(sc)
    set zones=0
    set iterator=key."lot_zones".counts.%GetIterator()
    while iterator.%GetNext(.zone,.count) {
        set zones=zones+1
        do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone WHERE zoneId = ?",zone),count,"lots in "_zone)
    }
    do $$$AssertEquals(zones,4,"the key counts four zones")
}

/// A lot with no stock still gets a zone (D-04).
Method TestZeroQuantityLotsHaveZone()
{
    set total=..Number("SELECT COUNT(*) AS n FROM SC_Data.ProductInventory WHERE quantity = ?",0)
    do $$$AssertTrue(total>0,"the inventory has a lot with quantity 0")
    do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.ProductInventory p JOIN SC_Data.BasketRiskLotZone z ON z.lotId = p.uid WHERE p.quantity = ? AND z.zoneId IN (SELECT uid FROM SC_Data.BasketRiskZone)",0),total,"every lot with quantity 0 is in a zone")
}

/// Building the links twice gives the same rows.
Method TestBuildIsIdempotent()
{
    for run=1:1:2 {
        do $$$AssertStatusOK(##class(BasketRisk.Setup.LotZone).Build(),"build "_run_" succeeds")
        set print(run)=..Fingerprint()
    }
    do $$$AssertEquals($piece(print(1)," ",1),120,"120 rows after the first build")
    do $$$AssertEquals(print(2),print(1),"both builds give the same rows")
}

/// Row count and a chained CRC over the ordered links.
ClassMethod Fingerprint() As %String
{
    set crc=0,count=0
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, lotId, zoneId, lotRank, placement FROM SC_Data.BasketRiskLotZone ORDER BY uid")
    while rs.%Next() {
        set count=count+1
        set crc=$zcrc(crc_"|"_rs.%Get("uid")_"|"_rs.%Get("lotId")_"|"_rs.%Get("zoneId")_"|"_rs.%Get("lotRank")_"|"_rs.%Get("placement"),7)
    }
    quit count_" "_crc
}

ClassMethod ReadKey(Output key As %DynamicObject) As %Status
{
    set key=""
    if '##class(%File).Exists(..#KEYFILE) quit $$$ERROR($$$GeneralError,"missing file "_..#KEYFILE)
    try {
        set key=##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
        set sc=$$$OK
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The column n of the first row of a bound statement, "" when it fails.
ClassMethod Number(sql As %String, args...) As %String
{
    set rs=##class(%SQL.Statement).%ExecDirect(,sql,args...)
    if (rs.%SQLCODE<0)||'rs.%Next() quit ""
    quit rs.%Get("n")
}

}
