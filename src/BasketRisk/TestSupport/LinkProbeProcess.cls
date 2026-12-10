/// Test double for the Process preflight (review WR-03): the real humidity Process whose link check
/// reads BasketRisk.TestSupport.LinkScratch through ExposureProbe, so the live link table is never
/// changed. It lives outside BasketRisk.Test because every class there is run as a test case.
Class BasketRisk.TestSupport.LinkProbeProcess Extends BasketRisk.Humidity.Process
{

ClassMethod LinkCheck() As %Status
{
    quit ##class(BasketRisk.TestSupport.ExposureProbe).CheckLinks()
}

}
