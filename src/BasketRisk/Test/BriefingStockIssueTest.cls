/// The expiring stock card and the open issues card of the Monday briefing (D-11 to D-14, D-19, D-39, D-40)
/// and the humidity board kept consistent across the packable answers, against the answer key
/// data/briefing-expected.json (D-35). The rules are tested with plain rows and arrays; the key tests read
/// the live tables and the running production, so run scripts/setup_zones.sh and the humidity state A
/// (scripts/check_lots.sh) first. No row of SC_Data, no board state and no KPI is written. run_tests.sh
/// copies data/ into the container.
Class BasketRisk.Test.BriefingStockIssueTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/briefing-expected.json";

Parameter TODAY = "2026-12-11";

ClassMethod Key() As %DynamicObject
{
    quit ##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
}

/// One lot with stock, as Expiry.Lots returns it.
ClassMethod Lot(uid As %String, item As %String, quantity As %Integer, expires As %String, name As %String = "") As %DynamicObject
{
    quit {"uid":(uid),"item":(item),"name":(name),"quantity":(quantity),"expirationDate":(expires)}
}

/// Settings gives the production settings and Context still answers as before (D-04, D-05).
Method TestSettings()
{
    set sc=##class(BasketRisk.Lot.Stock).Settings(.today,.expiryDays,.orderDays,.prefix)
    do $$$AssertStatusOK(sc,"Settings reads the running production")
    do $$$AssertEquals(today,..#TODAY,"today is the business today")
    do $$$AssertEquals(expiryDays,21,"the expiry window is 21 days")
    do $$$AssertEquals(orderDays,7,"the order window is 7 days")
    do $$$AssertEquals(prefix,##class(BasketRisk.Issue.Operation).#UIDPREFIX,"the prefix is the humidity issue prefix")
    set sc=##class(BasketRisk.Lot.Stock).Context(.cToday,.cWindow,.cPrefix,.cComplete,.cHour)
    do $$$AssertStatusOK(sc,"Context still answers")
    do $$$AssertEquals(cToday,today,"Context today is the Settings today")
    do $$$AssertEquals(cWindow,expiryDays,"Context window is the Settings expiry window")
    do $$$AssertEquals(cPrefix,prefix,"Context prefix is the Settings prefix")
    do $$$AssertTrue(##class(BasketRisk.Lot.Stock).ValidBoard(cComplete,cHour),"Context still returns a valid board")
}

/// A lot expiring on day 21 is not expiring, day 20 is, a lot before today is expired and outside expiring
/// (Phase 4 D-01); units and lots are counted per class and the percentages have one decimal, half up.
Method TestExpiryBoundary()
{
    set rows=[(..Lot("L1","A",100,"2026-12-31 10:00:00")),(..Lot("L2","A",100,"2027-01-01 00:00:00")),(..Lot("L3","B",50,"2026-12-10 23:59:59")),(..Lot("L4","B",50,"2026-12-11 00:00:00")),(..Lot("L5","C",700,"2028-01-01 00:00:00"))]
    set sc=##class(BasketRisk.Briefing.Expiry).Card(rows,5,..#TODAY,21,.card)
    do $$$AssertStatusOK(sc,"a trusted set of lots classifies")
    do $$$AssertEquals(card.state,"ok","the card is ok")
    do $$$AssertEquals(card.stockUnits,1000,"all units in stock")
    do $$$AssertEquals(card.expiringUnits,150,"day 20 (2026-12-31) and today count, day 21 (2027-01-01) does not")
    do $$$AssertEquals(card.expiringLots,2,"two expiring lots")
    do $$$AssertEquals(card.expiredUnits,50,"the lot of yesterday is expired")
    do $$$AssertEquals(card.expiredLots,1,"one expired lot, not inside expiring")
    do $$$AssertEquals(card.expiringPct,"15.0","150 of 1000 units")
    do $$$AssertEquals(card.expiredPct,"5.0","50 of 1000 units")
    set rows=[(..Lot("L1","A",1,"2026-12-15 00:00:00")),(..Lot("L2","B",15999,"2028-01-01 00:00:00"))]
    set sc=##class(BasketRisk.Briefing.Expiry).Card(rows,2,..#TODAY,21,.card)
    do $$$AssertEquals(card.expiringPct,"<0.1","a share above 0 that would print 0.0 is <0.1")
}

/// Items with expiring units, most units first, then item id; earliest is the earliest expiring day
/// of the item (D-12, D-43). An expired lot of the item is not in the figures.
Method TestExpiryItems()
{
    set rows=[(..Lot("L1","B",40,"2026-12-20 08:00:00","Beta")),(..Lot("L2","A",40,"2026-12-18 08:00:00","Alpha")),(..Lot("L3","A",10,"2026-12-12 08:00:00","Alpha")),(..Lot("L4","C",90,"2026-12-30 08:00:00","")),(..Lot("L5","A",500,"2026-12-01 08:00:00","Alpha"))]
    set sc=##class(BasketRisk.Briefing.Expiry).Card(rows,5,..#TODAY,21,.card)
    do $$$AssertStatusOK(sc,"classifies")
    do $$$AssertEquals(card.items.%Size(),3,"every item with expiring units")
    do $$$AssertEquals(card.items.%Get(0).item,"C","most units first")
    do $$$AssertEquals(card.items.%Get(1).item,"A","A has 50 expiring units, B has 40")
    do $$$AssertEquals(card.items.%Get(1).units,50,"A expiring units")
    do $$$AssertEquals(card.items.%Get(1).earliest,"2026-12-12","A earliest expiring day, not the expired lot")
    do $$$AssertEquals(card.items.%Get(2).item,"B","B last")
    set rows=[(..Lot("L1","B",40,"2026-12-20 08:00:00")),(..Lot("L2","A",40,"2026-12-18 08:00:00"))]
    set sc=##class(BasketRisk.Briefing.Expiry).Card(rows,2,..#TODAY,21,.card)
    do $$$AssertEquals(card.items.%Get(0).item,"A","equal units sort by item id")
    do $$$AssertEquals(card.items.%Get(0).name,"","an item with no name has a null name")
}

/// No lot with stock but table rows present: ok, zero stock, no percentage. An empty table is noData.
Method TestExpiryZeroStock()
{
    set sc=##class(BasketRisk.Briefing.Expiry).Card([],7,..#TODAY,21,.card)
    do $$$AssertStatusOK(sc,"zero stock is a state, not an error")
    do $$$AssertEquals(card.state,"ok","zero stock with table rows is ok")
    do $$$AssertEquals(card.stockUnits,0,"zero units in stock")
    do $$$AssertEquals(card.expiringPct,"","no percentage with no stock")
    do $$$AssertEquals(card.%GetTypeOf("expiringPct"),"null","expiringPct is null")
    do $$$AssertEquals(card.%GetTypeOf("expiredPct"),"null","expiredPct is null")
    do $$$AssertEquals(card.items.%Size(),0,"no items")
    set sc=##class(BasketRisk.Briefing.Expiry).Card([],0,..#TODAY,21,.card)
    do $$$AssertStatusOK(sc,"an empty table is a state")
    do $$$AssertEquals(card.state,"noData","no inventory rows at all is noData")
}

/// A lot with no readable expirationDate makes the card an error: never a lower count.
Method TestExpiryBadDate()
{
    set sc=##class(BasketRisk.Briefing.Expiry).Card([(..Lot("L1","A",10,"2026-12-12 00:00:00")),(..Lot("L2","A",10,""))],2,..#TODAY,21,.card)
    do $$$AssertTrue($$$ISERR(sc),"a lot without expirationDate is an error")
    do $$$AssertEquals(card,"","no card for an error")
    set sc=##class(BasketRisk.Briefing.Expiry).Card([(..Lot("L1","A",10,"2026-02-30 00:00:00"))],1,..#TODAY,21,.card)
    do $$$AssertTrue($$$ISERR(sc),"a date that is not real is an error")
    set ctx={"today":(..#TODAY),"expiryWindowDays":21,"settingsError":"the Today setting is not a real date"}
    set block=##class(BasketRisk.Briefing.Data).ExpiringCard(ctx)
    do $$$AssertEquals(block.%ToJSON(),{"state":"unavailable","fix":(##class(BasketRisk.Briefing.Data).#FIXPRODUCTION)}.%ToJSON(),"a settings failure is unavailable with PRODUCTION")
}

/// The live tables give the key figures of cards.expiring, byte for byte.
Method TestKeyExpiringCard()
{
    set key=..Key().data
    do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
    do $$$AssertEquals(ctx.settingsError,"","the live settings are readable")
    set block=##class(BasketRisk.Briefing.Data).ExpiringCard(ctx)
    do $$$AssertEquals(block.%ToJSON(),key.cards.expiring.%ToJSON(),"cards.expiring equals the key")
}

}
