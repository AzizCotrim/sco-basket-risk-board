/// Test double for BasketRisk.Test.ReplayRetryTest (D-31, review WR-01). It is the real replay Service
/// with one seam replaced: instead of sending the sample through the running production, it hands a
/// copy of it, with a chosen outside dew point, to a BasketRisk.TestSupport.RetryProcessProbe in the
/// same process, which evaluates TESTZONE only and never calls the real Operation. It lives outside
/// BasketRisk.Test because every class there is run as a test case. A second seam, BoardFails, makes
/// saving the board as incomplete fail (D-41). The live seams, ForcedMode and ForcedHour, let a test
/// run a live cycle on the recorded weather (G-04-10). FetchFails makes the weather fetch fail.
/// ProcessClass chooses the Process probe of the next sends, so a test can make a Step fail (WR-05).
/// EvaluatedFails makes saving an evaluated board fail (WR-04). Fetches counts the weather fetches, so
/// a test can see whether a live cycle polled (WR-07).
Class BasketRisk.TestSupport.RetryServiceProbe Extends BasketRisk.Humidity.Service
{

/// The outside dew point put on the copy handed to the Process.
Property DewPoint As %Double [ InitialExpression = 7 ];

/// The class of the Process probe each send creates.
Property ProcessClass As %String [ InitialExpression = "BasketRisk.TestSupport.RetryProcessProbe" ];

/// One scripted answer per send, consumed in order: "1", "0" and "none" are handed to the Process
/// probe as the Operation's answer; "lost" answers the Service nothing, as a timed out send does.
Property Answers As list Of %String;

/// The hours the Service tried to send, in order.
Property Sent As list Of %String;

/// 1 for each send whose sample carried Reset, in the same order.
Property SentReset As list Of %String;

/// The requests the Process probe sent to its scripted Operation, over all sends.
Property ProcessSent As list Of %String;

/// 1 makes saving the board as incomplete fail.
Property BoardFails As %Boolean [ InitialExpression = 0 ];

/// 1 makes saving an evaluated board fail.
Property EvaluatedFails As %Boolean [ InitialExpression = 0 ];

/// The weather mode the probe reports; "" keeps the real one.
Property ForcedMode As %String;

/// The hour of the next live cycle; "" keeps the real one.
Property ForcedHour As %String;

/// 1 makes the weather fetch fail.
Property FetchFails As %Boolean [ InitialExpression = 0 ];

/// The weather fetches the Service asked for, failed or not.
Property Fetches As %Integer [ InitialExpression = 0 ];

Method SendRequestSync(pTargetDispatchName As %String, pRequest As %Library.Persistent, ByRef pResponse As %Library.Persistent, pTimeout As %Numeric = -1, pDescription As %String = "", ByRef pSendSyncHandling As %String) As %Status
{
    do ..Sent.Insert(pRequest.Hour)
    do ..SentReset.Insert(+pRequest.Reset)
    set answer=""
    if ..Answers.Count()>0 {
        set answer=..Answers.GetAt(1)
        do ..Answers.RemoveAt(1)
    }
    if answer="lost" {
        set pResponse=""
        quit $$$OK
    }
    set sample=pRequest.%ConstructClone()
    set sample.DewPointOut=..DewPoint
    set process=$classmethod(..ProcessClass,"%New","BasketRisk.TestSupport.RetryProbe")
    if answer'="" do process.Answers.Insert(answer)
    set sc=process.OnRequest(sample,.response)
    for i=1:1:process.Sent.Count() do ..ProcessSent.Insert(process.Sent.GetAt(i))
    set pResponse=$select($$$ISERR(sc):"",1:response)
    quit sc
}

Method BoardIncomplete() As %Status
{
    if ..BoardFails quit $$$ERROR($$$GeneralError,"probe: the board state cannot be saved")
    quit ##super()
}

Method BoardEvaluated(hour As %String, complete As %Boolean) As %Status
{
    if ..EvaluatedFails quit $$$ERROR($$$GeneralError,"probe: the board state cannot be saved")
    quit ##super(hour,complete)
}

Method WeatherMode() As %String
{
    if ..ForcedMode'="" quit ..ForcedMode
    quit ##super()
}

Method LiveHour() As %String
{
    if ..ForcedHour'="" quit ..ForcedHour
    quit ##super()
}

Method FetchWeather(Output hourly As %DynamicObject) As %Status
{
    set ..Fetches=..Fetches+1
    if ..FetchFails quit $$$ERROR($$$GeneralError,"probe: the weather fetch fails")
    quit ##super(.hourly)
}

}
