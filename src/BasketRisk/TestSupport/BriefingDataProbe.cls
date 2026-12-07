/// Test double for BasketRisk.Test.BriefingStockIssueTest (review WR-01 of phase 5). It is the real
/// briefing body with one seam: just before the open issues are read it changes the humidity board row of
/// ctx.boardSource, as a sample that arrives in the middle of a request would. ctx.probe says how:
/// "restart" marks the board incomplete, "newer" saves a complete board of ctx.probeHour, "invalid" saves a
/// row that Stock.ValidBoard refuses, "" changes nothing. The caller gives a boardSource that no
/// production item has and rolls the write back. It lives outside BasketRisk.Test because every class
/// there is run as a test case.
Class BasketRisk.TestSupport.BriefingDataProbe Extends BasketRisk.Briefing.Data
{

ClassMethod IssuesCard(ctx As %DynamicObject, packed As %DynamicObject, ByRef holds) As %DynamicObject
{
    set host=ctx.boardSource
    if ctx.probe="restart" {
        $$$ThrowOnError(##class(BasketRisk.Humidity.BoardState).MarkIncomplete(host))
    } elseif ctx.probe="newer" {
        $$$ThrowOnError(##class(BasketRisk.Humidity.BoardState).MarkEvaluated(host,ctx.probeHour,1))
    } elseif ctx.probe="invalid" {
        // saved through the object, because MarkEvaluated refuses such an hour
        if '##class(BasketRisk.Humidity.BoardState).ConfigNameIdxExists(host,.id) $$$ThrowStatus($$$ERROR($$$GeneralError,"no board row to damage"))
        set row=##class(BasketRisk.Humidity.BoardState).%OpenId(id)
        set row.LastHour="x"
        $$$ThrowOnError(row.%Save())
    }
    quit ##super(ctx,packed,.holds)
}

}
