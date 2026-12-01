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

}
