/// The lot rules of Phase 4 shared by both lot endpoints (next and packable): what "today" and the
/// expiry window are (D-04, D-05), the expiry classes (D-01), which lots count and in which order
/// (D-02, D-03), which ids are known (D-19, D-37), which zones hold their soft lots because their
/// humidity issue is not closed (D-06, D-07, D-09, D-35) and what the humidity board state says about
/// those holds (D-38, D-39). The REST layer holds no rule (LOT-04).
///
/// Every query is bound, never concatenated. Every method only reads (D-22). A failed read is always an
/// error, never "good stock" and never "no hold".
Class BasketRisk.Lot.Stock Extends %RegisteredObject
{

/// An id text longer than this is unknown and never reaches a query: a value of a few thousand
/// characters makes the index lookup fail.
Parameter MAXIDLENGTH = 128;

/// Config name of the humidity Service: it holds the Today setting and writes the board state.
Parameter SERVICE = "BasketRisk.Humidity.Service";

/// The context of a request on the running production: today is the Today setting of the humidity
/// Service (D-04), windowDays the ExpiryWindowDays setting of the issue Operation (D-05), uidPrefix
/// the prefix of the real humidity issues (D-07) and boardComplete and boardHour the saved humidity
/// board of that Service (D-38, D-39): boardHour is "" when nothing was ever evaluated. The effective
/// settings are read, class defaults included. A missing production, item or setting, a Today that is
/// not a real date, a window that is not 1 to 999 or a board that cannot be read is an error, never a
/// fallback; the outputs are then "".
ClassMethod Context(Output today As %String, Output windowDays As %Integer, Output uidPrefix As %String, Output boardComplete As %Boolean, Output boardHour As %String) As %Status
{
    set (today,windowDays,uidPrefix,boardComplete,boardHour)=""
    set sc=..Base(.day,.window,.prefix)
    if $$$ISERR(sc) quit sc
    set sc=##class(BasketRisk.Humidity.BoardState).Read(..#SERVICE,.complete,.hour)
    if $$$ISERR(sc) quit sc
    set today=day,windowDays=window,uidPrefix=prefix
    set boardComplete=complete,boardHour=hour
    quit $$$OK
}

/// The production settings without the humidity board, for the Monday briefing, which reads the board on
/// its own so that an unreadable board does not hide the dates (D-39): today is the Today setting of the
/// humidity Service, expiryWindowDays the ExpiryWindowDays and orderWindowDays the OrderWindowDays
/// setting of the issue Operation, uidPrefix the prefix of the real humidity issues. The same checks as
/// Context, and the order window must be 1 to 999 days too. An error leaves every output "".
ClassMethod Settings(Output today As %String, Output expiryWindowDays As %Integer, Output orderWindowDays As %Integer, Output uidPrefix As %String) As %Status
{
    set (today,expiryWindowDays,orderWindowDays,uidPrefix)=""
    set sc=..Base(.day,.window,.prefix,.prod)
    if $$$ISERR(sc) quit sc
    set sc=..Setting(prod,"BasketRisk.Issue.Operation","OrderWindowDays",.order)
    if $$$ISERR(sc) quit sc
    if '..ValidWindow(order) quit $$$ERROR($$$GeneralError,"the OrderWindowDays setting must be 1 to 999 days: "_order)
    set today=day,expiryWindowDays=window,orderWindowDays=+order,uidPrefix=prefix
    quit $$$OK
}

/// What Context and Settings share: today, the expiry window and the uid prefix of the running
/// production, and the open production prod. The outputs are "" on an error.
ClassMethod Base(Output day As %String, Output window As %Integer, Output prefix As %String, Output prod As Ens.Config.Production) As %Status [ Private ]
{
    set (day,window,prefix)=""
    set prod=##class(Ens.Config.Production).%OpenId(##class(BasketRisk.Setup.Production).#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"Production "_##class(BasketRisk.Setup.Production).#PRODUCTION_" not found")
    set sc=..Setting(prod,..#SERVICE,"Today",.found)
    if $$$ISERR(sc) quit sc
    if '##class(BasketRisk.Humidity.Weather).ValidToday(found) quit $$$ERROR($$$GeneralError,"the Today setting is not a real date (yyyy-mm-dd): "_found)
    set sc=..Setting(prod,"BasketRisk.Issue.Operation","ExpiryWindowDays",.have)
    if $$$ISERR(sc) quit sc
    if '..ValidWindow(have) quit $$$ERROR($$$GeneralError,"the ExpiryWindowDays setting must be 1 to 999 days: "_have)
    set day=found,window=+have,prefix=##class(BasketRisk.Issue.Operation).#UIDPREFIX
    quit $$$OK
}

/// The effective value of one setting of one production item.
ClassMethod Setting(prod As Ens.Config.Production, itemName As %String, name As %String, Output value As %String) As %Status [ Private ]
{
    set value=""
    set item=prod.FindItemByConfigName(itemName)
    if '$isobject(item) quit $$$ERROR($$$GeneralError,"production item "_itemName_" not found")
    if 'item.GetModifiedSetting(name,.have) quit $$$ERROR($$$GeneralError,"setting "_name_" of "_itemName_" not found")
    set value=$get(have)
    quit $$$OK
}

/// 1 when windowDays is a whole number of days from 1 to 999.
ClassMethod ValidWindow(windowDays As %String) As %Boolean
{
    quit ($get(windowDays)?1.3N)&&(+$get(windowDays)>0)
}

/// 1 when the two values are a humidity board the answers may show (D-41 (8)): complete is 0 or 1,
/// hour is "" or a real hour (yyyy-mm-ddThh:00), and a complete board has an hour.
ClassMethod ValidBoard(complete As %String, hour As %String) As %Boolean
{
    set complete=$get(complete),hour=$get(hour)
    if (complete'="0")&&(complete'="1") quit 0
    if hour="" quit (complete="0")
    quit ##class(BasketRisk.Humidity.Weather).ValidHour(hour)
}

/// The humidityBoard value of both lot answers (D-39): {complete, lastHour}, lastHour null when hour
/// is "". The caller checks the values with ValidBoard first.
ClassMethod BoardObject(complete As %Boolean, hour As %String) As %DynamicObject
{
    set board={}
    do board.%Set("complete",+complete,"boolean")
    do board.%Set("lastHour",hour,$select(hour="":"null",1:"string"))
    quit board
}

/// The expiry class of a lot at today (yyyy-mm-dd) by its expirationDate alone (D-01). days is the
/// date part of expires minus today, in days. "expired" when the lot expires before today at 00:00,
/// "expiringSoon" when it expires before today plus windowDays at 00:00, else "" (good): a lot
/// expiring on day windowDays is good.
ClassMethod Reason(expires As %String, today As %String, windowDays As %Integer, Output days As %Integer) As %String
{
    set days=$zdateh($extract(expires,1,10),3)-$zdateh(today,3)
    quit $select(days<0:"expired",days<windowDays:"expiringSoon",1:"")
}

/// 1 when item is on the soft list of BasketRisk.Humidity.Exposure (D-06). item is compared as given,
/// so callers pass the stored id.
ClassMethod Soft(item As %String) As %Boolean
{
    quit $listfind($listfromstring(##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS),item)>0
}

/// The stored id and name of a known item: a bill of materials component with a Product record (D-37).
/// text is matched as SQL equality does (case and trailing blanks ignored, leading blanks not), and
/// the caller uses only the stored id from here on. An error status carries kind: "badRequest" for a
/// blank text, "notFound" for a text that is no known item or is longer than MAXIDLENGTH, and "" when
/// the read failed.
ClassMethod ResolveItem(text As %String, Output item As %String, Output name As %String, Output kind As %String) As %Status
{
    set (item,name,kind)=""
    if $zstrip($get(text),"*WC")="" {
        set kind="badRequest"
        return $$$ERROR($$$GeneralError,"the item is missing or blank")
    }
    if $length(text)>..#MAXIDLENGTH {
        set kind="notFound"
        return $$$ERROR($$$GeneralError,"the item text is longer than "_..#MAXIDLENGTH_" characters")
    }
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT p.uid, p.name FROM SC_Data.Product p WHERE p.uid = ? AND EXISTS (SELECT 1 FROM SC_Data.BOM b WHERE b.itemId = p.uid)")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(text)
    set found=rs.%Next()
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"item SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if 'found {
        set kind="notFound"
        return $$$ERROR($$$GeneralError,"unknown item")
    }
    set item=rs.%Get("uid"),name=rs.%Get("name")
    quit $$$OK
}

/// holds(zone) = level for every zone of SC_Data.BasketRiskZone whose issue uidPrefix_zone exists in
/// SC_Data.Issue with any status other than closed, also an empty or a workflow status (D-07, D-35).
/// level is the level the issueData names, else the level of the author's severity mapping, else ""; a
/// missing level never removes a hold. uidPrefix has no default on purpose: the caller says which
/// issues it reads. An error for a prefix BasketRisk.Issue.Operation refuses or a failed read; holds is
/// then empty and says nothing.
ClassMethod Holds(uidPrefix As %String, Output holds) As %Status
{
    kill holds
    if '##class(BasketRisk.Issue.Operation).ValidPrefix($get(uidPrefix)) quit $$$ERROR($$$GeneralError,"invalid issue uid prefix: "_$get(uidPrefix))
    set zones=##class(%SQL.Statement).%New()
    set sc=zones.%Prepare("SELECT uid FROM SC_Data.BasketRiskZone WHERE uid IS NOT NULL ORDER BY uid")
    if $$$ISERR(sc) quit sc
    set issues=##class(%SQL.Statement).%New()
    set sc=issues.%Prepare("SELECT status, severity, issueData FROM SC_Data.Issue WHERE uid = ?")
    if $$$ISERR(sc) quit sc
    set zoneRows=zones.%Execute()
    while zoneRows.%Next() {
        set zone=zoneRows.%Get("uid")
        set rows=issues.%Execute(uidPrefix_zone)
        while rows.%Next() {
            if rows.%Get("status")'="closed" set found(zone)=..Level(rows.%Get("issueData"),rows.%Get("severity"))
        }
        if rows.%SQLCODE<0 return $$$ERROR($$$GeneralError,"issue SQLCODE "_rows.%SQLCODE_" "_rows.%Message)
    }
    if zoneRows.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"zone SQLCODE "_zoneRows.%SQLCODE_" "_zoneRows.%Message)
    merge holds=found
    quit $$$OK
}

/// The holds of uidPrefix as Holds gives them, then the humidity board read again and combined with
/// the one the caller read before (D-43 (7), review WR-03). boardSource is the config name of the
/// humidity Service whose board is read; "" keeps the board given. boardComplete stays 1 only when it
/// came in as 1, the second read is complete too and both reads have the same lastHour; boardHour
/// becomes the lastHour of the second read. The caller checks the first board with ValidBoard before.
///
/// The order is the point: the Service saves the board incomplete before it sends the sample that
/// deletes the issues (D-41 (4)), so a delete that Holds can see is followed by a second read that is
/// not the first one.
///
/// An error of Holds, a failed second read or a second board ValidBoard refuses (D-41 (8)) is
/// returned; holds is then empty and says nothing.
ClassMethod HoldsAndBoard(uidPrefix As %String, boardSource As %String, ByRef boardComplete As %Boolean, ByRef boardHour As %String, Output holds) As %Status
{
    kill holds
    set sc=..Holds(uidPrefix,.found)
    if $$$ISERR(sc) quit sc
    if $get(boardSource)'="" {
        set sc=##class(BasketRisk.Humidity.BoardState).Read(boardSource,.complete,.hour)
        if $$$ISERR(sc) return sc
        if '..ValidBoard(complete,hour) return $$$ERROR($$$GeneralError,"the humidity board read again is not valid: complete="_complete_" lastHour="_hour)
        set boardComplete=$select((+boardComplete=1)&&(+complete=1)&&(hour=boardHour):1,1:0)
        set boardHour=hour
    }
    merge holds=found
    quit $$$OK
}

/// The level of a humidity issue: the level its issueData (a stream or a string) names
/// (BasketRisk.Issue.Details.Level), else "critical" or "alert" for the Operation's severity of that
/// level, else "".
ClassMethod Level(data As %String, severity As %String) As %String [ Private ]
{
    set level=""
    try {
        if $isobject(data) {
            do data.Rewind()
            set data=data.Read(32000)
        }
        set level=##class(BasketRisk.Issue.Details).Level(data)
    } catch ex {
        set level=""
    }
    if level'="" quit level
    quit $case(severity,##class(BasketRisk.Issue.Operation).#CRITICALSEVERITY:"critical",##class(BasketRisk.Issue.Operation).#ALERTSEVERITY:"alert",:"")
}

/// The lots of one item (a stored id) that have stock, in FEFO order: expirationDate, then uid (D-02,
/// D-03). Each element is {uid, quantity, expirationDate, daysToExpiry, zone, reason} and, for a soft
/// lot in a zone of holds, level. zone is null when the lot has no zone link. reason is the first that
/// applies of "expired", "expiringSoon" and "humidityIssue" (a soft lot in a holding zone, D-06,
/// D-09), else "". An error for a failed read, a lot with more than one zone link row (review WR-02,
/// D-45), a lot without a readable expirationDate or a soft lot without a zone (D-10); lots is then "".
ClassMethod ItemLots(item As %String, today As %String, windowDays As %Integer, ByRef holds, Output lots As %DynamicArray) As %Status
{
    set lots=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT p.uid, p.quantity, p.expirationDate, z.zoneId FROM SC_Data.ProductInventory p LEFT OUTER JOIN SC_Data.BasketRiskLotZone z ON z.lotId = p.uid WHERE p.productId = ? AND p.quantity > ? ORDER BY p.expirationDate, p.uid")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(item,0)
    set soft=..Soft(item),found=[]
    while rs.%Next() {
        set uid=rs.%Get("uid"),expires=rs.%Get("expirationDate"),zone=rs.%Get("zoneId")
        if $data(seen(uid)) return $$$ERROR($$$GeneralError,"lot "_uid_" has more than one zone link: run scripts/setup_zones.sh")
        set seen(uid)=""
        if '##class(BasketRisk.Humidity.Weather).ValidToday($extract(expires,1,10)) return $$$ERROR($$$GeneralError,"lot "_uid_" has no readable expirationDate: "_expires)
        if soft&&(zone="") return $$$ERROR($$$GeneralError,"soft lot "_uid_" has no zone link: run scripts/setup_zones.sh")
        set reason=..Reason(expires,today,windowDays,.days)
        set held=0
        if soft set held=($data(holds(zone))>0)
        if held&&(reason="") set reason="humidityIssue"
        set lot={}
        do lot.%Set("uid",uid,"string")
        do lot.%Set("quantity",+rs.%Get("quantity"),"number")
        do lot.%Set("expirationDate",expires,"string")
        do lot.%Set("daysToExpiry",days,"number")
        do lot.%Set("zone",zone,$select(zone="":"null",1:"string"))
        do lot.%Set("reason",reason,"string")
        if held do lot.%Set("level",holds(zone),"string")
        do found.%Push(lot)
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"lot SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set lots=found
    quit $$$OK
}

/// Prints the context of the running production and the zones it holds, for the shell checks:
/// "@@LOT-CONTEXT today=<t> window=<w> prefix=<p>", then "@@LOT-BOARD complete=<0|1> lastHour=<hour>"
/// ("-" without an hour) and one "@@LOT-HOLD <zone> <level>" per holding zone ("-" for an unknown
/// level), or "@@LOT-CONTEXT-ERROR <text>". The board printed is the one the REST answers would show
/// with those holds: read before them and again after them (HoldsAndBoard, D-43 (7)). Read only.
ClassMethod PrintContext() As %Status
{
    set sc=..Context(.today,.windowDays,.uidPrefix,.boardComplete,.boardHour)
    if $$$ISOK(sc) set sc=..HoldsAndBoard(uidPrefix,..#SERVICE,.boardComplete,.boardHour,.holds)
    if $$$ISERR(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@LOT-CONTEXT-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
        return sc
    }
    do ##class(BasketRisk.Setup.Production).Out("@@LOT-CONTEXT today="_today_" window="_windowDays_" prefix="_uidPrefix)
    do ##class(BasketRisk.Setup.Production).Out("@@LOT-BOARD complete="_boardComplete_" lastHour="_##class(BasketRisk.Setup.Production).Dash(boardHour))
    set zone=""
    for {
        set zone=$order(holds(zone),1,level)
        quit:zone=""
        do ##class(BasketRisk.Setup.Production).Out("@@LOT-HOLD "_zone_" "_##class(BasketRisk.Setup.Production).Dash(level))
    }
    quit $$$OK
}

}
