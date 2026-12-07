/// The This week sentences of the Monday briefing (D-14, D-20, D-24, D-39, D-43, D-46 (c)): their forms,
/// ties, zero cases and board states, against plain bodies and the answer key
/// data/briefing-expected.json (D-35). Pure: no table, setting or clock is read and nothing is written.
/// run_tests.sh copies data/ into the container.
Class BasketRisk.Test.BriefingWeekTest Extends %UnitTest.TestCase
{

Parameter NOTE = " (humidity board incomplete: check again before shipping)";

Parameter KEYFILE = "/tmp/basketrisk-data/briefing-expected.json";

/// The data section of the answer key, a fresh copy on every call.
ClassMethod KeyData() As %DynamicObject
{
    quit ##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE).data
}

/// One row of the supplier table as the sentence reads it.
ClassMethod Supplier(id As %String, name As %String, overdue As %Integer) As %DynamicObject
{
    set row={"supplier":(id),"overduePos":(+overdue)}
    do row.%Set("name",name,$select(name="":"null",1:"string"))
    quit row
}

/// A body whose supplier table has these rows and whose late card counts this many overdue POs.
ClassMethod SupplierBody(rows As %DynamicArray, cardOverdue As %Integer) As %DynamicObject
{
    quit {"suppliers":{"state":"ok","fix":null,"rows":(rows)},"cards":{"late":{"state":"ok","fix":null,"overduePos":(+cardOverdue)}}}
}

/// One item of the expiring card.
ClassMethod Item(item As %String, name As %String, units As %Integer, earliest As %String) As %DynamicObject
{
    set one={"item":(item),"units":(+units),"earliest":(earliest)}
    do one.%Set("name",name,$select(name="":"null",1:"string"))
    quit one
}

/// A body whose expiring card has these items, with the window of meta.
ClassMethod ExpiringBody(items As %DynamicArray, window As %Integer = 21) As %DynamicObject
{
    quit {"meta":{"state":"ok","fix":null,"expiryWindowDays":(+window)},"cards":{"expiring":{"state":"ok","fix":null,"items":(items)}}}
}

/// One board row with the packable figures the sentence reads. zones is a comma list, "" for none.
ClassMethod Basket(basket As %String, name As %String, packable As %Integer, held As %Integer = 0, zones As %String = "") As %DynamicObject
{
    set list=[]
    for i=1:1:$length(zones,",") {
        set zone=$piece(zones,",",i)
        if zone'="" do list.%Push(zone,"string")
    }
    set row={"basket":(basket)}
    do row.%Set("name",name,$select(name="":"null",1:"string"))
    do row.%Set("packable",{"state":"ok","fix":null,"packable":(+packable),"packableIncludingHeld":(+held),"zones":(list)})
    quit row
}

/// A body with a readable humidity board and the baskets in the given default board order.
ClassMethod Body(baskets As %DynamicArray, complete As %Boolean = 1) As %DynamicObject
{
    set order=[]
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        do order.%Push(row.basket,"string")
    }
    set board={"state":"ok","fix":null}
    do board.%Set("complete",complete,"boolean")
    do board.%Set("lastHour","2026-11-26T17:00")
    quit {"board":(board),"views":{"default":{"state":"ok","fix":null,"order":(order),"line":"a line"}},"baskets":(baskets),"cards":{}}
}

/// One humidity row of the open issues card.
ClassMethod Humidity(zone As %String, level As %String) As %DynamicObject
{
    quit {"type":"humidity","label":(zone),"level":(level)}
}

/// A body whose open issues card has these humidity rows and this many other issues.
ClassMethod IssuesBody(rows As %DynamicArray, other As %Integer, complete As %Boolean = 1) As %DynamicObject
{
    set body=..Body([],complete)
    set humidity=rows.%Size()
    for i=1:1:other {
        do rows.%Push({"type":"other","label":("Other issue "_i),"level":null})
    }
    do body.cards.%Set("issues",{"state":"ok","fix":null,"total":(humidity+other),"humidity":(humidity),"other":(+other),"rows":(rows)})
    quit body
}

/// The JSON of one ok entry.
ClassMethod Said(theme As %String, text As %String) As %String
{
    quit {"theme":(theme),"state":"ok","fix":null,"text":(text)}.%ToJSON()
}

/// The JSON of one unavailable entry with the fix line of a failure kind.
ClassMethod Failed(theme As %String, kind As %String) As %String
{
    quit {"theme":(theme),"state":"unavailable","fix":(##class(BasketRisk.Briefing.Data).Fix(kind))}.%ToJSON()
}

/// Baskets at 0 are named in the default board order, with the count and the zones to clear when clearing
/// the holds releases some (D-20, D-46 (c)); a basket without a name is its code.
Method TestPackableSentence()
{
    set baskets=[(..Basket("P2","A",0,35,"STORAGE,DOCK")),(..Basket("P1","B",0)),(..Basket("P3","C",5,5))]
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(..Body(baskets)).%ToJSON(),..Said("packable","Cannot be packed today: A (35 if lots held in STORAGE/DOCK are cleared), B."),"two at 0, in board order")

    set baskets=[(..Basket("P9","",0,1270,"DOCK"))]
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(..Body(baskets)).%ToJSON(),..Said("packable","Cannot be packed today: P9 (1,270 if lots held in DOCK are cleared)."),"no name, thousands separator")

    set baskets=[]
    for i=1:1:8 do baskets.%Push(..Basket("P"_i,"N"_i,i))
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(..Body(baskets)).%ToJSON(),..Said("packable","All 8 baskets can be packed today."),"none at 0")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(..Body([(..Basket("P1","A",3))])).%ToJSON(),..Said("packable","All 1 basket can be packed today."),"one basket")
}

/// A basket list that could not be read, a failed or missing packable figure and a board order that leaves
/// a basket out are never a sentence about baskets that can be packed.
Method TestPackableNeverGuesses()
{
    set body=..Body([])
    do body.views.%Set("default",##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER"))
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(body).%ToJSON(),..Failed("packable","OTHER"),"unread basket list")

    set body=..Body([])
    do body.views.%Set("default",##class(BasketRisk.Briefing.Data).Blocked("noData"))
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(body).%ToJSON(),{"theme":"packable","state":"noData","fix":null}.%ToJSON(),"no bill of materials")

    set body=..Body([(..Basket("P1","A",3)),(..Basket("P2","B",3))])
    do body.baskets.%Get(1).%Set("packable",##class(BasketRisk.Briefing.Data).Blocked("unavailable","LINK"))
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(body).%ToJSON(),..Failed("packable","LINK"),"one failed column")

    set body=..Body([(..Basket("P1","A",3))])
    do body.baskets.%Get(0).packable.%Remove("packable")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(body).%ToJSON(),..Failed("packable","OTHER"),"missing figure")

    set body=..Body([(..Basket("P1","A",3)),(..Basket("P2","B",0))])
    do body.views.default.order.%Remove(1)
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(body).%ToJSON(),..Failed("packable","OTHER"),"order without a basket")

    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable({}).%ToJSON(),..Failed("packable","OTHER"),"empty body")
}

/// Total, the humidity zones with their levels and the other count; zero has its own sentence (D-13, D-24).
Method TestIssuesSentence()
{
    set body=..IssuesBody([(..Humidity("DOCK","critical")),(..Humidity("STORAGE","alert"))],0)
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Issues(body).%ToJSON(),..Said("issues","Open issues: 2. Humidity: DOCK critical, STORAGE alert. Other: 0."),"two humidity")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Issues(..IssuesBody([],1)).%ToJSON(),..Said("issues","Open issues: 1. Humidity: none. Other: 1."),"other only")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Issues(..IssuesBody([(..Humidity("DOCK",""))],0)).%ToJSON(),..Said("issues","Open issues: 1. Humidity: DOCK level unknown. Other: 0."),"level not known")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Issues(..IssuesBody([],0)).%ToJSON(),..Said("issues","No open issues."),"none")

    set body=..IssuesBody([],0)
    do body.cards.%Set("issues",##class(BasketRisk.Briefing.Data).Blocked("unavailable","LINK"))
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Issues(body).%ToJSON(),..Failed("issues","LINK"),"the card failed")

    set body=..IssuesBody([],0)
    do body.cards.issues.%Remove("total")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Issues(body).%ToJSON(),..Failed("issues","OTHER"),"a missing total is not zero")
}

/// An incomplete board adds the warning to both sentences and zero is not a clean bill (D-14).
Method TestIncompleteBoard()
{
    set body=..Body([(..Basket("P1","A",0)),(..Basket("P2","B",4))],0)
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(body).%ToJSON(),..Said("packable","Cannot be packed today: A."_..#NOTE),"packable")
    set body=..Body([(..Basket("P2","B",4))],0)
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(body).%ToJSON(),..Said("packable","All 1 basket can be packed today."_..#NOTE),"all packable")
    set body=..IssuesBody([(..Humidity("DOCK","critical"))],0,0)
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Issues(body).%ToJSON(),..Said("issues","Open issues: 1. Humidity: DOCK critical. Other: 0."_..#NOTE),"issues")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Issues(..IssuesBody([],0,0)).%ToJSON(),..Said("issues","No open issues recorded"_..#NOTE_"."),"zero issues")
}

/// A board that cannot be read makes both sentences unavailable, whatever the other blocks hold (D-39).
Method TestUnreadableBoard()
{
    set body=..IssuesBody([],0)
    do body.baskets.%Push(..Basket("P1","A",3))
    do body.views.default.order.%Push("P1")
    do body.%Set("board",##class(BasketRisk.Briefing.Data).Blocked("unavailable","PRODUCTION"))
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Packable(body).%ToJSON(),..Failed("packable","PRODUCTION"),"packable")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Issues(body).%ToJSON(),..Failed("issues","PRODUCTION"),"issues")
}

/// The supplier or suppliers with the most overdue POs, every tied one in supplier id order (D-43); none
/// overdue has its own sentence.
Method TestSupplierSentence()
{
    set body=..SupplierBody([(..Supplier("S3","Cocoa Ridge Chocolatiers",8)),(..Supplier("S4","Harvest",4))],12)
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Supplier(body).%ToJSON(),..Said("supplier","Most overdue POs: Cocoa Ridge Chocolatiers, 8 overdue."),"one")

    // the table orders ties by promised late first, the sentence by supplier id
    set body=..SupplierBody([(..Supplier("S5","Prairie",3)),(..Supplier("S2","",3)),(..Supplier("S1","North",1))],7)
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Supplier(body).%ToJSON(),..Said("supplier","Most overdue POs: S2, Prairie, 3 overdue."),"tied, no name is the code")

    set body=..SupplierBody([(..Supplier("S1","North",0)),(..Supplier("S2","Golden",0))],0)
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Supplier(body).%ToJSON(),..Said("supplier","No supplier PO is overdue today."),"none")

    set body=..SupplierBody([],0)
    do body.%Set("suppliers",##class(BasketRisk.Briefing.Data).Blocked("noData"))
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Supplier(body).%ToJSON(),{"theme":"supplier","state":"noData","fix":null}.%ToJSON(),"no shipment loaded")
}

/// Zero is never said when the figure is missing or when the late card of the same answer counts overdue
/// POs that no supplier row shows.
Method TestSupplierNeverGuesses()
{
    set body=..SupplierBody([(..Supplier("S1","North",0))],2)
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Supplier(body).%ToJSON(),..Failed("supplier","OTHER"),"the card counts overdue POs")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Supplier(..SupplierBody([],2)).%ToJSON(),..Failed("supplier","OTHER"),"no supplier row")

    set body=..SupplierBody([(..Supplier("S1","North",1))],1)
    do body.suppliers.rows.%Get(0).%Remove("overduePos")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Supplier(body).%ToJSON(),..Failed("supplier","OTHER"),"missing count")

    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Supplier({}).%ToJSON(),..Failed("supplier","OTHER"),"empty body")
}

/// The item or items with the most expiring units and the earliest day among them (D-43); no expiring unit
/// has its own sentence with the window.
Method TestExpiringSentence()
{
    set body=..ExpiringBody([(..Item("P3","Butter Sugar Cookies (12 ct)",18894,"2026-12-14")),(..Item("P14","Bars",10742,"2026-12-12"))])
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Expiring(body).%ToJSON(),..Said("expiring","Most expiring stock: Butter Sugar Cookies (12 ct), 18,894 units within 21 days, earliest Dec 14, 2026."),"top item")

    set body=..ExpiringBody([(..Item("P2","",1500,"2027-01-01")),(..Item("P1","Tin",1500,"2027-01-03")),(..Item("P9","Nuts",3,"2026-12-11"))])
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Expiring(body).%ToJSON(),..Said("expiring","Most expiring stock: Tin, P2, 1,500 units within 21 days, earliest Jan 1, 2027."),"tied: item id order, earliest of them")

    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Expiring(..ExpiringBody([(..Item("P1","Tin",1,"2026-12-11"))],1)).%ToJSON(),..Said("expiring","Most expiring stock: Tin, 1 unit within 1 day, earliest Dec 11, 2026."),"singular")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Expiring(..ExpiringBody([])).%ToJSON(),..Said("expiring","No units in stock expire within 21 days."),"none")

    set body=..ExpiringBody([])
    do body.cards.expiring.%Remove("items")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Expiring(body).%ToJSON(),..Failed("expiring","OTHER"),"missing list is not none")

    set body=..ExpiringBody([])
    do body.%Set("meta",##class(BasketRisk.Briefing.Data).Blocked("unavailable","PRODUCTION"))
    do $$$AssertEquals(##class(BasketRisk.Briefing.Week).Expiring(body).%ToJSON(),..Failed("expiring","PRODUCTION"),"no window")
}

/// A failed source makes only its theme unavailable, with the fix line of that source (D-29).
Method TestThemeFails()
{
    set data=..KeyData()
    do data.%Set("suppliers",##class(BasketRisk.Briefing.Data).Blocked("unavailable","PRODUCTION"))
    $$$ThrowOnError(##class(BasketRisk.Briefing.Week).Build(data,.week))
    do $$$AssertEquals(week.%Size(),4,"four entries")
    do $$$AssertEquals(week.%Get(1).%ToJSON(),..Failed("supplier","PRODUCTION"),"supplier unavailable")
    for i=0,2,3 {
        do $$$AssertEquals(week.%Get(i).%ToJSON(),..KeyData().thisWeek.%Get(i).%ToJSON(),"theme "_i_" stays")
    }

    set data=..KeyData()
    do data.cards.%Set("expiring",##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER"))
    $$$ThrowOnError(##class(BasketRisk.Briefing.Week).Build(data,.week))
    do $$$AssertEquals(week.%Get(2).%ToJSON(),..Failed("expiring","OTHER"),"expiring unavailable")
    for i=0,1,3 {
        do $$$AssertEquals(week.%Get(i).%ToJSON(),..KeyData().thisWeek.%Get(i).%ToJSON(),"theme "_i_" stays")
    }
}

/// Over the blocks of the answer key the four entries are those of the key (D-35).
Method TestAnswerKey()
{
    $$$ThrowOnError(##class(BasketRisk.Briefing.Week).Build(..KeyData(),.week))
    do $$$AssertEquals(week.%ToJSON(),..KeyData().thisWeek.%ToJSON(),"thisWeek of the key")
}

/// No sentence of any form proposes an action (D-24).
Method TestNoAdvice()
{
    set said=[]
    for body=..KeyData(),..Body([(..Basket("P1","A",0,5,"DOCK"))],0),..Body([(..Basket("P1","A",2))]) {
        do said.%Push(##class(BasketRisk.Briefing.Week).Packable(body))
    }
    for body=..KeyData(),..SupplierBody([(..Supplier("S1","North",0))],0) {
        do said.%Push(##class(BasketRisk.Briefing.Week).Supplier(body))
    }
    for body=..KeyData(),..ExpiringBody([]) {
        do said.%Push(##class(BasketRisk.Briefing.Week).Expiring(body))
    }
    for body=..KeyData(),..IssuesBody([],0),..IssuesBody([],0,0),..IssuesBody([(..Humidity("DOCK",""))],1,0) {
        do said.%Push(##class(BasketRisk.Briefing.Week).Issues(body))
    }
    set it=said.%GetIterator()
    while it.%GetNext(.i,.entry) {
        do $$$AssertEquals(entry.state,"ok","sentence "_i_" is written")
        set text=$zconvert(entry.%Get("text"),"L")
        do $$$AssertNotTrue((text["should")||(text["recommend")||(text["consider"),"no advice: "_text)
    }
}

}
