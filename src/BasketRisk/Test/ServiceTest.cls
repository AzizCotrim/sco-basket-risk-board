/// Sync calls have a finite timeout and a missing answer is an error (gap G-02-3, debug session
/// humidity-replay-not-advancing, author answer Q2 in 02-NOTES.md).
///
/// Ensemble returns an OK status with no response when a SendRequestSync timeout expires, so
/// Service.Answered turns that case into an error. The class also pins the ReplayUntil host setting
/// (D-25). These tests are pure: they build in-memory objects and read class parameters and compiled
/// class definitions, they never call a host or the production.
Class BasketRisk.Test.ServiceTest Extends %UnitTest.TestCase
{

/// No response object with an OK status is a timeout: it must become an error naming the target
/// and the seconds waited.
Method TestNoAnswerIsError()
{
    set sc=##class(BasketRisk.Humidity.Service).Answered($$$OK,"","BasketRisk.Humidity.Process",30)
    do $$$AssertTrue($$$ISERR(sc),"no response with an OK status is an error")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["no answer","the text says there was no answer")
    do $$$AssertTrue(text["BasketRisk.Humidity.Process","the text names the target")
    do $$$AssertTrue(text["30","the text names the seconds waited")
}

/// A response object with an OK status passes.
Method TestAnswerPasses()
{
    set resp=##class(Ens.Response).%New()
    set sc=##class(BasketRisk.Humidity.Service).Answered($$$OK,resp,"BasketRisk.Humidity.Process",30)
    do $$$AssertTrue($$$ISOK(sc),"a response with an OK status passes")
}

/// The target's own error is returned as it is, not replaced by the no answer text.
Method TestErrorPassesThrough()
{
    set boom=$$$ERROR($$$GeneralError,"boom")
    set sc=##class(BasketRisk.Humidity.Service).Answered(boom,"","BasketRisk.Humidity.Process",30)
    do $$$AssertTrue($$$ISERR(sc),"an error status stays an error")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["boom","the target's error text is kept")
    do $$$AssertTrue(text'["no answer","the no answer text is not added to a real error")
}

/// SYNC_TIMEOUT_SECONDS=30 (02-NOTES.md, author decision) and Q2 (the Process uses the same value):
/// no call can wait without a limit.
Method TestSyncTimeoutIsFinite()
{
    set service=##class(BasketRisk.Humidity.Service).#SYNCTIMEOUT
    set process=##class(BasketRisk.Humidity.Process).#SYNCTIMEOUT
    do $$$AssertEquals(service,30,"the Service waits 30 s for the Process")
    do $$$AssertEquals(process,30,"the Process waits 30 s for the Operation")
    do $$$AssertTrue(service>0,"the Service timeout is above 0, so it is a real limit")
    do $$$AssertTrue(process>0,"the Process timeout is above 0, so it is a real limit")
}

/// D-42: right after an answered sample the board is complete only in live mode with nothing pending
/// and at least the needed number of answered samples since the reset; a replay never turns complete
/// after a sample.
Method TestCompleteAfter()
{
    // pending, evaluated and needed of each argument set; every one is 0 in replay
    for args="0,1,2","0,2,2","0,3,2","1,2,2","0,2,","0,2,0" {
        set done=##class(BasketRisk.Humidity.Service).CompleteAfter("replay",$piece(args,",",1),$piece(args,",",2),$piece(args,",",3))
        do $$$AssertEquals(done,0,"replay, pending,evaluated,needed "_args)
    }
    do $$$AssertEquals(##class(BasketRisk.Humidity.Service).CompleteAfter("live",0,1,2),0,"live, one sample of two (CR-01)")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Service).CompleteAfter("live",0,2,2),1,"live, two samples of two")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Service).CompleteAfter("live",0,3,2),1,"live, three samples of two")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Service).CompleteAfter("live",1,2,2),0,"live, an action pending")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Service).CompleteAfter("live",0,2,""),0,"live, an answer without a needed number")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Service).CompleteAfter("live",0,2,0),0,"live, a needed number of 0")
}

/// D-44: the hour one hour later, over a day, a month and a year end; a text that is not a valid hour
/// has none.
Method TestHourAfter()
{
    for args="2026-11-26T13:00,2026-11-26T14:00","2026-11-26T23:00,2026-11-27T00:00","2026-11-30T23:00,2026-12-01T00:00","2026-12-31T23:00,2027-01-01T00:00" {
        set hour=$piece(args,",",1)
        do $$$AssertEquals(##class(BasketRisk.Humidity.Service).HourAfter(hour),$piece(args,",",2),"the hour after "_hour)
    }
    for hour="","2026-11-26T24:00","2026-11-26 13:00" {
        do $$$AssertEquals(##class(BasketRisk.Humidity.Service).HourAfter(hour),"","no hour after '"_hour_"'")
    }
}

/// ReplayUntil is a Basic host setting of type String (D-25). The default hour belongs to the author
/// (D-26), so no value is pinned: whatever is compiled must be a valid stop for Today 2026-12-11.
Method TestReplayUntilIsASetting()
{
    set settings=","_##class(BasketRisk.Humidity.Service).#SETTINGS_","
    do $$$AssertTrue(settings[",ReplayUntil:Basic,","ReplayUntil is a Basic setting")
    do $$$AssertTrue(settings[",Today:Basic,","Today is still a Basic setting")

    set property=##class(%Dictionary.CompiledProperty).%OpenId("BasketRisk.Humidity.Service||ReplayUntil")
    do $$$AssertTrue($isobject(property),"the compiled class has the ReplayUntil property")
    quit:'$isobject(property)
    do $$$AssertEquals(property.Type,"%Library.String","ReplayUntil is a string")

    set default=property.InitialExpression
    if ($extract(default)="""")&&($extract(default,*)="""") set default=$extract(default,2,*-1)
    set sc=##class(BasketRisk.Humidity.Weather).ReplayStop("2026-12-11",default,.stop)
    do $$$AssertStatusOK(sc,"the compiled default '"_default_"' is a valid stop for Today 2026-12-11")
}

}
