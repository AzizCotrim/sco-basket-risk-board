/// The expiring stock card of the Monday briefing (D-11, D-12): the share of the units in stock that expire
/// inside the window, the units already expired and not counted above, and the items behind the figure.
/// A lot is expiring or expired by BasketRisk.Lot.Stock.Reason, the one expiry rule of Phase 4 (D-01): a
/// lot expiring on day windowDays is not expiring, a lot before today is expired and is never inside
/// expiring. The briefing keeps no second date rule.
///
/// Every query is bound, every method only reads, and a lot that cannot be trusted (no readable
/// expirationDate) is an error, never a smaller count (D-29).
Class BasketRisk.Briefing.Expiry Extends %RegisteredObject
{

/// Every lot with stock, one element per row: {uid, item, name, quantity, expirationDate}, and the number
/// of all rows of SC_Data.ProductInventory (0 means no data was loaded: the no-data rule). name is "" for
/// an item with no Product record. An error for a failed read; rows is then "".
ClassMethod Lots(Output rows As %DynamicArray, Output totalRows As %Integer) As %Status
{
    set (rows,totalRows)=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT COUNT(*) FROM SC_Data.ProductInventory")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    if 'rs.%Next() quit $$$ERROR($$$GeneralError,"inventory count SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set total=+rs.%GetData(1)
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT p.uid, p.productId, p.quantity, p.expirationDate, pr.name FROM SC_Data.ProductInventory p LEFT OUTER JOIN SC_Data.Product pr ON pr.uid = p.productId WHERE p.quantity > ?")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(0)
    set found=[]
    while rs.%Next() {
        set row={}
        do row.%Set("uid",rs.%Get("uid"),"string")
        do row.%Set("item",rs.%Get("productId"),"string")
        do row.%Set("name",rs.%Get("name"),"string")
        do row.%Set("quantity",rs.%Get("quantity"),"string")
        do row.%Set("expirationDate",rs.%Get("expirationDate"),"string")
        do found.%Push(row)
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"inventory SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set rows=found,totalRows=total
    quit $$$OK
}

/// The card for the lots of rows (the shape of Lots), the number of table rows and the business today
/// (yyyy-mm-dd) with the window in days. Pure. card is {state, fix, stockUnits, expiringUnits, expiringPct,
/// expiringLots, expiredUnits, expiredPct, expiredLots, items [{item, name, units, earliest}]}: state "ok",
/// or "noData" (and no figure) when totalRows is 0. Both percentages are null when there is no stock;
/// items are every item with expiring units, most units first, then item id, with the earliest expiring
/// day of the item. An error, with card "", for a today or a window that is not valid, a quantity that is
/// not a positive number or a lot without a readable expirationDate.
ClassMethod Card(rows As %DynamicArray, totalRows As %Integer, today As %String, windowDays As %Integer, Output card As %DynamicObject) As %Status
{
    set card=""
    if '$isobject($get(rows)) quit $$$ERROR($$$GeneralError,"no stock rows to classify")
    if '##class(BasketRisk.Humidity.Weather).ValidToday($get(today)) quit $$$ERROR($$$GeneralError,"today is not a real date (yyyy-mm-dd): "_$get(today))
    if '##class(BasketRisk.Lot.Stock).ValidWindow($get(windowDays)) quit $$$ERROR($$$GeneralError,"the expiry window must be 1 to 999 days: "_$get(windowDays))
    if +$get(totalRows)=0 {
        set card={}
        do card.%Set("state","noData","string")
        do card.%Set("fix","","null")
        quit $$$OK
    }
    kill byItem,names
    set (stock,expiring,expired,expiringLots,expiredLots)=0
    set it=rows.%GetIterator()
    while it.%GetNext(.i,.row) {
        set uid=row.%Get("uid"),expires=row.%Get("expirationDate"),quantity=row.%Get("quantity"),item=row.%Get("item")
        if '($isvalidnum(quantity)&&(quantity>0)) return $$$ERROR($$$GeneralError,"lot "_uid_" has no usable quantity: "_quantity)
        if '##class(BasketRisk.Humidity.Weather).ValidToday($extract(expires,1,10)) return $$$ERROR($$$GeneralError,"lot "_uid_" has no readable expirationDate: "_expires)
        set stock=stock+quantity
        set reason=##class(BasketRisk.Lot.Stock).Reason(expires,today,windowDays)
        if reason="expired" {
            set expired=expired+quantity,expiredLots=expiredLots+1
        } elseif reason="expiringSoon" {
            set expiring=expiring+quantity,expiringLots=expiringLots+1
            set byItem(item)=$get(byItem(item))+quantity
            set day=$extract(expires,1,10)
            if ('$data(byItem(item,"day")))||(byItem(item,"day")]day) set byItem(item,"day")=day
            if row.%Get("name")'="" set names(item)=row.%Get("name")
        }
    }
    set card={}
    do card.%Set("state","ok","string")
    do card.%Set("fix","","null")
    do card.%Set("stockUnits",stock,"number")
    do card.%Set("expiringUnits",expiring,"number")
    do ..SetPct(card,"expiringPct",expiring,stock)
    do card.%Set("expiringLots",expiringLots,"number")
    do card.%Set("expiredUnits",expired,"number")
    do ..SetPct(card,"expiredPct",expired,stock)
    do card.%Set("expiredLots",expiredLots,"number")
    kill sorted
    set item=""
    for {
        set item=$order(byItem(item))
        if item="" quit
        set sorted(-byItem(item),item)=""
    }
    set items=[]
    set units=""
    for {
        set units=$order(sorted(units))
        if units="" quit
        set item=""
        for {
            set item=$order(sorted(units,item))
            if item="" quit
            set one={}
            do one.%Set("item",item,"string")
            set name=$get(names(item))
            do one.%Set("name",name,$select(name="":"null",1:"string"))
            do one.%Set("units",-units,"number")
            do one.%Set("earliest",byItem(item,"day"),"string")
            do items.%Push(one)
        }
    }
    do card.%Set("items",items)
    quit $$$OK
}

/// The percentage of num in den with one decimal, or null when there is no stock (a zero denominator is
/// never printed).
ClassMethod SetPct(card As %DynamicObject, key As %String, num As %Integer, den As %Integer) [ Private ]
{
    set pct=##class(BasketRisk.Briefing.Format).Pct(num,den)
    do card.%Set(key,pct,$select(pct="":"null",1:"string"))
}

}
