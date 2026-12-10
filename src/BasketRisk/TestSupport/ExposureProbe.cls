/// Test double for the link check (review WR-03): Exposure with the link read from the private copy
/// BasketRisk.TestSupport.LinkScratch, so a test can show a soft lot without a zone link while the
/// live SC_Data.BasketRiskLotZone stays whole. It lives outside BasketRisk.Test because every class
/// there is run as a test case.
Class BasketRisk.TestSupport.ExposureProbe Extends BasketRisk.Humidity.Exposure
{

Parameter LINKTABLE = "BasketRisk_TestSupport.LinkScratch";

}
