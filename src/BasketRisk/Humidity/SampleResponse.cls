/// Answer of BasketRisk.Humidity.Process to BasketRisk.Humidity.Service for one sample. Pending is 1
/// when an action of this sample is not in place in SCO (a zone failed, or the Operation did not apply
/// its change), so the Service must not declare the replay complete (D-31).
Class BasketRisk.Humidity.SampleResponse Extends Ens.Response
{

/// 1 when an action of the sample is still not applied and the hour should be sent again.
Property Pending As %Boolean [ InitialExpression = 0 ];

}
