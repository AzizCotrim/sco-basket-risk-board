/// GET /baskets/{id}/packable as a service: how many baskets can be assembled today from good stock,
/// which lots each component would use and which limit the count (D-11 to D-16, D-36). Good stock is
/// neither expired nor expiring inside the window nor held by an open humidity issue (D-01, D-06).
/// Each basket is computed independently against all good stock: a component shared by several baskets
/// counts in full for each, so the counts of different baskets do not add up (D-14). The rules shared
/// with next are in BasketRisk.Lot.Stock; the REST layer holds none.
///
/// Every query is bound, never concatenated, and every method only reads (D-22). A failed read or an
/// input that cannot be trusted is an error, never a count.
Class BasketRisk.Lot.Packable Extends %RegisteredObject
{

/// The stored id and Product name ("" when it has no Product record) of a basket: a productId with at
/// least one bill of materials row (D-19). text is matched as SQL equality does (case and trailing
/// blanks ignored, leading blanks not), and the caller uses only the stored id from here on. An error
/// status carries kind: "notFound" for a blank text, a text longer than Stock MAXIDLENGTH or a text
/// without bill of materials rows, and "" when the read failed.
ClassMethod ResolveBasket(text As %String, Output basket As %String, Output name As %String, Output kind As %String) As %Status
{
    set (basket,name,kind)=""
    if ($zstrip($get(text),"*WC")="")||($length($get(text))>##class(BasketRisk.Lot.Stock).#MAXIDLENGTH) {
        set kind="notFound"
        return $$$ERROR($$$GeneralError,"the basket text is blank or longer than "_##class(BasketRisk.Lot.Stock).#MAXIDLENGTH_" characters")
    }
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT TOP 1 b.productId, p.name FROM SC_Data.BOM b LEFT OUTER JOIN SC_Data.Product p ON p.uid = b.productId WHERE b.productId = ?")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(text)
    set found=rs.%Next()
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"basket SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if 'found {
        set kind="notFound"
        return $$$ERROR($$$GeneralError,"the basket has no bill of materials")
    }
    set basket=rs.%Get("productId"),name=rs.%Get("name")
    quit $$$OK
}

/// The answer for one basket at today (yyyy-mm-dd), with an expiry window of windowDays days (1 to
/// 999), the humidity issues of uidPrefix and the humidity board boardComplete and boardHour. None of
/// them has a default: the caller names the date, the window, the issues it reads and the board.
///
/// result = {basket, name, today, expiryWindowDays, humidityBoard, packable, packableIncludingHeld,
/// limitingComponents, summary, components, heldLots}. humidityBoard is {complete, lastHour} (D-38,
/// D-39): the board changes no count, only the summary (D-40).
///
/// components are sorted by item id, each {item, name, quantityPerBasket, goodStock, heldStock,
/// maxBaskets, usedLots, excludedLots}. goodStock sums the good lots, heldStock the lots held only by
/// humidity, and maxBaskets is goodStock integer-divided by quantityPerBasket. usedLots are the good
/// lots taken in FEFO order for packable baskets, the last one partly, each {uid, quantityTaken,
/// expirationDate, zone}; empty when packable is 0 (D-11, D-36). excludedLots are every other lot with
/// stock in FEFO order, each {uid, quantity, expirationDate, daysToExpiry, zone, reason, zoneIssue}
/// with one reason (expired, then expiringSoon, then humidityIssue) and zoneIssue {zone, level} only
/// for humidityIssue (D-13).
///
/// packable is the smallest maxBaskets and limitingComponents are all items that have it (D-12).
/// packableIncludingHeld is the same count with heldStock added to goodStock, and heldLots lists those
/// lots in component then FEFO order, each {uid, item, quantity, expirationDate, zone, level} (D-15).
/// Expired and expiring lots never count in either number. summary is the sentence of Summary (D-16,
/// D-40).
///
/// boardSource is the config name of the humidity Service whose board is read again after the holds
/// (Stock.HoldsAndBoard, D-43 (7)): humidityBoard is then complete only when both reads agree, and the
/// summary follows that combined board. "" keeps the board given (tests, check_lots.sh).
///
/// On an error result is "" and kind says what happened: "notFound" (no basket with a bill of
/// materials), "linkIncomplete" (a soft lot with stock has no zone link, D-10) or "" for anything else
/// (invalid context, a board Stock.ValidBoard refuses (D-41 (8)), a failed read or a bill of materials
/// row that cannot be counted).
ClassMethod Packable(basketText As %String, today As %String, windowDays As %Integer, uidPrefix As %String, boardComplete As %Boolean, boardHour As %String, Output result As %DynamicObject, Output kind As %String, boardSource As %String = "") As %Status
{
    set (result,kind)=""
    if '##class(BasketRisk.Humidity.Weather).ValidToday($get(today)) quit $$$ERROR($$$GeneralError,"today is not a real date (yyyy-mm-dd): "_$get(today))
    if '##class(BasketRisk.Lot.Stock).ValidWindow($get(windowDays)) quit $$$ERROR($$$GeneralError,"the expiry window must be 1 to 999 days: "_$get(windowDays))
    if '##class(BasketRisk.Lot.Stock).ValidBoard($get(boardComplete),$get(boardHour)) quit $$$ERROR($$$GeneralError,"the humidity board is not valid: complete="_$get(boardComplete)_" lastHour="_$get(boardHour))
    set sc=..ResolveBasket($get(basketText),.basket,.name,.kind)
    if $$$ISERR(sc) quit sc
    set sc=##class(BasketRisk.Humidity.Exposure).CheckLinks(.unlinked)
    if $$$ISERR(sc) {
        // only a counted missing link is linkIncomplete: a failed read of the check stays internal
        if unlinked>0 set kind="linkIncomplete"
        return sc
    }
    set sc=##class(BasketRisk.Lot.Stock).HoldsAndBoard($get(uidPrefix),boardSource,.boardComplete,.boardHour,.holds)
    if $$$ISERR(sc) quit sc
    set sc=..Components(basket,today,windowDays,.holds,.components,.good)
    if $$$ISERR(sc) quit sc

    set (packable,including)=""
    set iterator=components.%GetIterator()
    while iterator.%GetNext(.i,.component) {
        set withHeld=(component.goodStock+component.heldStock)\component.quantityPerBasket
        if (packable="")||(component.maxBaskets<packable) set packable=component.maxBaskets
        if (including="")||(withHeld<including) set including=withHeld
    }

    set limiting=[],heldLots=[],zones=[]
    set iterator=components.%GetIterator()
    while iterator.%GetNext(.i,.component) {
        if component.maxBaskets=packable do limiting.%Push(component.item)
        do ..Take(good(i),packable*component.quantityPerBasket,component.usedLots)
        set excluded=component.excludedLots.%GetIterator()
        while excluded.%GetNext(.j,.lot) {
            continue:lot.reason'="humidityIssue"
            do heldLots.%Push(..Held(component.item,lot))
            if '$data(seen(lot.zone)) {
                set seen(lot.zone)=""
                do zones.%Push(lot.zone)
            }
        }
    }

    set body={}
    do body.%Set("basket",basket,"string")
    do body.%Set("name",name,$select(name="":"null",1:"string"))
    do body.%Set("today",today,"string")
    do body.%Set("expiryWindowDays",+windowDays,"number")
    do body.%Set("humidityBoard",##class(BasketRisk.Lot.Stock).BoardObject(boardComplete,boardHour))
    do body.%Set("packable",packable,"number")
    do body.%Set("packableIncludingHeld",including,"number")
    do body.%Set("limitingComponents",limiting)
    do body.%Set("summary",..Summary(basket,packable,limiting,including,zones,boardComplete),"string")
    do body.%Set("components",components)
    do body.%Set("heldLots",heldLots)
    set result=body
    quit $$$OK
}

/// The sentence of D-16: "<basket>: <packable> packable today, limited by <limiting>", and, only when
/// including is above packable, "; <including> if lots held in <zones> are cleared". limiting is
/// joined by ", " and zones by "/", both in the order given: Packable passes the held zones in order
/// of first appearance in heldLots. When complete is 0 the sentence ends, after one space, with the
/// author's warning that the humidity board is incomplete (D-40, D-41 (5)).
ClassMethod Summary(basket As %String, packable As %Integer, limiting As %DynamicArray, including As %Integer, zones As %DynamicArray, complete As %Boolean) As %String
{
    set text=basket_": "_packable_" packable today, limited by "_..Join(limiting,", ")
    if including>packable set text=text_"; "_including_" if lots held in "_..Join(zones,"/")_" are cleared"
    if 'complete set text=text_" (humidity board incomplete: check again before shipping)"
    quit text
}

/// Prints the answer on one line for the shell checks: "@@LOT-PACKABLE ok <JSON>", or
/// "@@LOT-PACKABLE <kind> <error text>" with kind "internal" when Packable gave none. Read only.
ClassMethod Print(basketText As %String, today As %String, windowDays As %Integer, uidPrefix As %String, boardComplete As %Boolean, boardHour As %String) As %Status
{
    set sc=..Packable(basketText,today,windowDays,uidPrefix,boardComplete,boardHour,.result,.kind)
    if $$$ISOK(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@LOT-PACKABLE ok "_result.%ToJSON())
    } else {
        do ##class(BasketRisk.Setup.Production).Out("@@LOT-PACKABLE "_$select(kind="":"internal",1:kind)_" "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
    }
    quit sc
}

/// One component object per bill of materials row of basket (a stored id), sorted by item id, with
/// goodStock, heldStock, maxBaskets, excludedLots and an empty usedLots; good(position) is the array
/// of its good lots in FEFO order. A component without a lot with stock has goodStock 0. A failed
/// read, a quantity that is not a positive whole number or an item listed twice is an error: neither
/// is summed or picked. components is then "".
ClassMethod Components(basket As %String, today As %String, windowDays As %Integer, ByRef holds, Output components As %DynamicArray, Output good) As %Status [ Private ]
{
    set components=""
    kill good
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT b.itemId, b.quantity, p.uid AS productUid, p.name FROM SC_Data.BOM b LEFT OUTER JOIN SC_Data.Product p ON p.uid = b.itemId WHERE b.productId = ? ORDER BY b.itemId")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(basket)
    set found=[]
    while rs.%Next() {
        set item=rs.%Get("itemId"),per=rs.%Get("quantity"),name=rs.%Get("name")
        // the id of the product record is the stored id the soft list is compared with
        if rs.%Get("productUid")'="" set item=rs.%Get("productUid")
        if item="" return $$$ERROR($$$GeneralError,"a bill of materials row of "_basket_" has no item")
        if '((per?1.N)&&(per>0)) return $$$ERROR($$$GeneralError,"the quantity of "_item_" in "_basket_" is not a positive whole number: "_per)
        set key=$zconvert($zstrip(item,">W"),"U")
        if $data(listed(key)) return $$$ERROR($$$GeneralError,item_" is listed twice in the bill of materials of "_basket)
        set listed(key)=""
        set sc=##class(BasketRisk.Lot.Stock).ItemLots(item,today,windowDays,.holds,.lots)
        if $$$ISERR(sc) return sc

        set goodLots=[],excluded=[],goodStock=0,heldStock=0
        set iterator=lots.%GetIterator()
        while iterator.%GetNext(.i,.lot) {
            if lot.reason="" {
                set goodStock=goodStock+lot.quantity
                do goodLots.%Push(lot)
            } else {
                if lot.reason="humidityIssue" set heldStock=heldStock+lot.quantity
                do excluded.%Push(..Excluded(lot))
            }
        }

        set component={}
        do component.%Set("item",item,"string")
        do component.%Set("name",name,$select(name="":"null",1:"string"))
        do component.%Set("quantityPerBasket",+per,"number")
        do component.%Set("goodStock",goodStock,"number")
        do component.%Set("heldStock",heldStock,"number")
        do component.%Set("maxBaskets",goodStock\per,"number")
        do component.%Set("usedLots",[])
        do component.%Set("excludedLots",excluded)
        set good(found.%Size())=goodLots
        do found.%Push(component)
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"BOM SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if found.%Size()=0 quit $$$ERROR($$$GeneralError,"no bill of materials row read for "_basket)
    set components=found
    quit $$$OK
}

/// Adds to used the lots taken from goodLots, in their FEFO order, until needed units are reached,
/// the last lot partly (D-11, D-36). Nothing is added when needed is 0.
ClassMethod Take(goodLots As %DynamicArray, needed As %Numeric, used As %DynamicArray) [ Private ]
{
    set iterator=goodLots.%GetIterator()
    while (needed>0)&&iterator.%GetNext(.i,.lot) {
        set taken=$select(lot.quantity<needed:lot.quantity,1:needed)
        set out={}
        do out.%Set("uid",lot.uid,"string")
        do out.%Set("quantityTaken",taken,"number")
        do out.%Set("expirationDate",lot.expirationDate,"string")
        do out.%Set("zone",lot.zone,$select(lot.zone="":"null",1:"string"))
        do used.%Push(out)
        set needed=needed-taken
    }
}

/// One excluded lot of the answer from one element of Stock.ItemLots. An expired or expiring lot in a
/// holding zone carries no zoneIssue: its reason is the date.
ClassMethod Excluded(lot As %DynamicObject) As %DynamicObject [ Private ]
{
    set out={}
    do out.%Set("uid",lot.uid,"string")
    do out.%Set("quantity",lot.quantity,"number")
    do out.%Set("expirationDate",lot.expirationDate,"string")
    do out.%Set("daysToExpiry",lot.daysToExpiry,"number")
    do out.%Set("zone",lot.zone,$select(lot.zone="":"null",1:"string"))
    do out.%Set("reason",lot.reason,"string")
    if lot.reason="humidityIssue" {
        set issue={}
        do issue.%Set("zone",lot.zone,"string")
        do issue.%Set("level",lot.level,"string")
        do out.%Set("zoneIssue",issue)
    } else {
        do out.%Set("zoneIssue","","null")
    }
    quit out
}

/// One held lot of the answer from the excluded lot of a component.
ClassMethod Held(item As %String, lot As %DynamicObject) As %DynamicObject [ Private ]
{
    set out={}
    do out.%Set("uid",lot.uid,"string")
    do out.%Set("item",item,"string")
    do out.%Set("quantity",lot.quantity,"number")
    do out.%Set("expirationDate",lot.expirationDate,"string")
    do out.%Set("zone",lot.zone,"string")
    do out.%Set("level",lot.zoneIssue.level,"string")
    quit out
}

/// The texts of an array joined by separator, in array order.
ClassMethod Join(values As %DynamicArray, separator As %String) As %String [ Private ]
{
    set text=""
    set iterator=values.%GetIterator()
    while iterator.%GetNext(.i,.value) {
        set text=text_$select(i=0:"",1:separator)_value
    }
    quit text
}

}
