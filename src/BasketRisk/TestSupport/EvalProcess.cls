Include Ensemble

/// The humidity Process of the evaluation run (EVAL-01, 06-CONTEXT D-14 and D-24): the real
/// BasketRisk.Humidity.Process with the inherited settings (50, 60, 2, 2) and three seams replaced.
///
/// - One zone only, with the zone constants of the committed answer key (KEY, copied into the container
///   by scripts/run_eval.sh) and the state row of STATEZONE, so no real zone state is read or written.
/// - ResetState deletes only that row.
/// - A request goes to the evaluation Operation and nowhere else, and it names ISSUEZONE: the Operation
///   refuses the hyphen of STATEZONE and the impact chain needs a zone of BasketRiskZone. The issue is
///   kept apart by the uid prefix of BasketRisk.TestSupport.EvalOperation.
///
/// It lives outside BasketRisk.Test because every class there is run as a test case.
Class BasketRisk.TestSupport.EvalProcess Extends BasketRisk.Humidity.Process
{

/// Zone id of the state row of the evaluation.
Parameter STATEZONE = "EVAL-DOCK";

/// Zone the evaluation issue is written for.
Parameter ISSUEZONE = "DOCK";

/// The answer key inside the container.
Parameter KEY = "/tmp/basketrisk-eval/humidity-scenarios.json";

/// Config name of the only host this Process sends to.
Parameter OPERATION = "EvalTest.Issue.Operation";

/// Never the real Operation, also without the item setting.
Property TargetConfigName As Ens.DataType.ConfigName [ InitialExpression = "EvalTest.Issue.Operation" ];

/// One input, STATEZONE, with tempC, tdBaseC and draftFactor of the zone section of the key. No sensor
/// reading and no lot link check. A key that cannot be read is an error and inputs is 0.
ClassMethod ZoneInputs(hour As %String, mode As %String, Output inputs) As %Status
{
    kill inputs
    set inputs=0
    set sc=$$$OK
    try {
        set zone=##class(%DynamicAbstractObject).%FromJSONFile(..#KEY).%Get("zone")
        if (zone.%Get("id")'=..#ISSUEZONE)||'$isvalidnum(zone.%Get("tempC"))||'$isvalidnum(zone.%Get("tdBaseC"))||'$isvalidnum(zone.%Get("draftFactor")) {
            set sc=$$$ERROR($$$GeneralError,"the zone section of the key is not the "_..#ISSUEZONE_" zone")
        } else {
            set inputs(1)=$listbuild(..#STATEZONE,zone.%Get("tempC"),zone.%Get("tdBaseC"),zone.%Get("draftFactor"))
            set inputs=1
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// Deletes the STATEZONE row only, never the extent.
ClassMethod ResetState() As %Status
{
    if '##class(BasketRisk.Humidity.ZoneState).ZoneIdIdxExists(..#STATEZONE) quit $$$OK
    quit ##class(BasketRisk.Humidity.ZoneState).ZoneIdIdxDelete(..#STATEZONE)
}

/// Refuses every target but the evaluation Operation, and names ISSUEZONE on the request. The Process
/// itself keeps STATEZONE for the state it saves.
Method SendRequestSync(pTargetDispatchName As %String, pRequest As %Library.Persistent, ByRef pResponse As %Library.Persistent, pTimeout As %Numeric = -1, pDescription As %String = "") As %Status
{
    if pTargetDispatchName'=..#OPERATION {
        quit $$$ERROR($$$GeneralError,"the evaluation Process sends only to "_..#OPERATION_", not to "_pTargetDispatchName)
    }
    if pRequest.ZoneId=..#STATEZONE set pRequest.ZoneId=..#ISSUEZONE
    quit ##super(pTargetDispatchName,pRequest,.pResponse,pTimeout,pDescription)
}

}
