/// What a humid zone puts at risk this week: its exposed soft lots, the baskets that use them and
/// the open store orders for those baskets.
///
/// This class is the single place of the D-19 and D-24 rules. The issue builder, the tests, the Lot
/// API and the briefing call it; the REST layer holds no business rule. The full chain is computed
/// on demand with bound SQL and is not stored.
Class BasketRisk.Humidity.Impact Extends %RegisteredObject
{

/// The uncut chain of a zone at today (yyyy-mm-dd) for an order window of windowDays days (1 to 999).
///
/// - exposed lots: BasketRisk.Humidity.Exposure.ExposedLots (D-18);
/// - baskets: every basket whose BOM uses the item of an exposed lot, also with no affected order;
/// - affected order: status OPEN, a line of such a basket, requestedDeliveryDate before
///   today + windowDays at 00:00:00, with no lower bound, so overdue orders are included (D-19);
/// - every total counts an order once, never the sum of the per-basket counts.
///
/// chain = {zone, today, windowDays, windowEnd, lots, units, firstLot, exposed:[lot uid],
/// baskets:[{id, orders}], orderCount, orders:[{uid, customer, requested}],
/// stores:[{id, orders, earliest}]}. exposed is in ExposedLots order and firstLot is its first
/// element or "". baskets: most affected orders first, then id. orders: by uid. stores (the
/// customer of the orders): earliest requested date first, then id.
///
/// An error status for a today that is not a real date, a windowDays outside the range, a zone that
/// is not in SC_Data.BasketRiskZone or a failed query; chain is then "".
ClassMethod Chain(zoneId As %String, today As %String, windowDays As %Integer, Output chain As %DynamicObject) As %Status
{
    set chain=""
    if '##class(BasketRisk.Humidity.Weather).ValidToday(today) quit $$$ERROR($$$GeneralError,"today is not a real date (yyyy-mm-dd): "_today)
    if ($get(windowDays)'?1.3N)||(+$get(windowDays)=0) quit $$$ERROR($$$GeneralError,"the order window must be 1 to 999 days: "_$get(windowDays))
    set sc=..ZoneUid(zoneId,.zone)
    if $$$ISERR(sc) quit sc
    set windowEnd=..WindowEnd(today,windowDays)

    set sc=##class(BasketRisk.Humidity.Exposure).ExposedLots(zone,today,.lots)
    if $$$ISERR(sc) quit sc
    set exposed=[],units=0,firstLot=""
    set iterator=lots.%GetIterator()
    while iterator.%GetNext(.i,.lot) {
        do exposed.%Push(lot.uid,"string")
        set units=units+lot.quantity
        set items(lot.item)=""
        if i=0 set firstLot=lot.uid
    }

    set sc=..Baskets(.items,.baskets)
    if $$$ISERR(sc) quit sc
    set sc=..Orders(windowEnd,.baskets,.perBasket,.orders)
    if $$$ISERR(sc) quit sc

    set result={}
    do result.%Set("zone",zone,"string")
    do result.%Set("today",today,"string")
    do result.%Set("windowDays",+windowDays,"number")
    do result.%Set("windowEnd",windowEnd,"string")
    do result.%Set("lots",lots.%Size(),"number")
    do result.%Set("units",units,"number")
    do result.%Set("firstLot",firstLot,"string")
    do result.%Set("exposed",exposed)
    do result.%Set("baskets",..BasketList(.baskets,.perBasket))
    set orderList=..OrderList(.orders,.stores)
    do result.%Set("orderCount",orderList.%Size(),"number")
    do result.%Set("orders",orderList)
    do result.%Set("stores",..StoreList(.stores))
    set chain=result
    quit $$$OK
}

/// The first moment after the order window of D-19: 00:00:00 of today (yyyy-mm-dd) plus windowDays days.
/// An order is inside the window when it is requested before it. The one place of it: Chain and the
/// briefing board use it (briefing D-21). today and windowDays must already be validated.
ClassMethod WindowEnd(today As %String, windowDays As %Integer) As %String
{
    quit $zdate($zdateh(today,3)+windowDays,3)_" 00:00:00"
}

/// zone is the stored uid of zoneId; an error when SC_Data.BasketRiskZone has no such zone.
ClassMethod ZoneUid(zoneId As %String, Output zone As %String) As %Status [ Private ]
{
    set zone=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid FROM SC_Data.BasketRiskZone WHERE uid = ?")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(zoneId)
    set found=rs.%Next()
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"zone SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if 'found quit $$$ERROR($$$GeneralError,"unknown zone: "_zoneId)
    set zone=rs.%Get("uid")
    quit $$$OK
}

/// baskets(id) for every basket whose BOM uses one of items(item). The soft items bound the query:
/// BasketRisk.Humidity.Exposure SOFTPRODUCTS, bound whole as one %INLIST value (WR-05).
ClassMethod Baskets(ByRef items, Output baskets) As %Status [ Private ]
{
    kill baskets
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT productId, itemId FROM SC_Data.BOM WHERE itemId %INLIST ?")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute($listfromstring(##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS))
    while rs.%Next() {
        set item=rs.%Get("itemId"),basket=rs.%Get("productId")
        if (item'="")&&(basket'="")&&$data(items(item)) set baskets(basket)=""
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"BOM SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    quit $$$OK
}

/// The OPEN orders requested before windowEnd that hold a line of one of baskets(id):
/// perBasket(id, order uid) and orders(order uid) = $listbuild(customer, requested), each once. The one
/// store order rule: Chain calls it for the baskets of a zone and the briefing board
/// (BasketRisk.Briefing.Board) for all baskets, with WindowEnd.
ClassMethod Orders(windowEnd As %String, ByRef baskets, Output perBasket, Output orders) As %Status
{
    kill perBasket,orders
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT o.uid, o.customerId, o.requestedDeliveryDate, l.productId FROM SC_Data.SalesOrder o JOIN SC_Data.SalesOrderLine l ON l.salesOrderId = o.uid WHERE o.orderStatus = ? AND o.requestedDeliveryDate < ?")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute("OPEN",windowEnd)
    while rs.%Next() {
        set basket=rs.%Get("productId")
        continue:basket=""
        continue:'$data(baskets(basket))
        set uid=rs.%Get("uid")
        set perBasket(basket,uid)=""
        set orders(uid)=$listbuild(rs.%Get("customerId"),rs.%Get("requestedDeliveryDate"))
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"sales order SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    quit $$$OK
}

/// [{id, orders}], most affected orders first, then id.
ClassMethod BasketList(ByRef baskets, ByRef perBasket) As %DynamicArray [ Private ]
{
    set basket=""
    for {
        set basket=$order(baskets(basket))
        quit:basket=""
        set count=0,uid=""
        for {
            set uid=$order(perBasket(basket,uid))
            quit:uid=""
            set count=count+1
        }
        set sorted(-count,basket)=count
    }
    set list=[],key=""
    for {
        set key=$order(sorted(key))
        quit:key=""
        set basket=""
        for {
            set basket=$order(sorted(key,basket),1,count)
            quit:basket=""
            set entry={}
            do entry.%Set("id",basket,"string")
            do entry.%Set("orders",count,"number")
            do list.%Push(entry)
        }
    }
    quit list
}

/// [{uid, customer, requested}] by uid. Also fills stores(customer_" ") =
/// $listbuild(orders, earliest requested date); the added space keeps any id usable as a subscript.
ClassMethod OrderList(ByRef orders, Output stores) As %DynamicArray
{
    kill stores
    set list=[],uid=""
    for {
        set uid=$order(orders(uid),1,data)
        quit:uid=""
        set customer=$list(data,1),requested=$list(data,2)
        set entry={}
        do entry.%Set("uid",uid,"string")
        do entry.%Set("customer",customer,"string")
        do entry.%Set("requested",requested,"string")
        do list.%Push(entry)
        set key=customer_" ",day=$extract(requested,1,10)
        set seen=$get(stores(key),$listbuild(0,day))
        set stores(key)=$listbuild($list(seen,1)+1,$select($list(seen,2)]day:day,1:$list(seen,2)))
    }
    quit list
}

/// [{id, orders, earliest}], earliest requested date first, then id.
ClassMethod StoreList(ByRef stores) As %DynamicArray
{
    set key=""
    for {
        set key=$order(stores(key),1,data)
        quit:key=""
        set sorted($list(data,2),key)=$list(data,1)
    }
    set list=[],day=""
    for {
        set day=$order(sorted(day))
        quit:day=""
        set key=""
        for {
            set key=$order(sorted(day,key),1,count)
            quit:key=""
            set entry={}
            do entry.%Set("id",$extract(key,1,*-1),"string")
            do entry.%Set("orders",count,"number")
            do entry.%Set("earliest",day,"string")
            do list.%Push(entry)
        }
    }
    quit list
}

}
