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
/// Since plan 02-09 (G-02-2) it also tracks the zone's peak RH, peak hour and critical episode
/// count with Rule.Track and compares them with peak_rh, peak_hour and critical_episodes.
/// The zone temperature of each hour is the zone's sensor reading (Zones.TempAt, D-07); the key
/// was regenerated on the same readings (D-11). A missing reading fails the run.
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
        set run=runs.%Get(r),today=run.%Get("today")_" until "_run.%Get("until"),n=run.%Get("hours")
        kill ha,hc,hb,applied,issueLevel,act,pk,ph,ep
        set cnt=0,missing=0
        for z=1:1:$listlength(zones) set (ha(z),hc(z),hb(z),ep(z))=0,(applied(z),issueLevel(z),pk(z),ph(z))=""
        for i=0:1:n-1 {
            for z=1:1:$listlength(zones) {
                set zid=$listget(zones,z)
                do ##class(BasketRisk.Humidity.Zones).Get(zid,.tConstant,.tdBase,.factor)
                if '##class(BasketRisk.Humidity.Zones).TempAt(zid,times.%Get(i),.tZone) {
                    do $$$AssertTrue(0,"run "_today_": no sensor reading for "_zid_" at "_times.%Get(i))
                    set missing=1
                    quit
                }
                set rh=##class(BasketRisk.Humidity.Risk).Rh(dew.%Get(i),tZone,factor,tdBase)
                // ByRef takes whole variables, so the per-zone counters travel through three scalars
                set a=ha(z),c=hc(z),b=hb(z)
                set desired=##class(BasketRisk.Humidity.Rule).Evaluate(rh,applied(z),.a,.c,.b,alertTh,critTh,hours,toClose,grace)
                set ha(z)=a,hc(z)=c,hb(z)=b
                // Track runs before applied(z) moves: applied(z) is the previous rule level
                set p=pk(z),h=ph(z),e=ep(z)
                do ##class(BasketRisk.Humidity.Rule).Track(rh,times.%Get(i),applied(z),desired,.p,.h,.e)
                set pk(z)=p,ph(z)=h,ep(z)=e
                set action=##class(BasketRisk.Humidity.Rule).Action(applied(z),desired)
                if action'="" {
                    set cnt=cnt+1,act(cnt)=$listbuild(times.%Get(i),zid,action,desired,rh,pk(z),ph(z),ep(z))
                    set applied(z)=desired
                    if desired'="" set issueLevel(z)=desired
                }
            }
            quit:missing
        }
        continue:missing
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
            do ..AssertPeak($listget(got,6),$listget(got,7),$listget(got,8),e,tag)
        }
        set final=run.%Get("final")
        for z=1:1:final.%Size() {
            set f=final.%Get(z-1)
            do $$$AssertEquals(applied(z),f.%Get("level"),"run "_today_" final level of "_f.%Get("zone"))
            do $$$AssertEquals(issueLevel(z),f.%Get("issue_level"),"run "_today_" final issue level of "_f.%Get("zone"))
            do ..AssertPeak(pk(z),ph(z),ep(z),f,"run "_today_" final of "_f.%Get("zone")_": ")
        }
    }
}

/// Compares a peak RH (within 1E-6, or both empty when the key has null), its hour and the
/// critical episode count with the key entry (a transition or a final entry).
Method AssertPeak(peakRh As %String, peakHour As %String, episodes As %Integer, entry As %DynamicObject, tag As %String)
{
    do $$$AssertEquals(episodes,entry.%Get("critical_episodes"),tag_"critical episodes")
    do $$$AssertEquals(peakHour,entry.%Get("peak_hour"),tag_"peak hour")
    if entry.%GetTypeOf("peak_rh")="null" {
        do $$$AssertEquals(peakRh,"",tag_"no peak RH")
    } else {
        do $$$AssertTrue((peakRh'="")&&($zabs(peakRh-entry.%Get("peak_rh"))<=0.000001),tag_"peak RH "_peakRh_" vs "_entry.%Get("peak_rh"))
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

/// Like Feed, but also runs Rule.Track on every sample (before the level moves, as the Process
/// does) and returns $listbuild(peakRh, peakHour, episodes) after the last sample. The hour
/// labels are h1, h2, ... so a test can name the hour of the peak.
ClassMethod FeedTrack(values As %List, alertTh As %Double, critTh As %Double, hours As %Integer, toClose As %Integer, grace As %String) As %List
{
    set (ha,hc,hb,episodes)=0,(level,peakRh,peakHour)=""
    for i=1:1:$listlength(values) {
        set rh=$listget(values,i)
        set new=##class(BasketRisk.Humidity.Rule).Evaluate(rh,level,.ha,.hc,.hb,alertTh,critTh,hours,toClose,grace)
        do ##class(BasketRisk.Humidity.Rule).Track(rh,"h"_i,level,new,.peakRh,.peakHour,.episodes)
        set level=new
    }
    quit $listbuild(peakRh,peakHour,episodes)
}

/// Two critical entries are two episodes; the peak is the first of two equal maxima (tie: the
/// earlier hour stays). RH 61, 61, 55, 61, 61, 45, 45.
Method TestEpisodesCountEntries()
{
    do $$$AssertEquals(..FeedTrack($listbuild(61,61,55,61,61,45,45),50,60,2,2,"keep"),$listbuild(61,"h2",2),"two episodes, peak 61 at h2")
}

/// A dip below critical during the close wait keeps the level (GRACE=keep): one episode.
Method TestGraceKeepIsOneEpisode()
{
    do $$$AssertEquals(..FeedTrack($listbuild(61,61,45,61,61),50,60,2,2,"keep"),$listbuild(61,"h2",1),"one episode, the level stays critical through the dip")
}

/// A single hour at or above 60 that does not reach the N-hour rule is no episode and no peak.
Method TestNoCriticalNoPeak()
{
    do $$$AssertEquals(..FeedTrack($listbuild(55,55,61,55),50,60,2,2,"keep"),$listbuild("","",0),"the 61 hour is at alert level: no episode, no peak")
}

/// Alert-level hours never count for the peak, even above the critical threshold.
Method TestPeakIgnoresAlertLevelHours()
{
    do $$$AssertEquals(..FeedTrack($listbuild(61,61,55,65,55),50,60,2,2,"keep"),$listbuild(61,"h2",1),"the single 65 hour is at alert level, the peak stays 61 at h2")
}

/// Close and reopen do not reset peak and count (only the replay reset does, A5).
Method TestPeakAndCountSurviveClose()
{
    do $$$AssertEquals(..FeedTrack($listbuild(61,61,45,45,51,51),50,60,2,2,"keep"),$listbuild(61,"h2",1),"after the close and the reopen: peak 61 at h2, 1 episode")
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
