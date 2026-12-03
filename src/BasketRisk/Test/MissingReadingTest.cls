/// D-17 end to end: a replay hour without a sensor reading goes through the real Service cycle and the
/// real Process. It must log an error, make the Service send the same hour again, and change no zone
/// state and no issue. The Service cycle reads the recorded weather from weather-mock; the send is
/// replaced by BasketRisk.TestSupport.ServiceProbe, so the running production is not touched. Run it
/// while the replay is not advancing (after "replay complete"), or the real hosts change the state
/// that is compared.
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

}
