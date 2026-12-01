/// Issue lifecycle against the live SCO. Every uid starts with BasketRisk-test-, so no issue that
/// belongs to SCO or to the real humidity run is touched. Expected values are the author's
/// (02-NOTES.md): alert is severity 2 / urgency 2, critical is 3 / 3, and the impacted lot for
/// LOT=today is d9abe5f0-6cc5-4c2d-afac-3991f6893ea7 at 2026-12-11 and
/// dfed08d5-0030-47df-8786-98d6baad9e6b at 2026-11-21 (the dataset is read-only).
Class BasketRisk.Test.IssueTest Extends %UnitTest.TestCase
{

Parameter PREFIX = "BasketRisk-test-humidity-";

Parameter SOURCE = "BasketRisk-test";

Parameter ZONE = "TESTZONE";

/// Soft lot expected at Today 2026-12-11.
Parameter LOTTODAY = "d9abe5f0-6cc5-4c2d-afac-3991f6893ea7";

/// Soft lot expected at 2026-11-21.
Parameter LOTEARLY = "dfed08d5-0030-47df-8786-98d6baad9e6b";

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

/// Every test starts from an empty test prefix.
Method OnBeforeOneTest(testname As %String) As %Status
{
    do ..Clean()
    quit $$$OK
}

/// Removes every test issue, including the sentinel of TestResetOnlyPrefix.
ClassMethod Clean()
{
    do ##class(BasketRisk.Issue.Operation).Apply(..Req("reset","","",""),.resp,..#PREFIX,..#SOURCE)
    do ##class(BasketRisk.Issue.Api).Delete("BasketRisk-test-sentinel",.code)
}

/// A request for the test zone. level, rh and hour may be empty for close and reset.
ClassMethod Req(action As %String, level As %String = "", rh As %String = "", hour As %String = "", zone As %String = {..#ZONE}, asOf As %String = "2026-12-11") As BasketRisk.Issue.Request
{
    set req=##class(BasketRisk.Issue.Request).%New()
    set req.Action=action
    set req.ZoneId=zone
    set req.Level=level
    set req.Rh=rh
    set req.Hour=hour
    set req.Since=hour
    set req.AsOf=asOf
    quit req
}

/// Applies one request with the test prefix and source.
ClassMethod Do(req As BasketRisk.Issue.Request, Output resp As BasketRisk.Issue.Response)
{
    do ##class(BasketRisk.Issue.Operation).Apply(req,.resp,..#PREFIX,..#SOURCE)
}

/// Number of SC_Data.Issue rows for a uid; the columns of the first row land in row().
ClassMethod Rows(uid As %String, Output row) As %Integer
{
    kill row
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT ID, severity, urgency, status, source, issueRegion, impactedObjectType, impactedObjectId, description, issueData, resolutionNote, resolutionType FROM SC_Data.Issue WHERE uid = ?")
    set rs=statement.%Execute(uid)
    set n=0
    while rs.%Next() {
        set n=n+1
        if n=1 {
            for column="ID","severity","urgency","status","source","issueRegion","impactedObjectType","impactedObjectId","description","issueData","resolutionNote","resolutionType" {
                set row(column)=rs.%Get(column)
            }
        }
    }
    quit n
}

/// An open for a zone creates exactly one issue with the D-07 fields, the author's severity and lot.
Method TestOpenCreatesOneIssue()
{
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open answers Ok: "_resp.Message)
    set uid=..#PREFIX_..#ZONE
    do $$$AssertEquals(resp.Uid,uid,"the response names the uid")
    do $$$AssertEquals(..Rows(uid,.r),1,"exactly one issue for the zone")
    do $$$AssertEquals(r("severity"),2,"alert severity is 2")
    do $$$AssertEquals(r("urgency"),2,"alert urgency is 2")
    do $$$AssertEquals(r("status"),"open","status is open")
    do $$$AssertEquals(r("source"),..#SOURCE,"source")
    do $$$AssertEquals(r("issueRegion"),..#ZONE,"issueRegion is the zone id")
    do $$$AssertEquals(r("impactedObjectType"),"ProductInventory","impacted object type")
    do $$$AssertEquals(r("impactedObjectId"),..#LOTTODAY,"impacted lot is the earliest soft lot on or after 2026-12-11")
    do $$$AssertEquals(r("description"),"Humidity alert in zone TESTZONE: estimated RH 55.2% at 2026-11-21T03:00Z","description text")
    do $$$AssertTrue($length(r("description"))'>128,"description has at most 128 characters")
    set data={}.%FromJSON(r("issueData"))
    do $$$AssertTrue($length(r("issueData"))'>512,"issueData has at most 512 characters")
    for key="zone","level","rh","since","hour" {
        do $$$AssertTrue(data.%IsDefined(key),"issueData has key "_key)
    }
    do $$$AssertEquals(data.%Get("zone"),..#ZONE,"issueData zone")
    do $$$AssertEquals(data.%Get("level"),"alert","issueData level")
    do $$$AssertEquals(data.%Get("rh"),55.2,"issueData rh is rounded to one decimal")
}

/// A second open for the same zone updates the issue, it never creates another.
Method TestOpenTwiceKeepsOneIssue()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"first open Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.first),1,"one issue after the first open")
    do ..Do(..Req("open","alert",56.4,"2026-11-21T04:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"second open Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.second),1,"still one issue after the second open")
    do $$$AssertEquals(second("ID"),first("ID"),"same ID")
    do $$$AssertEquals(second("description"),"Humidity alert in zone TESTZONE: estimated RH 56.4% at 2026-11-21T04:00Z","the second open updated the text")
}

/// The author's LOT rule: earliest-expiring soft lot in stock on or after the reference date.
Method TestExposedLotRule()
{
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Exposure).MostExposedLot("DOCK","2026-12-11",.lot),"lot for 2026-12-11")
    do $$$AssertEquals(lot,..#LOTTODAY,"lot on or after 2026-12-11")
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Exposure).MostExposedLot("DOCK","2026-11-21",.lot),"lot for 2026-11-21")
    do $$$AssertEquals(lot,..#LOTEARLY,"lot on or after 2026-11-21")
    do $$$AssertStatusNotOK(##class(BasketRisk.Humidity.Exposure).MostExposedLot("DOCK","2099-01-01",.lot),"no lot far in the future")
}

}
