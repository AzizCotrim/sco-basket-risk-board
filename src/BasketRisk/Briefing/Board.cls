/// The Basket Risk Board: the Phase 4 packable answers of every basket, read once per briefing answer and kept
/// consistent with the humidity board (research Pattern 5, Phase 4 D-43 (7)), the rows built from them (D-16,
/// D-20, D-21, D-40), the columns of the other KPIs over the components of each basket (D-17, D-41) and the
/// order of the views (D-16, D-18, D-19, D-22, D-43, D-46 (b)). The briefing does not reimplement packable,
/// the expiry boundary, the hold rule, the store order rule, the late rule or the on-time figures: it calls
/// Lot.Packable, which calls Stock.Reason and Stock.HoldsAndBoard, and Humidity.Impact.Orders, and it takes
/// the late lines, the expiring items and the supplier counts of the cards. There is no SQL substitute for
/// the on-time figures of the SCO KPI (D-09).
///
/// Every query is bound, every method only reads, and a failed read is an error or an unavailable column,
/// never a count.
Class BasketRisk.Briefing.Board Extends %RegisteredObject
{

/// The line above the default board (UI-SPEC "Card selection").
Parameter LINEDEFAULT = "Ordered by: fewest packable today, then most store orders at risk.";

/// The line above the default board when packable or store orders is unavailable (D-46 (b)).
Parameter LINEFALLBACK = "Default order unavailable: sorted by basket code.";

/// The line above the on-time view (UI-SPEC "Card selection").
Parameter LINEONTIME = "Ordered by: lowest supplier on-time delivery.";

/// The end of the line above the expiring view, after "Showing {n} of {total} basket(s)".
Parameter TAILEXPIRING = " with expiring components, most units first.";

/// The end of the line above the late view, after "Showing {n} of {total} basket(s)".
Parameter TAILLATE = " with late supplier POs, largest first.";

/// The end of the line above the issues view, after "Showing {n} of {total} basket(s)".
Parameter TAILISSUES = " with components held by humidity, most units first.";

/// The baskets: every distinct productId of SC_Data.BOM, by id.
ClassMethod Baskets(Output baskets As %DynamicArray) As %Status
{
    set baskets=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT DISTINCT productId FROM SC_Data.BOM ORDER BY productId")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    set found=[]
    while rs.%Next() {
        do found.%Push(rs.%Get("productId"))
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"basket SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set baskets=found
    quit $$$OK
}

/// The components of every basket from the bill of materials: components(basket, item)="", both as Key
/// gives them. Neither packable nor the humidity board is needed, so the columns built over the components
/// stay when those fail (D-29). A row without a basket or an item is an error: a component that cannot be
/// matched would make a figure smaller.
ClassMethod Components(Output components) As %Status
{
    kill components
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT productId, itemId FROM SC_Data.BOM")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    while rs.%Next() {
        set basket=..Key(rs.%Get("productId")),item=..Key(rs.%Get("itemId"))
        if (basket="")||(item="") return $$$ERROR($$$GeneralError,"a bill of materials row without a basket or an item")
        set found(basket,item)=""
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"component SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    merge components=found
    quit $$$OK
}

/// An id as SQL equality compares it (case and trailing blanks ignored), the form Lot.Packable matches
/// items with.
ClassMethod Key(id As %String) As %String
{
    quit $zconvert($zstrip(id,">W"),"U")
}

/// Sets the late block of every row: {state, fix, pos, units, overduePos, promisedLatePos, bothPos} over
/// the lines of late (the one Supply.Classify result of the answer, which the late card also shows) whose
/// item is a component of the basket. pos counts distinct POs, units adds every line once, also when it is
/// both overdue and promised late (D-41), and bothPos counts the POs that are in both numbers. When
/// lateState is not "ok", late is the block that says why and every row gets its state and fix line.
ClassMethod AddLate(baskets As %DynamicArray, ByRef components, late As %DynamicObject, lateState As %String)
{
    set usable=(lateState="ok")&&$isobject($get(late))
    if usable set usable=(late.%GetTypeOf("lines")="array")
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        if 'usable {
            do row.%Set("late",..NotOk($get(late),lateState))
            continue
        }
        try {
            set block=..LateCell(..Key(row.basket),.components,late.lines)
        } catch ex {
            do ##class(BasketRisk.Briefing.Data).Record(ex.AsStatus())
            set block=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
        }
        do row.%Set("late",block)
    }
}

/// The late block of one basket (its Key) over the late lines.
ClassMethod LateCell(basket As %String, ByRef components, lines As %DynamicArray) As %DynamicObject [ Private ]
{
    kill all,over,promised
    set (pos,units,overduePos,promisedLatePos,bothPos)=0
    set it=lines.%GetIterator()
    while it.%GetNext(.i,.line) {
        set item=..Key(line.item)
        continue:item=""
        continue:'$data(components(basket,item))
        set po=line.po
        set units=units+line.units
        if '$data(all(po)) set all(po)="",pos=pos+1
        if line.overdue,'$data(over(po)) set over(po)="",overduePos=overduePos+1
        if line.promisedLate,'$data(promised(po)) set promised(po)="",promisedLatePos=promisedLatePos+1
    }
    set po=""
    for {
        set po=$order(over(po))
        quit:po=""
        if $data(promised(po)) set bothPos=bothPos+1
    }
    set cell=##class(BasketRisk.Briefing.Data).Blocked("ok")
    do cell.%Set("pos",pos,"number")
    do cell.%Set("units",units,"number")
    do cell.%Set("overduePos",overduePos,"number")
    do cell.%Set("promisedLatePos",promisedLatePos,"number")
    do cell.%Set("bothPos",bothPos,"number")
    quit cell
}

/// The suppliers of every component: pairs(item as Key gives it, supplier id)="", from the lines of every
/// supply shipment, delivered or in transit (D-18). Only who ships what is read here, no date and no count.
/// A shipment without a supplier is an error: dropping it could hide a supplier of a basket.
ClassMethod SupplierItems(Output pairs) As %Status
{
    kill pairs
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT DISTINCT %EXACT(s.supplierId), %EXACT(l.productId) FROM SC_Data.SupplyShipment s JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = s.uid")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    while rs.%Next() {
        set supplier=rs.%GetData(1),item=..Key(rs.%GetData(2))
        continue:item=""
        if supplier="" return $$$ERROR($$$GeneralError,"a supply shipment without a supplier")
        set found(item,supplier)=""
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"supplier item SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    merge pairs=found
    quit $$$OK
}

/// Sets the expiring block of every row: {state, fix, units}, the expiring units of the items of the
/// expiring card that are components of the basket (D-17). The card applies the one expiry rule, so expired
/// units are not here. When expiringState is not "ok" every row gets that state and the fix line of the card.
ClassMethod AddExpiring(baskets As %DynamicArray, ByRef components, expiring As %DynamicObject, expiringState As %String)
{
    set usable=(expiringState="ok")&&$isobject($get(expiring))
    if usable set usable=(expiring.%GetTypeOf("items")="array")
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        if 'usable {
            do row.%Set("expiring",..NotOk($get(expiring),expiringState))
            continue
        }
        try {
            set basket=..Key(row.basket),units=0
            set items=expiring.items.%GetIterator()
            while items.%GetNext(.j,.one) {
                set item=..Key(one.item)
                continue:item=""
                if $data(components(basket,item)) set units=units+one.units
            }
            set block=##class(BasketRisk.Briefing.Data).Blocked("ok")
            do block.%Set("units",units,"number")
        } catch ex {
            do ##class(BasketRisk.Briefing.Data).Record(ex.AsStatus())
            set block=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
        }
        do row.%Set("expiring",block)
    }
}

/// Sets the suppliers block of every row: {state, fix, list [{supplier, name, onTimePct, latePct, status}]},
/// the suppliers of the components of the basket (pairs, as SupplierItems gives them) with the figures of
/// onTime, the OnTime.Read result. The order is worst first by the exact on-time share, then supplier id; a
/// supplier the engine has no delivered shipment for is last with the three figures null (D-18, D-43).
/// names(supplier id) is its name. When onTimeState is not "ok", onTime is the block that says why and every
/// row gets its state and fix line, never a percentage (D-09, D-50).
ClassMethod AddSuppliers(baskets As %DynamicArray, ByRef components, ByRef pairs, onTime As %DynamicObject, ByRef names, onTimeState As %String)
{
    set usable=(onTimeState="ok")&&$isobject($get(onTime))
    if usable set usable=(onTime.%GetTypeOf("bySupplier")="object")
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        if 'usable {
            do row.%Set("suppliers",..NotOk($get(onTime),onTimeState))
            continue
        }
        try {
            set block=..SupplierCell(..Key(row.basket),.components,.pairs,onTime.bySupplier,.names)
        } catch ex {
            do ##class(BasketRisk.Briefing.Data).Record(ex.AsStatus())
            set block=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
        }
        do row.%Set("suppliers",block)
    }
}

/// The suppliers block of one basket (its Key).
ClassMethod SupplierCell(basket As %String, ByRef components, ByRef pairs, bySupplier As %DynamicObject, ByRef names) As %DynamicObject [ Private ]
{
    kill mine,ranked,unrated
    set item=""
    for {
        set item=$order(components(basket,item))
        quit:item=""
        set supplier=""
        for {
            set supplier=$order(pairs(item,supplier))
            quit:supplier=""
            set mine(supplier_" ")=supplier
        }
    }
    // in supplier id order, so that equal shares and the suppliers without a figure keep that order
    set (count,without)=0,key=""
    for {
        set key=$order(mine(key),1,supplier)
        quit:key=""
        set one=bySupplier.%Get(supplier)
        if $isobject(one) {
            do ..Insert(.ranked,.count,supplier,one.late,one.delivered)
        } else {
            set without=without+1,unrated(without)=supplier
        }
    }
    set list=[]
    for i=1:1:count {
        set supplier=ranked(i),one=bySupplier.%Get(supplier)
        set entry=..SupplierEntry(supplier,$get(names(supplier)))
        do entry.%Set("onTimePct",one.onTimePct,"string")
        do entry.%Set("latePct",one.latePct,"string")
        do entry.%Set("status",one.status,"string")
        do list.%Push(entry)
    }
    for i=1:1:without {
        set entry=..SupplierEntry(unrated(i),$get(names(unrated(i))))
        for field="onTimePct","latePct","status" {
            do entry.%Set(field,"","null")
        }
        do list.%Push(entry)
    }
    set cell=##class(BasketRisk.Briefing.Data).Blocked("ok")
    do cell.%Set("list",list)
    quit cell
}

/// The start of one supplier of a basket: its id and name, null without one.
ClassMethod SupplierEntry(supplier As %String, name As %String) As %DynamicObject [ Private ]
{
    set entry={}
    do entry.%Set("supplier",supplier,"string")
    do entry.%Set("name",name,$select(name="":"null",1:"string"))
    quit entry
}

/// Puts id into ranked(1..count), worst first: before the first one it is strictly worse than, on the exact
/// on-time share of OnTime.Worse. Ids with equal shares stay in the order they were put in.
ClassMethod Insert(ByRef ranked, ByRef count As %Integer, id As %String, late As %Integer, delivered As %Integer) [ Private ]
{
    set at=count+1
    for i=1:1:count {
        if ##class(BasketRisk.Briefing.OnTime).Worse(late,delivered,ranked(i,"late"),ranked(i,"delivered"))=1 {
            set at=i
            quit
        }
    }
    for i=count:-1:at {
        set ranked(i+1)=ranked(i),ranked(i+1,"late")=ranked(i,"late"),ranked(i+1,"delivered")=ranked(i,"delivered")
    }
    set ranked(at)=id,ranked(at,"late")=late,ranked(at,"delivered")=delivered
    set count=count+1
}

/// A block that is not ok, from the block of its source: noData stays noData; anything else is unavailable
/// with the fix line of the source, or the generic one when the source has none. Never a figure.
ClassMethod NotOk(source As %DynamicObject, state As %String) As %DynamicObject [ Private ]
{
    if state="noData" quit ##class(BasketRisk.Briefing.Data).Blocked("noData")
    set block=##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
    if $isobject($get(source)),source.%Get("fix")'="" do block.%Set("fix",source.%Get("fix"),"string")
    quit block
}

/// The packable answer of every basket for a context (the shape of Data.LiveContext, boardError "" and
/// settingsError ""), and the humidity board all of those answers share. answers is {basket id: the result
/// of Lot.Packable}, each computed with ctx today, expiryWindowDays, uidPrefix, the board read first
/// (boardComplete, boardHour) and boardSource, so each one reads the holds and the board again. Then
/// Stock.HoldsAndBoard runs once more: holds is its result (holds(zone) = level) and board is Combine over
/// the first read, the board of the packable answers and that last read. kind is "linkIncomplete" when a
/// soft lot with stock has no zone link (D-10), "board" when the last read of the holds or the board
/// failed, else "". An error leaves answers, board and holds empty.
ClassMethod Packables(ctx As %DynamicObject, Output answers As %DynamicObject, Output board As %DynamicObject, Output holds, Output kind As %String) As %Status
{
    set (answers,board,kind)=""
    kill holds
    set first=##class(BasketRisk.Lot.Stock).BoardObject(ctx.boardComplete,ctx.boardHour)
    set sc=..Baskets(.baskets)
    if $$$ISERR(sc) quit sc
    set found={},reads=[]
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.basket) {
        set sc=##class(BasketRisk.Lot.Packable).Packable(basket,ctx.today,ctx.expiryWindowDays,ctx.uidPrefix,ctx.boardComplete,ctx.boardHour,.result,.packKind,ctx.boardSource)
        if $$$ISERR(sc) {
            if packKind="linkIncomplete" set kind="linkIncomplete"
            return sc
        }
        do found.%Set(result.basket,result)
        do reads.%Push(result.humidityBoard)
    }
    set complete=ctx.boardComplete,hour=ctx.boardHour
    set sc=##class(BasketRisk.Lot.Stock).HoldsAndBoard(ctx.uidPrefix,ctx.boardSource,.complete,.hour,.last)
    if $$$ISERR(sc) {
        set kind="board"
        return sc
    }
    merge holds=last
    set answers=found
    set board=..Combine(first,reads,##class(BasketRisk.Lot.Stock).BoardObject(complete,hour))
    quit $$$OK
}

/// The humidity board of one answer from the first read, the board of each packable answer (reads, an
/// array of {complete, lastHour}) and the last read. Pure. complete is 1 only when every one of them is
/// complete and all have the first read's lastHour (which a complete board always has); lastHour is the
/// lastHour of the last read, null when it has none. Any other case is complete 0.
ClassMethod Combine(first As %DynamicObject, reads As %DynamicArray, last As %DynamicObject) As %DynamicObject
{
    set hour=first.%Get("lastHour")
    set complete=(first.%Get("complete")=1)&&(hour'="")
    if complete {
        set it=reads.%GetIterator()
        while it.%GetNext(.i,.read) {
            if '((read.%Get("complete")=1)&&(read.%Get("lastHour")=hour)) set complete=0
        }
    }
    if complete&&'((last.%Get("complete")=1)&&(last.%Get("lastHour")=hour)) set complete=0
    quit ##class(BasketRisk.Lot.Stock).BoardObject(complete,last.%Get("lastHour"))
}

/// The board rows, one per basket: [{basket, name, packable, orders, held}]. answers is the result of
/// Packables ({basket id: Lot.Packable result}, one row each in its order) or "" when it did not run or
/// failed; the rows are then the baskets of the bill of materials. boardState is the state of the board
/// block and kind the Packables kind. ctx is the shape of Data.LiveContext.
///
/// - packable {state, fix, packable, packableIncludingHeld, zones, limiting, summary}: the answer as it is,
///   zones being the zones of its heldLots in order of first appearance (the order of its summary) (D-20);
/// - orders {state, fix, count}: the orders of Impact.Orders for all baskets, requested before
///   Impact.WindowEnd of ctx today and orderWindowDays (D-21);
/// - held {state, fix, units, zones}: units is the sum of the heldLots quantity (D-19, D-40).
///
/// Failure is per column (D-29, D-39). packable and held are unavailable with the PRODUCTION fix line when
/// the board is unavailable or its last read failed, LINK for a missing zone link, OTHER for any other
/// failure of Packables. orders is unavailable with PRODUCTION when the settings could not be read and with
/// OTHER when its read failed. name is null without a Product name.
///
/// perBasket(basket, order uid) and orders(order uid) are the outputs of Impact.Orders, empty when it did
/// not answer. An error, with baskets "", only when the baskets themselves cannot be read.
ClassMethod Rows(ctx As %DynamicObject, answers As %DynamicObject, boardState As %String, kind As %String, Output baskets As %DynamicArray, Output perBasket, Output orders) As %Status
{
    set baskets=""
    kill perBasket,orders
    set sc=$$$OK
    try {
        set answered=$isobject($get(answers))
        set ids=[]
        kill names,wanted
        if answered {
            set it=answers.%GetIterator()
            while it.%GetNext(.key,.answer) {
                do ids.%Push(answer.%Get("basket"),"string")
                set names(answer.%Get("basket"))=answer.%Get("name")
                set byId(answer.%Get("basket"))=key
            }
        } else {
            $$$ThrowOnError(..Baskets(.list))
            set it=list.%GetIterator()
            while it.%GetNext(.i,.listed) {
                $$$ThrowOnError(##class(BasketRisk.Lot.Packable).ResolveBasket(listed,.id,.name,.resolveKind))
                do ids.%Push(id,"string")
                set names(id)=name
            }
        }
        set it=ids.%GetIterator()
        while it.%GetNext(.i,.id) {
            set wanted(id)=""
        }

        set ordersFix=""
        if ctx.settingsError'="" {
            set ordersFix="PRODUCTION"
        } else {
            try {
                set windowEnd=##class(BasketRisk.Humidity.Impact).WindowEnd(ctx.today,ctx.orderWindowDays)
                $$$ThrowOnError(##class(BasketRisk.Humidity.Impact).Orders(windowEnd,.wanted,.perBasket,.orders))
            } catch ex {
                do ##class(BasketRisk.Briefing.Data).Record(ex.AsStatus())
                set ordersFix="OTHER"
                kill perBasket,orders
            }
        }
        set columnFix=$select(boardState="unavailable":"PRODUCTION",answered:"",kind="linkIncomplete":"LINK",kind="board":"PRODUCTION",1:"OTHER")

        set rows=[]
        set it=ids.%GetIterator()
        while it.%GetNext(.i,.id) {
            set row={}
            do row.%Set("basket",id,"string")
            set name=names(id)
            do row.%Set("name",name,$select(name="":"null",1:"string"))
            if columnFix="" {
                set answer=answers.%Get(byId(id))
                do row.%Set("packable",..PackableCell(answer))
            } else {
                do row.%Set("packable",##class(BasketRisk.Briefing.Data).Blocked("unavailable",columnFix))
            }
            if ordersFix="" {
                set count=0,uid=""
                for {
                    set uid=$order(perBasket(id,uid))
                    quit:uid=""
                    set count=count+1
                }
                set cell=##class(BasketRisk.Briefing.Data).Blocked("ok")
                do cell.%Set("count",count,"number")
            } else {
                set cell=##class(BasketRisk.Briefing.Data).Blocked("unavailable",ordersFix)
            }
            do row.%Set("orders",cell)
            if columnFix="" {
                do row.%Set("held",..HeldCell(answer))
            } else {
                do row.%Set("held",##class(BasketRisk.Briefing.Data).Blocked("unavailable",columnFix))
            }
            do rows.%Push(row)
        }
        set baskets=rows
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The packable column of one Lot.Packable answer.
ClassMethod PackableCell(answer As %DynamicObject) As %DynamicObject [ Private ]
{
    set cell=##class(BasketRisk.Briefing.Data).Blocked("ok")
    do cell.%Set("packable",answer.packable,"number")
    do cell.%Set("packableIncludingHeld",answer.packableIncludingHeld,"number")
    do cell.%Set("zones",..HeldZones(answer))
    do cell.%Set("limiting",answer.limitingComponents)
    do cell.%Set("summary",answer.summary,"string")
    quit cell
}

/// The held column of one Lot.Packable answer: the units of its heldLots and their zones (D-40).
ClassMethod HeldCell(answer As %DynamicObject) As %DynamicObject [ Private ]
{
    set units=0
    set it=answer.heldLots.%GetIterator()
    while it.%GetNext(.i,.lot) {
        set units=units+lot.quantity
    }
    set cell=##class(BasketRisk.Briefing.Data).Blocked("ok")
    do cell.%Set("units",units,"number")
    do cell.%Set("zones",..HeldZones(answer))
    quit cell
}

/// The zones of the heldLots of an answer, in order of first appearance, as Packable passes them to its
/// summary.
ClassMethod HeldZones(answer As %DynamicObject) As %DynamicArray [ Private ]
{
    set zones=[]
    set it=answer.heldLots.%GetIterator()
    while it.%GetNext(.i,.lot) {
        set zone=lot.zone
        continue:$data(seen(zone_" "))
        set seen(zone_" ")=""
        do zones.%Push(zone,"string")
    }
    quit zones
}

/// The views of the board for the rows of Rows and their columns: {default, onTime, late, expiring,
/// issues}, each {state, fix, order [basket id], line}. onTime is the OnTime.Read result behind the
/// suppliers columns, whose exact counts order that view. The server orders and filters; the page only prints the list. Without a
/// row every view is noData (no bill of materials). A filtered view is never an empty list for a column
/// that could not be read: it takes the state and fix line of the first such column. The issues view is
/// also unavailable with the PRODUCTION fix line when boardState is unavailable (D-39).
ClassMethod Views(baskets As %DynamicArray, boardState As %String, Output views As %DynamicObject, onTime As %DynamicObject = "") As %Status
{
    set views=""
    set sc=$$$OK
    try {
        set found={}
        if baskets.%Size()=0 {
            for name="default","onTime","late","expiring","issues" {
                do found.%Set(name,##class(BasketRisk.Briefing.Data).Blocked("noData"))
            }
        } else {
            do found.%Set("default",..View(..DefaultOrder(baskets),$select(..Ordered(baskets):..#LINEDEFAULT,1:..#LINEFALLBACK)))
            do found.%Set("onTime",..OnTimeView(baskets,onTime))
            do found.%Set("late",..FilteredView(baskets,"late",..LateOrder(baskets),..#TAILLATE))
            do found.%Set("expiring",..FilteredView(baskets,"expiring",..ExpiringOrder(baskets),..#TAILEXPIRING))
            do found.%Set("issues",..IssuesView(baskets,boardState))
        }
        set views=found
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The issues view of a board with rows, or the block that says why it cannot be shown.
ClassMethod IssuesView(baskets As %DynamicArray, boardState As %String) As %DynamicObject [ Private ]
{
    if boardState="unavailable" quit ##class(BasketRisk.Briefing.Data).Blocked("unavailable","PRODUCTION")
    quit ..FilteredView(baskets,"held",..IssuesOrder(baskets),..#TAILISSUES)
}

/// A view that shows only the baskets of order, with the line that counts them out of all baskets, or the
/// block of Broken.
ClassMethod FilteredView(baskets As %DynamicArray, column As %String, order As %DynamicArray, tail As %String) As %DynamicObject [ Private ]
{
    set broken=..Broken(baskets,column)
    if $isobject(broken) quit broken
    set total=baskets.%Size()
    quit ..View(order,"Showing "_order.%Size()_" of "_total_" basket"_$select(total=1:"",1:"s")_tail)
}

/// The block that stands for a view whose column cannot be read: the state and fix line of the first row
/// whose column is not ok or is missing. "" when every row has it.
ClassMethod Broken(baskets As %DynamicArray, column As %String) As %DynamicObject [ Private ]
{
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        set block=row.%Get(column)
        if '$isobject(block) return ##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
        if block.state'="ok" return ..NotOk(block,block.state)
    }
    quit ""
}

/// The on-time view: every basket, ordered by OnTimeOrder, or the block that says why it cannot be shown.
/// Without the exact counts there is no order, never an order by the printed percentages.
ClassMethod OnTimeView(baskets As %DynamicArray, onTime As %DynamicObject) As %DynamicObject [ Private ]
{
    set broken=..Broken(baskets,"suppliers")
    if $isobject(broken) quit broken
    set counted=$isobject($get(onTime))
    if counted set counted=(onTime.%GetTypeOf("bySupplier")="object")
    if 'counted quit ##class(BasketRisk.Briefing.Data).Blocked("unavailable","OTHER")
    quit ..View(..OnTimeOrder(baskets,onTime.bySupplier),..#LINEONTIME)
}

/// One readable view: the basket ids in order and the line above the board.
ClassMethod View(order As %DynamicArray, line As %String) As %DynamicObject [ Private ]
{
    set view=##class(BasketRisk.Briefing.Data).Blocked("ok")
    do view.%Set("order",order)
    do view.%Set("line",line,"string")
    quit view
}

/// 1 when every row has a readable packable and store order count, which the default order needs.
ClassMethod Ordered(baskets As %DynamicArray) As %Boolean [ Private ]
{
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        if (row.packable.state'="ok")||(row.orders.state'="ok") return 0
    }
    quit 1
}

/// The basket ids of the default board (D-22): fewest packable today, then most store orders at risk, then
/// basket id. When a packable or store order count is unavailable the order is the basket id (D-46 (b)).
/// Pure.
ClassMethod DefaultOrder(baskets As %DynamicArray) As %DynamicArray
{
    set ordered=..Ordered(baskets)
    // the added space keeps every basket id a text subscript, so the ids sort as text
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        set first=$select(ordered:+row.packable.packable,1:0)
        set second=$select(ordered:-row.orders.count,1:0)
        set sorted(first,second,row.basket_" ")=row.basket
    }
    set list=[],first=""
    for {
        set first=$order(sorted(first))
        quit:first=""
        set second=""
        for {
            set second=$order(sorted(first,second))
            quit:second=""
            set key=""
            for {
                set key=$order(sorted(first,second,key),1,basket)
                quit:key=""
                do list.%Push(basket,"string")
            }
        }
    }
    quit list
}

/// The basket ids of the late POs view (D-17, D-41): only the baskets with late POs, most late units
/// first, then more late POs, then basket id. Pure.
ClassMethod LateOrder(baskets As %DynamicArray) As %DynamicArray
{
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        set late=row.%Get("late")
        continue:'$isobject(late)
        continue:late.state'="ok"
        continue:'(late.pos>0)
        set sorted(-late.units,-late.pos,row.basket_" ")=row.basket
    }
    set list=[],units=""
    for {
        set units=$order(sorted(units))
        quit:units=""
        set pos=""
        for {
            set pos=$order(sorted(units,pos))
            quit:pos=""
            set key=""
            for {
                set key=$order(sorted(units,pos,key),1,basket)
                quit:key=""
                do list.%Push(basket,"string")
            }
        }
    }
    quit list
}

/// The basket ids of the on-time view (D-18, D-43): every basket with a suppliers block, the one whose worst
/// supplier has the lowest exact on-time share first (bySupplier holds the counts), then basket id; baskets
/// with no supplier percentage last, by basket id. The list of a basket is already worst first. Pure.
ClassMethod OnTimeOrder(baskets As %DynamicArray, bySupplier As %DynamicObject) As %DynamicArray
{
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        set suppliers=row.%Get("suppliers")
        continue:'$isobject(suppliers)
        continue:suppliers.state'="ok"
        set worst=$select(suppliers.list.%Size()>0:suppliers.list.%Get(0).supplier,1:"")
        set byId(row.basket_" ")=$listbuild(row.basket,worst)
    }
    set (count,without)=0,key=""
    for {
        set key=$order(byId(key),1,data)
        quit:key=""
        set basket=$list(data,1),worst=$list(data,2)
        set one=$select(worst="":"",1:bySupplier.%Get(worst))
        if $isobject(one) {
            do ..Insert(.ranked,.count,basket,one.late,one.delivered)
        } else {
            set without=without+1,unrated(without)=basket
        }
    }
    set list=[]
    for i=1:1:count do list.%Push(ranked(i),"string")
    for i=1:1:without do list.%Push(unrated(i),"string")
    quit list
}

/// The basket ids of the expiring view (D-17): only the baskets with expiring units in their components, most
/// units first, then basket id. Pure.
ClassMethod ExpiringOrder(baskets As %DynamicArray) As %DynamicArray
{
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        set expiring=row.%Get("expiring")
        continue:'$isobject(expiring)
        continue:expiring.state'="ok"
        continue:'(expiring.units>0)
        set sorted(-expiring.units,row.basket_" ")=row.basket
    }
    set list=[],units=""
    for {
        set units=$order(sorted(units))
        quit:units=""
        set key=""
        for {
            set key=$order(sorted(units,key),1,basket)
            quit:key=""
            do list.%Push(basket,"string")
        }
    }
    quit list
}

/// The basket ids of the open issues view (D-16, D-19, D-40): only the baskets with units held by humidity,
/// most units first, then basket id. Pure.
ClassMethod IssuesOrder(baskets As %DynamicArray) As %DynamicArray
{
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        continue:row.held.state'="ok"
        continue:'(row.held.units>0)
        set sorted(-row.held.units,row.basket_" ")=row.basket
    }
    set list=[],units=""
    for {
        set units=$order(sorted(units))
        quit:units=""
        set key=""
        for {
            set key=$order(sorted(units,key),1,basket)
            quit:key=""
            do list.%Push(basket,"string")
        }
    }
    quit list
}

}
