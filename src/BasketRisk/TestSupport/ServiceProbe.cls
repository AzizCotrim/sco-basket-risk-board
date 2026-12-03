/// Test double for BasketRisk.Test.MissingReadingTest (D-17). It is the real replay Service with one
/// seam replaced: instead of sending the sample through the running production, it hands a copy of it,
/// moved to an hour without sensor readings, to a real BasketRisk.Humidity.Process in the same
/// process. It lives outside BasketRisk.Test because every class there is run as a test case.
Class BasketRisk.TestSupport.ServiceProbe Extends BasketRisk.Humidity.Service
{

/// A host name that no production has: should the Process ever try to send, the call fails and the
/// real Operation is never reached.
Parameter NOHOST = "BasketRisk.TestSupport.NoSuchHost";

/// The hour put on the copy handed to the Process.
Property MissingHour As %String;

/// The hours the Service tried to send, in order.
Property Sent As list Of %String;

/// 1 for each send whose sample carried Reset, in the same order.
Property SentReset As list Of %String;

/// Error text the Process returned for the last send, "" when it accepted the sample.
Property ProcessError As %String(MAXLEN = "");

Method SendRequestSync(pTargetDispatchName As %String, pRequest As %Library.Persistent, ByRef pResponse As %Library.Persistent, pTimeout As %Numeric = -1, pDescription As %String = "", ByRef pSendSyncHandling As %String) As %Status
{
    do ..Sent.Insert(pRequest.Hour)
    do ..SentReset.Insert(+pRequest.Reset)
    set sample=pRequest.%ConstructClone()
    set sample.Hour=..MissingHour
    set process=##class(BasketRisk.Humidity.Process).%New("BasketRisk.TestSupport.ProbeProcess")
    set process.TargetConfigName=..#NOHOST
    set sc=process.OnRequest(sample,.response)
    set ..ProcessError=$select($$$ISERR(sc):$system.Status.GetErrorText(sc),1:"")
    set pResponse=$select($$$ISERR(sc):"",1:response)
    quit sc
}

}
