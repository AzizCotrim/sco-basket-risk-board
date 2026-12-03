/// Test double for the retry of an unapplied action (D-31, review WR-01). It is the real humidity
/// Process with three seams replaced: the only zone is TESTZONE with the constant DOCK numbers, the
/// reset deletes only the TESTZONE row, and a call to the Operation is recorded and answered from a
/// script, so no real zone state and no SCO issue is ever touched. It lives outside BasketRisk.Test
/// because every class there is run as a test case.
Class BasketRisk.TestSupport.RetryProcessProbe Extends BasketRisk.Humidity.Process
{

/// The only zone this double evaluates.
Parameter ZONE = "TESTZONE";

/// The uid every scripted Operation answer carries.
Parameter UID = "BasketRisk-test-retry-TESTZONE";

/// Scripted Operation answers, consumed in order: "1" Ok, "0" not Ok, "none" no response.
/// "1" once exhausted.
Property Answers As list Of %String;

/// Each request sent to the Operation, as "<action> <hour> <level>".
Property Sent As list Of %String;

/// One input: TESTZONE with the constant temperature, base dew point and draft factor of DOCK. No
/// link check and no sensor reading.
ClassMethod ZoneInputs(hour As %String, mode As %String, Output inputs) As %Status
{
    kill inputs
    set inputs=0
    if '##class(BasketRisk.Humidity.Zones).Get("DOCK",.t,.tdBase,.factor) {
        quit $$$ERROR($$$GeneralError,"zone DOCK is not in BasketRiskZone")
    }
    set inputs(1)=$listbuild(..#ZONE,t,tdBase,factor)
    set inputs=1
    quit $$$OK
}

/// Deletes the TESTZONE row only, never the extent.
ClassMethod ResetState() As %Status
{
    if '##class(BasketRisk.Humidity.ZoneState).ZoneIdIdxExists(..#ZONE) quit $$$OK
    quit ##class(BasketRisk.Humidity.ZoneState).ZoneIdIdxDelete(..#ZONE)
}

/// Records the request and answers from the script. The real Operation is never called.
Method SendRequestSync(pTargetDispatchName As %String, pRequest As %Library.Persistent, ByRef pResponse As %Library.Persistent, pTimeout As %Numeric = -1, pDescription As %String = "") As %Status
{
    do ..Sent.Insert(pRequest.Action_" "_pRequest.Hour_" "_pRequest.Level)
    set answer="1"
    if ..Answers.Count()>0 {
        set answer=..Answers.GetAt(1)
        do ..Answers.RemoveAt(1)
    }
    if answer="none" {
        set pResponse=""
        quit $$$OK
    }
    set response=##class(BasketRisk.Issue.Response).%New()
    set response.Ok=+answer
    set response.Uid=..#UID
    set response.Message="probe"
    set pResponse=response
    quit $$$OK
}

}
