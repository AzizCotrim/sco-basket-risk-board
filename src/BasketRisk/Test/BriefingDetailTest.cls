/// The row detail of the Basket Risk Board (D-25, D-42): components and held lots from the packable answer,
/// stores from the store order rule, and their failure cases (D-29, D-39), against plain inputs and the
/// answer key data/briefing-expected.json (D-35). The key and unreadable board tests read the live tables and
/// the running production, so run scripts/setup_zones.sh and the humidity state A (scripts/check_lots.sh)
/// first. Nothing is written. run_tests.sh copies data/ into the container.
Class BasketRisk.Test.BriefingDetailTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/briefing-expected.json";

Parameter TODAY = "2026-12-11";

ClassMethod Key() As %DynamicObject
{
    quit ##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
}

/// A context with readable settings, as Data.LiveContext gives it.
ClassMethod Context() As %DynamicObject
{
    quit {"today":(..#TODAY),"expiryWindowDays":21,"orderWindowDays":7,"settingsError":"","boardError":""}
}

/// The JSON of the property of an object, or "absent", so a missing block fails an assertion.
ClassMethod Json(object As %DynamicObject, name As %String) As %String
{
    quit:'$isobject($get(object)) "absent"
    quit:'object.%IsDefined(name) "absent"
    quit object.%Get(name).%ToJSON()
}

/// The JSON of one unavailable block with the fix line of a failure kind.
ClassMethod Unavailable(kind As %String) As %String
{
    quit ##class(BasketRisk.Briefing.Data).Blocked("unavailable",kind).%ToJSON()
}

/// One component of a Lot.Packable answer.
ClassMethod Component(item As %String, per As %Integer, good As %Integer, held As %Integer, used As %DynamicArray) As %DynamicObject
{
    quit {"item":(item),"name":("Name "_item),"quantityPerBasket":(per),"goodStock":(good),"heldStock":(held),"maxBaskets":(good\per),"usedLots":(used),"excludedLots":[{"uid":"gone"}]}
}

/// The JSON of one component row of the detail.
ClassMethod Row(item As %String, per As %Integer, good As %Integer, held As %Integer, limiting As %Boolean, used As %DynamicArray) As %DynamicObject
{
    set row={"item":(item),"name":("Name "_item),"quantityPerBasket":(per),"goodStock":(good),"heldStock":(held),"maxBaskets":(good\per)}
    do row.%Set("limiting",limiting,"boolean")
    do row.%Set("usedLots",used)
    quit row
}

/// With packable 0 the rows keep the stock columns and have no lot to use; limiting marks every item of
/// limitingComponents. Held lots are the ones of the answer. Lots to use of a packable basket are copied.
Method TestComponentsFromAnswer()
{
    set held=[{"uid":"L1","item":"P1","quantity":10,"expirationDate":"2028-01-14 14:42:00","zone":"STORAGE","level":"alert"}]
    set answer={"basket":"A","packable":0,"limitingComponents":["P1","P3"],"components":[(..Component("P1",2,1,70,[])),(..Component("P2",1,3970,0,[])),(..Component("P3",4,3,0,[]))],"heldLots":(held)}
    do ##class(BasketRisk.Briefing.Detail).Components(answer,.block)
    set rows=[(..Row("P1",2,1,70,1,[])),(..Row("P2",1,3970,0,0,[])),(..Row("P3",4,3,0,1,[]))]
    do $$$AssertEquals(..Json(block,"components"),{"state":"ok","fix":null,"rows":(rows)}.%ToJSON(),"components with packable 0")
    do $$$AssertEquals(..Json(block,"heldLots"),{"state":"ok","fix":null,"rows":(held)}.%ToJSON(),"held lots as the answer gives them")

    set used=[{"uid":"L9","quantityTaken":5,"expirationDate":"2027-02-01 00:00:00","zone":null}]
    set answer={"basket":"A","packable":5,"limitingComponents":["P2"],"components":[(..Component("P2",1,5,0,(used)))],"heldLots":[]}
    do answer.components.%Get(0).%Set("name","","null")
    do ##class(BasketRisk.Briefing.Detail).Components(answer,.block)
    set row=..Row("P2",1,5,0,1,used)
    do row.%Set("name","","null")
    do $$$AssertEquals(..Json(block,"components"),{"state":"ok","fix":null,"rows":[(row)]}.%ToJSON(),"used lots are copied; no name is null")
    do $$$AssertEquals(..Json(block,"heldLots"),{"state":"ok","fix":null,"rows":[]}.%ToJSON(),"no held lot")
}

/// The stores of a basket are those of its own at-risk orders: orders of another basket are not counted, two
/// orders of one store give orders 2 and the earlier day, earliest day first, then store id, and a store with
/// no Customer row has name null.
Method TestStoresPerBasket()
{
    set perBasket("A","o1")="",perBasket("A","o2")="",perBasket("A","o3")="",perBasket("A","o5")=""
    set perBasket("B","o4")=""
    set orders("o1")=$listbuild("S2","2026-12-14 00:00:00")
    set orders("o2")=$listbuild("S2","2026-12-12 10:00:00")
    set orders("o3")=$listbuild("S1","2026-12-12 09:00:00")
    set orders("o4")=$listbuild("S2","2026-12-01 00:00:00")
    set orders("o5")=$listbuild("S9","2026-12-10 00:00:00")
    set customers("S1")="Store one",customers("S2")="Store two"
    set sc=##class(BasketRisk.Briefing.Detail).Stores("A",.perBasket,.orders,.customers,.block)
    do $$$AssertStatusOK(sc,"Stores")
    return:$$$ISERR(sc)
    set expected={"state":"ok","fix":null,"rows":[{"store":"S9","name":null,"orders":1,"earliest":"2026-12-10"},{"store":"S1","name":"Store one","orders":1,"earliest":"2026-12-12"},{"store":"S2","name":"Store two","orders":2,"earliest":"2026-12-12"}]}
    do $$$AssertEquals($select($isobject(block):block.%ToJSON(),1:"absent"),expected.%ToJSON(),"stores of basket A")
    set sc=##class(BasketRisk.Briefing.Detail).Stores("C",.perBasket,.orders,.customers,.block)
    do $$$AssertStatusOK(sc,"Stores of a basket without orders")
    do $$$AssertEquals($select($isobject(block):block.%ToJSON(),1:"absent"),{"state":"ok","fix":null,"rows":[]}.%ToJSON(),"no store order at risk")
}

/// An unreadable board gives components and held lots unavailable with the PRODUCTION fix line; the stores do
/// not depend on it (D-39).
Method TestDetailUnreadableBoard()
{
    set sc=##class(BasketRisk.Briefing.Board).Rows(..Context(),"","unavailable","",.baskets,.perBasket,.orders)
    do $$$AssertStatusOK(sc,"Rows")
    return:$$$ISERR(sc)
    set sc=##class(BasketRisk.Briefing.Detail).Customers(.customers)
    do $$$AssertStatusOK(sc,"Customers")
    do ##class(BasketRisk.Briefing.Detail).Add(baskets,"",.perBasket,.orders,.customers,sc)
    set key=..Key().data.baskets
    do $$$AssertEquals(baskets.%Size(),key.%Size(),"every basket of the key")
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        set detail=row.%Get("detail")
        do $$$AssertEquals(..Json(detail,"components"),..Unavailable("PRODUCTION"),row.basket_" components")
        do $$$AssertEquals(..Json(detail,"heldLots"),..Unavailable("PRODUCTION"),row.basket_" heldLots")
        do $$$AssertEquals(..Json(detail,"stores"),key.%Get(i).detail.stores.%ToJSON(),row.basket_" stores stay")
    }
}

/// Store orders that could not be read, or customer names that could not be read, make the stores unavailable,
/// never an empty list (D-29).
Method TestDetailStoresUnavailable()
{
    set orders={"state":"unavailable","fix":"the orders fix"}
    set rows=[{"basket":"A","packable":{"state":"unavailable","fix":"the packable fix"}}]
    do rows.%Get(0).%Set("orders",orders)
    do ##class(BasketRisk.Briefing.Detail).Add(rows,"",.perBasket,.none,.customers,$$$OK)
    do $$$AssertEquals(..Json(rows.%Get(0).%Get("detail"),"stores"),orders.%ToJSON(),"the orders column says why")
    do $$$AssertEquals(..Json(rows.%Get(0).%Get("detail"),"components"),{"state":"unavailable","fix":"the packable fix"}.%ToJSON(),"the packable column says why")
    set rows=[{"basket":"A","packable":{"state":"unavailable","fix":"a fix"},"orders":{"state":"ok","fix":null,"count":0}}]
    do ##class(BasketRisk.Briefing.Detail).Add(rows,"",.perBasket,.none,.customers,$$$ERROR($$$GeneralError,"no customers"))
    do $$$AssertEquals(..Json(rows.%Get(0).%Get("detail"),"stores"),..Unavailable("OTHER"),"customer names could not be read")
}

/// One late supply line, the shape of the lines of Supply.Classify.
ClassMethod Line(po As %String, item As %String, units As %Integer, committed As %String, overdue As %Boolean, promisedLate As %Boolean, supplier As %String = "S1", requested As %String = "2026-12-01") As %DynamicObject
{
    set line={"po":(po),"supplier":(supplier),"item":(item),"units":(units),"requested":(requested),"committed":(committed)}
    do line.%Set("overdue",overdue,"boolean")
    do line.%Set("promisedLate",promisedLate,"boolean")
    quit line
}

/// One row of latePos, from a line and the name of its supplier.
ClassMethod LateRow(line As %DynamicObject, name As %String) As %DynamicObject
{
    set row={"po":(line.po),"supplier":(line.supplier)}
    do row.%Set("supplierName",name,$select(name="":"null",1:"string"))
    for field="item","units","requested","committed" {
        do row.%Set(field,line.%Get(field),line.%GetTypeOf(field))
    }
    for field="overdue","promisedLate" {
        do row.%Set(field,line.%Get(field),"boolean")
    }
    quit row
}

/// Overdue rows first, then the earliest committed day, then PO, then item; pos counts distinct POs; lines of
/// other items are not listed (D-25, D-43).
Method TestLatePosOrder()
{
    set components("A","P1")="",components("A","P2")=""
    set names("S1")="Supplier one"
    set promisedOnly=..Line("PO1","P1",10,"2026-12-02",0,1)
    set over=..Line("PO9","P1",20,"2026-12-08",1,0)
    set later=..Line("PO3","P2",30,"2026-12-12",0,1)
    set second=..Line("PO3","P1",40,"2026-12-12",0,1)
    set first=..Line("PO2","P2",50,"2026-12-12",0,1,"S2")
    set late={"lines":[(later),(promisedOnly),(..Line("PO0","P9",1,"2026-12-01",1,0)),(second),(over),(first)]}
    set sc=##class(BasketRisk.Briefing.Detail).LatePos("A",.components,late,.names,.block)
    do $$$AssertStatusOK(sc,"LatePos")
    return:$$$ISERR(sc)
    set rows=[(..LateRow(over,"Supplier one")),(..LateRow(promisedOnly,"Supplier one")),(..LateRow(first,"")),(..LateRow(second,"Supplier one")),(..LateRow(later,"Supplier one"))]
    do $$$AssertEquals($select($isobject(block):block.%ToJSON(),1:"absent"),{"state":"ok","fix":null,"pos":4,"rows":(rows)}.%ToJSON(),"order of the late rows and 4 distinct POs")
}

/// Two shipment lines of one PO and item are one row with their units added.
Method TestLatePosUnits()
{
    set components("A","P1")="",names("S1")="Supplier one"
    set late={"lines":[(..Line("PO1","P1",10,"2026-12-02",1,0)),(..Line("PO1","P1",25,"2026-12-02",1,0))]}
    set sc=##class(BasketRisk.Briefing.Detail).LatePos("A",.components,late,.names,.block)
    do $$$AssertStatusOK(sc,"LatePos")
    return:$$$ISERR(sc)
    set rows=[(..LateRow(..Line("PO1","P1",35,"2026-12-02",1,0),"Supplier one"))]
    do $$$AssertEquals($select($isobject(block):block.%ToJSON(),1:"absent"),{"state":"ok","fix":null,"pos":1,"rows":(rows)}.%ToJSON(),"one row of 35 units")
    do $$$AssertEquals(late.lines.%Get(0).units,10,"the source lines are not changed")
}

/// One PO and item with two committed days, two requested days or two suppliers cannot be one row: LatePos is
/// an error and the section is unavailable with the OTHER fix line, never a merged row.
Method TestLatePosConflict()
{
    set components("A","P1")="",names("S1")="Supplier one"
    set base=..Line("PO1","P1",10,"2026-12-02",1,0)
    for other=..Line("PO1","P1",5,"2026-12-03",1,0),..Line("PO1","P1",5,"2026-12-02",1,0,"S2"),..Line("PO1","P1",5,"2026-12-02",1,0,"S1","2026-11-30") {
        set late={"lines":[(base),(other)]}
        set sc=##class(BasketRisk.Briefing.Detail).LatePos("A",.components,late,.names,.block)
        do $$$AssertStatusNotOK(sc,"conflict "_other.%ToJSON())
        set rows=[{"basket":"A","detail":{}}]
        do ##class(BasketRisk.Briefing.Detail).AddLatePos(rows,.components,late,"ok",.names,$$$OK)
        do $$$AssertEquals(..Json(rows.%Get(0).detail,"latePos"),..Unavailable("OTHER"),"latePos of a conflict")
    }
}

/// A basket with no late line has state ok, pos 0 and no row.
Method TestLatePosEmpty()
{
    set components("A","P1")=""
    set late={"lines":[(..Line("PO1","P9",10,"2026-12-02",1,0))]}
    set sc=##class(BasketRisk.Briefing.Detail).LatePos("A",.components,late,.names,.block)
    do $$$AssertStatusOK(sc,"LatePos")
    return:$$$ISERR(sc)
    do $$$AssertEquals($select($isobject(block):block.%ToJSON(),1:"absent"),{"state":"ok","fix":null,"pos":0,"rows":[]}.%ToJSON(),"no late PO")
}

/// A late source that is not ok reaches the section with its own fix line, and supplier names that could not
/// be read make it unavailable: never an empty list (D-29).
Method TestLatePosUnavailable()
{
    set components("A","P1")=""
    for source={"state":"unavailable","fix":"the late fix"},{"state":"noData","fix":null} {
        set rows=[{"basket":"A","detail":{}}]
        do ##class(BasketRisk.Briefing.Detail).AddLatePos(rows,.components,source,source.state,.names,$$$OK)
        do $$$AssertEquals(..Json(rows.%Get(0).detail,"latePos"),source.%ToJSON(),"latePos, "_source.state)
    }
    set rows=[{"basket":"A","detail":{}}]
    do ##class(BasketRisk.Briefing.Detail).AddLatePos(rows,.components,{"lines":[]},"ok",.names,$$$ERROR($$$GeneralError,"no names"))
    do $$$AssertEquals(..Json(rows.%Get(0).detail,"latePos"),..Unavailable("OTHER"),"supplier names could not be read")
}

/// The live detail equals the key for every basket.
Method TestKeyDetail()
{
    set key=..Key().data
    do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertStatusOK(sc,"Build answers")
    return:$$$ISERR(sc)
    do $$$AssertEquals(body.baskets.%Size(),key.baskets.%Size(),"one row per basket")
    set it=key.baskets.%GetIterator()
    while it.%GetNext(.i,.expected) {
        set detail=body.baskets.%Get(i).%Get("detail")
        for field="components","heldLots","latePos","stores" {
            do $$$AssertEquals(..Json(detail,field),expected.detail.%Get(field).%ToJSON(),expected.basket_" "_field)
        }
    }
}

}
