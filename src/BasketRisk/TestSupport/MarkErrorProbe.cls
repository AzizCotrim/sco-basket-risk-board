/// Test double for ReplayRetryTest (UAT gap G-04-8): the retry probe with one more seam, a
/// MarkApplied that always fails, so the Process takes the path of an applied level that could not be
/// saved after an Ok answer of the Operation (D-31). It lives outside BasketRisk.Test because every
/// class there is run as a test case.
Class BasketRisk.TestSupport.MarkErrorProbe Extends BasketRisk.TestSupport.RetryProcessProbe
{

/// Returns an error for every zone. Saves nothing, so the applied level stays as it was.
ClassMethod MarkApplied(zoneId As %String, level As %String, uid As %String) As %Status
{
    quit $$$ERROR($$$GeneralError,"probe: MarkApplied fails")
}

}
