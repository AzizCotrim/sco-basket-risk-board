/// Test double for ReplayRetryTest (UAT gap G-04-8): the retry probe with one more seam, a Step that
/// always fails, so the Process takes the path of a zone whose evaluation failed (D-31). It lives
/// outside BasketRisk.Test because every class there is run as a test case.
Class BasketRisk.TestSupport.StepErrorProbe Extends BasketRisk.TestSupport.RetryProcessProbe
{

/// Returns an error for every zone and hour. Saves nothing and asks for no request.
ClassMethod Step(zoneId As %String, tZone As %Double, tdBase As %Double, factor As %Double, hour As %String, tdOut As %Double, alertTh As %Double, critTh As %Double, hours As %Integer, hoursToClose As %Integer, asOf As %String, Output request As BasketRisk.Issue.Request) As %Status
{
    set request=""
    quit $$$ERROR($$$GeneralError,"probe: Step fails")
}

}
