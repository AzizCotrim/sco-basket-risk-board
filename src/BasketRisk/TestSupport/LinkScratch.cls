/// A private copy of the lot to zone link for the tests that need a lot without a link (review WR-03).
/// BasketRisk.TestSupport.ExposureProbe reads it instead of SC_Data.BasketRiskLotZone, so a test never
/// deletes from the live table that the production and the Lot API read. It lives outside
/// BasketRisk.Test because every class there is run as a test case.
Class BasketRisk.TestSupport.LinkScratch Extends %Persistent
{

Property lotId As %String(MAXLEN = 200);

Property zoneId As %String(MAXLEN = 200);

/// Replaces the copy with every live link except those of lotUid. Returns the number of live links
/// of that lot that the copy leaves out, or -1 when a statement failed. Writes only this table.
ClassMethod CopyWithout(lotUid As %String) As %Integer
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"DELETE FROM BasketRisk_TestSupport.LinkScratch")
    if rs.%SQLCODE<0 quit -1
    set rs=##class(%SQL.Statement).%ExecDirect(,"INSERT INTO BasketRisk_TestSupport.LinkScratch (lotId, zoneId) SELECT lotId, zoneId FROM SC_Data.BasketRiskLotZone WHERE lotId <> ?",lotUid)
    if rs.%SQLCODE<0 quit -1
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) FROM SC_Data.BasketRiskLotZone WHERE lotId = ?",lotUid)
    if (rs.%SQLCODE<0)||'rs.%Next() quit -1
    quit +rs.%GetData(1)
}

/// Empties the copy.
ClassMethod Clear()
{
    do ##class(%SQL.Statement).%ExecDirect(,"DELETE FROM BasketRisk_TestSupport.LinkScratch")
}

}
