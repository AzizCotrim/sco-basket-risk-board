/// Answer of BasketRisk.Humidity.Process to BasketRisk.Humidity.Service for one sample. Pending is 1
/// when an action of this sample is not in place in SCO (a zone failed, or the Operation did not apply
/// its change), so the Service must not declare the replay complete (D-31). HoursNeeded tells the
/// Service how many answered samples the live board needs after a reset (D-42). NotEvaluated is 1
/// when a zone could not be evaluated at all, so the Service sends the hour again (D-43 (5)).
Class BasketRisk.Humidity.SampleResponse Extends Ens.Response
{

/// 1 when an action of the sample is still not applied and the hour should be sent again.
Property Pending As %Boolean [ InitialExpression = 0 ];

/// 1 when a zone could not be evaluated for this sample (its Step failed); the Service then sends the
/// same hour again (D-43 (5)). Pending is 1 as well.
Property NotEvaluated As %Boolean [ InitialExpression = 0 ];

/// The Process's ConsecutiveHours when it answered: how many answered samples after a reset a zone
/// needs before it can reach a level. The Service uses it for the live board (D-42, D-43 (2)).
Property HoursNeeded As %Integer;

}
