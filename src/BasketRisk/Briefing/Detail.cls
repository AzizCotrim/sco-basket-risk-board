/// The row detail of the Basket Risk Board (D-25): for each basket, the components with the lots to use and the
/// held lots (the Phase 4 packable answer as it is, D-20, D-42) and the stores with orders at risk (the one
/// store order rule of Humidity.Impact, D-21). No rule is written here: this class only puts together what the
/// request has already read.
///
/// Every query is bound, every method only reads, and each section fails on its own: a section whose source
/// could not be read is unavailable with a fix line, never an empty list (D-29, D-39).
Class BasketRisk.Briefing.Detail Extends %RegisteredObject
{

/// Sets row.detail = {components, heldLots, stores} on every board row.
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
