/// The chain from a recorded weather hour to one SCO issue, offline: Weather -> Process.Step (Zones,
/// Embedded Python Risk, Rule, ZoneState) -> Operation. The test zone TESTZONE uses the DOCK inputs and
/// the test issue prefix, so no real zone state and no real humidity issue is touched. The issue itself
/// lands on the real zone ISSUEZONE under the test prefix. Settings are the decided ones
/// (50 / 60 / 2 / 2) and are passed explicitly; the order window and the expected impact counts are
/// read from data/zone-expected.json (03-04).
///
/// The tracer on the recorded weather takes the DOCK sensor reading of each hour (D-07, D-11). The
/// synthetic sequences have hours without readings and use the constant DOCK temperature of
/// Zones.Get; DOCK RH by outside dew point at that temperature: 3 -> 48.83, 6 -> 57.74, 7 -> 61.02.
///
/// A repeated hour is silent once its action is applied and is sent again while it is not, and the
/// Process reports such a sample as Pending (D-31). The Pending tests go through
/// BasketRisk.TestSupport.RetryProcessProbe, which touches TESTZONE only and no SCO issue.
Class BasketRisk.Test.PipelineTest Extends %UnitTest.TestCase
{

Parameter PREFIX = "BasketRisk-test-humidity-";

Parameter SOURCE = "BasketRisk-test";

Parameter ZONE = "TESTZONE";

/// The zone the issue is written for. The Operation needs a zone that exists in BasketRiskZone for
/// the impact chain (D-24); the ZoneState stays on ZONE so the real DOCK state is never touched.
Parameter ISSUEZONE = "DOCK";

Parameter ASOF = "2026-12-11";

/// Zone answer key written by plan 03-04.
Parameter ZONEKEY = "/tmp/basketrisk-data/zone-expected.json";

/// Answer key written by plan 02-04 (copied into the container by scripts/run_tests.sh).
Parameter KEY = "/tmp/basketrisk-data/humidity-expected.json";

Method OnBeforeAllTests() As %Status
{
    do ..Clean()
    quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    do ..Clean()
    quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    do ..Clean()
    quit $$$OK
}

/// Removes the TESTZONE state row (by the unique index only) and every test issue.
ClassMethod Clean()
{
    do ##class(BasketRisk.Humidity.ZoneState).ZoneIdIdxDelete(..#ZONE)
    set req=##class(BasketRisk.Issue.Request).%New()
    set req.Action="reset"
    do ##class(BasketRisk.Issue.Operation).Apply(req,.resp,..#PREFIX,..#SOURCE,..ZoneRun()."window_days")
}

/// The run of the zone key whose today is ASOF, or "".
ClassMethod ZoneRun() As %DynamicObject
{
    set key=##class(%DynamicAbstractObject).%FromJSONFile(..#ZONEKEY)
    set runs=key.runs.%GetIterator()
    while runs.%GetNext(.i,.run) {
        if run.today=..#ASOF return run
    }
    quit ""
}

/// One Step for the test zone with the DOCK inputs and the decided settings. The zone temperature
/// is tZone when given, else the constant DOCK temperature.
ClassMethod Step(hour As %String, tdOut As %Double, Output request As BasketRisk.Issue.Request, tZone As %Double = "") As %Status
{
    do ##class(BasketRisk.Humidity.Zones).Get("DOCK",.tConstant,.tdBase,.factor)
    set temperature=$select(tZone="":tConstant,1:tZone)
    quit ##class(BasketRisk.Humidity.Process).Step(..#ZONE,temperature,tdBase,factor,hour,tdOut,50,60,2,2,..#ASOF,.request)
}

/// Step, then apply the request for ISSUEZONE through the Operation with the test prefix and mark it
/// applied on the state of ZONE when the Operation answered Ok. Returns the action sent, or "none".
ClassMethod Feed(hour As %String, tdOut As %Double, Output resp As BasketRisk.Issue.Response, tZone As %Double = "") As %String
{
    set resp=""
    set sc=..Step(hour,tdOut,.request,tZone)
    if $$$ISERR(sc) quit "error: "_$system.Status.GetErrorText(sc)
    if '$isobject(request) quit "none"
    set request.ZoneId=..#ISSUEZONE
    do ##class(BasketRisk.Issue.Operation).Apply(request,.resp,..#PREFIX,..#SOURCE,..ZoneRun()."window_days")
    if resp.Ok do ##class(BasketRisk.Humidity.Process).MarkApplied(..#ZONE,request.Level,resp.Uid)
    quit request.Action
}

/// Number of SC_Data.Issue rows for a uid; severity, urgency and status of the first row land in row().
ClassMethod Rows(uid As %String, Output row) As %Integer
{
    kill row
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT severity, urgency, status FROM SC_Data.Issue WHERE uid = ?")
    set rs=statement.%Execute(uid)
    set n=0
    while rs.%Next() {
        set n=n+1
        if n=1 {
            set row("severity")=rs.%Get("severity")
            set row("urgency")=rs.%Get("urgency")
            set row("status")=rs.%Get("status")
        }
    }
    quit n
}

/// issueData of one uid ("" when there is no row) and the status of the row in status (G-02-2).
ClassMethod IssueData(uid As %String, Output status As %String) As %String
{
    set status=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT issueData, status FROM SC_Data.Issue WHERE uid = ?")
    set rs=statement.%Execute(uid)
    if 'rs.%Next() quit ""
    set status=rs.%Get("status")
    quit rs.%Get("issueData")
}

/// Asserts the PEAK part in the issueData of one uid. peakRh "" means no peak: no PEAK part.
/// peakHour is yyyy-mm-ddThh:00Z; the part shows it as month, day and hour.
Method AssertIssuePeak(uid As %String, peakRh As %String, peakHour As %String, episodes As %Integer, tag As %String)
{
    set text=..IssueData(uid,.status)
    do $$$AssertTrue(text[($char(9656)_" STATUS: "),tag_": there are details")
    if peakRh="" {
        do $$$AssertEquals(episodes,0,tag_": a zone without a peak has no episode")
        do $$$AssertTrue('(text["PEAK: "),tag_": no PEAK part: "_text)
    } else {
        set day=$piece("Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec",",",+$extract(peakHour,6,7))_" "_+$extract(peakHour,9,10)
        set part=" "_$char(9656)_" PEAK: "_peakRh_"% on "_day_" "_$extract(peakHour,12,16)_", "_episodes_" critical episode"_$select(episodes=1:"",1:"s")_" "_$char(9656)
        do $$$AssertTrue(text[part,tag_": '"_part_"' in "_text)
    }
}

/// Asserts that the issueData of one uid carries the affected lot and order counts of ISSUEZONE in
/// the zone key.
Method AssertIssueImpact(uid As %String, tag As %String)
{
    set text=..IssueData(uid,.status)
    set zones=..ZoneRun().zones.%GetIterator()
    while zones.%GetNext(.i,.entry) {
        if entry.zone'=..#ISSUEZONE continue
        do $$$AssertTrue(text[("EXPOSED: "_entry.lots_" lot"),tag_": lots in "_text)
        do $$$AssertTrue(text[("ORDERS AT RISK: "_entry.orders_" "),tag_": affected orders in "_text)
        return
    }
    do $$$AssertTrue(0,tag_": the zone key has no entry for "_..#ISSUEZONE)
}

/// The first DOCK transition of the first run with today = 2026-12-11 in the answer key, as
/// $listbuild(hour, action, level). Both runs of the key have that today and differ only in the
/// replay-until hour, so they share their first hours.
ClassMethod FirstDockTransition() As %List
{
    set stream=##class(%Stream.FileCharacter).%New()
    set sc=stream.LinkToFile(..#KEY)
    if $$$ISERR(sc) quit ""
    set key={}.%FromJSON(stream)
    set runs=key.runs.%GetIterator()
    while runs.%GetNext(,.run) {
        if run.today'=..#ASOF continue
        set items=run.transitions.%GetIterator()
        while items.%GetNext(,.item) {
            if item.zone="DOCK" return $listbuild(item.hour,item.action,item.level)
        }
    }
    quit ""
}

/// A recorded hour read over HTTP from weather-mock reaches SCO as one issue at the answer key's hour.
Method TestTracerWeatherToIssue()
{
    set expected=..FirstDockTransition()
    do $$$AssertTrue(expected'="","the answer key has a DOCK transition for 2026-12-11")
    set sc=##class(BasketRisk.Humidity.Weather).Coordinates(.lat,.lon)
    do $$$AssertEquals($$$ISOK(sc),1,"coordinates are read")
    set sc=##class(BasketRisk.Humidity.Weather).Fetch(##class(BasketRisk.Humidity.Weather).#MOCKURL,lat,lon,"",.hourly)
    do $$$AssertEquals($$$ISOK(sc),1,"the recorded weather is fetched from the mock: "_$select($$$ISERR(sc):$system.Status.GetErrorText(sc),1:"ok"))
    if ($$$ISERR(sc))||(expected="") quit
    set found=0
    set size=hourly.time.%Size()
    for cursor=0:1:size-1 {
        set sc=##class(BasketRisk.Humidity.Weather).Sample(hourly,cursor,.hour,.tempOut,.dewOut)
        if '##class(BasketRisk.Humidity.Zones).TempAt("DOCK",hour,.tZone) {
            do $$$AssertTrue(0,"no DOCK sensor reading at "_hour)
            quit
        }
        set action=..Feed(hour,dewOut,.resp,tZone)
        if action="none" continue
        set found=1
        do $$$AssertEquals(hour,$listget(expected,1),"the first request is at the answer key's hour")
        do $$$AssertEquals(action,"open","the first action is open")
        do $$$AssertEquals(action,$listget(expected,2),"the action matches the answer key")
        do $$$AssertEquals(resp.Ok,1,"the Operation answers Ok: "_resp.Message)
        quit
    }
    do $$$AssertTrue(found,"a request appeared in the recorded hours")
    set uid=..#PREFIX_..#ISSUEZONE
    do $$$AssertEquals(..Rows(uid,.r),1,"exactly one issue for the test zone")
    do $$$AssertEquals(r("severity"),2,"alert severity")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.AppliedLevel,$listget(expected,3),"the applied level is the key's level")
    do $$$AssertEquals(state.IssueUid,uid,"the state remembers the issue uid")
}

/// Open, raise, lower and close on one issue, with the Operation's severity at each step.
Method TestSyntheticSequence()
{
    set uid=..#PREFIX_..#ISSUEZONE
    set hours=$listbuild("2030-01-01T00:00","2030-01-01T01:00","2030-01-01T02:00","2030-01-01T03:00","2030-01-01T04:00","2030-01-01T05:00","2030-01-01T06:00")
    set dews=$listbuild(6,6,7,7,6,3,3)
    set actions=$listbuild("none","open","none","raise","lower","none","close")
    set severities=$listbuild("",2,2,3,2,2,2)
    for i=1:1:7 {
        set got=..Feed($list(hours,i),$list(dews,i),.resp)
        do $$$AssertEquals(got,$list(actions,i),"hour "_(i-1)_" action")
        if got'="none" do $$$AssertEquals(resp.Ok,1,"hour "_(i-1)_" Ok: "_resp.Message)
        set n=..Rows(uid,.r)
        if i=1 {
            do $$$AssertEquals(n,0,"no issue before the event")
            continue
        }
        do $$$AssertEquals(n,1,"one issue after hour "_(i-1))
        do $$$AssertEquals(r("severity"),$list(severities,i),"severity after hour "_(i-1))
        do $$$AssertEquals(r("urgency"),$list(severities,i),"urgency after hour "_(i-1))
    }
    do $$$AssertEquals(r("status"),"closed","the issue is closed at the end")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.AppliedLevel,"","the applied level is empty after the close")
}

/// Once the action is applied, a second Step with the same hour sends nothing and leaves the counters
/// alone. The MarkApplied before the repeat is what makes it silent: an unapplied action is sent again
/// for its hour (WR-01, TestRepeatedHourResendsUnapplied).
Method TestRepeatedHourIgnored()
{
    do ..Step("2030-01-01T00:00",6,.request)
    do ..Step("2030-01-01T01:00",6,.request)
    do $$$AssertTrue($isobject(request),"the second hour opens")
    quit:'$isobject(request)
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Process).MarkApplied(..#ZONE,request.Level,"x"),"the open is applied")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    set before=state.HoursAlert
    set sc=..Step("2030-01-01T01:00",6,.again)
    do $$$AssertEquals($$$ISOK(sc),1,"the repeated hour is accepted")
    do $$$AssertEquals($isobject(again),0,"the repeated hour sends nothing")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.HoursAlert,before,"the counter did not move")
    set sc=..Step("2030-01-01T00:00",6,.older)
    do $$$AssertEquals($isobject(older),0,"an earlier hour sends nothing")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.HoursAlert,before,"an earlier hour does not move the counter")
}

/// Every saved field of the test zone's row as one comparable text.
ClassMethod Saved() As %String
{
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    set text=""
    for name="Level","AppliedLevel","HoursAlert","HoursCritical","HoursBelow","LastHour","LastRh","Since","IssueUid","PeakRh","PeakHour","CriticalEpisodes" {
        set text=text_name_"="_$property(state,name)_"|"
    }
    quit text
}

/// An RH of a request as comparable text; empty stays empty.
ClassMethod Rounded(rh As %String) As %String
{
    quit $select(rh="":"",1:$justify(rh,0,6))
}

/// Without MarkApplied the same hour sends the same request again, built from the saved state, and
/// changes no saved field (D-31, WR-01). Dew point 6 opens at alert (no peak), 7 at critical (with a
/// peak and an episode).
Method TestRepeatedHourResendsUnapplied()
{
    for dew=6,7 {
        do ..Clean()
        set tag="dew "_dew
        do ..Step("2030-01-01T00:00",dew,.request)
        do ..Step("2030-01-01T01:00",dew,.first)
        do $$$AssertTrue($isobject(first),tag_": the second hour opens")
        continue:'$isobject(first)
        set before=..Saved()
        set sc=..Step("2030-01-01T01:00",dew,.again)
        do $$$AssertStatusOK(sc,tag_": the repeated hour is accepted")
        do $$$AssertTrue($isobject(again),tag_": the unapplied action is sent again")
        do $$$AssertEquals(..Saved(),before,tag_": no saved field changed")
        continue:'$isobject(again)
        for name="Action","ZoneId","Level","Hour","Since","AsOf","PeakHour","CriticalEpisodes" {
            do $$$AssertEquals($property(again,name),$property(first,name),tag_": "_name)
        }
        for name="Rh","PeakRh" {
            do $$$AssertEquals(..Rounded($property(again,name)),..Rounded($property(first,name)),tag_": "_name)
        }
    }
}

/// Feeds one replay sample without reset (dew point 7) to a probe Process and returns the Pending of
/// its answer, or the error text.
ClassMethod Answer(probe As BasketRisk.TestSupport.RetryProcessProbe, hour As %String) As %String
{
    set sample=##class(BasketRisk.Humidity.Sample).%New()
    set sample.Hour=hour
    set sample.DewPointOut=7
    set sample.Reset=0
    set sample.AsOf=..#ASOF
    set sample.Mode="replay"
    set sc=probe.OnRequest(sample,.response)
    if $$$ISERR(sc) quit "error: "_$system.Status.GetErrorText(sc)
    quit response.Pending
}

/// The Process answers Pending 1 while an action of the sample is not in place in SCO, whether the
/// Operation refused it or did not answer, and 0 when there is nothing to send or it was applied
/// (D-31).
Method TestPendingFlag()
{
    set probe=##class(BasketRisk.TestSupport.RetryProcessProbe).%New("BasketRisk.TestSupport.RetryProbe")
    do $$$AssertTrue($isobject(probe),"the probe is created")
    quit:'$isobject(probe)
    do probe.Answers.Insert("0")
    do probe.Answers.Insert("1")
    do $$$AssertEquals(..Answer(probe,"2030-01-01T00:00"),0,"a first hot hour sends nothing: not pending")
    do $$$AssertEquals(..Answer(probe,"2030-01-01T01:00"),1,"a refused action is pending")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.AppliedLevel,"","nothing is applied after the refusal")
    do $$$AssertEquals(..Answer(probe,"2030-01-01T01:00"),0,"the same hour is sent again and applied")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.AppliedLevel,"critical","the applied level is the request's level")
    do $$$AssertEquals(..Answer(probe,"2030-01-01T01:00"),0,"once applied the hour is not pending")
    do $$$AssertEquals(probe.Sent.Count(),2,"two requests reached the Operation")
    do $$$AssertEquals(probe.Sent.GetAt(1),"open 2030-01-01T01:00 critical","the refused request")
    do $$$AssertEquals(probe.Sent.GetAt(2),"open 2030-01-01T01:00 critical","the same request again")

    do ..Clean()
    set silent=##class(BasketRisk.TestSupport.RetryProcessProbe).%New("BasketRisk.TestSupport.RetryProbe")
    do silent.Answers.Insert("none")
    do $$$AssertEquals(..Answer(silent,"2030-01-01T00:00"),0,"nothing to send yet")
    do $$$AssertEquals(..Answer(silent,"2030-01-01T01:00"),1,"an unanswered call is pending")
}

/// A Portal edit the rule cannot work with fails the sample with an error and sends nothing, so the
/// Service keeps the hour; the decided values pass (review WR-01).
Method TestInvalidSettingsFailTheSample()
{
    set process=##class(BasketRisk.Humidity.Process).%New("BasketRisk.Humidity.Process")
    do $$$AssertEquals(process.AlertThreshold_"/"_process.CriticalThreshold_"/"_process.ConsecutiveHours_"/"_process.HoursToClose,"50/60/2/2","the decided values are the defaults")
    do $$$AssertStatusOK(process.CheckSettings(50,60,2,2),"the decided values pass")
    do $$$AssertStatusOK(process.CheckSettings(50,50,1,1),"an equal critical threshold passes")
    do $$$AssertStatusNotOK(process.CheckSettings(50,60,0,2),"ConsecutiveHours 0 is refused")
    do $$$AssertStatusNotOK(process.CheckSettings(50,60,"",2),"an empty ConsecutiveHours is refused")
    do $$$AssertStatusNotOK(process.CheckSettings(50,60,-1,2),"a negative ConsecutiveHours is refused")
    do $$$AssertStatusNotOK(process.CheckSettings(50,60,2,0),"HoursToClose 0 is refused")
    do $$$AssertStatusNotOK(process.CheckSettings(50,60,2.5,2),"a fractional ConsecutiveHours is refused")
    do $$$AssertStatusNotOK(process.CheckSettings(60,50,2,2),"a critical threshold below the alert one is refused")
    do $$$AssertStatusNotOK(process.CheckSettings("",60,2,2),"an empty AlertThreshold is refused")
    do $$$AssertStatusNotOK(process.CheckSettings(50,"abc",2,2),"a non-numeric CriticalThreshold is refused")

    set probe=##class(BasketRisk.TestSupport.RetryProcessProbe).%New("BasketRisk.TestSupport.RetryProbe")
    set probe.ConsecutiveHours=0
    do $$$AssertTrue($extract(..Answer(probe,"2030-01-01T00:00"),1,6)="error:","a sample with ConsecutiveHours 0 is an error")
    do $$$AssertEquals(probe.Sent.Count(),0,"nothing reaches the Operation")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.LastHour,"","the zone state is untouched")
}

/// Without MarkApplied the next hour sends the same action again.
Method TestFailedApplyIsRetried()
{
    do ..Step("2030-01-01T00:00",6,.request)
    do $$$AssertEquals($isobject(request),0,"the first hour is only a streak of one")
    do ..Step("2030-01-01T01:00",6,.request)
    do $$$AssertEquals($isobject(request),1,"the second hour asks to open")
    do $$$AssertEquals(request.Action,"open","action open")
    // no MarkApplied: the Operation "failed"
    do ..Step("2030-01-01T02:00",6,.again)
    do $$$AssertEquals($isobject(again),1,"the next hour asks again")
    do $$$AssertEquals(again.Action,"open","action open again")
    do ##class(BasketRisk.Humidity.Process).MarkApplied(..#ZONE,again.Level,"x")
    do ..Step("2030-01-01T03:00",6,.after)
    do $$$AssertEquals($isobject(after),0,"nothing to send once applied")
}

/// The peak and the critical episode count follow the critical-level hours, reach the zone's one
/// issue on open, raise and lower, are written before the close and survive the reopen (G-02-2).
/// Hours 0 to 10 with dew points 6, 6, 7, 7, 6, 7, 7, 3, 3, 6, 6 (DOCK inputs).
Method TestPeakAndEpisodesReachTheIssue()
{
    set uid=..#PREFIX_..#ISSUEZONE
    set dews=$listbuild(6,6,7,7,6,7,7,3,3,6,6)
    set actions=$listbuild("none","open","none","raise","lower","none","raise","none","close","none","open")
    set peakHour="2030-01-01T03:00Z"
    for i=1:1:11 {
        set hour="2030-01-01T"_$extract(100+i-1,2,3)_":00"
        set got=..Feed(hour,$list(dews,i),.resp)
        do $$$AssertEquals(got,$list(actions,i),"hour "_(i-1)_" action")
        if got'="none" do $$$AssertEquals(resp.Ok,1,"hour "_(i-1)_" Ok: "_resp.Message)
        if i=2 {
            do ..AssertIssuePeak(uid,"","",0,"after the open")
            do ..AssertIssueImpact(uid,"after the open")
            set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
            do $$$AssertEquals(state.PeakRh,"","no peak RH in the state after the open")
            do $$$AssertEquals(state.PeakHour,"","no peak hour in the state after the open")
        } elseif (i=4)||(i=5) {
            do ..AssertIssuePeak(uid,"61.0",peakHour,1,"after hour "_(i-1))
        } elseif i=7 {
            do ..AssertIssuePeak(uid,"61.0",peakHour,2,"after the second raise")
        } elseif i=9 {
            do ..AssertIssuePeak(uid,"61.0",peakHour,2,"after the close")
            set text=..IssueData(uid,.status)
            do $$$AssertEquals(status,"closed","the issue is closed")
            // the last change before the close was the raise of hour 6
            set head=$char(9656)_" STATUS: critical, "
            do $$$AssertEquals($extract(text,1,$length(head)),head,"the closed issue keeps the level of its last change")
            for part=" RH since "," UTC (checked ","EXPOSED: ","ORDERS AT RISK: " do $$$AssertTrue(text[part,"the closed issue keeps '"_part_"'")
            do ..AssertIssueImpact(uid,"after the close")
            set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
            do $$$AssertEquals(state.AppliedLevel,"","the applied level is empty after the close")
            do $$$AssertEquals(state.CriticalEpisodes,2,"the state keeps 2 episodes after the close")
            do $$$AssertEquals(state.PeakHour,"2030-01-01T03:00","the state keeps the peak hour after the close")
        } elseif i=11 {
            do $$$AssertEquals(..Rows(uid,.r),1,"one row for the uid after the reopen")
            do $$$AssertEquals(r("status"),"open","the same issue is open again")
            do ..AssertIssuePeak(uid,"61.0",peakHour,2,"after the reopen")
        }
    }
}

/// The same hour sent twice neither counts a second episode nor moves the peak.
Method TestRepeatedHourDoesNotCountTwice()
{
    do ..Step("2030-01-01T00:00",7,.request)
    do ..Step("2030-01-01T01:00",7,.request)
    do $$$AssertTrue($isobject(request),"the second hot hour opens at critical")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.CriticalEpisodes,1,"one episode")
    do $$$AssertEquals(state.PeakHour,"2030-01-01T01:00","the peak is at the second hour")
    do $$$AssertEquals($isobject(request)&&(request.CriticalEpisodes=1)&&(request.PeakHour="2030-01-01T01:00"),1,"the request carries the count and the peak hour")
    do ..Step("2030-01-01T01:00",7,.again)
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.CriticalEpisodes,1,"the repeated hour does not count again")
    do $$$AssertEquals(state.PeakHour,"2030-01-01T01:00","the repeated hour does not move the peak")
}

/// After Clean the zone starts without a peak and with no episode, as after the replay reset.
Method TestFreshStateHasNoPeak()
{
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.CriticalEpisodes,0,"no episode on a fresh state")
    do $$$AssertEquals(state.PeakHour,"","no peak hour on a fresh state")
    do $$$AssertEquals(state.PeakRh,"","no peak RH on a fresh state")
}

}
