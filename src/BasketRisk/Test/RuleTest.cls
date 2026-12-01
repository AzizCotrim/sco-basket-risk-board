/// Proves BasketRisk.Humidity.Rule against the answer key data/humidity-expected.json, which an
/// independent oracle (scripts/humidity_oracle.py) wrote before this rule existed (D-25).
/// scripts/run_tests.sh copies data/ to /tmp/basketrisk-data/ in the container.
Class BasketRisk.Test.RuleTest Extends %UnitTest.TestCase
{

/// Opens a JSON file from the container data directory as a dynamic object.
ClassMethod Load(name As %String) As %DynamicObject
{
    set stream=##class(%Stream.FileCharacter).%New()
    set sc=stream.LinkToFile("/tmp/basketrisk-data/"_name)
    if $$$ISERR(sc) quit ""
    quit {}.%FromJSON(stream)
}

/// Replays the recorded hours of every run of the answer key through Zones + Risk + Rule and
/// compares every transition (hour, zone, action, level, RH within 1E-6) and the final state.
Method TestAnswerKeyReplay()
{
    set key=..Load("humidity-expected.json")
    set weather=..Load("weather-replay.json")
    do $$$AssertTrue($isobject(key)&&$isobject(weather),"answer key and weather file load")
    quit:'($isobject(key)&&$isobject(weather))
    set settings=key.%Get("settings")
    set alertTh=settings.%Get("alert_threshold"),critTh=settings.%Get("critical_threshold")
    set hours=settings.%Get("consecutive_hours"),toClose=settings.%Get("hours_to_close")
    set grace=settings.%Get("grace")
    set times=weather.%Get("hourly").%Get("time"),dew=weather.%Get("hourly").%Get("dew_point_2m")
    set zones=##class(BasketRisk.Humidity.Zones).List()
    set runs=key.%Get("runs")
    for r=0:1:runs.%Size()-1 {
        set run=runs.%Get(r),today=run.%Get("today"),n=run.%Get("hours")
        kill ha,hc,hb,applied,issueLevel,act
        set cnt=0
        for z=1:1:$listlength(zones) set (ha(z),hc(z),hb(z))=0,(applied(z),issueLevel(z))=""
        for i=0:1:n-1 {
            for z=1:1:$listlength(zones) {
                set zid=$listget(zones,z)
                do ##class(BasketRisk.Humidity.Zones).Get(zid,.tZone,.tdBase,.factor)
                set rh=##class(BasketRisk.Humidity.Risk).Rh(dew.%Get(i),tZone,factor,tdBase)
                // ByRef takes whole variables, so the per-zone counters travel through three scalars
                set a=ha(z),c=hc(z),b=hb(z)
                set desired=##class(BasketRisk.Humidity.Rule).Evaluate(rh,applied(z),.a,.c,.b,alertTh,critTh,hours,toClose,grace)
                set ha(z)=a,hc(z)=c,hb(z)=b
                set action=##class(BasketRisk.Humidity.Rule).Action(applied(z),desired)
                if action'="" {
                    set cnt=cnt+1,act(cnt)=$listbuild(times.%Get(i),zid,action,desired,rh)
                    set applied(z)=desired
                    if desired'="" set issueLevel(z)=desired
                }
            }
        }
        set exp=run.%Get("transitions")
        do $$$AssertEquals(cnt,exp.%Size(),"run "_today_": transition count")
        for k=1:1:exp.%Size() {
            set e=exp.%Get(k-1)
            set got=$get(act(k))
            set tag="run "_today_" transition "_k_": "
            do $$$AssertEquals($listget(got,1),e.%Get("hour"),tag_"hour")
            do $$$AssertEquals($listget(got,2),e.%Get("zone"),tag_"zone")
            do $$$AssertEquals($listget(got,3),e.%Get("action"),tag_"action")
            do $$$AssertEquals($listget(got,4),e.%Get("level"),tag_"level")
            do $$$AssertTrue($zabs($listget(got,5)-e.%Get("rh"))<=0.000001,tag_"RH "_$listget(got,5)_" vs "_e.%Get("rh"))
        }
        set final=run.%Get("final")
        for z=1:1:final.%Size() {
            set f=final.%Get(z-1)
            do $$$AssertEquals(applied(z),f.%Get("level"),"run "_today_" final level of "_f.%Get("zone"))
            do $$$AssertEquals(issueLevel(z),f.%Get("issue_level"),"run "_today_" final issue level of "_f.%Get("zone"))
        }
    }
}

/// Every zone row of the key equals the lookup, and the key's grace equals the recorded answer.
Method TestAnswerKeyZonesMatchLookup()
{
    set key=..Load("humidity-expected.json")
    do $$$AssertTrue($isobject(key),"answer key loads")
    quit:'$isobject(key)
    set zs=key.%Get("zones")
    do $$$AssertEquals(zs.%Size(),$listlength(##class(BasketRisk.Humidity.Zones).List()),"zone count")
    for z=0:1:zs.%Size()-1 {
        set row=zs.%Get(z),id=row.%Get("id")
        do $$$AssertEquals($listget(##class(BasketRisk.Humidity.Zones).List(),z+1),id,"zone order at "_(z+1))
        do $$$AssertEquals(##class(BasketRisk.Humidity.Zones).Get(id,.t,.b,.f),1,id_" is known")
        do $$$AssertEquals(t,row.%Get("t_zone"),id_" zone temperature")
        do $$$AssertEquals(b,row.%Get("td_base"),id_" Td_base")
        do $$$AssertEquals(f,row.%Get("factor"),id_" draft factor")
    }
    do $$$AssertEquals(key.%Get("settings").%Get("grace"),##class(BasketRisk.Humidity.Rule).Grace(),"grace of the key equals Rule.Grace()")
}

/// Feeds a $listbuild of RH values through Evaluate for one zone, applying every desired level
/// at once (as the Process does after the Operation answers OK), and returns the $listbuild of
/// levels after each sample. The settings are arguments, exactly as in production.
ClassMethod Feed(values As %List, alertTh As %Double, critTh As %Double, hours As %Integer, toClose As %Integer, grace As %String) As %List
{
    set (ha,hc,hb)=0,level="",out=""
    for i=1:1:$listlength(values) {
        set level=##class(BasketRisk.Humidity.Rule).Evaluate($listget(values,i),level,.ha,.hc,.hb,alertTh,critTh,hours,toClose,grace)
        set out=out_$listbuild(level)
    }
    quit out
}

/// RH exactly at the threshold counts as at or above it; 49.99 does not.
Method TestBoundaryInclusive()
{
    do $$$AssertEquals(..Feed($listbuild(49.99,50,50),50,60,2,2,"keep"),$listbuild("","","alert"),"49.99, 50.0, 50.0 gives none, none, alert")
}

/// A zone that jumps straight to the critical band opens directly at critical.
Method TestDirectCritical()
{
    do $$$AssertEquals(..Feed($listbuild(45,61,62),50,60,2,2,"keep"),$listbuild("","","critical"),"45, 61, 62 gives none, none, critical")
}

/// Critical lowers to alert as soon as the critical streak breaks while RH stays at or above 50.
Method TestCriticalLowersToAlert()
{
    do $$$AssertEquals(..Feed($listbuild(61,61,55),50,60,2,2,"keep"),$listbuild("","critical","alert"),"61, 61, 55 gives none, critical, alert")
}

/// An alert closes at the second hour below the alert threshold.
Method TestCloseAfterHoursBelow()
{
    do $$$AssertEquals(..Feed($listbuild(52,52,49,49),50,60,2,2,"keep"),$listbuild("","alert","alert",""),"52, 52, 49, 49 gives none, alert, alert, none")
}

/// One hour back at or above 50 resets the below-50 streak.
Method TestBelowStreakResets()
{
    do $$$AssertEquals(..Feed($listbuild(52,52,49,52,49,49),50,60,2,2,"keep"),$listbuild("","alert","alert","alert","alert",""),"52, 52, 49, 52, 49, 49 stays alert until the last value")
}

/// During the close wait the level follows the grace mode. The recorded class answer is keep
/// (02-NOTES.md, GRACE=keep); both modes are asserted through the argument.
Method TestGraceLevel()
{
    do $$$AssertEquals(##class(BasketRisk.Humidity.Rule).Grace(),"keep","the class records the author's GRACE=keep answer")
    do $$$AssertEquals(..Feed($listbuild(61,61,45),50,60,2,2,"keep"),$listbuild("","critical","critical"),"grace keep: critical stays critical at 45")
    do $$$AssertEquals(..Feed($listbuild(61,61,45),50,60,2,2,"alert"),$listbuild("","critical","alert"),"grace alert: critical drops to alert at 45")
}

/// After a close the same zone opens again and Action says open.
Method TestReopenIsOpen()
{
    do $$$AssertEquals(..Feed($listbuild(52,52,49,49,51,51),50,60,2,2,"keep"),$listbuild("","alert","alert","","","alert"),"after a close, 51, 51 gives alert")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Rule).Action("","alert"),"open","Action(none, alert) is open")
}

/// The number of consecutive hours is an argument.
Method TestHoursAdjustable()
{
    do $$$AssertEquals(..Feed($listbuild(51,51,51),50,60,3,2,"keep"),$listbuild("","","alert"),"hours 3: the third 51 gives alert")
}

/// The thresholds are arguments.
Method TestThresholdsAreArguments()
{
    do $$$AssertEquals(..Feed($listbuild(54,54),55,60,2,2,"keep"),$listbuild("",""),"alertTh 55: RH 54 twice stays none")
    do $$$AssertEquals(..Feed($listbuild(54,54),50,60,2,2,"keep"),$listbuild("","alert"),"alertTh 50: the same RH values give alert")
    do $$$AssertEquals(..Feed($listbuild(61,61),50,65,2,2,"keep"),$listbuild("","alert"),"critTh 65: RH 61 twice gives alert, not critical")
}

/// The close time is an argument of its own.
Method TestHoursToCloseAdjustable()
{
    do $$$AssertEquals(..Feed($listbuild(52,52,49,49,49),50,60,2,3,"keep"),$listbuild("","alert","alert","alert",""),"hoursToClose 3: closes at the third hour below 50")
}

/// The seven (applied, desired) pairs.
Method TestActionTable()
{
    set rule="BasketRisk.Humidity.Rule"
    do $$$AssertEquals($classmethod(rule,"Action","",""),"","none to none")
    do $$$AssertEquals($classmethod(rule,"Action","","alert"),"open","none to alert")
    do $$$AssertEquals($classmethod(rule,"Action","","critical"),"open","none to critical")
    do $$$AssertEquals($classmethod(rule,"Action","alert","critical"),"raise","alert to critical")
    do $$$AssertEquals($classmethod(rule,"Action","critical","alert"),"lower","critical to alert")
    do $$$AssertEquals($classmethod(rule,"Action","alert",""),"close","alert to none")
    do $$$AssertEquals($classmethod(rule,"Action","critical",""),"close","critical to none")
}

}
