Include Ensemble

/// The humidity business process: one hourly sample in, one decision per zone out (D-24).
///
/// For every zone it computes the estimated RH with the Embedded Python index (BasketRisk.Humidity.Risk),
/// applies the event rule (BasketRisk.Humidity.Rule), keeps the counters in BasketRisk.Humidity.ZoneState
/// (D-22) and sends BasketRisk.Issue.Operation only state changes: open, raise, lower or close.
///
/// The zones and their numbers come from BasketRisk.Humidity.Zones. The inputs of every zone are
/// resolved before the reset and before any step (ZoneInputs): in replay mode the zone temperature is
/// the sensor reading of the sample hour (03-CONTEXT D-07), in live mode the zone's constant
/// temperature (D-10). With no zones, a reading missing in replay mode, or a soft lot with stock that
/// has no zone link (D-30), the sample fails with an error in the Event Log: no state and no issue
/// changes and the Service keeps the hour (D-17).
///
/// The rule decides the desired level, but the action is computed from the applied level, which moves
/// only after the Operation answered OK. A failed call therefore leaves the applied level alone, and
/// before the last replay hour the next hour sends the action again (D-05, D-20). A sample whose hour
/// is not later than the zone's last hour changes no saved state, so a live poll that sees the same
/// hour twice counts it once (RESEARCH Pitfall 6); a repeat of the last hour sends the action again
/// only while it is unapplied, built from the saved state, and an earlier hour sends nothing. The
/// answer to the Service (BasketRisk.Humidity.SampleResponse) says Pending when a zone failed or an
/// action was not applied, and the Service resends the last hour at the end of the replay until nothing
/// is pending (D-31). Each call to the Operation waits at most SYNCTIMEOUT seconds, and an unanswered
/// call counts as a failed call. The answer also carries ConsecutiveHours, which the Service needs for
/// the live board (D-42). A zone that failed makes the answer say NotEvaluated and the Service sends the
/// hour again (D-43 (5)); Pending alone means an evaluated action is not applied yet (D-31).
///
/// The zone's peak RH over critical-level hours, its hour and its count of critical episodes are kept
/// in the ZoneState with Rule.Track and travel on the requests already sent (G-02-2).
///
/// Thresholds and durations are host settings, editable in the Portal without recompiling (D-23). The
/// defaults are the author's decided values and no other (D-10, D-08).
Class BasketRisk.Humidity.Process Extends Ens.BusinessProcess
{

Parameter SETTINGS = "AlertThreshold:Basic,CriticalThreshold:Basic,ConsecutiveHours:Basic,HoursToClose:Basic,TargetConfigName:Basic";

/// Seconds the Process waits for the Operation to answer one call (the reset and every action).
/// Same value as the Service's wait: SYNC_TIMEOUT_SECONDS=30 (02-NOTES.md, author answer Q2, G-02-3).
Parameter SYNCTIMEOUT = 30;

/// Relative humidity in percent at or above which a zone is at alert.
Property AlertThreshold As %Numeric [ InitialExpression = 50 ];

/// Relative humidity in percent at or above which a zone is critical.
Property CriticalThreshold As %Numeric [ InitialExpression = 60 ];

/// Consecutive hours at or above a threshold before the level is reached.
Property ConsecutiveHours As %Integer [ InitialExpression = 2 ];

/// Consecutive hours below the alert threshold before the issue closes.
Property HoursToClose As %Integer [ InitialExpression = 2 ];

/// The host that writes the SCO issues.
Property TargetConfigName As Ens.DataType.ConfigName [ InitialExpression = "BasketRisk.Issue.Operation" ];

/// One sample: the inputs of every zone, then the optional reset, then every zone in order. A failure
/// of the inputs or of the reset is an error status, so the Service keeps the hour. A failure of one
/// zone is logged, the other zones go on and the answer says Pending (D-31).
Method OnRequest(pRequest As BasketRisk.Humidity.Sample, Output pResponse As BasketRisk.Humidity.SampleResponse) As %Status
{
    set pResponse=##class(BasketRisk.Humidity.SampleResponse).%New()
    set pResponse.HoursNeeded=..ConsecutiveHours
    set sc=..CheckSettings(..AlertThreshold,..CriticalThreshold,..ConsecutiveHours,..HoursToClose)
    if $$$ISERR(sc) {
        $$$LOGERROR("Invalid Process settings for "_pRequest.Hour_": "_$system.Status.GetErrorText(sc))
        quit sc
    }
    set sc=..ZoneInputs(pRequest.Hour,pRequest.Mode,.inputs)
    if $$$ISERR(sc) {
        $$$LOGERROR("Zone inputs for "_pRequest.Hour_": "_$system.Status.GetErrorText(sc))
        quit sc
    }
    if pRequest.Reset {
        set reset=##class(BasketRisk.Issue.Request).%New()
        set reset.Action="reset"
        kill answer
        set sc=..SendRequestSync(..TargetConfigName,reset,.answer,..#SYNCTIMEOUT)
        set sc=##class(BasketRisk.Humidity.Service).Answered(sc,$get(answer),..TargetConfigName,..#SYNCTIMEOUT)
        if $$$ISERR(sc) quit sc
        if '$isobject(answer)||('answer.Ok) {
            quit $$$ERROR($$$GeneralError,"Issue reset failed: "_$select($isobject(answer):answer.Message,1:"no answer"))
        }
        set sc=..ResetState()
        if $$$ISERR(sc) quit sc
    }
    for i=1:1:inputs {
        set zone=$list(inputs(i),1),tZone=$list(inputs(i),2),tdBase=$list(inputs(i),3),factor=$list(inputs(i),4)
        set sc=..Step(zone,tZone,tdBase,factor,pRequest.Hour,pRequest.DewPointOut,..AlertThreshold,..CriticalThreshold,..ConsecutiveHours,..HoursToClose,pRequest.AsOf,.req)
        if $$$ISERR(sc) {
            $$$LOGERROR("Zone "_zone_" at "_pRequest.Hour_": "_$system.Status.GetErrorText(sc))
            set pResponse.Pending=1
            set pResponse.NotEvaluated=1
            continue
        }
        if '$isobject(req) continue
        kill resp
        set sc=..SendRequestSync(..TargetConfigName,req,.resp,..#SYNCTIMEOUT)
        set sc=##class(BasketRisk.Humidity.Service).Answered(sc,$get(resp),..TargetConfigName,..#SYNCTIMEOUT)
        if $$$ISOK(sc),$isobject(resp),resp.Ok {
            set sc=..MarkApplied(zone,req.Level,resp.Uid)
            if $$$ISERR(sc) {
                $$$LOGERROR("Zone "_zone_": could not save the applied level: "_$system.Status.GetErrorText(sc))
                set pResponse.Pending=1
            }
            continue
        }
        set why=$select($$$ISERR(sc):$system.Status.GetErrorText(sc),$isobject(resp):resp.Message,1:"no answer")
        $$$LOGERROR("Zone "_zone_" action "_req.Action_" failed, the next hour retries: "_why)
        set pResponse.Pending=1
    }
    quit $$$OK
}

/// Refuses a Portal-edited setting the rule cannot work with, so a bad edit fails the sample loudly
/// (the Service keeps the hour) instead of opening false issues: the thresholds must be numbers with
/// the critical one not below the alert one, and both durations whole numbers of 1 or more. It checks
/// the values only and never replaces one with another (D-23).
ClassMethod CheckSettings(alert, crit, hours, toClose) As %Status
{
    if ('$isvalidnum(alert))||('$isvalidnum(crit))||(crit<alert) {
        quit $$$ERROR($$$GeneralError,"CriticalThreshold must be a number not below AlertThreshold (got alert="_alert_", critical="_crit_")")
    }
    if (hours'?1.N)||(hours<1)||(toClose'?1.N)||(toClose<1) {
        quit $$$ERROR($$$GeneralError,"ConsecutiveHours and HoursToClose must be whole numbers of 1 or more (got "_hours_" and "_toClose_")")
    }
    quit $$$OK
}

/// The lot to zone link check of the preflight. A seam: a test double answers from a private copy of
/// the link table, so no test has to change the live one (review WR-03).
ClassMethod LinkCheck() As %Status
{
    quit ##class(BasketRisk.Humidity.Exposure).CheckLinks()
}

/// The inputs of every zone for one sample hour (see ZoneInputsFrom), for the zones of
/// BasketRisk.Humidity.Zones.List(). The lot to zone link is checked first
/// (BasketRisk.Humidity.Exposure.CheckLinks): a soft lot with stock and no zone is an error and inputs
/// is 0 (D-30).
ClassMethod ZoneInputs(hour As %String, mode As %String, Output inputs) As %Status
{
    set sc=..LinkCheck()
    if $$$ISERR(sc) {
        kill inputs
        set inputs=0
        quit sc
    }
    quit ..ZoneInputsFrom(##class(BasketRisk.Humidity.Zones).List(),hour,mode,.inputs)
}

/// Resolves the inputs of the given zones for one hour and changes nothing (D-17). On success
/// inputs is the count and inputs(i) is $listbuild(zone, zone temperature, Td_base, draft factor),
/// in the order of zones. In mode "live" there are no sensor readings and the temperature is the
/// zone's constant (D-10); in every other mode it is the sensor reading of the hour (D-07). An empty
/// zone list, an unknown zone or a missing reading is an error and inputs is 0.
ClassMethod ZoneInputsFrom(zones As %List, hour As %String, mode As %String, Output inputs) As %Status
{
    kill inputs
    set inputs=0
    if zones="" quit $$$ERROR($$$GeneralError,"no zones in BasketRiskZone")
    set sc=$$$OK
    for i=1:1:$listlength(zones) {
        set zone=$list(zones,i)
        if '##class(BasketRisk.Humidity.Zones).Get(zone,.tZone,.tdBase,.factor) {
            set sc=$$$ERROR($$$GeneralError,"zone "_zone_" is not in BasketRiskZone")
            quit
        }
        if mode'="live" {
            if '##class(BasketRisk.Humidity.Zones).TempAt(zone,hour,.tZone) {
                set sc=$$$ERROR($$$GeneralError,"no sensor reading for "_zone_" at "_hour)
                quit
            }
        }
        set inputs(i)=$listbuild(zone,tZone,tdBase,factor)
    }
    if $$$ISERR(sc) {
        kill inputs
        set inputs=0
        quit sc
    }
    set inputs=$listlength(zones)
    quit $$$OK
}

/// One zone, one hour. Updates and saves the ZoneState and returns in request the Issue.Request to
/// send, or "" when nothing must be sent. The applied level is NOT touched here (see MarkApplied).
/// An hour that is not later than the zone's last hour saves nothing; when it is that last hour and
/// its action is still unapplied, request is the PendingRequest of the saved state (D-31).
ClassMethod Step(zoneId As %String, tZone As %Double, tdBase As %Double, factor As %Double, hour As %String, tdOut As %Double, alertTh As %Double, critTh As %Double, hours As %Integer, hoursToClose As %Integer, asOf As %String, Output request As BasketRisk.Issue.Request) As %Status
{
    set request=""
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(zoneId)
    // an hour that is not later than the last one changes nothing (Pitfall 6); the last hour itself
    // is sent again while its action is unapplied (D-31)
    if (state.LastHour'="")&&('(hour]state.LastHour)) {
        if (hour=state.LastHour)&&(##class(BasketRisk.Humidity.Rule).Action(state.AppliedLevel,state.Level)'="") {
            set request=..PendingRequest(state,zoneId,asOf)
        }
        quit $$$OK
    }
    set rh=##class(BasketRisk.Humidity.Risk).Rh(tdOut,tZone,factor,tdBase)
    set ha=+state.HoursAlert,hc=+state.HoursCritical,hb=+state.HoursBelow
    set old=state.Level
    set new=##class(BasketRisk.Humidity.Rule).Evaluate(rh,old,.ha,.hc,.hb,alertTh,critTh,hours,hoursToClose,##class(BasketRisk.Humidity.Rule).Grace())
    set state.HoursAlert=ha,state.HoursCritical=hc,state.HoursBelow=hb
    // peak RH, its hour and the critical episode count; old is still the previous rule level (G-02-2).
    // Risk.Rh returns a decimal-typed number but a saved %Double comes back as an IEEE double, so the
    // same RH would compare as higher than the stored peak after a reload and move the tie's hour:
    // Track gets $double(rh), the exact value that is stored.
    set peakRh=state.PeakRh,peakHour=state.PeakHour,episodes=+state.CriticalEpisodes
    do ##class(BasketRisk.Humidity.Rule).Track($double(rh),hour,old,new,.peakRh,.peakHour,.episodes)
    set state.PeakRh=peakRh,state.PeakHour=peakHour,state.CriticalEpisodes=episodes
    if (old="")&&(new'="") set state.Since=hour
    set since=state.Since
    set state.LastHour=hour
    set state.LastRh=rh
    set state.Level=new
    if new="" set state.Since=""
    set action=##class(BasketRisk.Humidity.Rule).Action(state.AppliedLevel,new)
    if action'="" {
        set request=..NewRequest(action,zoneId,new,rh,hour,since,asOf,peakRh,peakHour,episodes)
    }
    quit state.%Save()
}

/// The request of the action a zone has not applied yet, rebuilt from its saved state for its last
/// hour (D-31). Changes and saves nothing. After a close the saved Since is empty; the Operation's
/// close does not use it.
ClassMethod PendingRequest(state As BasketRisk.Humidity.ZoneState, zoneId As %String, asOf As %String) As BasketRisk.Issue.Request
{
    set action=##class(BasketRisk.Humidity.Rule).Action(state.AppliedLevel,state.Level)
    quit ..NewRequest(action,zoneId,state.Level,state.LastRh,state.LastHour,state.Since,asOf,state.PeakRh,state.PeakHour,+state.CriticalEpisodes)
}

/// The one construction of a state change request, for a new hour (Step) and for a resend
/// (PendingRequest), so the two cannot drift.
ClassMethod NewRequest(action As %String, zoneId As %String, level As %String, rh As %Double, hour As %String, since As %String, asOf As %String, peakRh As %Double, peakHour As %String, episodes As %Integer) As BasketRisk.Issue.Request
{
    set request=##class(BasketRisk.Issue.Request).%New()
    set request.Action=action
    set request.ZoneId=zoneId
    set request.Level=level
    set request.Rh=rh
    set request.Hour=hour
    set request.Since=since
    set request.AsOf=asOf
    set request.PeakRh=peakRh
    set request.PeakHour=peakHour
    set request.CriticalEpisodes=episodes
    quit request
}

/// Records that SCO now shows level (empty after a close) for the zone. Called only after the
/// Operation answered OK.
ClassMethod MarkApplied(zoneId As %String, level As %String, uid As %String) As %Status
{
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(zoneId)
    set state.AppliedLevel=level
    set state.IssueUid=uid
    quit state.%Save()
}

/// Clears the state of every zone (a replay restart, D-21).
ClassMethod ResetState() As %Status
{
    quit ##class(BasketRisk.Humidity.ZoneState).%DeleteExtent()
}

}
