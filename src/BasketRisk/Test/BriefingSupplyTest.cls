/// The late supply rule of the briefing (D-01 to D-04) and the first blocks of the data body against the
/// answer key data/briefing-expected.json, which scripts/briefing_oracle.py wrote from raw rows before this
/// code existed (D-35). The pure rule is tested with synthetic rows; the key tests read the live tables
/// and the running production, so run scripts/setup_zones.sh and the humidity state A first. No row of
/// SC_Data is changed. run_tests.sh copies data/ into the container.
Class BasketRisk.Test.BriefingSupplyTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/briefing-expected.json";

Parameter TODAY = "2026-12-11";

ClassMethod Key() As %DynamicObject
{
    quit ##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
}

/// One line row of a shipment in transit, as Supply.Lines returns it.
ClassMethod Row(committed As %String, requested As %String, po As %String = "PO-1", units As %String = 10, supplier As %String = "SUP-0001", item As %String = "PART001") As %DynamicObject
{
    quit {"shipment":"SHIP-1","supplier":(supplier),"committed":(committed),"requested":(requested),"item":(item),"po":(po),"units":(units)}
}

/// The Classify answer of one row, or "".
Method One(committed As %String, requested As %String) As %DynamicObject
{
    set sc=##class(BasketRisk.Briefing.Supply).Classify([(..Row(committed,requested))],..#TODAY,.late)
    do $$$AssertStatusOK(sc,"a trusted row classifies")
    quit late
}

/// Overdue is a committed day before today (D-02): the committed day equal to today is not overdue, one
/// second before midnight of the day before is. Promised late is a committed day after the requested day.
Method TestDayBoundaries()
{
    set late=..One("2026-12-11 09:00:00","2026-12-11 00:00:00")
    do $$$AssertEquals(late.overduePos,0,"committed today is not overdue")
    do $$$AssertEquals(late.promisedLatePos,0,"committed day equal to requested day is not promised late")
    set late=..One("2026-12-10 23:59:59","2026-12-10 23:59:59")
    do $$$AssertEquals(late.overduePos,1,"committed yesterday is overdue")
    do $$$AssertEquals(late.promisedLatePos,0,"same day twice is not promised late")
    set late=..One("2026-12-12 00:00:00","2026-12-11 08:00:00")
    do $$$AssertEquals(late.promisedLatePos,1,"committed one day after requested is promised late")
    do $$$AssertEquals(late.overduePos,0,"committed tomorrow is not overdue")
    set late=..One("2026-12-11 23:00:00","2026-12-12 01:00:00")
    do $$$AssertEquals(late.promisedLatePos,0,"committed before the requested day is not promised late")
    do $$$AssertEquals(late.lines.%Size(),0,"a line that is neither is not listed")
}

/// One PO that is overdue and promised late is in both numbers (D-04), with its units in both totals.
Method TestBothCountedTwice()
{
    set rows=[(..Row("2026-12-09 10:00:00","2026-12-08 10:00:00","PO-A",100)),(..Row("2026-12-09 10:00:00","2026-12-08 10:00:00","PO-A",50,"SUP-0001","PART002")),(..Row("2026-12-10 10:00:00","2026-12-10 10:00:00","PO-B",7,"SUP-0002"))]
    set sc=##class(BasketRisk.Briefing.Supply).Classify(rows,..#TODAY,.late)
    do $$$AssertStatusOK(sc,"classifies")
    do $$$AssertEquals(late.overduePos,2,"PO-A and PO-B are overdue")
    do $$$AssertEquals(late.overdueUnits,157,"units of every overdue line")
    do $$$AssertEquals(late.promisedLatePos,1,"only PO-A is promised late")
    do $$$AssertEquals(late.promisedLateUnits,150,"units of the promised late lines")
    do $$$AssertEquals(late.bothPos,1,"one PO is in both numbers")
    do $$$AssertEquals(late.bySupplier."SUP-0001".overduePos,1,"supplier 1 has one overdue PO")
    do $$$AssertEquals(late.bySupplier."SUP-0001".promisedLatePos,1,"supplier 1 has one promised late PO")
    do $$$AssertEquals(late.bySupplier."SUP-0002".overduePos,1,"supplier 2 has one overdue PO")
    do $$$AssertEquals(late.bySupplier."SUP-0002".promisedLatePos,0,"supplier 2 has no promised late PO")
    do $$$AssertEquals(late.lines.%Size(),3,"every late line is listed once")
}

/// A row that cannot be trusted is an error, never a smaller count (D-29).
Method TestUntrustedRows()
{
    set today=..#TODAY
    set sc=##class(BasketRisk.Briefing.Supply).Classify([(..Row("","2026-12-10 00:00:00"))],today,.late)
    do $$$AssertTrue($$$ISERR(sc),"a row without committed time is an error")
    do $$$AssertEquals(late,"","no answer for an error")
    set sc=##class(BasketRisk.Briefing.Supply).Classify([(..Row("2026-12-10 00:00:00",""))],today,.late)
    do $$$AssertTrue($$$ISERR(sc),"a row without requested time is an error")
    set sc=##class(BasketRisk.Briefing.Supply).Classify([(..Row("2026-12-10 00:00:00","2026-12-10 00:00:00","PO-1",10,"SUP-0001",""))],today,.late)
    do $$$AssertTrue($$$ISERR(sc),"a shipment without a line (no productId) is an error")
    set sc=##class(BasketRisk.Briefing.Supply).Classify([(..Row("2026-12-10 00:00:00","2026-12-10 00:00:00",""))],today,.late)
    do $$$AssertTrue($$$ISERR(sc),"a line without purchaseOrderId is an error")
    set sc=##class(BasketRisk.Briefing.Supply).Classify([(..Row("2026-12-10 00:00:00","2026-12-10 00:00:00","PO-1","x"))],today,.late)
    do $$$AssertTrue($$$ISERR(sc),"units that are not a number are an error")
    set sc=##class(BasketRisk.Briefing.Supply).Classify([(..Row("2026-12-10 00:00:00","2026-12-10 00:00:00","PO-1",10,""))],today,.late)
    do $$$AssertTrue($$$ISERR(sc),"a shipment without a supplier is an error")
    set sc=##class(BasketRisk.Briefing.Supply).Classify([(..Row("2026-12-10 00:00:00","2026-12-10 00:00:00"))],"2026-02-30",.late)
    do $$$AssertTrue($$$ISERR(sc),"a today that is not a real date is an error")
    set sc=##class(BasketRisk.Briefing.Supply).Classify([],today,.late)
    do $$$AssertStatusOK(sc,"no row at all is zero in transit")
    do $$$AssertEquals(late.overduePos,0,"zero overdue")
}

/// The late figures of the live tables equal the key, and Data.Build with the live context gives the key
/// meta and cards.late byte for byte.
Method TestKeyLateCard()
{
    set key=..Key().data
    set sc=##class(BasketRisk.Briefing.Supply).Late(..#TODAY,.late)
    do $$$AssertStatusOK(sc,"Late reads the live shipments")
    do $$$AssertEquals(late.overduePos,key.cards.late.overduePos,"overdue POs equal the key")
    do $$$AssertEquals(late.overdueUnits,key.cards.late.overdueUnits,"overdue units equal the key")
    do $$$AssertEquals(late.promisedLatePos,key.cards.late.promisedLatePos,"promised late POs equal the key")
    do $$$AssertEquals(late.promisedLateUnits,key.cards.late.promisedLateUnits,"promised late units equal the key")
    do $$$AssertEquals(late.bothPos,key.cards.late.bothPos,"both equal the key")
    do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
    do $$$AssertEquals(ctx.settingsError,"","the live settings are readable")
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertStatusOK(sc,"Build answers")
    do $$$AssertEquals(body.contract,1,"contract 1")
    do $$$AssertEquals(body.meta.%ToJSON(),key.meta.%ToJSON(),"meta equals the key")
    do $$$AssertEquals(body.cards.late.%ToJSON(),key.cards.late.%ToJSON(),"cards.late equals the key")
}

/// A settings failure makes meta and cards.late unavailable with the PRODUCTION fix line and no figure.
Method TestSettingsError()
{
    set ctx={"today":"","settingsError":"the Today setting is not a real date"}
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertStatusOK(sc,"Build still answers")
    set fix=##class(BasketRisk.Briefing.Data).#FIXPRODUCTION
    do $$$AssertEquals(body.meta.%ToJSON(),{"state":"unavailable","fix":(fix)}.%ToJSON(),"meta is unavailable with PRODUCTION")
    do $$$AssertEquals(body.cards.late.%ToJSON(),{"state":"unavailable","fix":(fix)}.%ToJSON(),"cards.late is unavailable with PRODUCTION")
    do $$$AssertTrue($find(fix,"Status()")>0,"the PRODUCTION line names the Status check")
}

}
