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


/// The prefix of the humidity issues and one issue row as Issues.Rows returns it.
ClassMethod Issue(uid As %String, status As %String = "open", description As %String = "") As %DynamicObject
{
    quit {"uid":(uid),"status":(status),"description":(description)}
}

/// One packable answer with its held lots, [zone, units] pairs.
ClassMethod Answer(basket As %String, name As %String, held As %String = "") As %DynamicObject
{
    set lots=[]
    set count=$select(held="":0,1:$listlength(held))
    for i=1:2:count do lots.%Push({"zone":($list(held,i)),"quantity":($list(held,i+1))})
    quit {"basket":(basket),"name":(name),"heldLots":(lots)}
}

/// A humidity board of one read.
ClassMethod Read(complete As %Boolean, hour As %String) As %DynamicObject
{
    quit ##class(BasketRisk.Lot.Stock).BoardObject(complete,hour)
}

/// The board is complete only when the first read, every packable read and the last read are complete with
/// the same lastHour (research Pattern 5, Phase 4 D-43 (7)); lastHour is the one of the last read.
Method TestCombine()
{
    set h="2026-11-26T17:00",other="2026-11-26T18:00"
    set board=##class(BasketRisk.Briefing.Board).Combine(..Read(1,h),[(..Read(1,h)),(..Read(1,h))],..Read(1,h))
    do $$$AssertEquals(board.complete,1,"all reads complete with the same hour")
    do $$$AssertEquals(board.lastHour,h,"lastHour of the last read")
    set board=##class(BasketRisk.Briefing.Board).Combine(..Read(1,h),[(..Read(1,h)),(..Read(0,h)),(..Read(1,h))],..Read(1,h))
    do $$$AssertEquals(board.complete,0,"one incomplete read")
    set board=##class(BasketRisk.Briefing.Board).Combine(..Read(1,h),[(..Read(1,h)),(..Read(1,other))],..Read(1,h))
    do $$$AssertEquals(board.complete,0,"one read with another hour")
    set board=##class(BasketRisk.Briefing.Board).Combine(..Read(1,h),[(..Read(1,h))],..Read(0,h))
    do $$$AssertEquals(board.complete,0,"the last read incomplete")
    do $$$AssertEquals(board.lastHour,h,"lastHour of the last read when incomplete")
    set board=##class(BasketRisk.Briefing.Board).Combine(..Read(1,h),[(..Read(1,h))],..Read(1,other))
    do $$$AssertEquals(board.complete,0,"the last read with another hour")
    do $$$AssertEquals(board.lastHour,other,"lastHour is the one of the last read")
    set board=##class(BasketRisk.Briefing.Board).Combine(..Read(0,h),[(..Read(1,h))],..Read(1,h))
    do $$$AssertEquals(board.complete,0,"the first read incomplete")
    set board=##class(BasketRisk.Briefing.Board).Combine(..Read(0,""),[],..Read(0,""))
    do $$$AssertEquals(board.complete,0,"never evaluated is incomplete")
    do $$$AssertEquals(board.%GetTypeOf("lastHour"),"null","never evaluated has a null lastHour")
}

/// Open is any status other than "closed", an empty status included; the counts follow (D-13).
Method TestIssuesOpen()
{
    set prefix=##class(BasketRisk.Issue.Operation).#UIDPREFIX
    set zones("DOCK")="",holds("DOCK")="critical"
    set rows=[(..Issue(prefix_"DOCK","closed")),(..Issue("SCO-1","","Late truck")),(..Issue("SCO-2","assigned","Broken scanner")),(..Issue("SCO-3","closed","Old"))]
    set sc=##class(BasketRisk.Briefing.Issues).Card(rows,prefix,.zones,.holds,{},.card)
    do $$$AssertStatusOK(sc,"classifies")
    do $$$AssertEquals(card.total,2,"empty and assigned are open, closed is not")
    do $$$AssertEquals(card.humidity,0,"the closed humidity issue is out")
    do $$$AssertEquals(card.other,2,"two other issues")
    set sc=##class(BasketRisk.Briefing.Issues).Card([],prefix,.zones,.holds,{},.card)
    do $$$AssertEquals(card.total,0,"no rows is zero open issues")
    do $$$AssertEquals(card.rows.%Size(),0,"no rows")
}

/// A humidity issue is the prefix and a zone id; level comes from holds and "" stays in the list (D-13).
Method TestIssuesHumidity()
{
    set prefix=##class(BasketRisk.Issue.Operation).#UIDPREFIX
    set zones("DOCK")="",zones("STORAGE")="",holds("DOCK")="critical",holds("STORAGE")=""
    set rows=[(..Issue("Z-other","open","Zeta issue")),(..Issue(prefix_"UNKNOWNZONE","open","Not a zone")),(..Issue(prefix_"STORAGE")),(..Issue(prefix_"DOCK","assigned")),(..Issue("A-other","open",""))]
    set sc=##class(BasketRisk.Briefing.Issues).Card(rows,prefix,.zones,.holds,{},.card)
    do $$$AssertStatusOK(sc,"classifies")
    do $$$AssertEquals(card.humidity,2,"two humidity issues")
    do $$$AssertEquals(card.other,3,"an unknown zone and the others are other")
    do $$$AssertEquals(card.rows.%Get(0).label,"DOCK","humidity by zone first")
    do $$$AssertEquals(card.rows.%Get(0).level,"critical","level of DOCK")
    do $$$AssertEquals(card.rows.%Get(0).status,"assigned","status as stored")
    do $$$AssertEquals(card.rows.%Get(1).label,"STORAGE","STORAGE next")
    do $$$AssertEquals(card.rows.%Get(1).level,"","a zone with an unknown level keeps the row with level empty")
    do $$$AssertEquals(card.rows.%Get(1).type,"humidity","type humidity")
    do $$$AssertEquals(card.rows.%Get(2).uid,"A-other","other issues by uid")
    do $$$AssertEquals(card.rows.%Get(2).label,"A-other","an empty description labels with the uid")
    do $$$AssertEquals(card.rows.%Get(3).uid,prefix_"UNKNOWNZONE","the unknown zone is an other issue")
    do $$$AssertEquals(card.rows.%Get(3).label,"Not a zone","other label is the SCO description")
    do $$$AssertEquals(card.rows.%Get(3).%GetTypeOf("level"),"null","other has a null level")
    do $$$AssertEquals(card.rows.%Get(4).uid,"Z-other","Z-other last")
}

/// The baskets of a zone are those with held lots in it, units from their heldLots, most units first, then
/// basket id; a row with no basket is in noBaskets, other issues included (D-19, D-40).
Method TestIssuesBaskets()
{
    set prefix=##class(BasketRisk.Issue.Operation).#UIDPREFIX
    set zones("DOCK")="",zones("STORAGE")="",zones("RECEIVING")="",holds("DOCK")="critical",holds("STORAGE")="alert",holds("RECEIVING")="critical"
    set answers={}
    do answers.%Set("A",..Answer("A","Alpha",$listbuild("DOCK",20,"STORAGE",5,"DOCK",10)))
    do answers.%Set("B",..Answer("B","Beta",$listbuild("DOCK",30)))
    do answers.%Set("C",..Answer("C","",$listbuild("STORAGE",5)))
    do answers.%Set("D",..Answer("D","Delta"))
    set rows=[(..Issue(prefix_"DOCK")),(..Issue(prefix_"STORAGE")),(..Issue(prefix_"RECEIVING")),(..Issue("SCO-9","open","Other process"))]
    set sc=##class(BasketRisk.Briefing.Issues).Card(rows,prefix,.zones,.holds,answers,.card)
    do $$$AssertStatusOK(sc,"classifies")
    set dock=card.rows.%Get(0).baskets
    do $$$AssertEquals(dock.%Size(),2,"two baskets hold units in DOCK")
    do $$$AssertEquals(dock.%Get(0).basket,"A","A and B tie on 30 units, A first by id")
    do $$$AssertEquals(dock.%Get(0).units,30,"20 and 10 held units of A add up")
    do $$$AssertEquals(dock.%Get(1).basket,"B","B second")
    set storage=card.rows.%Get(2).baskets
    do $$$AssertEquals(card.rows.%Get(2).label,"STORAGE","rows are by zone")
    do $$$AssertEquals(storage.%Get(0).basket,"A","equal units sort by basket id")
    do $$$AssertEquals(storage.%Get(1).basket,"C","C second")
    do $$$AssertEquals(storage.%Get(1).%GetTypeOf("name"),"null","a basket with no name has a null name")
    do $$$AssertEquals(card.rows.%Get(1).label,"RECEIVING","RECEIVING in zone order")
    do $$$AssertEquals(card.rows.%Get(1).baskets.%Size(),0,"no basket in RECEIVING")
    do $$$AssertEquals(card.noBaskets.%ToJSON(),"[""RECEIVING"",""Other process""]","no baskets: the zone and the other issue, in rows order")
}

/// An unreadable board makes board and cards.issues unavailable with the PRODUCTION fix line while the
/// expiring card stays (D-39); a settings failure does the same for both.
Method TestUnreadableBoard()
{
    do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
    do $$$AssertEquals(ctx.settingsError,"","the live settings are readable")
    do ctx.%Set("boardError","the board row is damaged","string")
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertStatusOK(sc,"Build answers")
    set unavailable={"state":"unavailable","fix":(##class(BasketRisk.Briefing.Data).#FIXPRODUCTION)}.%ToJSON()
    do $$$AssertEquals(body.board.%ToJSON(),unavailable,"board is unavailable with PRODUCTION")
    do $$$AssertEquals(body.cards.issues.%ToJSON(),unavailable,"card 4 is unavailable with PRODUCTION")
    do $$$AssertEquals(body.cards.expiring.state,"ok","the expiring card stays")
    do $$$AssertEquals(body.cards.late.state,"ok","the late card stays")
    do $$$AssertEquals(body.meta.state,"ok","the dates stay")
    set ctx={"today":"","settingsError":"the Today setting is not a real date","boardError":""}
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertEquals(body.board.%ToJSON(),unavailable,"a settings failure makes the board unavailable")
    do $$$AssertEquals(body.cards.issues.%ToJSON(),unavailable,"a settings failure makes card 4 unavailable")
}

/// An incomplete board keeps the issue count and says so in the board block (D-14).
Method TestIncompleteBoardKeepsCount()
{
    set packed={"ran":1,"kind":"","failed":0,"answers":{},"board":(..Read(0,"2026-11-26T16:00"))}
    set ctx={"settingsError":"","boardError":""}
    set block=##class(BasketRisk.Briefing.Data).BoardBlock(ctx,packed)
    do $$$AssertEquals(block.state,"ok","an incomplete board is state ok")
    do $$$AssertEquals(block.complete,0,"complete is false")
    do $$$AssertEquals(block.lastHour,"2026-11-26T16:00","with its last evaluated hour")
    set packed.failed=1,packed.kind="linkIncomplete"
    set block=##class(BasketRisk.Briefing.Data).IssuesCard(ctx,packed,.holds)
    do $$$AssertEquals(block.%ToJSON(),{"state":"unavailable","fix":(##class(BasketRisk.Briefing.Data).#FIXLINK)}.%ToJSON(),"a missing zone link is unavailable with LINK")
}

/// The live board and the live issues equal the key; the board shown is complete with the key's lastHour.
Method TestKeyBoardAndIssues()
{
    set key=..Key().data
    do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
    do $$$AssertEquals(ctx.settingsError_ctx.boardError,"","the live settings and board are readable")
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertStatusOK(sc,"Build answers")
    do $$$AssertEquals(body.board.%ToJSON(),key.board.%ToJSON(),"board equals the key")
    do $$$AssertEquals(body.cards.issues.%ToJSON(),key.cards.issues.%ToJSON(),"cards.issues equals the key")
    do $$$AssertEquals(body.cards.expiring.%ToJSON(),key.cards.expiring.%ToJSON(),"cards.expiring equals the key")
}

/// The briefing calls the Phase 4 rules and holds no copy of them: the source of the methods names them.
Method TestCallsPhase4Rules()
{
    set text=..Source("BasketRisk.Briefing.Board","Packables")
    do $$$AssertTrue($find(text,"Packable).Packable(")>0,"Packables calls Packable")
    do $$$AssertTrue($find(text,"HoldsAndBoard(")>0,"Packables calls HoldsAndBoard")
    set text=..Source("BasketRisk.Briefing.Expiry","Card")
    do $$$AssertTrue($find(text,"Stock).Reason(")>0,"Card classes lots with Stock.Reason")
    do $$$AssertEquals($find(text,"$zdateh(expires"),0,"Card does no date math of its own")
}

/// The source text of a class method.
ClassMethod Source(class As %String, method As %String) As %String
{
    set definition=##class(%Dictionary.MethodDefinition).%OpenId(class_"||"_method)
    if '$isobject(definition) quit ""
    quit definition.Implementation.Read(200000)
}

}
