/// GET /lots/next?item= as a service: the in-stock lot of an item that expires next, skipping expired
/// lots and lots expiring inside the window (D-01, D-03, D-17). A lot held by an open humidity issue
/// is not skipped: it is returned and flagged with zoneIssue (D-08, D-09). The rules shared with
/// packable are in BasketRisk.Lot.Stock; the REST layer holds none.
Class BasketRisk.Lot.Next Extends %RegisteredObject
{

/// The answer for one item at today (yyyy-mm-dd), with an expiry window of windowDays days (1 to 999),
/// the humidity issues of uidPrefix and the humidity board boardComplete and boardHour. None of them
/// has a default: the caller names the date, the window, the issues it reads and the board.
///
/// result = {item, name, today, expiryWindowDays, humidityBoard, lot, reason, skipped}. humidityBoard
/// is {complete, lastHour} (D-38, D-39): the board never changes which lot is chosen or flagged. lot = {uid, item, name,
/// quantity, expirationDate, daysToExpiry, zone, zoneIssue}; zoneIssue is {zone, level} for a soft lot
/// in a holding zone, else null. reason is null when there is a lot; without one it is "noGoodLot" when
/// the item has lots with stock, all expired or expiring, and "noStock" when it has none (D-18).
/// skipped lists the lots with stock that are expired or expiringSoon, in FEFO order, each {uid,
/// quantity, expirationDate, daysToExpiry, zone, reason}.
///
/// boardSource is the config name of the humidity Service whose board is read again after the holds
/// (Stock.HoldsAndBoard, D-43 (7)): humidityBoard is then complete only when both reads agree. ""
/// keeps the board given (tests, check_lots.sh).
///
/// On an error result is "" and kind says what happened: "badRequest" (blank item), "notFound" (no
/// known item), "linkIncomplete" (a soft lot with stock has no zone link, D-10) or "" for anything
/// else (invalid context, a board Stock.ValidBoard refuses (D-41 (8)) or a failed read).
ClassMethod Next(itemText As %String, today As %String, windowDays As %Integer, uidPrefix As %String, boardComplete As %Boolean, boardHour As %String, Output result As %DynamicObject, Output kind As %String, boardSource As %String = "") As %Status
{
    set (result,kind)=""
    if '##class(BasketRisk.Humidity.Weather).ValidToday($get(today)) quit $$$ERROR($$$GeneralError,"today is not a real date (yyyy-mm-dd): "_$get(today))
    if '##class(BasketRisk.Lot.Stock).ValidWindow($get(windowDays)) quit $$$ERROR($$$GeneralError,"the expiry window must be 1 to 999 days: "_$get(windowDays))
    if '##class(BasketRisk.Lot.Stock).ValidBoard($get(boardComplete),$get(boardHour)) quit $$$ERROR($$$GeneralError,"the humidity board is not valid: complete="_$get(boardComplete)_" lastHour="_$get(boardHour))
    set sc=##class(BasketRisk.Lot.Stock).ResolveItem($get(itemText),.item,.name,.kind)
    if $$$ISERR(sc) quit sc
    set sc=##class(BasketRisk.Humidity.Exposure).CheckLinks(.unlinked)
    if $$$ISERR(sc) {
        // only a counted missing link is linkIncomplete: a failed read of the check stays internal
        if unlinked>0 set kind="linkIncomplete"
        return sc
    }
    set sc=##class(BasketRisk.Lot.Stock).HoldsAndBoard($get(uidPrefix),boardSource,.boardComplete,.boardHour,.holds)
    if $$$ISERR(sc) quit sc
    set sc=##class(BasketRisk.Lot.Stock).ItemLots(item,today,windowDays,.holds,.lots)
    if $$$ISERR(sc) quit sc

    set chosen="",skipped=[]
    set iterator=lots.%GetIterator()
    while iterator.%GetNext(.i,.lot) {
        if (lot.reason="expired")||(lot.reason="expiringSoon") {
            do skipped.%Push(..Skipped(lot))
        } elseif '$isobject(chosen) {
            set chosen=..Chosen(item,name,lot)
        }
    }

    set body={}
    do body.%Set("item",item,"string")
    do body.%Set("name",name,$select(name="":"null",1:"string"))
    do body.%Set("today",today,"string")
    do body.%Set("expiryWindowDays",+windowDays,"number")
    do body.%Set("humidityBoard",##class(BasketRisk.Lot.Stock).BoardObject(boardComplete,boardHour))
    if $isobject(chosen) {
        do body.%Set("lot",chosen)
        do body.%Set("reason","","null")
    } else {
        do body.%Set("lot","","null")
        do body.%Set("reason",$select(lots.%Size()>0:"noGoodLot",1:"noStock"),"string")
    }
    do body.%Set("skipped",skipped)
    set result=body
    quit $$$OK
}

/// The lot of the answer from one element of Stock.ItemLots.
ClassMethod Chosen(item As %String, name As %String, lot As %DynamicObject) As %DynamicObject [ Private ]
{
    set out={}
    do out.%Set("uid",lot.uid,"string")
    do out.%Set("item",item,"string")
    do out.%Set("name",name,$select(name="":"null",1:"string"))
    do out.%Set("quantity",lot.quantity,"number")
    do out.%Set("expirationDate",lot.expirationDate,"string")
    do out.%Set("daysToExpiry",lot.daysToExpiry,"number")
    do out.%Set("zone",lot.zone,$select(lot.zone="":"null",1:"string"))
    if lot.%IsDefined("level") {
        set issue={}
        do issue.%Set("zone",lot.zone,"string")
        do issue.%Set("level",lot.level,"string")
        do out.%Set("zoneIssue",issue)
    } else {
        do out.%Set("zoneIssue","","null")
    }
    quit out
}

/// One skipped lot of the answer from one element of Stock.ItemLots.
ClassMethod Skipped(lot As %DynamicObject) As %DynamicObject [ Private ]
{
    set out={}
    do out.%Set("uid",lot.uid,"string")
    do out.%Set("quantity",lot.quantity,"number")
    do out.%Set("expirationDate",lot.expirationDate,"string")
    do out.%Set("daysToExpiry",lot.daysToExpiry,"number")
    do out.%Set("zone",lot.zone,$select(lot.zone="":"null",1:"string"))
    do out.%Set("reason",lot.reason,"string")
    quit out
}

/// Prints the answer on one line for the shell checks: "@@LOT-NEXT ok <JSON>", or
/// "@@LOT-NEXT <kind> <error text>" with kind "internal" when Next gave none. Read only.
ClassMethod Print(itemText As %String, today As %String, windowDays As %Integer, uidPrefix As %String, boardComplete As %Boolean, boardHour As %String) As %Status
{
    set sc=..Next(itemText,today,windowDays,uidPrefix,boardComplete,boardHour,.result,.kind)
    if $$$ISOK(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@LOT-NEXT ok "_result.%ToJSON())
    } else {
        do ##class(BasketRisk.Setup.Production).Out("@@LOT-NEXT "_$select(kind="":"internal",1:kind)_" "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
    }
    quit sc
}

}
