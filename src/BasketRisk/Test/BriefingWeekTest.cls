/// The This week sentences of the Monday briefing (D-14, D-20, D-24, D-39, D-43, D-46 (c)): their forms,
/// ties, zero cases and board states, against plain bodies and the answer key
/// data/briefing-expected.json (D-35). Pure: no table, setting or clock is read and nothing is written.
/// run_tests.sh copies data/ into the container.
Class BasketRisk.Test.BriefingWeekTest Extends %UnitTest.TestCase
{

Parameter NOTE = " (humidity board incomplete: check again before shipping)";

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

}
