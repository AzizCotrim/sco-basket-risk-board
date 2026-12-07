/// The body of GET /basketrisk/data (contract 1, D-29, D-35): the briefing blocks as one JSON object, built
/// by the service classes so the REST layer holds no rule. Each block is built inside its own try: a
/// failure logs the status with the Record shape of the Lot API and writes only {state "unavailable",
/// fix}, a fixed fix line and never internal text; a block whose source table has no rows is {state
/// "noData"}. A block that is not "ok" holds only state and fix, never a figure (D-38): a failure is never
/// shown as zero, None or good.
///
/// Keys appear in the order of the contract: contract, meta, board, thisWeek, cards, views, baskets,
/// suppliers. A key that no plan has built yet is left out. The on-time figures come from the SCO KPI
/// engine only (D-09): when it fails, the on-time card and every on-time and status cell are unavailable
/// and the overdue and promised late numbers stay.
Class BasketRisk.Briefing.Data Extends %RegisteredObject
{

/// The fixed fix lines (UI-SPEC "Fix lines"), sent as they are.
Parameter FIXKPI = "Run scripts/setup_briefing.sh to create the supplier KPI and build the cube, then press Refresh briefing.";

Parameter FIXLINK = "A soft lot with stock has no zone link. Run scripts/setup_zones.sh, then press Refresh briefing.";

Parameter FIXPRODUCTION = "Check the production with do ##class(BasketRisk.Setup.Production).Status() in the SC namespace, then press Refresh briefing.";

Parameter FIXOTHER = "Run scripts/check_briefing.sh to find the failing query, then press Refresh briefing.";

/// The context of one request, read from the running production. ctx is {today, expiryWindowDays,
/// orderWindowDays, uidPrefix, boardComplete, boardHour, boardSource, kpiName, settingsError, boardError}.
/// settingsError and boardError are "" when that part was read, else the internal text of the failure
/// (logged here, never sent). The settings (Stock.Settings) and the humidity board (BoardState.Read, then
/// Stock.ValidBoard) are read apart: a settings failure sets settingsError and the blocks that need today
/// answer unavailable (cards.onTime does not need today, D-06); a board failure sets boardError only, so
/// the dates and the stock figures stay (D-39). It never fails.
ClassMethod LiveContext(Output ctx As %DynamicObject) As %Status
{
    set (today,windowDays,orderDays,uidPrefix,boardComplete,boardHour,error,boardError)=""
    try {
        set sc=##class(BasketRisk.Lot.Stock).Settings(.today,.windowDays,.orderDays,.uidPrefix)
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISERR(sc) {
        do ..Record(sc)
        set error=$system.Status.GetErrorText(sc)
        if error="" set error="settings could not be read"
    }
    try {
        set sc=##class(BasketRisk.Humidity.BoardState).Read(##class(BasketRisk.Lot.Stock).#SERVICE,.boardComplete,.boardHour)
        if $$$ISOK(sc)&&'##class(BasketRisk.Lot.Stock).ValidBoard(boardComplete,boardHour) {
            set sc=$$$ERROR($$$GeneralError,"the humidity board is not valid: complete="_boardComplete_" lastHour="_boardHour)
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISERR(sc) {
        do ..Record(sc)
        set (boardComplete,boardHour)=""
        set boardError=$system.Status.GetErrorText(sc)
        if boardError="" set boardError="the humidity board could not be read"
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
    do ctx.%Set("boardError",boardError,"string")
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
        set facts=..OnTimeFacts(ctx)
        set packed=..PackableFacts(ctx,.holds)
        // board and thisWeek keep their place in the contract and are written later: board once the open
        // issues are read, thisWeek last, from the blocks below
        do body.%Set("board","","null")
        do body.%Set("thisWeek","","null")
        set cards={}
        do cards.%Set("onTime",..OnTimeCard(facts))
        do cards.%Set("late",..LateCard(ctx,.late))
        do cards.%Set("expiring",..ExpiringCard(ctx))
        set issues=..IssuesCard(ctx,packed,.holds)
        do cards.%Set("issues",..BoardAfterIssues(ctx,packed,issues))
        do body.%Set("cards",cards)
        set boardBlock=..BoardBlock(ctx,packed)
        do body.%Set("board",boardBlock)
        // the supplier names are read once, for the supplier table and for the board
        set namesStatus=..SupplierRows(.names)
        do ..BasketBlocks(ctx,packed,boardBlock.state,cards,facts,late,.names,namesStatus,.views,.baskets)
        do body.%Set("views",views)
        do body.%Set("baskets",baskets)
        do body.%Set("suppliers",..SuppliersBlock(ctx,facts,.names,namesStatus))
        // a failure leaves thisWeek null, which the page shows as unavailable; the other blocks stay
        set weekStatus=##class(BasketRisk.Briefing.Week).Build(body,.week)
        if $$$ISERR(weekStatus) {
            do ..Record(weekStatus)
        } else {
            do body.%Set("thisWeek",week)
        }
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
            set windowEnd=##class(BasketRisk.Humidity.Impact).WindowEnd(ctx.today,ctx.orderWindowDays)
            set block=..Blocked("ok")
            do block.%Set("today",ctx.today,"string")
            do block.%Set("todayText",##class(BasketRisk.Briefing.Format).TodayText(ctx.today),"string")
            do block.%Set("expiryWindowDays",ctx.expiryWindowDays,"number")
            do block.%Set("orderWindowDays",ctx.orderWindowDays,"number")
            do block.%Set("orderWindowEnd",$extract(windowEnd,1,10),"string")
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
/// late is the Supply.Classify result behind an ok card, for the board, else "".
ClassMethod LateCard(ctx As %DynamicObject, Output late As %DynamicObject) As %DynamicObject
{
    set (block,late)=""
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
        set late=""
    }
    quit block
}

/// The Expiring stock card (D-11, D-12): the share of units in stock that expire inside the window, the
/// expired units apart and the items behind it. It needs today and the window: a settings failure makes it
/// unavailable with PRODUCTION; a lot without a readable expirationDate or any other failure is unavailable
/// with OTHER, never a lower count. An inventory table with no rows at all is noData.
ClassMethod ExpiringCard(ctx As %DynamicObject) As %DynamicObject
{
    set block=""
    try {
        if ctx.settingsError'="" {
            set block=..Blocked("unavailable","PRODUCTION")
        } else {
            $$$ThrowOnError(##class(BasketRisk.Briefing.Expiry).Lots(.rows,.totalRows))
            $$$ThrowOnError(##class(BasketRisk.Briefing.Expiry).Card(rows,totalRows,ctx.today,ctx.expiryWindowDays,.block))
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        set block=..Blocked("unavailable","OTHER")
    }
    quit block
}

/// What the humidity board and the issues card share, read once per answer: {ran, kind, failed, answers,
/// board}. The 8 packable answers and the board they agree on come from Board.Packables, which runs only
/// with readable settings and a readable board (ran 0 otherwise, failed 0). failed is 1 when it ran and
/// failed (logged here, never sent), kind then "linkIncomplete", "board" or "". board is the board of
/// Combine; when Packables failed for another reason than the board it is the board of the first read,
/// and with nothing read it is "". holds(zone) = level is the last read of the holds.
ClassMethod PackableFacts(ctx As %DynamicObject, Output holds) As %DynamicObject
{
    kill holds
    set facts={"ran":0,"kind":"","failed":0,"answers":"","board":""}
    if (ctx.settingsError'="")||(ctx.boardError'="") quit facts
    try {
        set facts.ran=1
        set sc=##class(BasketRisk.Briefing.Board).Packables(ctx,.answers,.board,.found,.kind)
        if $$$ISERR(sc) {
            do ..Record(sc)
            set facts.failed=1,facts.kind=kind
            if kind'="board" set facts.board=##class(BasketRisk.Lot.Stock).BoardObject(ctx.boardComplete,ctx.boardHour)
        } else {
            set facts.answers=answers,facts.board=board
            merge holds=found
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        set facts.failed=1,facts.kind=""
        set facts.board=##class(BasketRisk.Lot.Stock).BoardObject(ctx.boardComplete,ctx.boardHour)
    }
    quit facts
}

/// Reads the humidity board once more, after the open issues, and returns the issues card to show (review
/// WR-01 of phase 5). The Service saves the board incomplete before it sends the sample that deletes
/// issues (Phase 4 D-41 (4)), so a delete that the issue read saw is followed by a board that is not the
/// earlier one: packed.board is combined with this read and card is returned as it is. A read that fails
/// or a board Stock.ValidBoard refuses leaves packed as after a failed last read (kind "board", no
/// answers), so that the board, the packable and held columns and the issues view are unavailable (D-39),
/// and the card is unavailable with PRODUCTION. Without packable answers the issues were not read and
/// nothing changes.
ClassMethod BoardAfterIssues(ctx As %DynamicObject, packed As %DynamicObject, card As %DynamicObject) As %DynamicObject
{
    if '$isobject(packed.answers) quit card
    set shown=card
    try {
        $$$ThrowOnError(##class(BasketRisk.Humidity.BoardState).Read(ctx.boardSource,.complete,.hour))
        if '##class(BasketRisk.Lot.Stock).ValidBoard(complete,hour) {
            $$$ThrowStatus($$$ERROR($$$GeneralError,"the humidity board read after the issues is not valid: complete="_complete_" lastHour="_hour))
        }
        set packed.board=##class(BasketRisk.Briefing.Board).Combine(packed.board,[],##class(BasketRisk.Lot.Stock).BoardObject(complete,hour))
    } catch ex {
        do ..Record(ex.AsStatus())
        set packed.failed=1,packed.kind="board",packed.answers="",packed.board=""
        set shown=..Blocked("unavailable","PRODUCTION")
    }
    quit shown
}

/// The humidity board state (D-14, D-39): {state, fix, complete, lastHour}. Unavailable with PRODUCTION
/// when the settings or the board could not be read or the last read of the board failed. An incomplete
/// board is state ok with complete false and keeps every count. When the packable answers failed for
/// another reason the board of the first read is shown.
ClassMethod BoardBlock(ctx As %DynamicObject, packed As %DynamicObject) As %DynamicObject
{
    set block=""
    try {
        if (ctx.settingsError'="")||(ctx.boardError'="")||((packed.failed)&&(packed.kind="board")) {
            set block=..Blocked("unavailable","PRODUCTION")
        } else {
            set board=packed.board
            set block=..Blocked("ok")
            do block.%Set("complete",board.complete,"boolean")
            set hour=board.lastHour
            do block.%Set("lastHour",hour,$select(hour="":"null",1:"string"))
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        set block=..Blocked("unavailable","OTHER")
    }
    quit block
}

/// The Open issues card (D-13, D-19, D-39, D-40): the open SCO issues with the baskets held in each humidity
/// zone. It needs the settings, the board and the packable answers: unavailable with PRODUCTION when the
/// settings or the board cannot be read, with LINK when a soft lot with stock has no zone link, with OTHER
/// for any other failure. An incomplete board keeps the count.
ClassMethod IssuesCard(ctx As %DynamicObject, packed As %DynamicObject, ByRef holds) As %DynamicObject
{
    set block=""
    try {
        if (ctx.settingsError'="")||(ctx.boardError'="")||((packed.failed)&&(packed.kind="board")) {
            set block=..Blocked("unavailable","PRODUCTION")
        } elseif (packed.failed)&&(packed.kind="linkIncomplete") {
            set block=..Blocked("unavailable","LINK")
        } elseif packed.failed {
            set block=..Blocked("unavailable","OTHER")
        } else {
            $$$ThrowOnError(##class(BasketRisk.Briefing.Issues).Rows(.rows))
            $$$ThrowOnError(##class(BasketRisk.Briefing.Issues).Zones(.zones))
            $$$ThrowOnError(##class(BasketRisk.Briefing.Issues).Card(rows,ctx.uidPrefix,.zones,.holds,packed.answers,.block))
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        set block=..Blocked("unavailable","OTHER")
    }
    quit block
}

/// The board rows with their columns and views (D-16 to D-18, D-22), from what this request has already
/// read: the packable answers, the cards, the on-time facts, the late lines (late, "" when the late card is
/// not ok) and the supplier names. boardState is the state of the board block. The columns of the KPIs are
/// built over the components of the bill of materials, each from the source of its card, so each one fails
/// on its own (D-29). When the baskets cannot be read, baskets is [] and every view is unavailable with
/// OTHER: the page decides by the view, so an unread board is never shown as one without baskets.
ClassMethod BasketBlocks(ctx As %DynamicObject, packed As %DynamicObject, boardState As %String, cards As %DynamicObject, facts As %DynamicObject, late As %DynamicObject, ByRef names, namesStatus As %Status, Output views As %DynamicObject, Output baskets As %DynamicArray)
{
    set (views,baskets)=""
    try {
        $$$ThrowOnError(##class(BasketRisk.Briefing.Board).Rows(ctx,packed.answers,boardState,packed.kind,.baskets,.perBasket,.orders))
        // the row detail (D-25) is built from the same packable answers and store orders as the columns
        set customersStatus=##class(BasketRisk.Briefing.Detail).Customers(.customers)
        do ##class(BasketRisk.Briefing.Detail).Add(baskets,packed.answers,.perBasket,.orders,.customers,customersStatus)
        set lateState=cards.late.state
        set lateSource=$select(lateState="ok":late,1:cards.late)
        set expiringState=cards.expiring.state
        set expiringSource=cards.expiring
        set onTimeState=cards.onTime.state
        set onTimeSource=$select(onTimeState="ok":facts.kpi,1:cards.onTime)
        try {
            $$$ThrowOnError(##class(BasketRisk.Briefing.Board).Components(.components))
        } catch ex {
            do ..Record(ex.AsStatus())
            set (lateState,expiringState,onTimeState)="unavailable"
            set (lateSource,expiringSource,onTimeSource)=""
        }
        if onTimeState="ok" {
            try {
                $$$ThrowOnError(namesStatus)
                $$$ThrowOnError(##class(BasketRisk.Briefing.Board).SupplierItems(.pairs))
            } catch ex {
                do ..Record(ex.AsStatus())
                set onTimeState="unavailable",onTimeSource=""
            }
        }
        do ##class(BasketRisk.Briefing.Board).AddLate(baskets,.components,lateSource,lateState)
        do ##class(BasketRisk.Briefing.Detail).AddLatePos(baskets,.components,lateSource,lateState,.names,namesStatus)
        do ##class(BasketRisk.Briefing.Board).AddExpiring(baskets,.components,expiringSource,expiringState)
        do ##class(BasketRisk.Briefing.Board).AddSuppliers(baskets,.components,.pairs,onTimeSource,.names,onTimeState)
        $$$ThrowOnError(##class(BasketRisk.Briefing.Board).Views(baskets,boardState,.views,onTimeSource))
    } catch ex {
        do ..Record(ex.AsStatus())
        set baskets=[]
        set views={}
        for name="default","onTime","late","expiring","issues" {
            do views.%Set(name,..Blocked("unavailable","OTHER"))
        }
    }
}

/// The suppliers of SC_Data.Supplier: names(supplier id) is the name, "" without one. An error for a failed
/// read; names is then empty.
ClassMethod SupplierRows(Output names) As %Status
{
    kill names
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid, name FROM SC_Data.Supplier")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    while rs.%Next() {
        set found(rs.%Get("uid"))=rs.%Get("name")
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"supplier SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    merge names=found
    quit $$$OK
}

/// What the on-time card and the supplier table share, read once: {shipments, kpi, kpiFailed}. shipments
/// is the number of supply shipments (-1 when it could not be counted); kpi is the OnTime.Read result
/// ("" when there is no shipment or the read failed); kpiFailed is 1 when the engine read failed or a
/// guard refused its answer. A failure is logged here and never sent. Nothing here needs today (D-06).
ClassMethod OnTimeFacts(ctx As %DynamicObject) As %DynamicObject
{
    set facts={"shipments":-1,"kpi":"","kpiFailed":0}
    try {
        $$$ThrowOnError(##class(BasketRisk.Briefing.Supply).ShipmentCount(.shipments))
        set facts.shipments=shipments
    } catch ex {
        do ..Record(ex.AsStatus())
    }
    if facts.shipments>0 {
        try {
            $$$ThrowOnError(##class(BasketRisk.Briefing.OnTime).Read(ctx.kpiName,.kpi))
            set facts.kpi=kpi
        } catch ex {
            do ..Record(ex.AsStatus())
            set facts.kpiFailed=1
        }
    }
    quit facts
}

/// The Supplier on-time delivery card (D-05, D-06, D-09, D-10, D-48): the delivered history in total and
/// the worst supplier or suppliers. noData without any supply shipment, before any KPI call; a shipment
/// count that failed is unavailable with OTHER; any engine or guard failure is unavailable with KPI.
ClassMethod OnTimeCard(facts As %DynamicObject) As %DynamicObject
{
    set block=""
    try {
        if facts.shipments<0 {
            set block=..Blocked("unavailable","OTHER")
        } elseif facts.shipments=0 {
            set block=..Blocked("noData")
        } elseif facts.kpiFailed {
            set block=..Blocked("unavailable","KPI")
        } else {
            set kpi=facts.kpi
            set block=..Blocked("ok")
            do block.%Set("delivered",kpi.delivered,"number")
            do block.%Set("onTime",kpi.onTime,"number")
            do block.%Set("late",kpi.late,"number")
            do block.%Set("onTimePct",kpi.onTimePct,"string")
            do block.%Set("latePct",kpi.latePct,"string")
            do block.%Set("watching",kpi.watching,"number")
            do block.%Set("warning",kpi.warning,"number")
            do block.%Set("worst",kpi.worst)
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        set block=..Blocked("unavailable","OTHER")
    }
    quit block
}

/// Who to chase (D-26, D-43): every supplier with its overdue and promised late POs from the shipments in
/// transit and its on-time cell from the engine, most overdue POs first, then most promised late POs, then
/// supplier id. A KPI failure leaves the PO columns and makes only the on-time cells unavailable with KPI.
/// The PO columns need today: a settings failure makes the block unavailable with PRODUCTION. No shipment
/// at all is noData; no Supplier row is {state ok, rows []}. names and namesStatus are those of SupplierRows.
ClassMethod SuppliersBlock(ctx As %DynamicObject, facts As %DynamicObject, ByRef names, namesStatus As %Status = 1) As %DynamicObject
{
    set block=""
    try {
        if ctx.settingsError'="" {
            set block=..Blocked("unavailable","PRODUCTION")
        } elseif facts.shipments<0 {
            set block=..Blocked("unavailable","OTHER")
        } elseif facts.shipments=0 {
            set block=..Blocked("noData")
        } else {
            $$$ThrowOnError(##class(BasketRisk.Briefing.Supply).Late(ctx.today,.late))
            $$$ThrowOnError(namesStatus)
            kill sorted
            set id=""
            for {
                set id=$order(names(id),1,name)
                if id="" quit
                set po=late.bySupplier.%Get(id)
                set overdue=$select($isobject(po):po.overduePos,1:0)
                set promised=$select($isobject(po):po.promisedLatePos,1:0)
                set row={}
                do row.%Set("supplier",id,"string")
                do row.%Set("name",name,$select(name="":"null",1:"string"))
                do row.%Set("overduePos",overdue,"number")
                do row.%Set("promisedLatePos",promised,"number")
                do row.%Set("onTime",..OnTimeCell(facts,id))
                set sorted(-overdue,-promised,id)=row
            }
            set rows=[]
            set a=""
            for {
                set a=$order(sorted(a))
                if a="" quit
                set b=""
                for {
                    set b=$order(sorted(a,b))
                    if b="" quit
                    set c=""
                    for {
                        set c=$order(sorted(a,b,c))
                        if c="" quit
                        do rows.%Push(sorted(a,b,c))
                    }
                }
            }
            set block=..Blocked("ok")
            do block.%Set("rows",rows)
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        set block=..Blocked("unavailable","OTHER")
    }
    quit block
}

/// The on-time cell of one supplier: unavailable with KPI when the engine read failed, noData for a
/// supplier the engine has no delivered shipment for (UI-SPEC: No delivered shipments), else the counts,
/// the percentages from the counts and the D-48 status.
ClassMethod OnTimeCell(facts As %DynamicObject, id As %String) As %DynamicObject
{
    if facts.kpiFailed quit ..Blocked("unavailable","KPI")
    set one=facts.kpi.bySupplier.%Get(id)
    if '$isobject(one) quit ..Blocked("noData")
    set cell=..Blocked("ok")
    do cell.%Set("delivered",one.delivered,"number")
    do cell.%Set("onTime",one.onTime,"number")
    do cell.%Set("onTimePct",one.onTimePct,"string")
    do cell.%Set("latePct",one.latePct,"string")
    do cell.%Set("status",one.status,"string")
    quit cell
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
ClassMethod Record(sc As %Status)
{
    try {
        do ##class(%Exception.StatusException).CreateFromStatus(sc).Log()
    } catch ex {
    }
}

}
