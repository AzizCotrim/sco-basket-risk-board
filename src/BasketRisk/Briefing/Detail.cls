/// The row detail of the Basket Risk Board (D-25): for each basket, the components with the lots to use and the
/// held lots (the Phase 4 packable answer as it is, D-20, D-42), the late supplier POs of its components (the
/// late lines of Briefing.Supply, one row per PO and item) and the stores with orders at risk (the one store
/// order rule of Humidity.Impact, D-21). Which line is late and which order is at risk is not decided here:
/// this class only puts together what the request has already read.
///
/// Every query is bound, every method only reads, and each section fails on its own: a section whose source
/// could not be read is unavailable with a fix line, never an empty list (D-29, D-39).
Class BasketRisk.Briefing.Detail Extends %RegisteredObject
{

/// Sets row.detail = {components, heldLots, stores} on every board row; AddLatePos adds latePos.
///
/// - components and heldLots come from the packable answer of the basket (answers as Board.Packables gives
///   them, "" when it did not run or failed). When the packable column of the row is not ok they take its
///   state and fix line;
/// - stores come from perBasket and orders (the outputs of Impact.Orders) with the names of customers. When
///   the store orders column of the row is not ok they take its state and fix line; when the names could not
///   be read (customersStatus) they are unavailable.
ClassMethod Add(baskets As %DynamicArray, answers As %DynamicObject, ByRef perBasket, ByRef orders, ByRef customers, customersStatus As %Status = 1)
{
    if $$$ISERR(customersStatus) do ##class(BasketRisk.Briefing.Data).Record(customersStatus)
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        set detail={}
        set (components,heldLots,stores)=""
        try {
            set source=row.%Get("packable")
            if source.state'="ok" {
                set components=..NotOk(source)
                set heldLots=..NotOk(source)
            } else {
                do ..Components(answers.%Get(row.basket),.block)
                set components=block.components
                set heldLots=block.heldLots
            }
        } catch ex {
            do ##class(BasketRisk.Briefing.Data).Record(ex.AsStatus())
            set components=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
            set heldLots=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
        }
        try {
            set source=row.%Get("orders")
            if source.state'="ok" {
                set stores=..NotOk(source)
            } else {
                $$$ThrowOnError(customersStatus)
                $$$ThrowOnError(..Stores(row.basket,.perBasket,.orders,.customers,.stores))
            }
        } catch ex {
            do ##class(BasketRisk.Briefing.Data).Record(ex.AsStatus())
            set stores=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
        }
        do detail.%Set("components",components)
        do detail.%Set("heldLots",heldLots)
        do detail.%Set("stores",stores)
        do row.%Set("detail",detail)
    }
}

/// Sets detail.latePos on every row that Add has given a detail, after it: the LatePos block of the basket.
/// late is the Supply.Classify result of the answer, the one behind the late card and column, when lateState
/// is "ok"; else it is the block that says why and every row takes its state and fix line. components is the
/// array of Board.Components and names(supplier id) the supplier names, namesStatus the status of their read.
/// A basket whose rows cannot be trusted is unavailable, never an empty list (D-29).
ClassMethod AddLatePos(baskets As %DynamicArray, ByRef components, late As %DynamicObject, lateState As %String, ByRef names, namesStatus As %Status)
{
    set usable=(lateState="ok")&&$isobject($get(late))
    if usable set usable=(late.%GetTypeOf("lines")="array")
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        try {
            if usable {
                $$$ThrowOnError(namesStatus)
                $$$ThrowOnError(..LatePos(row.basket,.components,late,.names,.block))
            } elseif (lateState'="ok")&&$isobject($get(late)) {
                set block=..NotOk(late)
            } else {
                set block=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
            }
        } catch ex {
            do ##class(BasketRisk.Briefing.Data).Record(ex.AsStatus())
            set block=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
        }
        do row.detail.%Set("latePos",block)
    }
}

/// The late supplier POs of one basket (D-25, D-41, D-43): {state, fix, pos, rows [{po, supplier,
/// supplierName, item, units, requested, committed, overdue, promisedLate}]}, one row per PO and item over
/// the late lines whose item is a component of the basket, every one of them. Lines of one PO and item add
/// their units. Overdue rows come first, then the earliest committed day, then PO, then item; pos counts
/// distinct POs. supplierName is names(supplier id), null without one. One PO and item with two suppliers,
/// requested days or committed days is an error and block is "": merging them would show a false row.
ClassMethod LatePos(basket As %String, ByRef components, late As %DynamicObject, ByRef names, Output block As %DynamicObject) As %Status
{
    set block=""
    set sc=$$$OK
    try {
        set mine=##class(BasketRisk.Briefing.Board).Key(basket)
        set pos=0
        set it=late.lines.%GetIterator()
        while it.%GetNext(.i,.line) {
            set item=##class(BasketRisk.Briefing.Board).Key(line.item)
            continue:item=""
            continue:'$data(components(mine,item))
            // the added space keeps every id a text subscript
            set po=line.po_" ",item=item_" "
            set same=$listbuild(line.supplier,line.requested,line.committed)
            if $data(found(po,item),row) {
                if found(po,item,"same")'=same $$$ThrowStatus($$$ERROR($$$GeneralError,"purchase order "_line.po_" item "_line.item_" has late lines with different suppliers or dates"))
                set row.units=row.units+line.units
                continue
            }
            set row={}
            do row.%Set("po",line.po,"string")
            do row.%Set("supplier",line.supplier,"string")
            set name=$get(names(line.supplier))
            do row.%Set("supplierName",name,$select(name="":"null",1:"string"))
            do row.%Set("item",line.item,"string")
            do row.%Set("units",line.units,"number")
            do row.%Set("requested",line.requested,"string")
            do row.%Set("committed",line.committed,"string")
            do row.%Set("overdue",line.overdue,"boolean")
            do row.%Set("promisedLate",line.promisedLate,"boolean")
            set found(po,item)=row,found(po,item,"same")=same
            if '$data(counted(po)) set counted(po)="",pos=pos+1
        }

        set po=""
        for {
            set po=$order(found(po))
            quit:po=""
            set item=""
            for {
                set item=$order(found(po,item),1,row)
                quit:item=""
                set sorted($select(row.overdue:0,1:1),row.committed_" ",po,item)=row
            }
        }
        set rows=[],group=""
        for {
            set group=$order(sorted(group))
            quit:group=""
            set day=""
            for {
                set day=$order(sorted(group,day))
                quit:day=""
                set po=""
                for {
                    set po=$order(sorted(group,day,po))
                    quit:po=""
                    set item=""
                    for {
                        set item=$order(sorted(group,day,po,item),1,row)
                        quit:item=""
                        do rows.%Push(row)
                    }
                }
            }
        }
        set result=##class(BasketRisk.Briefing.Data).Blocked("ok")
        do result.%Set("pos",pos,"number")
        do result.%Set("rows",rows)
        set block=result
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The components and heldLots blocks of one Lot.Packable answer: {components {state, fix, rows}, heldLots
/// {state, fix, rows}}. A component row is {item, name, quantityPerBasket, goodStock, heldStock, maxBaskets,
/// limiting, usedLots}, in the order of the answer; limiting is true for the items of limitingComponents and
/// usedLots are those of the answer, empty when packable is 0 (D-42). The held lots are those of the answer.
ClassMethod Components(answer As %DynamicObject, Output block As %DynamicObject)
{
    set limiting=answer.limitingComponents.%GetIterator()
    while limiting.%GetNext(.i,.item) {
        set limited(item_" ")=""
    }
    set rows=[]
    set it=answer.components.%GetIterator()
    while it.%GetNext(.i,.component) {
        set row={}
        do row.%Set("item",component.item,"string")
        do row.%Set("name",component.name,$select(component.%GetTypeOf("name")="null":"null",1:"string"))
        for field="quantityPerBasket","goodStock","heldStock","maxBaskets" {
            do row.%Set(field,component.%Get(field),"number")
        }
        do row.%Set("limiting",$data(limited(component.item_" "))>0,"boolean")
        do row.%Set("usedLots",component.usedLots)
        do rows.%Push(row)
    }
    set components=##class(BasketRisk.Briefing.Data).Blocked("ok")
    do components.%Set("rows",rows)
    set heldLots=##class(BasketRisk.Briefing.Data).Blocked("ok")
    do heldLots.%Set("rows",answer.heldLots)
    set block={}
    do block.%Set("components",components)
    do block.%Set("heldLots",heldLots)
}

/// The stores block of one basket: {state, fix, rows [{store, name, orders, earliest}]}, the customers of the
/// at-risk orders of the basket (perBasket(basket, order uid) and orders(order uid), the outputs of
/// Impact.Orders), grouped and ordered by Impact.OrderList and Impact.StoreList as the humidity issue does:
/// earliest requested day first, then store id. name is customers(store id), null without one.
ClassMethod Stores(basket As %String, ByRef perBasket, ByRef orders, ByRef customers, Output block As %DynamicObject) As %Status
{
    set block=""
    set sc=$$$OK
    try {
        set uid=""
        for {
            set uid=$order(perBasket(basket,uid))
            quit:uid=""
            set mine(uid)=orders(uid)
        }
        do ##class(BasketRisk.Humidity.Impact).OrderList(.mine,.grouped)
        set list=##class(BasketRisk.Humidity.Impact).StoreList(.grouped)
        set rows=[]
        set it=list.%GetIterator()
        while it.%GetNext(.i,.store) {
            set id=store.id
            set name=$select(id="":"",1:$get(customers(id)))
            set row={}
            do row.%Set("store",id,"string")
            do row.%Set("name",name,$select(name="":"null",1:"string"))
            do row.%Set("orders",store.orders,"number")
            do row.%Set("earliest",store.earliest,"string")
            do rows.%Push(row)
        }
        set found=##class(BasketRisk.Briefing.Data).Blocked("ok")
        do found.%Set("rows",rows)
        set block=found
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The store names of SC_Data.Customer: customers(uid) is the name, "" without one. An error for a failed
/// read; customers is then empty.
ClassMethod Customers(Output customers) As %Status
{
    kill customers
    set sc=$$$OK
    try {
        set statement=##class(%SQL.Statement).%New()
        $$$ThrowOnError(statement.%Prepare("SELECT uid, name FROM SC_Data.Customer"))
        set rs=statement.%Execute()
        while rs.%Next() {
            set uid=rs.%Get("uid")
            continue:uid=""
            set found(uid)=rs.%Get("name")
        }
        if rs.%SQLCODE<0 $$$ThrowStatus($$$ERROR($$$GeneralError,"customer SQLCODE "_rs.%SQLCODE_" "_rs.%Message))
        merge customers=found
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// A section that is not ok, from the board column it depends on: its state and fix line, never rows.
ClassMethod NotOk(source As %DynamicObject) As %DynamicObject [ Private ]
{
    if source.state="noData" quit ##class(BasketRisk.Briefing.Data).Blocked("noData")
    set block=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
    if source.%Get("fix")'="" do block.%Set("fix",source.%Get("fix"),"string")
    quit block
}

}
