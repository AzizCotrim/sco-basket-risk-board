/// The Phase 4 packable answers of every basket, read once per briefing answer and kept consistent with the
/// humidity board (research Pattern 5, Phase 4 D-43 (7)). The briefing does not reimplement packable, the
/// expiry boundary or the hold rule: it calls Lot.Packable, which calls Stock.Reason and Stock.HoldsAndBoard.
///
/// Every query is bound, every method only reads, and a failed read is an error, never a count.
Class BasketRisk.Briefing.Board Extends %RegisteredObject
{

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

}
