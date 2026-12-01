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

/// raise and lower change the same issue (ISS-02): alert 2 -> critical 3 -> alert 2, one row, one ID.
Method TestRaiseLowerSameIssue()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.first),1,"one issue after open")
    do $$$AssertEquals(first("severity"),2,"alert severity")
    do ..Do(..Req("raise","critical",61.07,"2026-11-21T20:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"raise Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.raised),1,"one issue after raise")
    do $$$AssertEquals(raised("ID"),first("ID"),"same ID after raise")
    do $$$AssertEquals(raised("severity"),3,"critical severity")
    do $$$AssertEquals(raised("urgency"),3,"critical urgency")
    do $$$AssertEquals(raised("description"),"Humidity critical in zone TESTZONE: estimated RH 61.1% at 2026-11-21T20:00Z","raise rewrote the description")
    do ..Do(..Req("lower","alert",57.4,"2026-11-22T17:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"lower Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.lowered),1,"one issue after lower")
    do $$$AssertEquals(lowered("ID"),first("ID"),"same ID after lower")
    do $$$AssertEquals(lowered("severity"),2,"alert severity again")
    do $$$AssertEquals(lowered("urgency"),2,"alert urgency again")
    do $$$AssertEquals(lowered("status"),"open","still open")
}

/// close is confirmed by reading the issue back (D-05): closed, manual, the comment, under 200 characters.
Method TestCloseReadsBack()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    do ..Do(..Req("close","",48.26,"2026-11-21T09:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"close Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.r),1,"the closed issue is still the only row")
    do $$$AssertEquals(r("status"),"closed","status is closed")
    do $$$AssertEquals(r("resolutionType"),"manual","resolutionType is manual")
    do $$$AssertEquals(r("resolutionNote"),"Zone TESTZONE normalised at 2026-11-21T09:00Z, estimated RH 48.3%","resolutionNote is the comment")
    do $$$AssertTrue($length(r("resolutionNote"))<200,"comment is under 200 characters")
    // closing again is not an error and changes nothing
    do ..Do(..Req("close","",47.9,"2026-11-21T10:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"closing a closed issue is Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.again),1,"still one row")
    do $$$AssertEquals(again("resolutionNote"),r("resolutionNote"),"the first comment stays")
}

/// D-04: an open after a close reopens the same issue and clears the close data.
Method TestReopenClearsResolution()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do ..Do(..Req("close","",48.26,"2026-11-21T09:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"close Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.closed),1,"one row while closed")
    do $$$AssertEquals(closed("status"),"closed","closed before the reopen")
    do ..Do(..Req("open","alert",52.9,"2026-11-23T17:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"reopen Ok: "_resp.Message)
    do $$$AssertEquals(resp.Message,"reopened","the answer says reopened")
    do $$$AssertEquals(..Rows(uid,.reopened),1,"one row after the reopen")
    do $$$AssertEquals(reopened("ID"),closed("ID"),"same ID")
    do $$$AssertEquals(reopened("status"),"open","status is open")
    do $$$AssertEquals(reopened("resolutionNote"),"","resolutionNote is cleared")
    do $$$AssertEquals(reopened("resolutionType"),"","resolutionType is cleared")
    do $$$AssertEquals(reopened("description"),"Humidity alert in zone TESTZONE: estimated RH 52.9% at 2026-11-23T17:00Z","the text follows the new event")
}

/// RESEARCH Pitfall 9: an open, raise or lower on a uid that no longer exists creates it again.
Method TestRecreateAfterDelete()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    do ##class(BasketRisk.Issue.Api).Delete(uid,.code)
    do $$$AssertEquals(code,200,"the issue was deleted")
    do $$$AssertEquals(..Rows(uid,.gone),0,"no row after the delete")
    do ..Do(..Req("raise","critical",61.07,"2026-11-21T20:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"raise on a deleted uid Ok: "_resp.Message)
    do $$$AssertEquals(resp.Message,"created","the raise created the issue")
    do $$$AssertEquals(..Rows(uid,.raised),1,"one row after the raise")
    do $$$AssertEquals(raised("severity"),3,"critical severity")
    do ##class(BasketRisk.Issue.Api).Delete(uid,.code)
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open on a deleted uid Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.opened),1,"one row after the open")
}

/// Closing a zone whose issue does not exist is fine and creates nothing.
Method TestCloseAbsentIsOk()
{
    do ..Do(..Req("close","",48.26,"2026-11-21T09:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"close of an absent uid is Ok: "_resp.Message)
    do $$$AssertEquals(resp.Message,"absent","the answer says absent")
    do $$$AssertEquals(..Rows(..#PREFIX_..#ZONE,.r),0,"nothing was created")
}

/// D-05: a comment over 512 characters is reported as success by SCO and leaves the issue open.
/// CloseAndConfirm must see that and fail so the caller retries.
Method TestCloseSilentFailureDetected()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    set long=$translate($justify("",600)," ","x")
    do $$$AssertEquals($length(long),600,"the comment has 600 characters")
    set sc=##class(BasketRisk.Issue.Operation).CloseAndConfirm(uid,long)
    do $$$AssertStatusNotOK(sc,"CloseAndConfirm fails when the issue stays open")
    do $$$AssertEquals(..Rows(uid,.r),1,"one row")
    do $$$AssertEquals(r("status"),"open","the issue is still open")
    set sc=##class(BasketRisk.Issue.Operation).CloseAndConfirm(uid,"zone normalised")
    do $$$AssertStatusOK(sc,"a short comment closes it")
    do $$$AssertEquals(..Rows(uid,.r),1,"one row")
    do $$$AssertEquals(r("status"),"closed","closed with the short comment")
}

/// D-21: reset deletes only uids under its prefix. A sentinel outside the prefix survives.
Method TestResetOnlyPrefix()
{
    set sentinel="BasketRisk-test-sentinel"
    set body={}
    set body.uid=sentinel
    set body.impactedObjectType="Product"
    set body.impactedObjectId="PART001"
    set body.source=..#SOURCE
    do ##class(BasketRisk.Issue.Api).Create(body,.code)
    do $$$AssertEquals(code,201,"the sentinel was created")
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00","OTHERZONE"),.resp)
    do $$$AssertEquals(resp.Ok,1,"a second zone opened: "_resp.Message)
    do ..Do(..Req("reset"),.resp)
    do $$$AssertEquals(resp.Ok,1,"reset Ok: "_resp.Message)
    do $$$AssertEquals(resp.Message,"deleted 2, failed 0","reset deleted the two zone issues")
    do $$$AssertEquals(..Rows(..#PREFIX_..#ZONE,.r),0,"TESTZONE issue is gone")
    do $$$AssertEquals(..Rows(..#PREFIX_"OTHERZONE",.r),0,"OTHERZONE issue is gone")
    do $$$AssertEquals(..Rows(sentinel,.r),1,"the sentinel survived the reset")
    do ##class(BasketRisk.Issue.Api).Delete(sentinel,.code)
    do $$$AssertEquals(code,200,"the test deleted the sentinel itself")
}

/// A prefix that is empty, short, or without the trailing hyphen is refused and deletes nothing.
Method TestResetRefusesBadPrefix()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    for prefix="","Basket","BasketRisk-","BasketRisk-test","humidity-","SC-" {
        do ##class(BasketRisk.Issue.Operation).Apply(..Req("reset"),.resp,prefix,..#SOURCE)
        do $$$AssertEquals(resp.Ok,0,"reset with prefix '"_prefix_"' is refused")
        do $$$AssertEquals(..Rows(uid,.r),1,"the issue is still there after the refused prefix '"_prefix_"'")
    }
    // the same guard protects every other action
    do ##class(BasketRisk.Issue.Operation).Apply(..Req("open","alert",55.21,"2026-11-21T03:00","OTHERZONE"),.resp,"Basket",..#SOURCE)
    do $$$AssertEquals(resp.Ok,0,"open with a bad prefix is refused")
    do $$$AssertEquals(..Rows("BasketOTHERZONE",.r),0,"nothing was created under the bad prefix")
}

/// A zone id that is not upper-case letters, digits and underscore never reaches SCO.
Method TestBadZoneIdRefused()
{
    for zone="dock; x","dock","A-B","","ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789" {
        do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00",zone),.resp)
        do $$$AssertEquals(resp.Ok,0,"open with zone '"_zone_"' is refused")
        do $$$AssertEquals(..Rows(..#PREFIX_zone,.r),0,"nothing was created for zone '"_zone_"'")
    }
}

/// open needs the data to write: a level, an RH, an hour and, for a new issue, the AsOf date.
Method TestIncompleteRequestRefused()
{
    do ..Do(..Req("open","",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,0,"no level is refused")
    do ..Do(..Req("open","alert","","2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,0,"no rh is refused")
    do ..Do(..Req("open","alert",55.21,""),.resp)
    do $$$AssertEquals(resp.Ok,0,"no hour is refused")
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00","TESTZONE",""),.resp)
    do $$$AssertEquals(resp.Ok,0,"a new issue without AsOf is refused")
    do $$$AssertEquals(..Rows(..#PREFIX_..#ZONE,.r),0,"nothing was created")
}

}
