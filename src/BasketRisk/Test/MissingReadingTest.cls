/// D-17 and D-30 end to end: a replay hour without a sensor reading, or with a soft lot that has no
/// zone link, goes through the real Service cycle and the real Process. It must log an error, make the
/// Service send the same hour again, and change no zone state and no issue. The Service cycle reads the
/// recorded weather from weather-mock; the send is replaced by BasketRisk.TestSupport.ServiceProbe, so
/// the running production is not touched. The missing link is a delete inside a transaction that is
/// rolled back. Run it while the replay is not advancing (after "replay complete"), or the real hosts
/// change the state that is compared.
Class BasketRisk.Test.MissingReadingTest Extends %UnitTest.TestCase
{

/// An hour later than the last sensor reading.
Parameter NOREADING = "2026-12-12T00:00";

/// First recorded replay hour.
Parameter FIRSTHOUR = "2026-11-20T00:00";

/// The uid prefix of the real humidity issues.
Parameter ISSUES = "BasketRisk-humidity-";

/// Ens_Util.Log Type of an error.
Parameter LOGERROR = 2;

/// Transaction level before the running test, for the guard in OnAfterOneTest.
Property Level As %Integer;

Method OnBeforeOneTest(testname As %String) As %Status
{
    set ..Level=$tlevel
    quit $$$OK
}

/// Rolls back any transaction a failed test left open, so a deleted lot to zone link never stays.
Method OnAfterOneTest(testname As %String) As %Status
{
    while $tlevel>..Level {
        trollback 1
    }
    quit $$$OK
}

/// Every ZoneState row and every humidity issue as one comparable text.
ClassMethod Snapshot() As %String
{
    set text=""
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT ZoneId, ""Level"", AppliedLevel, HoursAlert, HoursCritical, HoursBelow, LastHour, LastRh, Since, IssueUid, PeakRh, PeakHour, CriticalEpisodes FROM BasketRisk_Humidity.ZoneState ORDER BY ZoneId")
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
    quit text
}

ClassMethod LastLogId() As %Integer
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT MAX(%ID) FROM Ens_Util.Log")
    do rs.%Next()
    quit +rs.%GetData(1)
}

/// Number of error rows after logId whose text contains fragment.
ClassMethod Errors(logId As %Integer, fragment As %String) As %Integer
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) FROM Ens_Util.Log WHERE %ID > ? AND Type = ? AND $FIND(Text, ?) > 0",logId,..#LOGERROR,fragment)
    do rs.%Next()
    quit +rs.%GetData(1)
}

Method TestMissingReadingKeepsHourAndState()
{
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).Mode(),"replay","the container is in replay mode")
    // a host needs a configuration name to be created; no production item has this one
    set service=##class(BasketRisk.TestSupport.ServiceProbe).%New("BasketRisk.TestSupport.Probe")
    do $$$AssertTrue($isobject(service),"the probe is created")
    quit:'$isobject(service)
    set service.MissingHour=..#NOREADING
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set logId=..LastLogId()

    for cycle=1,2 {
        set sc=service.OnProcessInput("",.output,.hint)
        do $$$AssertStatusOK(sc,"cycle "_cycle_" ends normally")
        do $$$AssertTrue(service.ProcessError["no sensor reading","cycle "_cycle_": the Process refused the sample: "_service.ProcessError)
    }

    do $$$AssertEquals(service.Sent.Count(),2,"both cycles sent a sample")
    do $$$AssertEquals(service.Sent.GetAt(1),..#FIRSTHOUR,"the first send is the first replay hour")
    do $$$AssertEquals(service.Sent.GetAt(2),..#FIRSTHOUR,"the same hour is sent again")
    do $$$AssertEquals(service.SentReset.GetAt(2),1,"the retry still carries the reset")
    do $$$AssertEquals(service.Cursor,0,"the cursor did not advance")
    do $$$AssertEquals(service.NeedsReset,1,"the reset is still pending")
    do $$$AssertEquals(service.LastHour,"","no hour counts as sent")
    do $$$AssertEquals(service.ReplayDone,0,"the replay is not complete")

    do $$$AssertEquals(..Errors(logId,"Zone inputs for "_..#NOREADING),2,"the Process logged an error for each cycle")
    do $$$AssertEquals(..Errors(logId,"send failed at "_..#FIRSTHOUR),2,"the Service logged a retry for each cycle")
    do $$$AssertEquals(..Snapshot(),before,"no zone state and no humidity issue changed")
}

/// A soft lot with stock and no zone link, on an hour that has readings: the Process refuses the
/// sample before the reset and before any step (D-30). The link is deleted in a transaction; what the
/// cycles wrote, the Event Log rows included, is read before the rollback and asserted after it,
/// because the rollback would remove the assertion results.
Method TestMissingLinkKeepsHourAndState()
{
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).Mode(),"replay","the container is in replay mode")
    set service=##class(BasketRisk.TestSupport.ServiceProbe).%New("BasketRisk.TestSupport.Probe")
    do $$$AssertTrue($isobject(service),"the probe is created")
    quit:'$isobject(service)
    set service.MissingHour=..#FIRSTHOUR
    set items=$listfromstring(##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS)
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 uid FROM SC_Data.ProductInventory WHERE productId %INLIST ? AND quantity > ? ORDER BY uid",items,0)
    set lot=""
    if rs.%Next() set lot=rs.%GetData(1)
    do $$$AssertTrue(lot'="","a soft lot with stock exists")
    quit:lot=""
    set before=..Snapshot()
    do $$$AssertTrue($extract(before,1,6)'="error:","the state can be read: "_$extract(before,1,200))
    set logId=..LastLogId()

    set level=$tlevel
    set deleted=0,failure="",during="",refusals=0,retries=0,setupErrors=0
    set cycleStatus(1)=$$$OK,cycleStatus(2)=$$$OK
    set processError(1)="",processError(2)=""
    try {
        tstart
        set rs=##class(%SQL.Statement).%ExecDirect(,"DELETE FROM SC_Data.BasketRiskLotZone WHERE lotId = ?",lot)
        if rs.%SQLCODE=0 set deleted=rs.%ROWCOUNT
        if deleted=1 {
            for cycle=1,2 {
                set cycleStatus(cycle)=service.OnProcessInput("",.output,.hint)
                set processError(cycle)=service.ProcessError
            }
        }
        set during=..Snapshot()
        set refusals=..Errors(logId,"Zone inputs for "_..#FIRSTHOUR)
        set retries=..Errors(logId,"send failed at "_..#FIRSTHOUR)
        set setupErrors=..Errors(logId,"setup_zones.sh")
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }

    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals(deleted,1,"one link was deleted")
    for cycle=1,2 {
        do $$$AssertStatusOK(cycleStatus(cycle),"cycle "_cycle_" ends normally")
        do $$$AssertTrue(processError(cycle)["setup_zones.sh","cycle "_cycle_": the Process refused the sample: "_processError(cycle))
    }
    do $$$AssertEquals(service.Sent.Count(),2,"both cycles sent a sample")
    do $$$AssertEquals(service.Sent.GetAt(1),..#FIRSTHOUR,"the first send is the first replay hour")
    do $$$AssertEquals(service.Sent.GetAt(2),..#FIRSTHOUR,"the same hour is sent again")
    do $$$AssertEquals(service.SentReset.GetAt(1),1,"the first send carries the reset")
    do $$$AssertEquals(service.SentReset.GetAt(2),1,"the retry still carries the reset")
    do $$$AssertEquals(service.Cursor,0,"the cursor did not advance")
    do $$$AssertEquals(service.NeedsReset,1,"the reset is still pending")
    do $$$AssertEquals(service.LastHour,"","no hour counts as sent")
    do $$$AssertEquals(service.ReplayDone,0,"the replay is not complete")
    do $$$AssertEquals(refusals,2,"the Process logged a zone inputs error for each cycle")
    do $$$AssertEquals(retries,2,"the Service logged a retry for each cycle")
    do $$$AssertTrue(setupErrors>=2,"the logged errors name the setup script: "_setupErrors)
    do $$$AssertEquals(during,before,"no zone state and no humidity issue changed")
    do $$$AssertEquals(..Snapshot(),before,"nothing differs after the rollback")
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Exposure).CheckLinks(),"the link is back after the rollback")
}

}
