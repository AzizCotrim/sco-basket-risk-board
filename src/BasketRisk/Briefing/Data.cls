/// The body of GET /basketrisk/data (contract 1, D-29, D-35): the briefing blocks as one JSON object, built
/// by the service classes so the REST layer holds no rule. Each block is built inside its own try: a
/// failure logs the status with the Record shape of the Lot API and writes only {state "unavailable",
/// fix}, a fixed fix line and never internal text; a block whose source table has no rows is {state
/// "noData"}. A block that is not "ok" holds only state and fix, never a figure (D-38): a failure is never
/// shown as zero, None or good.
///
/// Keys appear in the order of the contract: contract, meta, board, thisWeek, cards, views, baskets,
/// suppliers. A key that no plan has built yet is left out.
Class BasketRisk.Briefing.Data Extends %RegisteredObject
{

/// The fixed fix lines (UI-SPEC "Fix lines"), sent as they are.
Parameter FIXKPI = "Run scripts/setup_briefing.sh to create the supplier KPI and build the cube, then press Refresh briefing.";

Parameter FIXLINK = "A soft lot with stock has no zone link. Run scripts/setup_zones.sh, then press Refresh briefing.";

Parameter FIXPRODUCTION = "Check the production with do ##class(BasketRisk.Setup.Production).Status() in the SC namespace, then press Refresh briefing.";

Parameter FIXOTHER = "Run scripts/check_briefing.sh to find the failing query, then press Refresh briefing.";

/// The context of one request, read from the running production. ctx is {today, expiryWindowDays,
/// orderWindowDays, uidPrefix, boardComplete, boardHour, boardSource, kpiName, settingsError}.
/// settingsError is "" when the settings were read, else the internal text of the failure (logged here,
/// never sent). It never fails: a settings failure is in settingsError and the blocks that need today
/// answer unavailable (cards.onTime does not need today, D-06).
ClassMethod LiveContext(Output ctx As %DynamicObject) As %Status
{
    set (today,windowDays,orderDays,uidPrefix,boardComplete,boardHour,error)=""
    try {
        set sc=##class(BasketRisk.Lot.Stock).Context(.today,.windowDays,.uidPrefix,.boardComplete,.boardHour)
        if $$$ISOK(sc) set sc=..OrderWindowDays(.orderDays)
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISERR(sc) {
        do ..Record(sc)
        set error=$system.Status.GetErrorText(sc)
        if error="" set error="settings could not be read"
    }
    set ctx={}
    do ctx.%Set("today",today,"string")
    do ctx.%Set("expiryWindowDays",+windowDays,"number")
    do ctx.%Set("orderWindowDays",+orderDays,"number")
    do ctx.%Set("uidPrefix",uidPrefix,"string")
    do ctx.%Set("boardComplete",+boardComplete,"boolean")
    do ctx.%Set("boardHour",boardHour,"string")
    do ctx.%Set("boardSource",##class(BasketRisk.Lot.Stock).#SERVICE,"string")
    do ctx.%Set("kpiName",##class(BasketRisk.Setup.Briefing).#KPINAME,"string")
    do ctx.%Set("settingsError",error,"string")
    quit $$$OK
}

/// The OrderWindowDays setting of the issue Operation, read as the Lot API reads its settings: the
/// effective value of the running production, class default included. A missing item or setting or a
/// value that is not 1 to 999 is an error, never a fallback.
ClassMethod OrderWindowDays(Output days As %Integer) As %Status
{
    set days=""
    set prod=##class(Ens.Config.Production).%OpenId(##class(BasketRisk.Setup.Production).#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"Production "_##class(BasketRisk.Setup.Production).#PRODUCTION_" not found")
    set item=prod.FindItemByConfigName("BasketRisk.Issue.Operation")
    if '$isobject(item) quit $$$ERROR($$$GeneralError,"production item BasketRisk.Issue.Operation not found")
    if 'item.GetModifiedSetting("OrderWindowDays",.value) quit $$$ERROR($$$GeneralError,"setting OrderWindowDays of BasketRisk.Issue.Operation not found")
    if '##class(BasketRisk.Lot.Stock).ValidWindow($get(value)) quit $$$ERROR($$$GeneralError,"the OrderWindowDays setting must be 1 to 999 days: "_$get(value))
    set days=+value
    quit $$$OK
}

/// The whole body for a context. Every block is built on its own: a block that fails is unavailable and
/// the others stay. The status is an error only for a failure of Build itself.
ClassMethod Build(ctx As %DynamicObject, Output body As %DynamicObject) As %Status
{
    set body=""
    set sc=$$$OK
    try {
        set body={}
        do body.%Set("contract",1,"number")
        do body.%Set("meta",..MetaBlock(ctx))
        set cards={}
        do cards.%Set("late",..LateCard(ctx))
        do body.%Set("cards",cards)
    } catch ex {
        set sc=ex.AsStatus()
        do ..Record(sc)
        set body=""
    }
    quit sc
}

/// Prints the body for the live context as one line "@@BRIEFING-DATA <body JSON>", or
/// "@@BRIEFING-DATA-ERROR <text>". For the shell checks. Read only.
ClassMethod PrintLive() As %Status
{
    do ..LiveContext(.ctx)
    set sc=..Build(ctx,.body)
    if $$$ISERR(sc) {
        write "@@BRIEFING-DATA-ERROR ",$system.Status.GetErrorText(sc),!
        quit sc
    }
    write "@@BRIEFING-DATA "
    do body.%ToJSON()
    write !
    quit $$$OK
}

/// The meta block: the business today and the windows. A settings failure makes it unavailable with the
/// PRODUCTION fix line.
ClassMethod MetaBlock(ctx As %DynamicObject) As %DynamicObject
{
    set block=""
    try {
        if ctx.settingsError'="" {
            set block=..Blocked("unavailable","PRODUCTION")
        } else {
            set horolog=$zdateh(ctx.today,3)
            set block=..Blocked("ok")
            do block.%Set("today",ctx.today,"string")
            do block.%Set("todayText",##class(BasketRisk.Briefing.Format).TodayText(ctx.today),"string")
            do block.%Set("expiryWindowDays",ctx.expiryWindowDays,"number")
            do block.%Set("orderWindowDays",ctx.orderWindowDays,"number")
            do block.%Set("orderWindowEnd",$zdate(horolog+ctx.orderWindowDays,3),"string")
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        set block=..Blocked("unavailable","OTHER")
    }
    quit block
}

/// The Late supplier POs card (D-01 to D-04): overdue and promised late POs with their units, and the POs
/// in both. noData without any supply shipment. It needs today, so a settings failure makes it
/// unavailable with PRODUCTION; any other failure, an untrusted row included, is unavailable with OTHER.
ClassMethod LateCard(ctx As %DynamicObject) As %DynamicObject
{
    set block=""
    try {
        if ctx.settingsError'="" {
            set block=..Blocked("unavailable","PRODUCTION")
        } else {
            $$$ThrowOnError(##class(BasketRisk.Briefing.Supply).ShipmentCount(.shipments))
            if shipments=0 {
                set block=..Blocked("noData")
            } else {
                $$$ThrowOnError(##class(BasketRisk.Briefing.Supply).Late(ctx.today,.late))
                set block=..Blocked("ok")
                do block.%Set("overduePos",late.overduePos,"number")
                do block.%Set("overdueUnits",late.overdueUnits,"number")
                do block.%Set("promisedLatePos",late.promisedLatePos,"number")
                do block.%Set("promisedLateUnits",late.promisedLateUnits,"number")
                do block.%Set("bothPos",late.bothPos,"number")
            }
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        set block=..Blocked("unavailable","OTHER")
    }
    quit block
}

/// A block that holds only its state and its fix line. state is "ok", "unavailable" or "noData". fixKind
/// is "KPI", "LINK", "PRODUCTION" or anything else for the generic line, and is used only for
/// "unavailable"; the other states carry fix null. An "ok" block is the start of a full block.
ClassMethod Blocked(state As %String, fixKind As %String = "") As %DynamicObject
{
    set block={}
    do block.%Set("state",state,"string")
    if state="unavailable" {
        do block.%Set("fix",..Fix(fixKind),"string")
    } else {
        do block.%Set("fix","","null")
    }
    quit block
}

/// The fixed fix line of a failure kind.
ClassMethod Fix(kind As %String) As %String
{
    quit $case(kind,"KPI":..#FIXKPI,"LINK":..#FIXLINK,"PRODUCTION":..#FIXPRODUCTION,:..#FIXOTHER)
}

/// Writes the internal error text to the application error log, the only place it goes. A failure to
/// log never stops the reply.
ClassMethod Record(sc As %Status) [ Private ]
{
    try {
        do ##class(%Exception.StatusException).CreateFromStatus(sc).Log()
    } catch ex {
    }
}

}
