/// Sync calls have a finite timeout and a missing answer is an error (gap G-02-3, debug session
/// humidity-replay-not-advancing, author answer Q2 in 02-NOTES.md).
///
/// Ensemble returns an OK status with no response when a SendRequestSync timeout expires, so
/// Service.Answered turns that case into an error. These tests are pure: they build in-memory
/// objects and read class parameters, they never call a host or the production.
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

}
