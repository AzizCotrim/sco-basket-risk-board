/// The humidity history behind "Play the week" (quick 261214-ont, CONTEXT data source):
/// BasketRisk.Briefing.History reads the zone changes of the current replay from the message archive.
/// Collapse and Window are pure and are tested on fixed rows: no table, setting or clock is read.
/// TestLiveBuild needs the bootstrap replay (the board stops at an hour that has a run in the answer
/// key /tmp/basketrisk-data/humidity-expected.json, which run_tests.sh copies). Nothing is written.
Class BasketRisk.Test.BriefingHistoryTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/humidity-expected.json";

/// One archive row as Collapse reads it.
ClassMethod Row(zone As %String, action As %String, level As %String, hour As %String) As %DynamicObject
{
    set row={}
    do row.%Set("zone",zone,"string")
    do row.%Set("action",action,"string")
    do row.%Set("level",level,"string")
    do row.%Set("hour",hour,"string")
    quit row
}

/// The changes as one text, "ZONE level hour" joined with "|".
ClassMethod Text(changes As %DynamicArray) As %String
{
    set text="",separator=""
    set iterator=changes.%GetIterator()
    while iterator.%GetNext(.index,.one) {
        set text=text_separator_one.zone_" "_one.level_" "_one.hour
        set separator="|"
    }
    quit text
}

/// The names of the members of an object, in order, joined with ",".
ClassMethod Keys(object As %DynamicObject) As %String
{
    set keys="",separator=""
    set iterator=object.%GetIterator()
    while iterator.%GetNext(.key,.value) {
        set keys=keys_separator_key
        set separator=","
    }
    quit keys
}

/// A resent action with the same resulting level is collapsed, also with a row of another zone in
/// between; the first row of a zone is always kept.
Method TestCollapse()
{
    set rows=[]
    do rows.%Push(..Row("DOCK","open","alert","2026-11-21T06:00"))
    do rows.%Push(..Row("RECEIVING","open","alert","2026-11-21T08:00"))
    do rows.%Push(..Row("DOCK","open","alert","2026-11-21T09:00"))
    do rows.%Push(..Row("DOCK","raise","critical","2026-11-21T15:00"))
    do rows.%Push(..Row("DOCK","lower","alert","2026-11-21T18:00"))
    do rows.%Push(..Row("DOCK","close","","2026-11-21T20:00"))
    do rows.%Push(..Row("DOCK","close","","2026-11-21T21:00"))
    set sc=##class(BasketRisk.Briefing.History).Collapse(rows,.changes)
    do $$$AssertStatusOK(sc,"the rows collapse")
    return:$$$ISERR(sc)
    do $$$AssertEquals(..Text(changes),"DOCK alert 2026-11-21T06:00|RECEIVING alert 2026-11-21T08:00|DOCK critical 2026-11-21T15:00|DOCK alert 2026-11-21T18:00|DOCK normal 2026-11-21T20:00","the kept rows and their hours")
    do $$$AssertEquals(..Keys(changes.%Get(0)),"zone,hour,level","a change holds nothing else")

    set sc=##class(BasketRisk.Briefing.History).Collapse([],.changes)
    do $$$AssertStatusOK(sc,"no row")
    return:$$$ISERR(sc)
    do $$$AssertEquals(changes.%Size(),0,"no row gives no change")
}

/// close gives normal; open, raise and lower give the row's level. A first row is kept, a close too.
Method TestLevelAfterRow()
{
    for case="open,alert,alert","open,critical,critical","raise,critical,critical","lower,alert,alert","close,,normal" {
        set action=$piece(case,",",1),level=$piece(case,",",2),want=$piece(case,",",3)
        set rows=[]
        do rows.%Push(..Row("DOCK",action,level,"2026-11-21T06:00"))
        set sc=##class(BasketRisk.Briefing.History).Collapse(rows,.changes)
        do $$$AssertStatusOK(sc,action_" "_level)
        continue:$$$ISERR(sc)
        do $$$AssertEquals(..Text(changes),"DOCK "_want_" 2026-11-21T06:00",action_" "_level)
    }
}

/// Fail closed: anything that is not a known change is an error and no change is returned.
Method TestCollapseRefuses()
{
    set good=..Row("DOCK","open","alert","2026-11-21T06:00")
    for case="reset;;2026-11-21T07:00","other;alert;2026-11-21T07:00",";alert;2026-11-21T07:00","open;;2026-11-21T07:00","raise;normal;2026-11-21T07:00","lower;high;2026-11-21T07:00","raise;critical;","raise;critical;2026-11-31T07:00","raise;critical;2026-11-21T24:00","raise;critical;2026-11-21T05:00" {
        set rows=[]
        do rows.%Push(good)
        do rows.%Push(..Row("DOCK",$piece(case,";",1),$piece(case,";",2),$piece(case,";",3)))
        set sc=##class(BasketRisk.Briefing.History).Collapse(rows,.changes)
        do $$$AssertStatusNotOK(sc,"refused: "_case)
        do $$$AssertEquals(changes.%Size(),0,"no change is returned: "_case)
    }
}

/// Start is 00:00 of the first change's day; end is the board hour, else the last change hour.
Method TestWindow()
{
    set changes=[{"zone":"DOCK","hour":"2026-11-21T06:00","level":"alert"},{"zone":"DOCK","hour":"2026-11-23T15:00","level":"critical"}]

    set sc=##class(BasketRisk.Briefing.History).Window(changes,"2026-11-26T17:00",.start,.end)
    do $$$AssertStatusOK(sc,"with a board hour")
    do $$$AssertEquals($get(start),"2026-11-21T00:00","start")
    do $$$AssertEquals($get(end),"2026-11-26T17:00","end is the board hour")

    set sc=##class(BasketRisk.Briefing.History).Window(changes,"2026-11-23T15:00",.start,.end)
    do $$$AssertStatusOK(sc,"the board hour of the last change")
    do $$$AssertEquals($get(end),"2026-11-23T15:00","end")

    set sc=##class(BasketRisk.Briefing.History).Window(changes,"",.start,.end)
    do $$$AssertStatusOK(sc,"without a board hour")
    do $$$AssertEquals($get(start),"2026-11-21T00:00","start")
    do $$$AssertEquals($get(end),"2026-11-23T15:00","end is the last change hour")

    for hour="","2026-11-26T17:00" {
        set sc=##class(BasketRisk.Briefing.History).Window([],hour,.start,.end)
        do $$$AssertStatusOK(sc,"no change, board hour '"_hour_"'")
        do $$$AssertEquals($get(start,"-"),"","no start")
        do $$$AssertEquals($get(end,"-"),"","no end")
    }

    set sc=##class(BasketRisk.Briefing.History).Window(changes,"2026-11-23T14:00",.start,.end)
    do $$$AssertStatusNotOK(sc,"a board hour earlier than the last change is an error")
    do $$$AssertEquals($get(start,"-")_$get(end,"-"),"","no window")
}

/// The body of the running replay: the zones of Zones.List in order, the transitions of the answer key
/// run that stops at the board's hour, and the window of them. A missing run is a failure.
Method TestLiveBuild()
{
    set sc=##class(BasketRisk.Humidity.BoardState).Read(##class(BasketRisk.Lot.Stock).#SERVICE,.complete,.hour)
    do $$$AssertStatusOK(sc,"the board state is readable")
    return:$$$ISERR(sc)

    set run="",until=""
    set key=##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
    set iterator=key.runs.%GetIterator()
    while iterator.%GetNext(.index,.one) {
        set until=until_" "_one.until
        if one.until=hour set run=one
    }
    do $$$AssertTrue($isobject(run),"the answer key has a run until the board hour '"_hour_"' (runs:"_until_"): this test needs the bootstrap replay")
    return:'$isobject(run)

    set sc=##class(BasketRisk.Briefing.History).Build(.body)
    do $$$AssertStatusOK(sc,"Build")
    return:$$$ISERR(sc)
    do $$$AssertEquals(..Keys(body),"zones,start,end,changes","the body holds nothing else")

    set ids="",separator=""
    set iterator=body.zones.%GetIterator()
    while iterator.%GetNext(.index,.zone) {
        set ids=ids_separator_zone.id
        set separator=","
        do $$$AssertEquals(..Keys(zone),"id,name","a zone holds id and name")
        do $$$AssertTrue(zone.name'="","the zone "_zone.id_" has a name")
    }
    do $$$AssertEquals(ids,$listtostring(##class(BasketRisk.Humidity.Zones).List()),"the zones of Zones.List, in order")

    set want=[]
    set iterator=run.transitions.%GetIterator()
    while iterator.%GetNext(.index,.t) {
        do want.%Push(..Row(t.zone,t.action,$select(t.action="close":"normal",1:t.level),t.hour))
    }
    do $$$AssertTrue(want.%Size()>0,"the run has transitions")
    do $$$AssertEquals(..Text(body.changes),..Text(want),"the changes are the transitions of the run, in order")

    set sc=##class(BasketRisk.Briefing.History).Window(body.changes,hour,.start,.end)
    do $$$AssertStatusOK(sc,"Window of the changes")
    do $$$AssertEquals(body.start,$get(start),"start")
    do $$$AssertEquals(body.end,$get(end),"end")
}

}
