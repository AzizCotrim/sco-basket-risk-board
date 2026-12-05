/// D-31 end to end (review WR-01): an action that fails at the last replay hour is sent again for that
/// hour, and the replay is complete only once nothing is pending. The real Service cycle reads the
/// recorded weather from weather-mock and the send is replaced by
/// BasketRisk.TestSupport.RetryServiceProbe, so the running production is not touched; only the
/// TESTZONE state row is written and no SCO issue. Run it while the replay is not advancing (after
/// "replay complete"), or the real hosts change the state that is compared.
///
/// TESTZONE has the DOCK numbers; at the constant DOCK temperature dew point 7 is a critical hour, so
/// one such hour before the stop hour makes the stop hour open the issue.
///
/// The board state tests (D-38) run the same Service cycles; the probe writes only the BoardState row
/// of its own config name, PROBEHOST. The live cycle tests (D-42, G-04-10) force the probe into live
/// mode and choose the live hour; the weather is still the recorded one.
Class BasketRisk.Test.ReplayRetryTest Extends %UnitTest.TestCase
{

Parameter ZONE = "TESTZONE";

Parameter TODAY = "2026-12-11";

/// The hour before the default stop hour.
Parameter BEFORESTOP = "2026-11-26T16:00";

/// The default ReplayUntil (D-26).
Parameter STOPHOUR = "2026-11-26T17:00";

/// Array index of STOPHOUR in the recorded weather, which starts at 2026-11-20T00:00.
Parameter STOPCURSOR = 161;

/// The request that opens TESTZONE at the stop hour, as the Process probe records it.
Parameter OPEN = "open 2026-11-26T17:00 critical";

/// The uid prefix of the real humidity issues.
Parameter ISSUES = "BasketRisk-humidity-";

/// The config name of the Service probe; no production item has it.
Parameter PROBEHOST = "BasketRisk.TestSupport.Probe";

/// Five consecutive recorded hours for the live cycles.
Parameter LIVEHOURS = "2026-11-26T13:00,2026-11-26T14:00,2026-11-26T15:00,2026-11-26T16:00,2026-11-26T17:00";

Method OnBeforeOneTest(testname As %String) As %Status
{
    do ..Clean()
    quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    do ..Clean()
    quit $$$OK
}

/// Removes the TESTZONE state row and the probe's board row, by their unique indexes only.
ClassMethod Clean()
{
    do ##class(BasketRisk.Humidity.ZoneState).ZoneIdIdxDelete(..#ZONE)
    if ##class(BasketRisk.Humidity.BoardState).ConfigNameIdxExists(..#PROBEHOST) {
        do ##class(BasketRisk.Humidity.BoardState).ConfigNameIdxDelete(..#PROBEHOST)
    }
}

/// Every ZoneState row but TESTZONE, every humidity issue and every board row but the probe's as one
/// comparable text.
ClassMethod Snapshot() As %String
{
    set text=""
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT ZoneId, ""Level"", AppliedLevel, HoursAlert, HoursCritical, HoursBelow, LastHour, LastRh, Since, IssueUid, PeakRh, PeakHour, CriticalEpisodes FROM BasketRisk_Humidity.ZoneState WHERE ZoneId <> ? ORDER BY ZoneId",..#ZONE)
    if rs.%SQLCODE<0 quit "error: "_rs.%Message
    while rs.%Next() {
        for i=1:1:13 set text=text_rs.%GetData(i)_"|"
        set text=text_$char(10)
    }
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, status, severity, urgency, description, issueData FROM SC_Data.Issue WHERE uid %STARTSWITH ? ORDER BY uid",..#ISSUES)
    if rs.%SQLCODE<0 quit "error: "_rs.%Message
    while rs.%Next() {
        for i=1:1:6 set text=text_rs.%GetData(i)_"|"
        set text=text_$char(10)
    }
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT ConfigName, Complete, LastHour FROM BasketRisk_Humidity.BoardState WHERE ConfigName <> ? ORDER BY ConfigName",..#PROBEHOST)
    if rs.%SQLCODE<0 quit "error: "_rs.%Message
    while rs.%Next() {
        for i=1:1:3 set text=text_rs.%GetData(i)_"|"
        set text=text_$char(10)
    }
    quit text
}

/// The saved board row of the probe holds complete and lastHour.
Method AssertBoard(complete As %Boolean, lastHour As %String, tag As %String)
{
    set sc=##class(BasketRisk.Humidity.BoardState).Read(..#PROBEHOST,.savedComplete,.savedHour)
    do $$$AssertStatusOK(sc,tag_": the board can be read")
    do $$$AssertEquals(savedComplete,complete,tag_": complete")
    do $$$AssertEquals(savedHour,lastHour,tag_": lastHour")
}

ClassMethod LastLogId() As %Integer
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT MAX(%ID) FROM Ens_Util.Log")
    do rs.%Next()
    quit +rs.%GetData(1)
}

/// Number of Event Log rows after logId whose text contains fragment.
ClassMethod Logged(logId As %Integer, fragment As %String) As %Integer
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) FROM Ens_Util.Log WHERE %ID > ? AND $FIND(Text, ?) > 0",logId,fragment)
    do rs.%Next()
    quit +rs.%GetData(1)
}

/// One critical hour for TESTZONE just before the stop hour, with the DOCK numbers and the decided
/// settings (50 / 60 / 2 / 2).
Method Prime()
{
    do ##class(BasketRisk.Humidity.Zones).Get("DOCK",.t,.tdBase,.factor)
    set sc=##class(BasketRisk.Humidity.Process).Step(..#ZONE,t,tdBase,factor,..#BEFORESTOP,7,50,60,2,2,..#TODAY,.request)
    do $$$AssertStatusOK(sc,"TESTZONE is primed")
    do $$$AssertEquals($isobject(request),0,"one hot hour sends nothing yet")
}

/// A replay Service whose next hour is the stop hour, with no reset pending and the scripted answers.
/// "" when it cannot be created or the container is not in replay mode.
Method Probe(answers As %List) As BasketRisk.TestSupport.RetryServiceProbe
{
    set mode=##class(BasketRisk.Humidity.Weather).Mode()
    do $$$AssertEquals(mode,"replay","the container is in replay mode")
    quit:mode'="replay" ""
    // a host needs a configuration name to be created; no production item has this one
    set service=##class(BasketRisk.TestSupport.RetryServiceProbe).%New(..#PROBEHOST)
    do $$$AssertTrue($isobject(service),"the probe is created")
    quit:'$isobject(service) ""
    set service.Cursor=..#STOPCURSOR
    set service.NeedsReset=0
    set service.Today=..#TODAY
    set service.DewPoint=7
    do $$$AssertEquals(service.ReplayUntil,..#STOPHOUR,"the default stop hour")
    for i=1:1:$listlength(answers) do service.Answers.Insert($list(answers,i))
    quit service
}

/// One Service cycle.
Method Cycle(service As BasketRisk.TestSupport.RetryServiceProbe, tag As %String)
{
    set sc=service.OnProcessInput("",.output,.hint)
    do $$$AssertStatusOK(sc,tag_" ends normally")
}

/// The n-th hour of LIVEHOURS.
ClassMethod LiveAt(n As %Integer) As %String
{
    quit $piece(..#LIVEHOURS,",",n)
}

/// A freshly started Service forced into live mode, with the scripted answers; the next sample carries
/// Reset. The container must be in replay mode, so the live cycles read the recorded weather from
/// weather-mock. LivePollSeconds 0 is set on this object only. "" when it cannot be created.
Method LiveProbe(answers As %List) As BasketRisk.TestSupport.RetryServiceProbe
{
    set mode=##class(BasketRisk.Humidity.Weather).Mode()
    do $$$AssertEquals(mode,"replay","the container is in replay mode")
    quit:mode'="replay" ""
    set service=##class(BasketRisk.TestSupport.RetryServiceProbe).%New(..#PROBEHOST)
    do $$$AssertTrue($isobject(service),"the probe is created")
    quit:'$isobject(service) ""
    set service.ForcedMode="live"
    set service.LivePollSeconds=0
    set service.Today=..#TODAY
    set service.DewPoint=7
    do $$$AssertEquals(service.NeedsReset,1,"a fresh start: the reset is pending")
    for i=1:1:$listlength(answers) do service.Answers.Insert($list(answers,i))
    quit service
}

/// One live Service cycle at the given hour.
Method LiveCycle(service As BasketRisk.TestSupport.RetryServiceProbe, hour As %String, tag As %String)
{
    set service.ForcedHour=hour
    do ..Cycle(service,tag)
}

/// Review CR-01, D-42: the first sample after a start leaves the live board incomplete although
/// nothing is pending; the second answered sample (ConsecutiveHours 2) makes it complete.
Method TestLiveFirstSampleAfterStart()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#PROBEHOST,"2026-11-26T12:00",1),"a finished board of an earlier run")
    set service=..LiveProbe($listbuild("1","1"))
    quit:'$isobject(service)

    do $$$AssertStatusOK(service.OnInit(),"OnInit ends normally")
    do ..AssertBoard(0,"2026-11-26T12:00","after the start")
    do $$$AssertEquals(service.SamplesSinceReset,0,"after the start nothing is counted")

    do ..LiveCycle(service,..LiveAt(1),"live hour 1")
    do $$$AssertEquals(service.Sent.Count(),1,"hour 1: one send")
    do $$$AssertEquals(service.SentReset.GetAt(1),1,"hour 1: the sample carries the reset")
    do $$$AssertEquals(service.ProcessSent.GetAt(1),"reset  ","hour 1: only the reset reaches the Operation")
    do $$$AssertEquals(service.Pending,0,"hour 1: nothing is pending")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 1: the reset sample counts as one")
    do ..AssertBoard(0,..LiveAt(1),"hour 1, fewer samples than ConsecutiveHours")

    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do $$$AssertEquals(service.SentReset.GetAt(2),0,"hour 2: no reset")
    do $$$AssertEquals(service.ProcessSent.GetAt(2),"open "_..LiveAt(2)_" critical","hour 2: the zone opens")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 2: two samples are counted")
    do ..AssertBoard(1,..LiveAt(2),"hour 2, complete")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-42, D-43 (1) and (4), G-04-10: a refused open counts but keeps the live board incomplete; a lost
/// send marks it incomplete and changes neither the count nor the last hour.
Method TestLivePendingAndLostSend()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","0","lost","1"))
    quit:'$isobject(service)

    do ..LiveCycle(service,..LiveAt(1),"live hour 1")
    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do $$$AssertEquals(service.Pending,1,"hour 2: the refused open is pending")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 2: the pending sample counts")
    do ..AssertBoard(0,..LiveAt(2),"hour 2, an action is pending")

    set logId=..LastLogId()
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, lost")
    do ..AssertBoard(0,..LiveAt(2),"after the lost send")
    do $$$AssertEquals(service.SamplesSinceReset,2,"a lost send counts nothing")
    do $$$AssertEquals(service.LastLiveHour,..LiveAt(2),"a lost send keeps the last live hour")
    do $$$AssertEquals(..Logged(logId,"send failed at "_..LiveAt(3)),1,"the failed send is logged once")

    do ..LiveCycle(service,..LiveAt(3),"live hour 3, again")
    do $$$AssertEquals(service.Pending,0,"hour 3: the open is applied")
    do $$$AssertEquals(service.SamplesSinceReset,3,"hour 3: three samples are counted")
    do ..AssertBoard(1,..LiveAt(3),"hour 3, complete")

    do $$$AssertEquals(service.Sent.Count(),4,"four sends")
    for i=1:1:4 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt($piece("1,2,3,3",",",i)),"send "_i)
    do $$$AssertEquals(service.ProcessSent.Count(),3,"three requests reached the Operation")
    do $$$AssertEquals(service.ProcessSent.GetAt(1),"reset  ","the reset")
    do $$$AssertEquals(service.ProcessSent.GetAt(2),"open "_..LiveAt(2)_" critical","the refused open")
    do $$$AssertEquals(service.ProcessSent.GetAt(3),"open "_..LiveAt(3)_" critical","the open of the next hour")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-43 (1), G-04-10: a live poll that finds the same hour again sends and counts nothing.
Method TestLiveRepeatedHourCountsOnce()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1"))
    quit:'$isobject(service)

    do ..LiveCycle(service,..LiveAt(1),"live hour 1")
    do ..LiveCycle(service,..LiveAt(1),"live hour 1 again")
    do $$$AssertEquals(service.Sent.Count(),1,"the same hour is not sent again")
    do $$$AssertEquals(service.SamplesSinceReset,1,"the same hour counts once")
    do ..AssertBoard(0,..LiveAt(1),"hour 1 polled twice")

    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 2: two samples are counted")
    do ..AssertBoard(1,..LiveAt(2),"hour 2, complete")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-43 (4), G-04-10: a failed weather fetch sends nothing and changes neither the count nor the board.
Method TestLiveFailedFetchChangesNothing()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","1"))
    quit:'$isobject(service)

    do ..LiveCycle(service,..LiveAt(1),"live hour 1")
    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do ..AssertBoard(1,..LiveAt(2),"hour 2, complete")

    set service.FetchFails=1
    set logId=..LastLogId()
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, the fetch fails")
    do $$$AssertEquals(service.Sent.Count(),2,"nothing is sent")
    do $$$AssertEquals(service.SamplesSinceReset,2,"a failed fetch counts nothing")
    do ..AssertBoard(1,..LiveAt(2),"after the failed fetch")
    do $$$AssertEquals(..Logged(logId,"probe: the weather fetch fails"),1,"the failed fetch is logged once")

    set service.FetchFails=0
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, the fetch works")
    do $$$AssertEquals(service.SamplesSinceReset,3,"hour 3: three samples are counted")
    do ..AssertBoard(1,..LiveAt(3),"hour 3, complete")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-42, D-43 (1), G-04-10: a restart of the Service starts the count again, and the sample carrying
/// Reset is the first one counted.
Method TestLiveRestartStartsTheCountAgain()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","1","1"))
    quit:'$isobject(service)

    do ..LiveCycle(service,..LiveAt(1),"live hour 1")
    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do ..AssertBoard(1,..LiveAt(2),"hour 2, complete")

    do $$$AssertStatusOK(service.OnInit(),"OnInit ends normally")
    do ..AssertBoard(0,..LiveAt(2),"after the restart")
    do $$$AssertEquals(service.NeedsReset,1,"after the restart the reset is pending")
    do $$$AssertEquals(service.SamplesSinceReset,0,"after the restart nothing is counted")

    do ..LiveCycle(service,..LiveAt(3),"live hour 3")
    do $$$AssertEquals(service.SentReset.GetAt(3),1,"hour 3: the sample carries the reset")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 3: the reset sample counts as one")
    do ..AssertBoard(0,..LiveAt(3),"hour 3, the count started again")

    do ..LiveCycle(service,..LiveAt(4),"live hour 4")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 4: two samples are counted")
    do ..AssertBoard(1,..LiveAt(4),"hour 4, complete")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-05, D-43 (1) and (5): a live sample carrying Reset with a zone not evaluated is not
/// counted and keeps the reset pending; the same hour is sent again with Reset.
Method TestLiveNotEvaluatedResetIsSentAgain()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#PROBEHOST,"2026-11-26T12:00",1),"a finished board of an earlier run")
    set service=..LiveProbe($listbuild("1","1","1"))
    quit:'$isobject(service)
    set service.ProcessClass="BasketRisk.TestSupport.StepErrorProbe"
    set logId=..LastLogId()

    do ..LiveCycle(service,..LiveAt(1),"live hour 1, Step fails")
    do $$$AssertEquals(service.Sent.Count(),1,"hour 1: one send")
    do $$$AssertEquals(service.SentReset.GetAt(1),1,"hour 1: the sample carries the reset")
    do ..AssertBoard(0,"2026-11-26T12:00","hour 1, a zone was not evaluated")
    do $$$AssertEquals(service.NeedsReset,1,"hour 1: the reset is still pending")
    do $$$AssertEquals(service.SamplesSinceReset,0,"hour 1: the sample is not counted")
    do $$$AssertEquals(service.LastLiveHour,"","hour 1: no live hour is taken as sent")
    do $$$AssertEquals(..Logged(logId,"send failed at "_..LiveAt(1)),1,"hour 1: the failed send is logged once")

    set service.ProcessClass="BasketRisk.TestSupport.RetryProcessProbe"
    do ..LiveCycle(service,..LiveAt(1),"live hour 1 again")
    do $$$AssertEquals(service.Sent.Count(),2,"hour 1 is sent again")
    do $$$AssertEquals(service.Sent.GetAt(2),..LiveAt(1),"the same hour")
    do $$$AssertEquals(service.SentReset.GetAt(2),1,"it carries the reset again")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 1: the answered reset sample counts as one")
    do ..AssertBoard(0,..LiveAt(1),"hour 1, fewer samples than ConsecutiveHours")

    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 2: two samples are counted")
    do ..AssertBoard(1,..LiveAt(2),"hour 2, complete")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// The first two cycles of a live test that passes over an hour: LiveAt(1) and LiveAt(2) are answered,
/// which brings the count to ConsecutiveHours (2) and makes the board complete.
Method TwoAnsweredHours(service As BasketRisk.TestSupport.RetryServiceProbe) [ Private ]
{
    do ..LiveCycle(service,..LiveAt(1),"live hour 1")
    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 2: two samples are counted")
    do ..AssertBoard(1,..LiveAt(2),"hour 2, complete")
}

/// D-43 (9), the live hour finding of the plan check of 2026-12-04: a live hour whose send is lost is
/// passed over when the clock moves on, so the count of answered samples restarts from zero and the
/// board that was complete reads incomplete until ConsecutiveHours new answered samples. An answered
/// retry of the same hour keeps its count.
Method TestLiveLostHourRestartsTheCount()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","lost","lost","1","1"))
    quit:'$isobject(service)
    do ..TwoAnsweredHours(service)

    set logId=..LastLogId()
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, lost")
    do ..AssertBoard(0,..LiveAt(2),"after the lost hour 3")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 3: a lost send counts nothing")
    do $$$AssertEquals(service.LastLiveHour,..LiveAt(2),"hour 3: a lost send keeps the last live hour")
    do $$$AssertEquals(service.UnevaluatedLiveHour,..LiveAt(3),"hour 3 was not evaluated")
    do $$$AssertEquals(..Logged(logId,"send failed at "_..LiveAt(3)),1,"hour 3: the failed send is logged once")

    do ..LiveCycle(service,..LiveAt(4),"live hour 4, lost")
    do $$$AssertEquals(service.SamplesSinceReset,0,"hour 4: hour 3 is abandoned, the count restarts")
    do ..AssertBoard(0,..LiveAt(2),"after the lost hour 4")
    do $$$AssertEquals(service.UnevaluatedLiveHour,..LiveAt(4),"hour 4 was not evaluated")

    do ..LiveCycle(service,..LiveAt(4),"live hour 4 again")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 4: the first new answered sample")
    do $$$AssertEquals(service.UnevaluatedLiveHour,"","hour 4: nothing is left unevaluated")
    do ..AssertBoard(0,..LiveAt(4),"hour 4, one new sample of two")

    do ..LiveCycle(service,..LiveAt(5),"live hour 5")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 5: two new samples are counted")
    do ..AssertBoard(1,..LiveAt(5),"hour 5, complete again")

    do $$$AssertEquals(service.Sent.Count(),6,"six sends")
    for i=1:1:6 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt($piece("1,2,3,4,4,5",",",i)),"send "_i)
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-43 (9), the live hour finding of the plan check of 2026-12-04: a live hour answered with a zone
/// not evaluated is passed over when the next hour is sent, so the count of answered samples restarts
/// from zero and the board stays incomplete until ConsecutiveHours new answered samples.
Method TestLiveNotEvaluatedHourRestartsTheCount()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","1","1","1"))
    quit:'$isobject(service)
    do ..TwoAnsweredHours(service)

    set service.ProcessClass="BasketRisk.TestSupport.StepErrorProbe"
    set logId=..LastLogId()
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, Step fails")
    do ..AssertBoard(0,..LiveAt(2),"hour 3, a zone was not evaluated")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 3: the sample is not counted")
    do $$$AssertEquals(service.UnevaluatedLiveHour,..LiveAt(3),"hour 3 was not evaluated")
    do $$$AssertEquals(..Logged(logId,"send failed at "_..LiveAt(3)),1,"hour 3: the failed send is logged once")

    set service.ProcessClass="BasketRisk.TestSupport.RetryProcessProbe"
    do ..LiveCycle(service,..LiveAt(4),"live hour 4")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 4: hour 3 is abandoned, the count restarted")
    do ..AssertBoard(0,..LiveAt(4),"hour 4, one new sample of two")

    do ..LiveCycle(service,..LiveAt(5),"live hour 5")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 5: two new samples are counted")
    do ..AssertBoard(1,..LiveAt(5),"hour 5, complete again")

    do $$$AssertEquals(service.Sent.Count(),5,"five sends")
    for i=1:1:5 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt(i),"send "_i)
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-44: every weather fetch of one live hour fails. A failed fetch by itself changes nothing
/// (D-43 (4)); the next sample sent skips that hour, so the count of answered samples restarts from
/// zero and the board reads incomplete until ConsecutiveHours new answered samples.
Method TestLiveFailedFetchHourRestartsTheCount()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","1","1"))
    quit:'$isobject(service)
    do ..TwoAnsweredHours(service)

    set service.FetchFails=1
    set logId=..LastLogId()
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, the fetch fails")
    do $$$AssertEquals(service.Sent.Count(),2,"hour 3: nothing is sent")
    do $$$AssertEquals(..Logged(logId,"probe: the weather fetch fails"),1,"hour 3: the failed fetch is logged once")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 3: a failed fetch keeps the count")
    do $$$AssertEquals(service.LastSentLiveHour,..LiveAt(2),"hour 3: the last hour sent stays")
    do ..AssertBoard(1,..LiveAt(2),"hour 3, the board keeps its last saved value")

    set service.FetchFails=0
    do ..LiveCycle(service,..LiveAt(4),"live hour 4, the fetch works")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 4: hour 3 was skipped, the count restarted")
    do ..AssertBoard(0,..LiveAt(4),"hour 4, one new sample of two")

    do ..LiveCycle(service,..LiveAt(5),"live hour 5")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 5: two new samples are counted")
    do ..AssertBoard(1,..LiveAt(5),"hour 5, complete again")

    do $$$AssertEquals(service.Sent.Count(),4,"four sends")
    for i=1:1:4 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt($piece("1,2,4,5",",",i)),"send "_i)
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-44: no poll lands in one live hour. The next sample sent skips that hour, so the count of answered
/// samples restarts from zero and the board reads incomplete until ConsecutiveHours new answered
/// samples.
Method TestLiveUnpolledHourRestartsTheCount()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","1","1"))
    quit:'$isobject(service)
    do ..TwoAnsweredHours(service)

    do ..LiveCycle(service,..LiveAt(4),"live hour 4, no cycle in hour 3")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 4: hour 3 was skipped, the count restarted")
    do $$$AssertEquals(service.LastSentLiveHour,..LiveAt(4),"hour 4 is the last hour sent")
    do ..AssertBoard(0,..LiveAt(4),"hour 4, one new sample of two")

    do ..LiveCycle(service,..LiveAt(5),"live hour 5")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 5: two new samples are counted")
    do ..AssertBoard(1,..LiveAt(5),"hour 5, complete again")

    do $$$AssertEquals(service.Sent.Count(),4,"four sends")
    for i=1:1:4 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt($piece("1,2,4,5",",",i)),"send "_i)
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-07, D-45 option A: with LivePollSeconds 3600 a new clock hour is polled at its first
/// cycle, although that many seconds have not passed, and the hour already answered is not polled again
/// within them. A repeated poll of the answered hour, once allowed, sends and counts nothing.
Method TestLiveNewHourIsPolledAtOnce()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","1"))
    quit:'$isobject(service)
    set service.LivePollSeconds=3600

    do ..LiveCycle(service,..LiveAt(1),"live hour 1")
    do $$$AssertEquals(service.Fetches,1,"hour 1: one poll")
    do $$$AssertEquals(service.Sent.Count(),1,"hour 1: one send")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 1: one sample is counted")
    do ..AssertBoard(0,..LiveAt(1),"hour 1")

    do ..LiveCycle(service,..LiveAt(1),"live hour 1 again")
    do $$$AssertEquals(service.Fetches,1,"the answered hour is not polled again within LivePollSeconds")
    do $$$AssertEquals(service.Sent.Count(),1,"hour 1: still one send")

    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do $$$AssertEquals(service.Fetches,2,"hour 2: a new clock hour is polled at once")
    do $$$AssertEquals(service.Sent.Count(),2,"hour 2: two sends")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 2: two samples are counted")
    do ..AssertBoard(1,..LiveAt(2),"hour 2, complete")

    do ..LiveCycle(service,..LiveAt(3),"live hour 3")
    do $$$AssertEquals(service.Fetches,3,"hour 3: a new clock hour is polled at once")
    do $$$AssertEquals(service.Sent.Count(),3,"hour 3: three sends")
    do ..AssertBoard(1,..LiveAt(3),"hour 3, complete")

    set service.LivePollSeconds=0
    do ..LiveCycle(service,..LiveAt(3),"live hour 3 again")
    do $$$AssertEquals(service.Fetches,4,"hour 3: a repeated poll of the answered hour fetches")
    do $$$AssertEquals(service.Sent.Count(),3,"hour 3: the repeated poll sends nothing")
    do $$$AssertEquals(service.SamplesSinceReset,3,"hour 3: the repeated poll counts nothing")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-07, D-45, D-46 (1), Phase 2 D-20 and D-43 (4): LivePollSeconds never delays a retry. A
/// failed fetch and a lost send leave the last live hour answered as it was, so the next cycle polls
/// again although LivePollSeconds is 3600.
Method TestLiveFailureIsRetriedAtTheNextCycle()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","lost","1"))
    quit:'$isobject(service)
    set service.LivePollSeconds=3600
    do ..TwoAnsweredHours(service)
    do $$$AssertEquals(service.Fetches,2,"hours 1 and 2: two polls")

    set service.FetchFails=1
    set logId=..LastLogId()
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, the fetch fails")
    do $$$AssertEquals(service.Fetches,3,"hour 3: polled at once")
    do $$$AssertEquals(service.Sent.Count(),2,"hour 3: nothing is sent")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 3: a failed fetch counts nothing")
    do ..AssertBoard(1,..LiveAt(2),"hour 3, the board keeps its last saved value")
    do $$$AssertEquals(..Logged(logId,"probe: the weather fetch fails"),1,"the failed fetch is logged once")

    set service.FetchFails=0
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, lost")
    do $$$AssertEquals(service.Fetches,4,"the failed fetch is retried at the next cycle")
    do $$$AssertEquals(service.Sent.Count(),3,"hour 3: one send")
    do ..AssertBoard(0,..LiveAt(2),"after the lost send")
    do $$$AssertEquals(service.LastLiveHour,..LiveAt(2),"a lost send keeps the last live hour")
    do $$$AssertEquals(..Logged(logId,"send failed at "_..LiveAt(3)),1,"the failed send is logged once")

    do ..LiveCycle(service,..LiveAt(3),"live hour 3, again")
    do $$$AssertEquals(service.Fetches,5,"the lost send is retried at the next cycle")
    do $$$AssertEquals(service.Sent.Count(),4,"hour 3 is sent and answered")
    do $$$AssertEquals(service.SamplesSinceReset,3,"hour 3: three samples are counted")
    do $$$AssertEquals(service.LastLiveHour,..LiveAt(3),"hour 3 is the last live hour answered")
    do ..AssertBoard(1,..LiveAt(3),"hour 3, complete")

    for i=1:1:4 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt($piece("1,2,3,3",",",i)),"send "_i)
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-45, D-46 (4): each live count restart writes one warning to the Event Log. By D-44, an hour with
/// no cycle: an unbroken run logs none and the restart logs one line. By D-43 (9), a lost hour passed
/// over: one line, none for the first lost hour and none for the answered retry of the same hour.
Method TestLiveCountRestartIsLogged()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set restarts="live sample count restarts"

    // D-44: no cycle in hour 3
    set service=..LiveProbe($listbuild("1","1","1","1"))
    quit:'$isobject(service)
    set logId=..LastLogId()
    do ..TwoAnsweredHours(service)
    do $$$AssertEquals(..Logged(logId,restarts),0,"D-44: an unbroken run logs no restart")

    do ..LiveCycle(service,..LiveAt(4),"live hour 4, no cycle in hour 3")
    do $$$AssertEquals(..Logged(logId,"BasketRisk humidity live sample count restarts at "_..LiveAt(4)),1,"D-44: the restart is logged once")
    do $$$AssertEquals(..Logged(logId,"no sample was sent between "_..LiveAt(2)_" and "_..LiveAt(4)),1,"D-44: the line names the hours")
    do $$$AssertEquals(..Logged(logId,"was not evaluated"),0,"D-44: no hour is reported as not evaluated")
    do $$$AssertEquals(service.SamplesSinceReset,1,"D-44: the count restarted")

    do ..LiveCycle(service,..LiveAt(5),"live hour 5")
    do $$$AssertEquals(..Logged(logId,restarts),1,"D-44: the next hour logs no restart")

    // D-43 (9): the lost hour 3 is passed over by hour 4
    do ..Clean()
    set service=..LiveProbe($listbuild("1","1","lost","lost","1"))
    quit:'$isobject(service)
    set logId=..LastLogId()
    do ..TwoAnsweredHours(service)

    do ..LiveCycle(service,..LiveAt(3),"live hour 3, lost")
    do $$$AssertEquals(..Logged(logId,restarts),0,"D-43 (9): a lost hour by itself logs no restart")
    do ..LiveCycle(service,..LiveAt(4),"live hour 4, lost")
    do $$$AssertEquals(..Logged(logId,"BasketRisk humidity live sample count restarts at "_..LiveAt(4)),1,"D-43 (9): the restart is logged once, also when the send then fails")
    do $$$AssertEquals(..Logged(logId,..LiveAt(3)_" was not evaluated"),1,"D-43 (9): the line names the abandoned hour")
    do $$$AssertEquals(..Logged(logId,"no sample was sent between"),0,"D-43 (9): no hour was skipped")
    do ..LiveCycle(service,..LiveAt(4),"live hour 4 again")
    do $$$AssertEquals(service.SamplesSinceReset,1,"D-43 (9): the retry is answered")
    do $$$AssertEquals(..Logged(logId,restarts),1,"D-43 (9): the retry of the same hour logs no restart")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-45, D-46 (4), D-43 (9) and D-44 at once: hour 3 is lost and no cycle lands in hour 4. The restart
/// of hour 5 writes one line with both reasons, D-43 (9) first.
Method TestLiveTwoRestartReasonsLogOneLine()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","lost","1"))
    quit:'$isobject(service)
    do ..TwoAnsweredHours(service)
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, lost")

    set logId=..LastLogId()
    do ..LiveCycle(service,..LiveAt(5),"live hour 5, no cycle in hour 4")
    set lost=..LiveAt(3)_" was not evaluated"
    set skipped="no sample was sent between "_..LiveAt(3)_" and "_..LiveAt(5)
    do $$$AssertEquals(..Logged(logId,"live sample count restarts"),1,"one restart line")
    do $$$AssertEquals(..Logged(logId,"restarts at "_..LiveAt(5)),1,"it names the hour about to be sent")
    do $$$AssertEquals(..Logged(logId,lost),1,"it names the hour not evaluated")
    do $$$AssertEquals(..Logged(logId,skipped),1,"it names the skipped hours")
    do $$$AssertEquals(..Logged(logId,"BasketRisk humidity live sample count restarts at "_..LiveAt(5)_": "_lost_"; "_skipped),1,"both reasons are in one line, D-43 (9) first")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 5: the count restarted")
    do ..AssertBoard(0,..LiveAt(5),"hour 5, one new sample of two")

    do $$$AssertEquals(service.Sent.Count(),4,"four sends")
    for i=1:1:4 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt($piece("1,2,3,5",",",i)),"send "_i)
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-08, D-47, under D-43 (1) and D-42, the review's sequence: an hour is answered right after
/// a start, the clock is set back one hour and then moves forward again. The earlier hour is neither
/// sent nor counted and writes one warning, the board does not turn complete after one evaluated hour,
/// the answered hour is not sent twice, and the next later hour is sent and counted.
Method TestLiveEarlierHourIsNotSent()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1"))
    quit:'$isobject(service)
    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do $$$AssertEquals(service.Sent.Count(),1,"hour 2: one send")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 2: one sample is counted")
    do ..AssertBoard(0,..LiveAt(2),"hour 2")

    set logId=..LastLogId()
    set warning="BasketRisk humidity live clock hour "_..LiveAt(1)_" is before the last answered hour "_..LiveAt(2)
    do ..LiveCycle(service,..LiveAt(1),"the clock set back to hour 1")
    do $$$AssertEquals(service.Sent.Count(),1,"the earlier hour is not sent")
    do $$$AssertEquals(service.SamplesSinceReset,1,"the earlier hour is not counted")
    do $$$AssertEquals(service.LastLiveHour,..LiveAt(2),"the last answered hour does not move back")
    do ..AssertBoard(0,..LiveAt(2),"the clock set back")
    do $$$AssertEquals(..Logged(logId,warning),1,"one warning names both hours")

    do ..LiveCycle(service,..LiveAt(2),"the clock back at hour 2")
    do $$$AssertEquals(service.Sent.Count(),1,"the answered hour is not sent twice")
    do $$$AssertEquals(service.SamplesSinceReset,1,"the answered hour counts once")
    do ..AssertBoard(0,..LiveAt(2),"the clock back at hour 2")

    do ..LiveCycle(service,..LiveAt(3),"live hour 3")
    do $$$AssertEquals(service.Sent.Count(),2,"hour 3: two sends")
    do $$$AssertEquals(service.Sent.GetAt(2),..LiveAt(3),"hour 3: the later hour is sent")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 3: two samples are counted")
    do ..AssertBoard(1,..LiveAt(3),"hour 3, complete")

    do $$$AssertEquals(..Logged(logId,warning),1,"the clock warning is logged once")
    do $$$AssertEquals(..Logged(logId,"live sample count restarts"),0,"the clock rule adds no count restart")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-08, D-47, under D-42 and Phase 2 D-21: a complete live board turns not complete when the
/// clock is set back, and every cycle with the earlier hour writes one warning and polls nothing. A
/// start of the Service clears the last live hour, so the earlier hour is then sent as the first
/// sample, with Reset, and the board completes again under D-42.
Method TestLiveEarlierHourAfterACompleteBoard()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","1","1"))
    quit:'$isobject(service)
    do ..TwoAnsweredHours(service)
    do $$$AssertEquals(service.Fetches,2,"hours 1 and 2: two polls")

    set logId=..LastLogId()
    set warning="is before the last answered hour "_..LiveAt(2)
    do ..LiveCycle(service,..LiveAt(1),"the clock set back to hour 1")
    do $$$AssertEquals(service.Fetches,2,"the earlier hour is not polled")
    do $$$AssertEquals(service.Sent.Count(),2,"the earlier hour is not sent")
    do $$$AssertEquals(service.SamplesSinceReset,2,"the earlier hour is not counted")
    do ..AssertBoard(0,..LiveAt(2),"the complete board turns not complete")
    do $$$AssertEquals(..Logged(logId,warning),1,"one warning")

    do ..LiveCycle(service,..LiveAt(1),"the clock still behind")
    do $$$AssertEquals(..Logged(logId,warning),2,"one warning in every cycle while the clock stays behind")
    do $$$AssertEquals(service.Sent.Count(),2,"still two sends")
    do ..AssertBoard(0,..LiveAt(2),"the clock still behind")

    do $$$AssertStatusOK(service.OnInit(),"OnInit ends normally")
    do $$$AssertEquals(service.NeedsReset,1,"after the start the reset is pending")
    do $$$AssertEquals(service.LastLiveHour,"","after the start there is no last live hour")
    do $$$AssertEquals(service.SamplesSinceReset,0,"after the start nothing is counted")
    do ..AssertBoard(0,..LiveAt(2),"after the start")

    do ..LiveCycle(service,..LiveAt(1),"hour 1 after the start")
    do $$$AssertEquals(service.Fetches,3,"after the start the earlier hour is polled")
    do $$$AssertEquals(service.Sent.Count(),3,"after the start the earlier hour is sent")
    do $$$AssertEquals(service.SentReset.GetAt(3),1,"hour 1 after the start: the sample carries the reset")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 1 after the start: the reset sample counts as one")
    do ..AssertBoard(0,..LiveAt(1),"hour 1 after the start")
    do $$$AssertEquals(..Logged(logId,warning),2,"after the start the earlier hour writes no warning")

    do ..LiveCycle(service,..LiveAt(2),"hour 2 after the start")
    do $$$AssertEquals(service.Sent.Count(),4,"four sends")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 2 after the start: two samples are counted")
    do ..AssertBoard(1,..LiveAt(2),"hour 2 after the start, complete")

    for i=1:1:4 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt($piece("1,2,1,2",",",i)),"send "_i)
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-10, D-48, which changes D-47, under D-43 (4), D-44 and D-42, the review's sequence: two
/// hours are answered, the send of a later hour is lost, the clock is set back to the hour between and
/// then moves forward again. The hour between is neither polled, sent nor counted and writes one
/// warning. Back at the lost hour it is sent again and counted as the first new sample, so the board
/// stays not complete, and it is complete only after the next new answered hour.
Method TestLiveEarlierHourAfterALostSend()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","lost","1","1"))
    quit:'$isobject(service)
    do ..TwoAnsweredHours(service)
    do $$$AssertEquals(service.Fetches,2,"hours 1 and 2: two polls")

    set logId=..LastLogId()
    set warning="BasketRisk humidity live clock hour "_..LiveAt(3)_" is before the last sent hour "_..LiveAt(4)
    do ..LiveCycle(service,..LiveAt(4),"live hour 4, lost")
    do $$$AssertEquals(service.Sent.Count(),3,"hour 4: three sends")
    do $$$AssertEquals(service.SamplesSinceReset,0,"hour 4: hour 3 was skipped, the count restarted")
    do $$$AssertEquals(service.LastLiveHour,..LiveAt(2),"hour 4: a lost send keeps the last live hour")
    do $$$AssertEquals(service.LastSentLiveHour,..LiveAt(4),"hour 4 is the last hour sent")
    do $$$AssertEquals(service.UnevaluatedLiveHour,..LiveAt(4),"hour 4 was not evaluated")
    do ..AssertBoard(0,..LiveAt(2),"after the lost hour 4")

    do ..LiveCycle(service,..LiveAt(3),"the clock set back to hour 3")
    do $$$AssertEquals(service.Fetches,3,"the earlier hour is not polled")
    do $$$AssertEquals(service.Sent.Count(),3,"the earlier hour is not sent")
    do $$$AssertEquals(service.SamplesSinceReset,0,"the earlier hour is not counted")
    do $$$AssertEquals(service.LastLiveHour,..LiveAt(2),"the last answered hour does not change")
    do $$$AssertEquals(service.LastSentLiveHour,..LiveAt(4),"the last sent hour does not move back")
    do $$$AssertEquals(service.UnevaluatedLiveHour,..LiveAt(4),"the lost hour is not replaced by the earlier one")
    do ..AssertBoard(0,..LiveAt(2),"the clock set back")
    do $$$AssertEquals(..Logged(logId,warning),1,"one warning names the clock hour and the last sent hour")

    do ..LiveCycle(service,..LiveAt(4),"the clock back at hour 4")
    do $$$AssertEquals(service.Sent.Count(),4,"the lost hour is sent again")
    do $$$AssertEquals(service.Sent.GetAt(4),..LiveAt(4),"the fourth send is hour 4")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 4: the first new answered sample")
    do $$$AssertEquals(service.UnevaluatedLiveHour,"","hour 4: nothing is left unevaluated")
    do ..AssertBoard(0,..LiveAt(4),"hour 4, one new sample of two")

    do ..LiveCycle(service,..LiveAt(5),"live hour 5")
    do $$$AssertEquals(service.Sent.Count(),5,"hour 5: five sends")
    do $$$AssertEquals(service.SamplesSinceReset,2,"hour 5: two new samples are counted")
    do ..AssertBoard(1,..LiveAt(5),"hour 5, complete again")

    for i=1:1:5 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt($piece("1,2,4,4,5",",",i)),"send "_i)
    do $$$AssertEquals(..Logged(logId,warning),1,"the clock warning is logged once")
    do $$$AssertEquals(..Logged(logId,"live sample count restarts"),1,"only the skipped hour restarts the count")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// The open at the stop hour is refused once: the next cycle sends the same hour again, it is applied,
/// and only the cycle after that declares the replay complete.
Method TestLastHourFailureIsRetried()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    do ..Prime()
    set service=..Probe($listbuild("0","1"))
    quit:'$isobject(service)
    set logId=..LastLogId()
    set complete="BasketRisk replay complete at "_..#STOPHOUR

    do ..Cycle(service,"cycle 1")
    do $$$AssertEquals(service.Sent.GetAt(1),..#STOPHOUR,"cycle 1 sends the stop hour")
    do $$$AssertEquals(service.Pending,1,"cycle 1: the refused open is pending")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR+1,"cycle 1: the cursor moved past the stop hour")
    do $$$AssertEquals(service.ReplayDone,0,"cycle 1: the replay is not complete")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.AppliedLevel,"","cycle 1: nothing is applied")
    set critical=state.HoursCritical

    do ..Cycle(service,"cycle 2")
    do $$$AssertEquals(service.Sent.Count(),2,"cycle 2 sends again")
    do $$$AssertEquals(service.Sent.GetAt(2),..#STOPHOUR,"cycle 2 resends the stop hour")
    do $$$AssertEquals(service.SentReset.GetAt(2),0,"the resend carries no reset")
    do $$$AssertEquals(service.Pending,0,"cycle 2: nothing is pending")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR+1,"cycle 2: the cursor stays")
    do $$$AssertEquals(service.LastHour,..#STOPHOUR,"cycle 2: the last hour stays")
    do $$$AssertEquals(service.ReplayDone,0,"cycle 2: the replay is not complete yet")
    do $$$AssertEquals(..Logged(logId,complete),0,"no completion line while an action was pending")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.HoursCritical,critical,"the resend counts no hour")
    do $$$AssertEquals(state.AppliedLevel,"critical","cycle 2: the open is applied")

    do ..Cycle(service,"cycle 3")
    do $$$AssertEquals(service.ReplayDone,1,"cycle 3: the replay is complete")
    do $$$AssertEquals(service.Sent.Count(),2,"cycle 3 sends nothing")
    do $$$AssertEquals(..Logged(logId,complete),1,"the completion line is logged once, with the stop hour")

    do $$$AssertEquals(service.ProcessSent.Count(),2,"the Process sent two requests")
    do $$$AssertEquals(service.ProcessSent.GetAt(1),..#OPEN,"the refused request")
    do $$$AssertEquals(service.ProcessSent.GetAt(2),..#OPEN,"the same action and level again")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state and no humidity issue changed")
}

/// A resend the Operation does not answer stays pending and is sent once more.
Method TestNoAnswerKeepsPending()
{
    set before=..Snapshot()
    do ..Prime()
    set service=..Probe($listbuild("0","none","1"))
    quit:'$isobject(service)

    do ..Cycle(service,"cycle 1")
    do $$$AssertEquals(service.Pending,1,"cycle 1: pending")
    do ..Cycle(service,"cycle 2")
    do $$$AssertEquals(service.Pending,1,"cycle 2: still pending without an answer")
    do $$$AssertEquals(service.ReplayDone,0,"cycle 2: the replay is not complete")
    do ..Cycle(service,"cycle 3")
    do $$$AssertEquals(service.Pending,0,"cycle 3: applied")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.AppliedLevel,"critical","the open is applied")
    do ..Cycle(service,"cycle 4")
    do $$$AssertEquals(service.ReplayDone,1,"cycle 4: the replay is complete")
    do $$$AssertEquals(service.Sent.Count(),3,"three sends")
    for i=1:1:3 do $$$AssertEquals(service.Sent.GetAt(i),..#STOPHOUR,"send "_i_" is the stop hour")
    do $$$AssertEquals(service.ProcessSent.Count(),3,"three requests")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state and no humidity issue changed")
}

/// A resend the Process does not answer at all (a send timeout) is logged, keeps the replay open and is
/// retried.
Method TestLostResendKeepsPending()
{
    do ..Prime()
    set service=..Probe($listbuild("0","lost","1"))
    quit:'$isobject(service)
    set logId=..LastLogId()

    do ..Cycle(service,"cycle 1")
    do ..Cycle(service,"cycle 2")
    do $$$AssertEquals(service.Pending,1,"cycle 2: still pending after a lost send")
    do $$$AssertEquals(service.ReplayDone,0,"cycle 2: the replay is not complete")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR+1,"cycle 2: the cursor stays")
    do $$$AssertEquals(..Logged(logId,"resend failed at "_..#STOPHOUR),1,"the failed resend is logged")
    do ..Cycle(service,"cycle 3")
    do $$$AssertEquals(service.Pending,0,"cycle 3: applied")
    do ..Cycle(service,"cycle 4")
    do $$$AssertEquals(service.ReplayDone,1,"cycle 4: the replay is complete")
    do $$$AssertEquals(service.Sent.Count(),3,"three sends")
}

/// With nothing pending the replay completes as before, with no resend.
Method TestNothingPendingCompletes()
{
    do ..Prime()
    set service=..Probe($listbuild("1"))
    quit:'$isobject(service)
    set logId=..LastLogId()

    do ..Cycle(service,"cycle 1")
    do $$$AssertEquals(service.Sent.GetAt(1),..#STOPHOUR,"cycle 1 sends the stop hour")
    do $$$AssertEquals(service.ReplayDone,0,"cycle 1: not complete yet")
    do ..Cycle(service,"cycle 2")
    do $$$AssertEquals(service.ReplayDone,1,"cycle 2: the replay is complete")
    do $$$AssertEquals(service.Sent.Count(),1,"no resend")
    do $$$AssertEquals(..Logged(logId,"BasketRisk replay complete at "_..#STOPHOUR),1,"the completion line is logged once")
}

/// D-38: the replay board stays incomplete while samples are answered, also after the resend is
/// applied, and turns complete only in the cycle that declares the replay complete at the stop hour.
Method TestBoardFollowsTheReplay()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    do ..Prime()
    set service=..Probe($listbuild("0","1"))
    quit:'$isobject(service)

    do ..Cycle(service,"cycle 1")
    do ..AssertBoard(0,..#STOPHOUR,"cycle 1, an action is pending")
    do ..Cycle(service,"cycle 2")
    do $$$AssertEquals(service.Pending,0,"cycle 2: the resend is applied")
    do ..AssertBoard(0,..#STOPHOUR,"cycle 2, the replay is not declared complete")
    do ..Cycle(service,"cycle 3")
    do $$$AssertEquals(service.ReplayDone,1,"cycle 3: the replay is complete")
    do ..AssertBoard(1,..#STOPHOUR,"cycle 3, the replay is complete")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-38 and D-41 (4): the sample carrying Reset is not sent while the board cannot be saved
/// incomplete; once it can, the replay goes on to a complete board.
Method TestResetWaitsForTheBoard()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#PROBEHOST,..#STOPHOUR,1),"a finished board")
    set service=..Probe("")
    quit:'$isobject(service)
    set service.NeedsReset=1
    set service.BoardFails=1
    set logId=..LastLogId()

    do ..Cycle(service,"cycle 1")
    do $$$AssertEquals(service.Sent.Count(),0,"cycle 1 sends nothing")
    do $$$AssertEquals(service.NeedsReset,1,"cycle 1: the reset is still pending")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR,"cycle 1: the cursor stays")
    do $$$AssertEquals(..Logged(logId,"the reset waits"),1,"cycle 1: the waiting reset is logged")
    do ..AssertBoard(1,..#STOPHOUR,"cycle 1, the board could not be saved")

    set service.BoardFails=0
    do ..Cycle(service,"cycle 2")
    do $$$AssertEquals(service.Sent.Count(),1,"cycle 2 sends")
    do $$$AssertEquals(service.Sent.GetAt(1),..#STOPHOUR,"cycle 2 sends the stop hour")
    do $$$AssertEquals(service.SentReset.GetAt(1),1,"cycle 2: the sample carries the reset")
    do $$$AssertEquals(service.NeedsReset,0,"cycle 2: the reset is done")
    do ..AssertBoard(0,..#STOPHOUR,"cycle 2, the board is being rebuilt")

    do ..Cycle(service,"cycle 3")
    do $$$AssertEquals(service.ReplayDone,1,"cycle 3: the replay is complete")
    do ..AssertBoard(1,..#STOPHOUR,"cycle 3, the replay is complete")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-38 and D-41 (2): a start of the Service marks the board incomplete and keeps the last hour.
Method TestOnInitMarksIncomplete()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#PROBEHOST,..#STOPHOUR,1),"a finished board")
    set service=..Probe("")
    quit:'$isobject(service)

    do $$$AssertStatusOK(service.OnInit(),"OnInit ends normally")
    do $$$AssertEquals(service.NeedsReset,1,"the reset is pending")
    do ..AssertBoard(0,..#STOPHOUR,"after the start")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-38 and D-41 (3): a failed send, of a new sample or of the resend at the end of the replay, marks
/// the board incomplete and keeps the last hour.
Method TestFailedSendMarksIncomplete()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#PROBEHOST,..#BEFORESTOP,1),"a complete board")
    set service=..Probe($listbuild("lost","lost"))
    quit:'$isobject(service)

    do ..Cycle(service,"the lost send")
    do $$$AssertEquals(service.Sent.Count(),1,"one send")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR,"the cursor stays")
    do ..AssertBoard(0,..#BEFORESTOP,"after the lost send")

    do $$$AssertStatusOK(##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#PROBEHOST,..#STOPHOUR,1),"a complete board again")
    set service.Cursor=..#STOPCURSOR+1
    set service.Pending=1
    set service.LastHour=..#STOPHOUR
    do ..Cycle(service,"the lost resend")
    do $$$AssertEquals(service.Sent.Count(),2,"the stop hour is resent")
    do $$$AssertEquals(service.ReplayDone,0,"the replay is not complete")
    do ..AssertBoard(0,..#STOPHOUR,"after the lost resend")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// D-38 and D-41 (1): a replay that is declared complete without having evaluated the stop hour, having
/// sent nothing or having stopped earlier, leaves the board incomplete.
Method TestDoneWithoutTheStopHourStaysIncomplete()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set logId=..LastLogId()
    for lastHour="",..#BEFORESTOP {
        if lastHour="" {
            set sc=##class(BasketRisk.Humidity.BoardState).MarkIncomplete(..#PROBEHOST)
        } else {
            set sc=##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#PROBEHOST,lastHour,0)
        }
        do $$$AssertStatusOK(sc,"an incomplete board, last hour '"_lastHour_"'")
        set service=..Probe("")
        quit:'$isobject(service)
        // past the end of the recorded weather
        set service.Cursor=100000
        set service.LastHour=lastHour

        do ..Cycle(service,"last hour '"_lastHour_"'")
        do $$$AssertEquals(service.ReplayDone,1,"the replay is declared complete, last hour '"_lastHour_"'")
        do $$$AssertEquals(service.Sent.Count(),0,"nothing is sent, last hour '"_lastHour_"'")
        do ..AssertBoard(0,lastHour,"declared complete, last hour '"_lastHour_"'")
    }
    do $$$AssertEquals(..Logged(logId,"board state could not be saved"),0,"no save of the board failed")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-05, D-43 (5), the review's example: the Step of the first hot hour, the hour before the
/// stop hour, fails once. The hour is sent again, the zone opens at the stop hour and only then the
/// replay board turns complete.
Method TestLostStepHourIsSentAgain()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set logId=..LastLogId()
    set service=..Probe("")
    quit:'$isobject(service)
    set service.Cursor=..#STOPCURSOR-1
    set service.ProcessClass="BasketRisk.TestSupport.StepErrorProbe"

    do ..Cycle(service,"cycle 1, Step fails")
    do $$$AssertEquals(service.Sent.Count(),1,"cycle 1: one send")
    do $$$AssertEquals(service.Sent.GetAt(1),..#BEFORESTOP,"cycle 1 sends the hour before the stop hour")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR-1,"cycle 1: the cursor stays")
    do $$$AssertEquals(service.LastHour,"","cycle 1: no hour is taken as sent")
    do $$$AssertEquals(..Logged(logId,"send failed at "_..#BEFORESTOP),1,"cycle 1: the failed send is logged once")
    do ..AssertBoard(0,"","cycle 1, a zone was not evaluated")

    set service.ProcessClass="BasketRisk.TestSupport.RetryProcessProbe"
    do ..Cycle(service,"cycle 2")
    do $$$AssertEquals(service.Sent.GetAt(2),..#BEFORESTOP,"cycle 2 sends the same hour again")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR,"cycle 2: the cursor moves on")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.HoursCritical,1,"cycle 2: the hour is counted for the zone")
    kill state
    do ..AssertBoard(0,..#BEFORESTOP,"cycle 2, the replay goes on")

    do ..Cycle(service,"cycle 3")
    do $$$AssertEquals(service.Sent.GetAt(3),..#STOPHOUR,"cycle 3 sends the stop hour")
    do $$$AssertEquals(service.ProcessSent.GetAt(1),..#OPEN,"cycle 3: the zone opens")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR+1,"cycle 3: the cursor moved past the stop hour")
    do ..AssertBoard(0,..#STOPHOUR,"cycle 3, the replay is not declared complete")

    do ..Cycle(service,"cycle 4")
    do $$$AssertEquals(service.ReplayDone,1,"cycle 4: the replay is complete")
    do ..AssertBoard(1,..#STOPHOUR,"cycle 4, the replay is complete")
    do $$$AssertEquals(service.ProcessSent.Count(),1,"one request reached the Operation")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-04, D-43 (6): a completion save that fails is saved again at the next cycle, although
/// the replay is already done.
Method TestFailedCompletionSaveIsRetried()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    do ..Prime()
    set service=..Probe($listbuild("1"))
    quit:'$isobject(service)

    do ..Cycle(service,"cycle 1")
    do $$$AssertEquals(service.Pending,0,"cycle 1: the open is applied")
    do ..AssertBoard(0,..#STOPHOUR,"cycle 1, the replay is not declared complete")

    set service.EvaluatedFails=1
    set logId=..LastLogId()
    do ..Cycle(service,"cycle 2, the completion save fails")
    do $$$AssertEquals(service.ReplayDone,1,"cycle 2: the replay is complete")
    do ..AssertBoard(0,..#STOPHOUR,"cycle 2, the completion was not saved")
    do $$$AssertEquals(service.BoardOwed,1,"cycle 2: the board value is owed")
    do $$$AssertEquals(..Logged(logId,"board state could not be saved"),1,"cycle 2: the failed save is logged once")

    set service.EvaluatedFails=0
    do ..Cycle(service,"cycle 3, the save works")
    do ..AssertBoard(1,..#STOPHOUR,"cycle 3, the owed value is saved")
    do $$$AssertEquals(service.BoardOwed,0,"cycle 3: nothing is owed")
    do $$$AssertEquals(service.Sent.Count(),1,"still one send")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-04, D-43 (6), the unsafe direction in live mode: the board cannot be saved incomplete
/// after a lost send, and the next cycle saves it although its weather fetch fails.
Method TestFailedLiveSaveIsRetried()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","lost"))
    quit:'$isobject(service)

    do ..LiveCycle(service,..LiveAt(1),"live hour 1")
    do ..LiveCycle(service,..LiveAt(2),"live hour 2")
    do ..AssertBoard(1,..LiveAt(2),"hour 2, complete")

    set service.BoardFails=1
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, lost and the board cannot be saved")
    do ..AssertBoard(1,..LiveAt(2),"the row keeps its last saved value")
    do $$$AssertEquals(service.BoardOwed,1,"the incomplete board is owed")

    set service.BoardFails=0
    set service.FetchFails=1
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, the fetch fails")
    do $$$AssertEquals(service.Sent.Count(),3,"nothing is sent")
    do ..AssertBoard(0,..LiveAt(2),"the owed value is saved before the fetch")
    do $$$AssertEquals(service.BoardOwed,0,"nothing is owed")

    set service.FetchFails=0
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, again")
    do $$$AssertEquals(service.Sent.Count(),4,"hour 3 is sent and answered")
    do $$$AssertEquals(service.Sent.GetAt(4),..LiveAt(3),"the same hour")
    do $$$AssertEquals(service.SamplesSinceReset,3,"three samples are counted")
    do ..AssertBoard(1,..LiveAt(3),"hour 3, complete")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-06, D-45, D-46 (6), under D-41 (2) and D-43 (6), the review's sequence in live mode: hour
/// 3 is answered and cannot be saved, so it is owed; the send of hour 4 is lost while saves still fail.
/// The newer value is not complete, but it keeps the owed hour, and the next save that works writes
/// hour 3 as the last evaluated hour.
Method TestOwedHourSurvivesALostLiveSend()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","1","lost","1"))
    quit:'$isobject(service)
    do ..TwoAnsweredHours(service)

    set service.EvaluatedFails=1
    set logId=..LastLogId()
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, answered and the board cannot be saved")
    do $$$AssertEquals(service.SamplesSinceReset,3,"hour 3: three samples are counted")
    do ..AssertBoard(1,..LiveAt(2),"hour 3, the row keeps its last saved value")
    do $$$AssertEquals(service.BoardOwed,1,"hour 3: the board value is owed")
    do $$$AssertEquals(service.OwedHour,..LiveAt(3),"hour 3: the answered hour is owed")
    do $$$AssertEquals(service.OwedComplete,1,"hour 3: the owed value is complete")
    do $$$AssertEquals(..Logged(logId,"board state could not be saved"),1,"hour 3: the failed save is logged once")

    do ..LiveCycle(service,..LiveAt(4),"live hour 4, lost while saves still fail")
    do $$$AssertEquals(service.BoardOwed,1,"hour 4: a board value is still owed")
    do $$$AssertEquals(service.OwedHour,..LiveAt(3),"hour 4: the owed hour is kept")
    do $$$AssertEquals(service.OwedComplete,0,"hour 4: the newer flag wins")
    do ..AssertBoard(1,..LiveAt(2),"hour 4, the row keeps its last saved value")

    set service.EvaluatedFails=0
    set service.FetchFails=1
    do ..LiveCycle(service,..LiveAt(4),"live hour 4, the fetch fails")
    do ..AssertBoard(0,..LiveAt(3),"the owed value is saved before the fetch")
    do $$$AssertEquals(service.BoardOwed,0,"nothing is owed")
    do $$$AssertEquals(service.Sent.Count(),4,"nothing is sent")

    set service.FetchFails=0
    do ..LiveCycle(service,..LiveAt(4),"live hour 4, again")
    do $$$AssertEquals(service.SamplesSinceReset,4,"four samples are counted")
    do ..AssertBoard(1,..LiveAt(4),"hour 4, complete")

    do $$$AssertEquals(service.Sent.Count(),5,"five sends")
    for i=1:1:5 do $$$AssertEquals(service.Sent.GetAt(i),..LiveAt($piece("1,2,3,4,4",",",i)),"send "_i)
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// Review WR-06, D-45, D-46 (6), under D-41 (1) and (2), the same sequence in replay: the hour before
/// the stop hour is answered and cannot be saved, and the send of the stop hour is lost while saves
/// still fail. The owed hour is kept and saved as not complete, and the replay still turns complete
/// only in the cycle that declares it complete at the stop hour.
Method TestOwedHourSurvivesALostReplaySend()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set earlier="2026-11-26T15:00"
    set service=..Probe($listbuild("1","lost","1"))
    quit:'$isobject(service)
    set service.Cursor=..#STOPCURSOR-1
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#PROBEHOST,earlier,0),"an incomplete board")

    set service.EvaluatedFails=1
    do ..Cycle(service,"cycle 1, answered and the board cannot be saved")
    do $$$AssertEquals(service.Sent.GetAt(1),..#BEFORESTOP,"cycle 1 sends the hour before the stop hour")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR,"cycle 1: the cursor moves on")
    do $$$AssertEquals(service.BoardOwed,1,"cycle 1: the board value is owed")
    do $$$AssertEquals(service.OwedHour,..#BEFORESTOP,"cycle 1: the answered hour is owed")
    do $$$AssertEquals(service.OwedComplete,0,"cycle 1: the owed value is not complete")
    do ..AssertBoard(0,earlier,"cycle 1, the row keeps its last saved value")

    do ..Cycle(service,"cycle 2, lost while saves still fail")
    do $$$AssertEquals(service.Sent.GetAt(2),..#STOPHOUR,"cycle 2 sends the stop hour")
    do $$$AssertEquals(service.Cursor,..#STOPCURSOR,"cycle 2: the cursor stays")
    do $$$AssertEquals(service.BoardOwed,1,"cycle 2: a board value is still owed")
    do $$$AssertEquals(service.OwedHour,..#BEFORESTOP,"cycle 2: the owed hour is kept")
    do $$$AssertEquals(service.OwedComplete,0,"cycle 2: the owed value stays not complete")
    do ..AssertBoard(0,earlier,"cycle 2, the row keeps its last saved value")

    set service.EvaluatedFails=0
    set service.FetchFails=1
    do ..Cycle(service,"cycle 3, the fetch fails")
    do ..AssertBoard(0,..#BEFORESTOP,"cycle 3, the owed value is saved before the fetch")
    do $$$AssertEquals(service.BoardOwed,0,"cycle 3: nothing is owed")
    do $$$AssertEquals(service.Sent.Count(),2,"cycle 3: nothing is sent")

    set service.FetchFails=0
    do ..Cycle(service,"cycle 4")
    do $$$AssertEquals(service.Sent.GetAt(3),..#STOPHOUR,"cycle 4 sends the stop hour again")
    do $$$AssertEquals(service.ProcessSent.GetAt(1),..#OPEN,"cycle 4: the zone opens")
    do ..AssertBoard(0,..#STOPHOUR,"cycle 4, the replay is not declared complete")

    do ..Cycle(service,"cycle 5")
    do $$$AssertEquals(service.ReplayDone,1,"cycle 5: the replay is complete")
    do ..AssertBoard(1,..#STOPHOUR,"cycle 5, the replay is complete")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// UAT gap G-04-23, D-46 (6), Phase 2 D-21, under D-41 (2): a start of the Service drops an owed board
/// value. Live hour 3 is answered and cannot be saved, so it is owed; saves work again before the
/// start, so an owed value that survived it would be written. After the start nothing is owed, the row
/// is not complete with its stored lastHour, and hour 3 is never written.
Method TestStartDropsAnOwedBoardValue()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set service=..LiveProbe($listbuild("1","1","1","1"))
    quit:'$isobject(service)
    do ..TwoAnsweredHours(service)

    set service.EvaluatedFails=1
    set logId=..LastLogId()
    do ..LiveCycle(service,..LiveAt(3),"live hour 3, answered and the board cannot be saved")
    do $$$AssertEquals(service.SamplesSinceReset,3,"hour 3: three samples are counted")
    do ..AssertBoard(1,..LiveAt(2),"hour 3, the row keeps its last saved value")
    do $$$AssertEquals(service.BoardOwed,1,"hour 3: the board value is owed")
    do $$$AssertEquals(service.OwedHour,..LiveAt(3),"hour 3: the answered hour is owed")
    do $$$AssertEquals(service.OwedComplete,1,"hour 3: the owed value is complete")
    do $$$AssertEquals(..Logged(logId,"board state could not be saved"),1,"hour 3: the failed save is logged once")

    set service.EvaluatedFails=0
    do $$$AssertStatusOK(service.OnInit(),"OnInit ends normally")
    do $$$AssertEquals(service.BoardOwed,0,"after the start nothing is owed")
    do $$$AssertEquals(service.OwedHour,"","after the start no hour is owed")
    do $$$AssertEquals(service.OwedComplete,0,"after the start no complete flag is owed")
    do ..AssertBoard(0,..LiveAt(2),"after the start, the stored lastHour stays")

    set service.FetchFails=1
    do ..LiveCycle(service,..LiveAt(4),"live hour 4 after the start, the fetch fails")
    do ..AssertBoard(0,..LiveAt(2),"the old owed hour is not written")
    do $$$AssertEquals(service.Sent.Count(),3,"nothing is sent")
    do $$$AssertEquals(..Logged(logId,"board state could not be saved"),1,"no other save failed")

    set service.FetchFails=0
    do ..LiveCycle(service,..LiveAt(4),"live hour 4 after the start")
    do $$$AssertEquals(service.Sent.Count(),4,"hour 4: four sends")
    do $$$AssertEquals(service.SentReset.GetAt(4),1,"hour 4: the sample carries the reset")
    do $$$AssertEquals(service.SamplesSinceReset,1,"hour 4: the reset sample counts as one")
    do ..AssertBoard(0,..LiveAt(4),"hour 4, one sample since the start")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state, no humidity issue and no real board changed")
}

/// The stop hour as one sample of the replay, with no reset: dew point 7 is a critical hour for TESTZONE.
ClassMethod StopSample() As BasketRisk.Humidity.Sample
{
    set sample=##class(BasketRisk.Humidity.Sample).%New()
    set sample.Hour=..#STOPHOUR
    set sample.TempOut=7
    set sample.DewPointOut=7
    set sample.Reset=0
    set sample.AsOf=..#TODAY
    set sample.Mode="replay"
    quit sample
}

/// UAT gap G-04-8, Process.cls line 85: a zone whose Step fails makes the Process answer Pending.
Method TestStepErrorAnswersPending()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set logId=..LastLogId()
    // a host needs a configuration name to be created; no production item has this one
    set probe=##class(BasketRisk.TestSupport.StepErrorProbe).%New("BasketRisk.TestSupport.RetryProbe")
    do $$$AssertTrue($isobject(probe),"the probe is created")
    quit:'$isobject(probe)

    set sc=probe.OnRequest(..StopSample(),.response)
    do $$$AssertStatusOK(sc,"a failed zone does not fail the sample")
    do $$$AssertEquals(response.Pending,1,"the answer is pending")
    do $$$AssertEquals(response.NotEvaluated,1,"the answer says a zone was not evaluated")
    do $$$AssertEquals(probe.Sent.Count(),0,"no request reached the Operation")
    do $$$AssertEquals(..Logged(logId,"Zone "_..#ZONE_" at "_..#STOPHOUR_": "),1,"the zone error is logged")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state and no humidity issue changed")
}

/// UAT gap G-04-8, Process.cls line 96: an applied level that cannot be saved after an Ok answer makes
/// the Process answer Pending, and the next answer for the same hour sends the action again.
Method TestMarkAppliedErrorAnswersPending()
{
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set logId=..LastLogId()
    do ..Prime()
    set sample=..StopSample()
    set probe=##class(BasketRisk.TestSupport.MarkErrorProbe).%New("BasketRisk.TestSupport.RetryProbe")
    do $$$AssertTrue($isobject(probe),"the probe is created")
    quit:'$isobject(probe)

    set sc=probe.OnRequest(sample,.response)
    do $$$AssertStatusOK(sc,"a failed save does not fail the sample")
    do $$$AssertEquals(response.Pending,1,"the answer is pending")
    do $$$AssertEquals(response.NotEvaluated,0,"the zone was evaluated, only its action is not applied (D-31)")
    do $$$AssertEquals(probe.Sent.Count(),1,"one request reached the Operation")
    do $$$AssertEquals(probe.Sent.GetAt(1),..#OPEN,"the open of the stop hour")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.Level,"critical","the rule level is saved")
    do $$$AssertEquals(state.AppliedLevel,"","nothing is applied")
    do $$$AssertEquals(..Logged(logId,"Zone "_..#ZONE_": could not save the applied level"),1,"the failed save is logged")
    kill state

    set retry=##class(BasketRisk.TestSupport.RetryProcessProbe).%New("BasketRisk.TestSupport.RetryProbe")
    do $$$AssertTrue($isobject(retry),"the plain probe is created")
    quit:'$isobject(retry)

    set sc=retry.OnRequest(sample,.again)
    do $$$AssertStatusOK(sc,"the same hour again ends normally")
    do $$$AssertEquals(again.Pending,0,"nothing is pending")
    do $$$AssertEquals(retry.Sent.Count(),1,"the unapplied action is sent again")
    do $$$AssertEquals(retry.Sent.GetAt(1),..#OPEN,"the same action, level and hour")
    set state=##class(BasketRisk.Humidity.ZoneState).ForZone(..#ZONE)
    do $$$AssertEquals(state.AppliedLevel,"critical","the open is applied")
    do $$$AssertEquals(..Snapshot(),before,"no real zone state and no humidity issue changed")
}

}
