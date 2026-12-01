/// Answer of BasketRisk.Issue.Operation. The Process reads Ok: only Ok=1 moves its applied level.
Class BasketRisk.Issue.Response Extends Ens.Response
{

/// 1 when the requested change is in place in SCO, 0 when it failed and must be retried.
Property Ok As %Boolean;

/// Short outcome or the reason of the failure.
Property Message As %String(MAXLEN = 512);

/// The SCO issue uid the request addressed.
Property Uid As %String(MAXLEN = 256);

}
