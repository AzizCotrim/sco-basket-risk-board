/// The Basket Risk Board of the Monday briefing (D-16, D-20, D-21, D-22, D-40, D-46 (b)): the rows, the
/// order of the views and their fallbacks, and the store order rule shared with the humidity issue, against
/// the answer key data/briefing-expected.json (D-35). The orders of the views are tested with plain rows;
/// the others read the live tables and the running production, so run scripts/setup_zones.sh and the
/// humidity state A (scripts/check_lots.sh) first. Nothing is written. run_tests.sh copies data/ into the
/// container.
Class BasketRisk.Test.BriefingBoardTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/briefing-expected.json";

Parameter TODAY = "2026-12-11";

Parameter LINEDEFAULT = "Ordered by: fewest packable today, then most store orders at risk.";

Parameter LINEFALLBACK = "Default order unavailable: sorted by basket code.";

Parameter LINEISSUES = " with components held by humidity, most units first.";

Parameter LINELATE = " with late supplier POs, largest first.";

Parameter LINEEXPIRING = " with expiring components, most units first.";

Parameter LINEONTIME = "Ordered by: lowest supplier on-time delivery.";

ClassMethod Key() As %DynamicObject
{
    quit ##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
}

/// One board row with the figures the views read. packable "" is an unavailable packable block.
ClassMethod Entry(basket As %String, packable As %String, orders As %Integer, held As %Integer = 0) As %DynamicObject
{
    set row={"basket":(basket)}
    if packable="" {
        do row.%Set("packable",{"state":"unavailable","fix":"a fix"})
    } else {
        do row.%Set("packable",{"state":"ok","fix":null,"packable":(+packable)})
    }
    do row.%Set("orders",{"state":"ok","fix":null,"count":(+orders)})
    do row.%Set("held",{"state":"ok","fix":null,"units":(+held)})
    quit row
}

/// A context with readable settings, as Data.LiveContext gives it.
ClassMethod Context() As %DynamicObject
{
    quit {"today":(..#TODAY),"expiryWindowDays":21,"orderWindowDays":7,"settingsError":"","boardError":""}
}

/// The JSON of one unavailable block with the fix line of a failure kind.
ClassMethod Unavailable(kind As %String) As %String
{
    quit ##class(BasketRisk.Briefing.Data).Blocked("unavailable",kind).%ToJSON()
}

/// The window ends at 00:00 of today plus the window days, over a year end too (D-21).
Method TestWindowEnd()
{
    do $$$AssertEquals(##class(BasketRisk.Humidity.Impact).WindowEnd("2026-12-11",7),"2026-12-18 00:00:00","7 days after 2026-12-11")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Impact).WindowEnd("2026-12-31",1),"2027-01-01 00:00:00","over the year end")
}

/// The store orders of the board are the ones of the humidity issue: for every basket of the DOCK chain,
/// Impact.Orders over all baskets counts the same orders (D-21).
Method TestOrdersEqualChain()
{
    set sc=##class(BasketRisk.Humidity.Impact).Chain("DOCK",..#TODAY,7,.chain)
    do $$$AssertStatusOK(sc,"Chain DOCK")
    return:$$$ISERR(sc)
    set sc=##class(BasketRisk.Briefing.Board).Baskets(.list)
    do $$$AssertStatusOK(sc,"all baskets")
    return:$$$ISERR(sc)
    set it=list.%GetIterator()
    while it.%GetNext(.i,.id) {
        set wanted(id)=""
    }
    set sc=##class(BasketRisk.Humidity.Impact).Orders(##class(BasketRisk.Humidity.Impact).WindowEnd(..#TODAY,7),.wanted,.perBasket,.orders)
    do $$$AssertStatusOK(sc,"Orders over all baskets")
    return:$$$ISERR(sc)
    do $$$AssertTrue(chain.baskets.%Size()>0,"the DOCK chain has baskets")
    set it=chain.baskets.%GetIterator()
    while it.%GetNext(.i,.basket) {
        set count=0,uid=""
        for {
            set uid=$order(perBasket(basket.id,uid))
            quit:uid=""
            set count=count+1
        }
        do $$$AssertEquals(count,basket.orders,basket.id_" has the orders of the chain")
    }
}

/// Fewest packable today, then most store orders at risk, then basket id (D-22).
Method TestDefaultOrder()
{
    set rows=[(..Entry("A",5,9)),(..Entry("B",0,1)),(..Entry("C",0,3))]
    do $$$AssertEquals(##class(BasketRisk.Briefing.Board).DefaultOrder(rows).%ToJSON(),["C","B","A"].%ToJSON(),"packable first, then orders")
    set rows=[(..Entry("E",2,4)),(..Entry("D",2,4)),(..Entry("F",10,4)),(..Entry("G",9,4))]
    do $$$AssertEquals(##class(BasketRisk.Briefing.Board).DefaultOrder(rows).%ToJSON(),["D","E","G","F"].%ToJSON(),"a tie sorts by basket id and 9 is before 10")
    set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views)
    do $$$AssertStatusOK(sc,"Views")
    return:$$$ISERR(sc)
    do $$$AssertEquals(views.default.%ToJSON(),{"state":"ok","fix":null,"order":["D","E","G","F"],"line":(..#LINEDEFAULT)}.%ToJSON(),"views.default")
}

/// Without a readable packable or order count the default board is by basket id and says so (D-46 (b)).
Method TestDefaultFallback()
{
    set rows=[(..Entry("C",0,3)),(..Entry("A","",9)),(..Entry("B",0,1))]
    set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views)
    do $$$AssertStatusOK(sc,"Views")
    return:$$$ISERR(sc)
    do $$$AssertEquals(views.default.%ToJSON(),{"state":"ok","fix":null,"order":["A","B","C"],"line":(..#LINEFALLBACK)}.%ToJSON(),"packable unavailable")
    set rows=[(..Entry("B",0,1)),(..Entry("A",5,9))]
    do rows.%Get(1).%Set("orders",{"state":"unavailable","fix":"a fix"})
    set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views)
    do $$$AssertEquals(views.default.%ToJSON(),{"state":"ok","fix":null,"order":["A","B"],"line":(..#LINEFALLBACK)}.%ToJSON(),"store orders unavailable")
}

/// Without a basket (no bill of materials row) the view is noData, never an empty ordered list.
Method TestViewsNoBaskets()
{
    set sc=##class(BasketRisk.Briefing.Board).Views([],"ok",.views)
    do $$$AssertStatusOK(sc,"Views")
    return:$$$ISERR(sc)
    for name="default","onTime","late","expiring","issues" {
        do $$$AssertEquals(..Json(views,name),{"state":"noData","fix":null}.%ToJSON(),name_" is noData")
    }
}

/// The figures of a row come from the packable answer: zones in order of first appearance in heldLots,
/// held units their sum (D-20, D-40).
Method TestRowsFromAnswers()
{
    set answers={"PROD002":{"basket":"PROD002","name":null,"packable":0,"packableIncludingHeld":35,"limitingComponents":["PART001"],"summary":"the sentence","heldLots":[{"zone":"STORAGE","quantity":30},{"zone":"DOCK","quantity":25},{"zone":"STORAGE","quantity":15}]}}
    set sc=##class(BasketRisk.Briefing.Board).Rows(..Context(),answers,"ok","",.baskets,.perBasket,.orders)
    do $$$AssertStatusOK(sc,"Rows")
    return:$$$ISERR(sc)
    do $$$AssertEquals(baskets.%Size(),1,"one row per answer")
    set row=baskets.%Get(0)
    do $$$AssertEquals(row.%GetTypeOf("name"),"null","no Product name is null")
    do $$$AssertEquals(row.packable.%ToJSON(),{"state":"ok","fix":null,"packable":0,"packableIncludingHeld":35,"zones":["STORAGE","DOCK"],"limiting":["PART001"],"summary":"the sentence"}.%ToJSON(),"packable")
    do $$$AssertEquals(row.held.%ToJSON(),{"state":"ok","fix":null,"units":70,"zones":["STORAGE","DOCK"]}.%ToJSON(),"held")
    set count=0,uid=""
    for {
        set uid=$order(perBasket("PROD002",uid))
        quit:uid=""
        set count=count+1
    }
    do $$$AssertTrue(count>0,"perBasket is kept for the row detail")
    do $$$AssertEquals(row.orders.%ToJSON(),{"state":"ok","fix":null,"count":(count)}.%ToJSON(),"orders count the orders of the basket")
}

/// An unreadable board makes packable and held unavailable with the PRODUCTION line; the store orders do
/// not depend on it (D-39). Every basket stays on the board.
Method TestRowsUnreadableBoard()
{
    set sc=##class(BasketRisk.Briefing.Board).Rows(..Context(),"","unavailable","",.baskets,.perBasket,.orders)
    do $$$AssertStatusOK(sc,"Rows")
    return:$$$ISERR(sc)
    set key=..Key().data.baskets
    do $$$AssertEquals(baskets.%Size(),key.%Size(),"every basket of the key")
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        set expected=key.%Get(i)
        do $$$AssertEquals(row.basket_"|"_row.name,expected.basket_"|"_expected.name,"id and name")
        do $$$AssertEquals(row.packable.%ToJSON(),..Unavailable("PRODUCTION"),row.basket_" packable")
        do $$$AssertEquals(row.held.%ToJSON(),..Unavailable("PRODUCTION"),row.basket_" held")
        do $$$AssertEquals(row.orders.%ToJSON(),expected.orders.%ToJSON(),row.basket_" orders stay")
    }
}

/// Without answers each column says why: a missing zone link is LINK, a failed last board read PRODUCTION,
/// anything else OTHER. A settings failure also takes the store orders, which need today.
Method TestRowsFailureKinds()
{
    for kind="linkIncomplete","board","" {
        set sc=##class(BasketRisk.Briefing.Board).Rows(..Context(),"","ok",kind,.baskets,.perBasket,.orders)
        do $$$AssertStatusOK(sc,"Rows "_kind)
        continue:$$$ISERR(sc)
        set fix=$case(kind,"linkIncomplete":"LINK","board":"PRODUCTION",:"OTHER")
        do $$$AssertEquals(baskets.%Get(0).packable.%ToJSON(),..Unavailable(fix),"packable of kind "_kind)
        do $$$AssertEquals(baskets.%Get(0).held.%ToJSON(),..Unavailable(fix),"held of kind "_kind)
        do $$$AssertEquals(baskets.%Get(0).orders.state,"ok","orders of kind "_kind)
    }
    set ctx={"today":"","settingsError":"the Today setting is not a real date","boardError":""}
    set sc=##class(BasketRisk.Briefing.Board).Rows(ctx,"","unavailable","",.baskets,.perBasket,.orders)
    do $$$AssertStatusOK(sc,"Rows without settings")
    return:$$$ISERR(sc)
    do $$$AssertEquals(baskets.%Get(0).orders.%ToJSON(),..Unavailable("PRODUCTION"),"orders need today")
}

/// Eight rows with the held units of the given baskets (basket, units pairs); the others hold nothing.
ClassMethod Held(held As %String = "") As %DynamicArray
{
    set count=$select(held="":0,1:$listlength(held))
    for i=1:2:count set units($list(held,i))=$list(held,i+1)
    set rows=[]
    for basket="A","B","C","D","E","F","G","H" {
        do rows.%Push(..Entry(basket,0,1,$get(units(basket),0)))
    }
    quit rows
}

/// The issues view lists only the baskets with units held, most units first, then basket id, and its line
/// counts them out of all baskets (D-16, D-19).
Method TestIssuesOrder()
{
    do $$$AssertEquals(##class(BasketRisk.Briefing.Board).IssuesOrder(..Held($listbuild("B",20,"G",30))).%ToJSON(),["G","B"].%ToJSON(),"30 before 20, no held units left out")
    do $$$AssertEquals(##class(BasketRisk.Briefing.Board).IssuesOrder(..Held($listbuild("F",20,"C",20,"D",100,"E",9))).%ToJSON(),["D","C","F","E"].%ToJSON(),"equal units by basket id; 100 before 20 before 9")
    set sc=##class(BasketRisk.Briefing.Board).Views(..Held($listbuild("B",20,"G",30)),"ok",.views)
    do $$$AssertStatusOK(sc,"Views")
    do $$$AssertTrue(views.%IsDefined("issues"),"views.issues is there")
    return:'views.%IsDefined("issues")
    do $$$AssertEquals(views.issues.%ToJSON(),{"state":"ok","fix":null,"order":["G","B"],"line":("Showing 2 of 8 baskets"_..#LINEISSUES)}.%ToJSON(),"views.issues")
    set sc=##class(BasketRisk.Briefing.Board).Views(..Held($listbuild("H",5)),"ok",.views)
    do $$$AssertEquals(views.issues.line,"Showing 1 of 8 baskets"_..#LINEISSUES,"one basket of eight: the noun stays baskets")
    set sc=##class(BasketRisk.Briefing.Board).Views([(..Entry("A",0,1,5))],"ok",.views)
    do $$$AssertEquals(views.issues.line,"Showing 1 of 1 basket"_..#LINEISSUES,"a total of one is a basket")
}

/// An unreadable board makes the issues view unavailable with the PRODUCTION line; a held column that
/// could not be read for another reason gives its own line (D-39). It is never an empty list.
Method TestIssuesViewUnreadable()
{
    set sc=##class(BasketRisk.Briefing.Board).Views(..Held($listbuild("B",20)),"unavailable",.views)
    do $$$AssertStatusOK(sc,"Views")
    do $$$AssertTrue(views.%IsDefined("issues"),"views.issues is there")
    return:'views.%IsDefined("issues")
    do $$$AssertEquals(views.issues.%ToJSON(),..Unavailable("PRODUCTION"),"an unreadable board")
    set rows=..Held($listbuild("B",20))
    do rows.%Get(3).%Set("held",##class(BasketRisk.Briefing.Data).Blocked("unavailable","LINK"))
    set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views)
    do $$$AssertEquals(views.issues.%ToJSON(),..Unavailable("LINK"),"a held column that is unavailable")
}

/// With no units held the view is an empty list with its line, and without any basket it is noData.
Method TestIssuesViewEmpty()
{
    set sc=##class(BasketRisk.Briefing.Board).Views(..Held(),"ok",.views)
    do $$$AssertStatusOK(sc,"Views")
    do $$$AssertTrue(views.%IsDefined("issues"),"views.issues is there")
    return:'views.%IsDefined("issues")
    do $$$AssertEquals(views.issues.%ToJSON(),{"state":"ok","fix":null,"order":[],"line":("Showing 0 of 8 baskets"_..#LINEISSUES)}.%ToJSON(),"nothing held")
    set sc=##class(BasketRisk.Briefing.Board).Views([],"ok",.views)
    do $$$AssertEquals(views.issues.%ToJSON(),{"state":"noData","fix":null}.%ToJSON(),"no basket at all")
}

/// One late supply line, the shape of the lines of Supply.Classify.
ClassMethod Line(po As %String, item As %String, units As %Integer, overdue As %Boolean, promisedLate As %Boolean) As %DynamicObject
{
    set line={"po":(po),"item":(item),"units":(units)}
    do line.%Set("overdue",overdue,"boolean")
    do line.%Set("promisedLate",promisedLate,"boolean")
    quit line
}

/// The JSON of an ok late block.
ClassMethod Late(pos As %Integer, units As %Integer, overdue As %Integer, promised As %Integer, both As %Integer) As %String
{
    quit {"state":"ok","fix":null,"pos":(pos),"units":(units),"overduePos":(overdue),"promisedLatePos":(promised),"bothPos":(both)}.%ToJSON()
}

/// The JSON of the property of an object, or "absent", so a missing block fails an assertion.
ClassMethod Json(object As %DynamicObject, name As %String) As %String
{
    quit:'object.%IsDefined(name) "absent"
    quit object.%Get(name).%ToJSON()
}

/// Two components on one PO are 1 PO with the units of both lines. A line overdue and promised late counts
/// its units once and its PO in overduePos, promisedLatePos and bothPos (D-17, D-41).
Method TestBasketLate()
{
    set components("A","P1")="",components("A","P2")="",components("B","P3")=""
    set rows=[{"basket":"A"},{"basket":"B"}]
    set late={"lines":[(..Line("PO1","P1",10,1,0)),(..Line("PO1","p2 ",20,1,0)),(..Line("PO9","P9",500,1,1))]}
    do ##class(BasketRisk.Briefing.Board).AddLate(rows,.components,late,"ok")
    do $$$AssertEquals(..Json(rows.%Get(0),"late"),..Late(1,30,1,0,0),"two components on one PO; the case of an id does not hide a line")
    do $$$AssertEquals(..Json(rows.%Get(1),"late"),..Late(0,0,0,0,0),"a basket with no late line")
    set rows=[{"basket":"A"}]
    set late={"lines":[(..Line("PO1","P1",10,1,0)),(..Line("PO2","P2",5,1,1)),(..Line("PO3","P2",7,0,1))]}
    do ##class(BasketRisk.Briefing.Board).AddLate(rows,.components,late,"ok")
    do $$$AssertEquals(..Json(rows.%Get(0),"late"),..Late(3,22,2,2,1),"a line both overdue and promised late counts its units once")
}

/// Baskets with late POs by late units, then more late POs, then basket id; baskets with none are left out
/// (D-17, D-41).
Method TestLateOrder()
{
    set rows=[]
    for spec="F|0|0","C|300|2","B|400|1","E|300|3","D|300|3","A|500|1" {
        set row=..Entry($piece(spec,"|",1),0,1)
        do row.%Set("late",{"state":"ok","fix":null,"units":(+$piece(spec,"|",2)),"pos":(+$piece(spec,"|",3))})
        do rows.%Push(row)
    }
    do $$$AssertEquals(##class(BasketRisk.Briefing.Board).LateOrder(rows).%ToJSON(),["A","B","D","E","C"].%ToJSON(),"500 before 400; equal units with 3 POs before 2; then basket id")
    set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views)
    do $$$AssertStatusOK(sc,"Views")
    do $$$AssertEquals(..Json(views,"late"),{"state":"ok","fix":null,"order":["A","B","D","E","C"],"line":("Showing 5 of 6 baskets"_..#LINELATE)}.%ToJSON(),"views.late")
}

/// A failed late source reaches every basket and the view with its own fix line, never as 0 or as an empty
/// list; without any shipment both are noData (D-29).
Method TestLateUnavailable()
{
    set components("A","P1")="",components("B","P1")=""
    for source={"state":"unavailable","fix":"the late fix"},{"state":"noData","fix":null} {
        set rows=[(..Entry("A",0,1)),(..Entry("B",0,1))]
        do ##class(BasketRisk.Briefing.Board).AddLate(rows,.components,source,source.state)
        do $$$AssertEquals(..Json(rows.%Get(0),"late"),source.%ToJSON(),"basket A, "_source.state)
        do $$$AssertEquals(..Json(rows.%Get(1),"late"),source.%ToJSON(),"basket B, "_source.state)
        set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views)
        do $$$AssertStatusOK(sc,"Views")
        do $$$AssertEquals(..Json(views,"late"),source.%ToJSON(),"views.late, "_source.state)
    }
}

/// The expiring units of a basket are those of the items of the card that are its components; a card that
/// is not ok reaches every basket with its own fix line (D-17, D-29).
Method TestBasketExpiring()
{
    set components("A","P1")="",components("A","P2")="",components("B","P3")=""
    set rows=[{"basket":"A"},{"basket":"B"}]
    set card={"state":"ok","fix":null,"items":[{"item":"P1","units":10},{"item":"p2","units":5},{"item":"P9","units":99}]}
    do ##class(BasketRisk.Briefing.Board).AddExpiring(rows,.components,card,"ok")
    do $$$AssertEquals(..Json(rows.%Get(0),"expiring"),{"state":"ok","fix":null,"units":15}.%ToJSON(),"two components of A")
    do $$$AssertEquals(..Json(rows.%Get(1),"expiring"),{"state":"ok","fix":null,"units":0}.%ToJSON(),"nothing expiring in B")
    for source={"state":"unavailable","fix":"the expiring fix"},{"state":"noData","fix":null} {
        set rows=[(..Entry("A",0,1))]
        do ##class(BasketRisk.Briefing.Board).AddExpiring(rows,.components,source,source.state)
        do $$$AssertEquals(..Json(rows.%Get(0),"expiring"),source.%ToJSON(),"basket A, "_source.state)
        set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views)
        do $$$AssertStatusOK(sc,"Views")
        do $$$AssertEquals(..Json(views,"expiring"),source.%ToJSON(),"views.expiring, "_source.state)
    }
}

/// Baskets with expiring components by expiring units, then basket id; 0 is left out (D-17).
Method TestExpiringOrder()
{
    set rows=[]
    for spec="E|0","C|300","B|900","A|300","D|1000" {
        set row=..Entry($piece(spec,"|",1),0,1)
        do row.%Set("expiring",{"state":"ok","fix":null,"units":(+$piece(spec,"|",2))})
        do rows.%Push(row)
    }
    do $$$AssertEquals(##class(BasketRisk.Briefing.Board).ExpiringOrder(rows).%ToJSON(),["D","B","A","C"].%ToJSON(),"1000 before 900 before 300; equal units by basket id")
    set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views)
    do $$$AssertStatusOK(sc,"Views")
    do $$$AssertEquals(..Json(views,"expiring"),{"state":"ok","fix":null,"order":["D","B","A","C"],"line":("Showing 4 of 5 baskets"_..#LINEEXPIRING)}.%ToJSON(),"views.expiring")
}

/// An on-time result with the counts of some suppliers. S1 and S3 print the same 55.6 but S1 is worse;
/// S2 and S4 have exactly the same share. A supplier not listed has no delivered shipment.
ClassMethod OnTime() As %DynamicObject
{
    set bySupplier={}
    for spec="S1|304|135|55.6|44.4","S2|292|127|56.5|43.5","S3|1000|444|55.6|44.4","S4|584|254|56.5|43.5" {
        do bySupplier.%Set($piece(spec,"|",1),{"delivered":(+$piece(spec,"|",2)),"late":(+$piece(spec,"|",3)),"onTimePct":($piece(spec,"|",4)_""),"latePct":($piece(spec,"|",5)_""),"status":"warning"})
    }
    quit {"bySupplier":(bySupplier)}
}

/// The JSON of one supplier of a basket; pct "" is a supplier with no delivered shipment.
ClassMethod Supplier(id As %String, name As %String, pct As %String = "", latePct As %String = "") As %DynamicObject
{
    set one={"supplier":(id),"name":(name)}
    for field="onTimePct","latePct","status" {
        set value=$case(field,"onTimePct":pct,"latePct":latePct,:$select(pct="":"",1:"warning"))
        do one.%Set(field,value,$select(value="":"null",1:"string"))
    }
    quit one
}

/// The suppliers of a basket are those of its components, worst first by the exact on-time share, then
/// supplier id; those with no delivered shipment are last with null figures (D-18, D-43).
Method TestSuppliersList()
{
    set components("A","P1")="",components("A","P2")="",components("B","P3")=""
    for supplier="S9","S4","S3","S2" set pairs("P1",supplier)=""
    for supplier="S8","S1","S2" set pairs("P2",supplier)=""
    for supplier="S1","S2","S3","S4","S8","S9" set names(supplier)="Name "_supplier
    set rows=[{"basket":"A"},{"basket":"B"}]
    do ##class(BasketRisk.Briefing.Board).AddSuppliers(rows,.components,.pairs,..OnTime(),.names,"ok")
    set expected=[(..Supplier("S1","Name S1","55.6","44.4")),(..Supplier("S3","Name S3","55.6","44.4")),(..Supplier("S2","Name S2","56.5","43.5")),(..Supplier("S4","Name S4","56.5","43.5")),(..Supplier("S8","Name S8")),(..Supplier("S9","Name S9"))]
    do $$$AssertEquals(..Json(rows.%Get(0),"suppliers"),{"state":"ok","fix":null,"list":(expected)}.%ToJSON(),"worst first, each supplier once")
    do $$$AssertEquals(..Json(rows.%Get(1),"suppliers"),{"state":"ok","fix":null,"list":[]}.%ToJSON(),"no supplier shipment carries a component of B")
}

/// The on-time view orders the baskets by the exact share of their worst supplier, then basket id; baskets
/// with no supplier percentage are last (D-18, D-43).
Method TestOnTimeOrder()
{
    set rows=[]
    for spec="F|","E|S9","D|S2","C|S4","B|S1","A|S3" {
        set basket=$piece(spec,"|",1),supplier=$piece(spec,"|",2)
        set components(basket,"P"_basket)=""
        if supplier'="" set pairs("P"_basket,supplier)=""
        do rows.%Push(..Entry(basket,0,1))
    }
    do ##class(BasketRisk.Briefing.Board).AddSuppliers(rows,.components,.pairs,..OnTime(),.names,"ok")
    set order=["B","A","C","D","E","F"]
    do $$$AssertEquals(##class(BasketRisk.Briefing.Board).OnTimeOrder(rows,..OnTime().bySupplier).%ToJSON(),order.%ToJSON(),"135 of 304 before 444 of 1000, both printed 55.6; equal shares by basket id")
    set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views,..OnTime())
    do $$$AssertStatusOK(sc,"Views")
    do $$$AssertEquals(..Json(views,"onTime"),{"state":"ok","fix":null,"order":(order),"line":(..#LINEONTIME)}.%ToJSON(),"views.onTime")
    set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views)
    do $$$AssertEquals(..Json(views,"onTime"),..Unavailable("OTHER"),"without the counts there is no order")
}

/// A failed KPI makes every suppliers block and the on-time view unavailable with the KPI line, never 0%,
/// while the late and expiring columns stay (D-09, D-29, D-50).
Method TestSuppliersKpiFails()
{
    set components("A","P1")="",components("B","P1")="",pairs("P1","S1")=""
    set kpi=##class(BasketRisk.Briefing.Data).Blocked("unavailable","KPI")
    set rows=[(..Entry("A",0,1)),(..Entry("B",0,1))]
    do ##class(BasketRisk.Briefing.Board).AddLate(rows,.components,{"lines":[(..Line("PO1","P1",10,1,0))]},"ok")
    do ##class(BasketRisk.Briefing.Board).AddExpiring(rows,.components,{"state":"ok","items":[{"item":"P1","units":10}]},"ok")
    do ##class(BasketRisk.Briefing.Board).AddSuppliers(rows,.components,.pairs,kpi,.names,"unavailable")
    set sc=##class(BasketRisk.Briefing.Board).Views(rows,"ok",.views,kpi)
    do $$$AssertStatusOK(sc,"Views")
    do $$$AssertEquals(..Json(rows.%Get(0),"suppliers"),..Unavailable("KPI"),"basket A suppliers")
    do $$$AssertEquals(..Json(rows.%Get(1),"suppliers"),..Unavailable("KPI"),"basket B suppliers")
    do $$$AssertEquals(..Json(views,"onTime"),..Unavailable("KPI"),"views.onTime")
    do $$$AssertEquals(..Json(rows.%Get(0),"late"),..Late(1,10,1,0,0),"late stays")
    do $$$AssertEquals(..Json(rows.%Get(0),"expiring"),{"state":"ok","fix":null,"units":10}.%ToJSON(),"expiring stays")
    do $$$AssertEquals(views.late.state_" "_..Json(views,"expiring"),"ok "_{"state":"ok","fix":null,"order":["A","B"],"line":("Showing 2 of 2 baskets"_..#LINEEXPIRING)}.%ToJSON(),"the other views stay")
}

/// The live board equals the key: id, name, packable, orders, late, expiring, suppliers and held of every
/// basket and the views default, onTime, late, expiring and issues.
Method TestKeyBoard()
{
    set key=..Key().data
    do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertStatusOK(sc,"Build answers")
    return:$$$ISERR(sc)
    do $$$AssertTrue(body.%IsDefined("baskets"),"the body has baskets")
    return:'body.%IsDefined("baskets")
    do $$$AssertEquals(body.baskets.%Size(),key.baskets.%Size(),"one row per basket")
    set it=key.baskets.%GetIterator()
    while it.%GetNext(.i,.expected) {
        set row=body.baskets.%Get(i)
        for field="basket","name" {
            do $$$AssertEquals(row.%Get(field),expected.%Get(field),expected.basket_" "_field)
        }
        for field="packable","orders","late","expiring","suppliers","held" {
            do $$$AssertEquals(..Json(row,field),expected.%Get(field).%ToJSON(),expected.basket_" "_field)
        }
    }
    for name="onTime","late","expiring" {
        do $$$AssertEquals(..Json(body.views,name),key.views.%Get(name).%ToJSON(),"views."_name_" equals the key")
    }
    do $$$AssertEquals(body.views.default.%ToJSON(),key.views.default.%ToJSON(),"views.default equals the key")
    do $$$AssertTrue(body.views.%IsDefined("issues"),"the body has views.issues")
    return:'body.views.%IsDefined("issues")
    do $$$AssertEquals(body.views.issues.%ToJSON(),key.views.issues.%ToJSON(),"views.issues equals the key")
}

}
