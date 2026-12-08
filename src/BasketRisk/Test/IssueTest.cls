/// Issue lifecycle against the live SCO, on the real zones DOCK (exposed soft lots) and RECEIVING
/// (none). Every uid starts with BasketRisk-test-, so no issue that belongs to SCO or to the real
/// humidity run is touched. Severity and urgency are the author's (02-NOTES.md): alert is 2 / 2,
/// critical is 3 / 3. The issueData is the readable sentences the author approved on 2026-12-08
/// (06 deferred-items.md); the expected texts are written here, not built with the code under test.
/// Every expected impact value (lots, units, orders, basket and store rows, the
/// impacted lot and the order window) is read from data/zone-expected.json, which
/// scripts/zone_oracle.py wrote before the code (03-04); run_tests.sh copies data/ into the
/// container and scripts/setup_zones.sh must have run. RH values are the tests' own inputs.
Class BasketRisk.Test.IssueTest Extends %UnitTest.TestCase
{

Parameter PREFIX = "BasketRisk-test-humidity-";

Parameter SOURCE = "BasketRisk-test";

Parameter ZONE = "DOCK";

/// A zone that holds no exposed soft lot in the key.
Parameter EMPTYZONE = "RECEIVING";

Parameter KEYFILE = "/tmp/basketrisk-data/zone-expected.json";

/// The reference date of every request and of the key run that is used.
Parameter TODAY = "2026-12-11";

/// The example the author approved on 2026-12-08, verbatim.
Parameter APPROVED = "Critical humidity in DOCK: 62.4% RH, since Nov 25 19:00 UTC (checked Nov 26 06:00). Peak 72.3% on Nov 22 10:00; 3 critical episodes. Exposed: 15 lots, 11,563 units. Orders at risk: 29. Baskets (orders): PROD007 (13), PROD008 (12), PROD002 (10), PROD004 (8), PROD001 (7). Stores (orders, first due): CUST007 (3, Dec 10), CUST009 (7, Dec 10), CUST001 (2, Dec 11), CUST003 (4, Dec 13), CUST005 (3, Dec 13), CUST004 (3, Dec 14), CUST010 (4, Dec 14). Not listed: 2.";

/// The short JSON an issue held before 2026-12-08, with the values of the approved example.
Parameter OLDJSON = "{""zone"":""DOCK"",""level"":""critical"",""rh"":62.4,""since"":""2026-11-25T19:00Z"",""hour"":""2026-11-26T06:00Z"",""peakRh"":72.3,""peakHour"":""2026-11-22T10:00Z"",""criticalEpisodes"":3,""lots"":15,""units"":11563,""orders"":29,""baskets"":[[""PROD007"",13],[""PROD008"",12],[""PROD002"",10],[""PROD004"",8],[""PROD001"",7]],""stores"":[[""CUST007"",3,""2026-12-10""],[""CUST009"",7,""2026-12-10""],[""CUST001"",2,""2026-12-11""],[""CUST003"",4,""2026-12-13""],[""CUST005"",3,""2026-12-13""],[""CUST004"",3,""2026-12-14""],[""CUST010"",4,""2026-12-14""]],""more"":2}";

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
    do ##class(BasketRisk.Issue.Operation).Apply(..Req("reset","","",""),.resp,..#PREFIX,..#SOURCE,..Window())
    do ##class(BasketRisk.Issue.Api).Delete("BasketRisk-test-sentinel",.code)
}

/// The run of the zone key whose today is TODAY, or "".
ClassMethod Key() As %DynamicObject
{
    set key=##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
    set runs=key.runs.%GetIterator()
    while runs.%GetNext(.i,.run) {
        if run.today=..#TODAY return run
    }
    quit ""
}

/// The entry of one zone in that run, or "".
ClassMethod ZoneKey(zone As %String) As %DynamicObject
{
    set zones=..Key().zones.%GetIterator()
    while zones.%GetNext(.i,.entry) {
        if entry.zone=zone return entry
    }
    quit ""
}

/// The order window of that run, in days (the author's number, D-19).
ClassMethod Window() As %Integer
{
    quit ..Key()."window_days"
}

/// "1 lot", "2 lots".
ClassMethod Counted(count As %Integer, word As %String) As %String
{
    quit count_" "_word_$select(count=1:"",1:"s")
}

/// The D-23 headline of a zone built from the key. rh is the text with one decimal.
ClassMethod Headline(zone As %String, rh As %String, level As %String) As %String
{
    set entry=..ZoneKey(zone)
    set head=zone_" "_rh_"% "_level_": "
    if entry.lots=0 quit head_"no exposed soft lots"
    quit head_..Counted(entry.lots,"lot")_", "_..Counted(entry.baskets.%Size(),"basket")_", "_..Counted(entry.orders,"order")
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
    do ##class(BasketRisk.Issue.Operation).Apply(req,.resp,..#PREFIX,..#SOURCE,..Window())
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

/// "Dec 10" of a yyyy-mm-dd date or of a yyyy-mm-ddThh:00 hour.
ClassMethod Day(date As %String) As %String
{
    quit $piece("Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec",",",+$extract(date,6,7))_" "_+$extract(date,9,10)
}

/// The impact sentences of a zone from the key, with every basket and store row listed.
ClassMethod ImpactSentences(zone As %String) As %String
{
    set entry=..ZoneKey(zone)
    set text="Exposed: "_..Counted(entry.lots,"lot")_", "_$fnumber(entry.units,",")_" unit"_$select(entry.units=1:"",1:"s")_". Orders at risk: "_entry.orders_"."
    set rows="",iterator=entry.baskets.%GetIterator()
    while iterator.%GetNext(,.row) {
        set rows=rows_$select(rows="":"",1:", ")_row.id_" ("_row.orders_")"
    }
    if rows'="" set text=text_" Baskets (orders): "_rows_"."
    set rows="",iterator=entry.stores.%GetIterator()
    while iterator.%GetNext(,.row) {
        set rows=rows_$select(rows="":"",1:", ")_row.id_" ("_row.orders_", "_..Day(row.earliest)_")"
    }
    if rows'="" set text=text_" Stores (orders, first due): "_rows_"."
    quit text
}

/// The issueData of a SCO issue row against the key's entry of a zone: it fits 512 characters and ends
/// with the impact sentences of the key, every row listed (the real chain of a zone fits whole).
Method AssertImpact(text As %String, zone As %String, tag As %String)
{
    do $$$AssertTrue($length(text)'>512,tag_": issueData has at most 512 characters, it has "_$length(text))
    set expected=..ImpactSentences(zone)
    do $$$AssertEquals($extract(text,$length(text)-$length(expected)+1,*),expected,tag_": the details end with the impact of the key")
}

/// An open for DOCK writes the D-23 headline and the sentences of the zone's chain, and points
/// at the zone's earliest-expiring exposed lot (D-20).
Method TestImpactDataFromKey()
{
    do $$$AssertTrue(..ZoneKey(..#ZONE).lots>0,"the key has exposed lots in "_..#ZONE)
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(..#PREFIX_..#ZONE,.r),1,"one issue")
    do $$$AssertEquals(r("description"),..Headline(..#ZONE,"55.2","alert"),"headline")
    do $$$AssertEquals(r("impactedObjectType"),"ProductInventory","impacted object type")
    do $$$AssertEquals(r("impactedObjectId"),..ZoneKey(..#ZONE)."first_lot","impacted lot")
    do $$$AssertEquals(r("issueData"),"Alert humidity in DOCK: 55.2% RH, since Nov 21 03:00 UTC (checked Nov 21 03:00). "_..ImpactSentences(..#ZONE),"the details are the sentences")
}

/// A zone without an exposed soft lot still gets its issue, on the zone's own row (D-20).
Method TestEmptyZoneUsesZoneObject()
{
    do $$$AssertEquals(..ZoneKey(..#EMPTYZONE).lots,0,"the key has no exposed lot in "_..#EMPTYZONE)
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00",..#EMPTYZONE),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(..#PREFIX_..#EMPTYZONE,.r),1,"one issue")
    quit:$get(r("issueData"))=""
    do $$$AssertEquals(r("impactedObjectType"),"BasketRiskZone","impacted object type")
    do $$$AssertEquals(r("impactedObjectId"),..#EMPTYZONE,"impacted object is the zone row")
    do $$$AssertEquals(r("description"),..#EMPTYZONE_" 55.2% alert: no exposed soft lots","description")
    do $$$AssertEquals(r("issueData"),"Alert humidity in RECEIVING: 55.2% RH, since Nov 21 03:00 UTC (checked Nov 21 03:00). Exposed: 0 lots, 0 units. Orders at risk: 0.","the details of a zone without exposed lots")
}

/// The order window must be 1 to 999 days for open, raise and lower; nothing is written otherwise.
Method TestBadWindowRefused()
{
    for window="","0","000","1000","-1","1.5","7a" {
        for action="open","raise","lower" {
            do ##class(BasketRisk.Issue.Operation).Apply(..Req(action,"alert",55.21,"2026-11-21T03:00"),.resp,..#PREFIX,..#SOURCE,window)
            do $$$AssertEquals(resp.Ok,0,action_" with window '"_window_"' is refused")
            do $$$AssertTrue(resp.Message["window","the answer names the window: "_resp.Message)
        }
    }
    do $$$AssertEquals(..Rows(..#PREFIX_..#ZONE,.r),0,"nothing was created")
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
    do $$$AssertEquals(r("impactedObjectId"),..ZoneKey(..#ZONE)."first_lot","impacted lot is the zone's earliest-expiring exposed lot")
    do $$$AssertEquals(r("description"),..Headline(..#ZONE,"55.2","alert"),"description is the headline")
    do $$$AssertTrue($length(r("description"))'>128,"description has at most 128 characters")
    do $$$AssertTrue($length(r("issueData"))'>512,"issueData has at most 512 characters")
    do $$$AssertEquals($find(r("issueData"),"Alert humidity in DOCK: 55.2% RH, since "),41,"level, zone and the RH rounded to one decimal lead the details")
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
    do $$$AssertEquals(second("description"),..Headline(..#ZONE,"56.4","alert"),"the second open updated the text")
}

/// D-20: the most exposed lot of a zone is the first of its exposed lots (earliest expiry first).
/// A zone without an exposed lot, or a date after every expiry, is an error.
Method TestExposedLotRule()
{
    set with=0,without=0
    set zones=..Key().zones.%GetIterator()
    while zones.%GetNext(.i,.entry) {
        set sc=##class(BasketRisk.Humidity.Exposure).MostExposedLot(entry.zone,..#TODAY,.lot)
        if entry."first_lot"="" {
            set without=without+1
            do $$$AssertStatusNotOK(sc,entry.zone_" has no exposed lot")
            do $$$AssertEquals(lot,"",entry.zone_" gives no lot")
        } else {
            set with=with+1
            do $$$AssertStatusOK(sc,entry.zone_" has an exposed lot")
            do $$$AssertEquals(lot,entry."first_lot",entry.zone_" most exposed lot")
        }
    }
    do $$$AssertTrue((with>0)&&(without>0),"the key has zones with and without exposed lots")
    set sc=##class(BasketRisk.Humidity.Exposure).MostExposedLot(..#ZONE,"2099-01-01",.lot)
    do $$$AssertStatusNotOK(sc,"no lot far in the future")
}

/// With more detail than 512 characters can hold, stores are left out first, from the end, then
/// baskets, never part of a row or of a header sentence, and "Not listed" counts the rows left out.
/// A synthetic chain, no SCO call.
Method TestFitStaysUnder512()
{
    // 5 baskets and 30 stores: only stores have to go
    do ..AssertShed(..SyntheticChain(..#ZONE,99,5,30),"30 stores",.baskets,.stores)
    do $$$AssertEquals(baskets,5,"every basket stays while stores can still be left out")
    do $$$AssertTrue(stores>0,"some stores stay")
    // 40 baskets and 3 stores: every store goes, then baskets
    do ..AssertShed(..SyntheticChain(..#ZONE,99,40,3),"40 baskets",.baskets,.stores)
    do $$$AssertEquals(stores,0,"no store is left")
    do $$$AssertTrue((baskets>0)&&(baskets<40),"some baskets stay")
    // header sentences are never removed: when they alone are too long there is no text at all
    do ##class(BasketRisk.Issue.Operation).Texts(..PeakRequest($translate($justify("",600)," ","X")),..SyntheticChain(..#ZONE,99,1,1),.description,.data)
    do $$$AssertEquals(data,"","a header that is too long gives nothing")
}

/// The author's example from the same values: the old JSON of that issue had left two store rows out.
Method TestApprovedExampleFromOldJson()
{
    set req=..CloseRequest(72.322,"2026-11-22T10:00",3)
    do $$$AssertEquals(..Merged(..#OLDJSON,req),..#APPROVED,"the approved example, character for character")
    do $$$AssertEquals($length(..#APPROVED),460,"its length")
}

/// The same values with the whole DOCK chain of the key. The sentences are shorter than the old JSON,
/// so all nine stores fit and there is no "Not listed" sentence.
Method TestApprovedWordingWholeChain()
{
    set entry=..ZoneKey(..#ZONE)
    set chain={}
    do chain.%Set("lots",entry.lots,"number"),chain.%Set("units",entry.units,"number")
    do chain.%Set("orderCount",entry.orders,"number")
    do chain.%Set("baskets",entry.baskets),chain.%Set("stores",entry.stores)
    set req=..Req("raise","critical",62.42410027547665,"2026-11-26T06:00")
    set req.Since="2026-11-25T19:00"
    set req.PeakRh=72.32203630208527,req.PeakHour="2026-11-22T10:00",req.CriticalEpisodes=3
    do ##class(BasketRisk.Issue.Operation).Texts(req,chain,.description,.data)
    set expected=$replace(..#APPROVED,"CUST010 (4, Dec 14). Not listed: 2.","CUST010 (4, Dec 14), CUST006 (1, Dec 15), CUST008 (2, Dec 15).")
    do $$$AssertEquals(data,expected,"the approved wording and order, every row listed")
    do $$$AssertEquals($length(data),487,"it fits")
}

/// The cases the approved example does not cover: alert level that never reached critical, singular
/// counts, no exposed soft lot, exposed lots without an order, nothing left out, a one-digit day.
/// A synthetic chain, no SCO call.
Method TestOtherWordings()
{
    set req=..Req("open","alert",55.21,"2026-12-03T04:00")
    set req.Since="2026-12-02T23:00"
    do ##class(BasketRisk.Issue.Operation).Texts(req,..SyntheticChain(..#ZONE,2,2,1),.description,.data)
    do $$$AssertEquals(data,"Alert humidity in DOCK: 55.2% RH, since Dec 2 23:00 UTC (checked Dec 3 04:00). Exposed: 2 lots, 2 units. Orders at risk: 2. Baskets (orders): PROD1 (999), PROD2 (998). Stores (orders, first due): CUST1 (1, Dec 11).","alert, no peak, nothing left out")
    set req=..PeakRequest(..#ZONE)
    set req.CriticalEpisodes=1
    do ##class(BasketRisk.Issue.Operation).Texts(req,..SyntheticChain(..#ZONE,1,1,1),.description,.data)
    do $$$AssertEquals(data,"Critical humidity in DOCK: 84.5% RH, since Nov 22 08:00 UTC (checked Nov 22 08:00). Peak 84.5% on Nov 22 08:00; 1 critical episode. Exposed: 1 lot, 1 unit. Orders at risk: 1. Baskets (orders): PROD1 (999). Stores (orders, first due): CUST1 (1, Dec 11).","singular counts")
    set req=..Req("open","alert",55.21,"2026-11-21T03:00",..#EMPTYZONE)
    do ##class(BasketRisk.Issue.Operation).Texts(req,..SyntheticChain(..#EMPTYZONE,0,0,0),.description,.data)
    do $$$AssertEquals(data,"Alert humidity in RECEIVING: 55.2% RH, since Nov 21 03:00 UTC (checked Nov 21 03:00). Exposed: 0 lots, 0 units. Orders at risk: 0.","no exposed soft lot")
    set chain=..SyntheticChain(..#ZONE,2,1,0)
    do chain.%Set("units",1500,"number"),chain.%Set("orderCount",0,"number")
    do chain.baskets.%Get(0).%Set("orders",0,"number")
    do ##class(BasketRisk.Issue.Operation).Texts(..Req("open","alert",55.21,"2026-11-21T03:00"),chain,.description,.data)
    do $$$AssertEquals(data,"Alert humidity in DOCK: 55.2% RH, since Nov 21 03:00 UTC (checked Nov 21 03:00). Exposed: 2 lots, 1,500 units. Orders at risk: 0. Baskets (orders): PROD1 (0).","lots at risk and no order")
}

/// A close request with the given peak ("" for a zone that never reached critical).
ClassMethod CloseRequest(peakRh As %String = "", peakHour As %String = "", episodes As %Integer = 0) As BasketRisk.Issue.Request
{
    set req=..Req("close","",45.35,"2026-11-26T09:00")
    set req.PeakRh=peakRh,req.PeakHour=peakHour,req.CriticalEpisodes=episodes
    quit req
}

/// What a close writes over an issue whose issueData is text.
ClassMethod Merged(text As %String, req As BasketRisk.Issue.Request) As %String
{
    set issue={}
    do issue.%Set("issueData",text,"string")
    quit ##class(BasketRisk.Issue.Operation).MergedData(issue,req)
}

/// The close changes only the peak sentence of the details: it is replaced, inserted after the first
/// sentence, or absent when the zone never reached critical. No SCO call.
Method TestCloseChangesOnlyThePeak()
{
    set head="Alert humidity in DOCK: 57.2% RH, since Nov 25 19:00 UTC (checked Nov 25 19:00)."
    set tail=" Exposed: 15 lots, 11,563 units. Orders at risk: 29. Baskets (orders): PROD007 (13). Stores (orders, first due): CUST007 (3, Dec 10). Not listed: 12."
    set old=" Peak 61.0% on Nov 21 08:00; 1 critical episode."
    set new=" Peak 72.3% on Nov 22 10:00; 3 critical episodes."
    set req=..CloseRequest(72.322,"2026-11-22T10:00",3)
    do $$$AssertEquals(..Merged(head_old_tail,req),head_new_tail,"the peak is replaced")
    do $$$AssertEquals(..Merged(head_tail,req),head_new_tail,"the peak is inserted")
    do $$$AssertEquals(..Merged(head_new_tail,req),head_new_tail,"merging twice changes nothing")
    do $$$AssertEquals(..Merged(head_tail,..CloseRequest()),head_tail,"no peak, no change")
    do $$$AssertEquals(..Merged(head_" Exposed: 0 lots, 0 units. Orders at risk: 0.",req),head_new_" Exposed: 0 lots, 0 units. Orders at risk: 0.","a zone without exposed lots")
}

/// An old JSON without a peak becomes sentences without one. No SCO call.
Method TestOldJsonWithoutPeak()
{
    set old={}.%FromJSON(..#OLDJSON)
    do old.%Remove("peakRh"),old.%Remove("peakHour")
    do old.%Set("level","alert","string"),old.%Set("criticalEpisodes",0,"number"),old.%Set("more",0,"number")
    set expected=$replace(..#APPROVED,"Critical humidity","Alert humidity")
    set expected=$replace(expected," Peak 72.3% on Nov 22 10:00; 3 critical episodes.","")
    set expected=$replace(expected," Not listed: 2.","")
    do $$$AssertEquals(..Merged(old.%ToJSON(),..CloseRequest()),expected,"sentences, no peak, no Not listed")
}

/// Details that are neither the sentences nor the old JSON are replaced at the close by the zone and
/// the peak, so the issue can still close. No SCO call.
Method TestCloseOverUnreadableDetails()
{
    set req=..CloseRequest(72.322,"2026-11-22T10:00",3)
    set expected="Humidity in DOCK. Peak 72.3% on Nov 22 10:00; 3 critical episodes."
    for text="","{}","not json","[1]","{""zone"":""DOCK""}","Someone's note." {
        do $$$AssertEquals(..Merged(text,req),expected,"over '"_text_"'")
    }
    do $$$AssertEquals(..Merged("{}",..CloseRequest()),"Humidity in DOCK.","no peak")
    do $$$AssertEquals(..Merged(expected,req),expected,"merging twice changes nothing")
}

/// An issue that still holds the old JSON is closed with sentences, and a level change rewrites it.
Method TestIssueWithOldJson()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    set body={}
    set body.issueData=..#OLDJSON
    do ##class(BasketRisk.Issue.Api).Update(uid,body,.code)
    do $$$AssertEquals(code,200,"the old JSON is stored")
    do ..Do(..Req("lower","alert",57.4,"2026-11-22T17:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"lower Ok: "_resp.Message)
    do ..Rows(uid,.r)
    do $$$AssertEquals(r("issueData"),"Alert humidity in DOCK: 57.4% RH, since Nov 22 17:00 UTC (checked Nov 22 17:00). "_..ImpactSentences(..#ZONE),"a level change writes sentences")
    do ##class(BasketRisk.Issue.Api).Update(uid,body,.code)
    set req=..CloseRequest(72.322,"2026-11-22T10:00",3)
    do ..Do(req,.resp)
    do $$$AssertEquals(resp.Ok,1,"close Ok: "_resp.Message)
    do ..Rows(uid,.r)
    do $$$AssertEquals(r("status"),"closed","closed")
    do $$$AssertEquals(r("issueData"),..#APPROVED,"the close turned the old JSON into the sentences")
}

/// The report reads peak, counts and rows left out from the sentences, and from the old JSON of an
/// issue written before them. The peak hour has no year in the sentences.
Method TestReportReadsDetails()
{
    for text=..#APPROVED,..#OLDJSON {
        do $$$AssertEquals(##class(BasketRisk.Setup.Production).IssuePeakTail(text)," peak=72.3 peakh=11-22T10:00Z ce=3","peak of "_$extract(text,1,20))
        do $$$AssertEquals(##class(BasketRisk.Setup.Production).IssueImpactTail(text,"x")," lots=15 units=11563 orders=29 more=2 dlen=1 jlen="_$length(text),"impact of "_$extract(text,1,20))
    }
    set text="Alert humidity in RECEIVING: 55.2% RH, since Nov 21 03:00 UTC (checked Nov 21 03:00). Exposed: 0 lots, 0 units. Orders at risk: 0."
    do $$$AssertEquals(##class(BasketRisk.Setup.Production).IssuePeakTail(text)," peak=- peakh=- ce=0","never critical")
    do $$$AssertEquals(##class(BasketRisk.Setup.Production).IssueImpactTail(text,"x")," lots=0 units=0 orders=0 more=0 dlen=1 jlen="_$length(text),"nothing left out")
    do $$$AssertEquals(##class(BasketRisk.Setup.Production).IssuePeakTail("not ours")," peak=- peakh=- ce=-","unreadable peak")
    do $$$AssertEquals(##class(BasketRisk.Setup.Production).IssueImpactTail("not ours","x")," lots=- units=- orders=- more=- dlen=1 jlen=8","unreadable impact")
}

/// D-23: the longest zone id with three-digit counts stays within 128 characters; a count of 1 is
/// written in the singular. A synthetic chain, no SCO call.
Method TestDescriptionLimit()
{
    set zone="ABCDEFGHIJKLMNOPQRSTUVWXYZ012345"
    do $$$AssertEquals($length(zone),32,"a 32-character zone id")
    set req=..PeakRequest(zone)
    set req.Rh=100
    do ##class(BasketRisk.Issue.Operation).Texts(req,..SyntheticChain(zone,999,999,999),.description,.data)
    do $$$AssertEquals(description,zone_" 100.0% critical: 999 lots, 999 baskets, 999 orders","longest headline")
    do $$$AssertTrue($length(description)'>128,"at most 128 characters, it has "_$length(description))
    do $$$AssertTrue((data'="")&&($length(data)'>512),"issueData fits as well")
    do ##class(BasketRisk.Issue.Operation).Texts(req,..SyntheticChain(zone,1,1,1),.description,.data)
    do $$$AssertEquals(description,zone_" 100.0% critical: 1 lot, 1 basket, 1 order","singular words")
    do ##class(BasketRisk.Issue.Operation).Texts(req,..SyntheticChain(zone,0,0,0),.description,.data)
    do $$$AssertEquals(description,zone_" 100.0% critical: no exposed soft lots","no exposed lot")
}

/// RESEARCH Pitfall 5: an issue whose issueData is already near 512 characters still closes; the
/// final peak sentence is inserted and store rows make room.
Method TestCloseWithLongIssueData()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.r),1,"one issue")
    set text=r("issueData")
    do $$$AssertTrue(text[" Stores (orders, first due): ","the open wrote the stores")
    quit:'(text[" Stores (orders, first due): ")
    // the stores are the last sentence: more rows are added to it
    set long=$extract(text,1,*-1),added=0
    while $length(long)+22<512 {
        set added=added+1
        set long=long_", FILL"_added_" (1, Dec 17)"
    }
    set long=long_"."
    do $$$AssertTrue(($length(long)'<490)&&($length(long)'>512),"the stored issueData is made "_$length(long)_" characters long")
    set body={}
    set body.issueData=long
    do ##class(BasketRisk.Issue.Api).Update(uid,body,.code)
    do $$$AssertEquals(code,200,"the long issueData is stored")
    do ..Rows(uid,.before)
    do $$$AssertEquals(before("issueData"),long,"read back unchanged")
    // the close adds the peak sentence, so the merged text is over the limit before it is fitted
    set req=..Req("close","",48.26,"2026-11-21T09:00")
    set req.PeakRh=61.07,req.PeakHour="2026-11-21T08:00",req.CriticalEpisodes=1
    do ..Do(req,.resp)
    do $$$AssertEquals(resp.Ok,1,"close Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.after),1,"one row")
    do $$$AssertEquals(after("status"),"closed","the issue is closed")
    set closed=after("issueData")
    do $$$AssertTrue($length(closed)'>512,"issueData has at most 512 characters, it has "_$length(closed))
    do $$$AssertTrue(closed["(checked Nov 21 03:00). Peak 61.1% on Nov 21 08:00; 1 critical episode. Exposed: ","the final peak is written after the first sentence")
    set entry=..ZoneKey(..#ZONE)
    do $$$AssertTrue(closed[(". Orders at risk: "_entry.orders_". Baskets (orders): "),"the counts and baskets survive the close")
    set removed=+$piece(closed," Not listed: ",2)
    do $$$AssertTrue(removed>0,"the rows shed at the close are counted")
    do $$$AssertEquals($length(closed,", Dec "),$length(long,", Dec ")-removed,"and they are store rows")
    do $$$AssertEquals($extract(closed,*-$length(" Not listed: "_removed_".")-1,*),"). Not listed: "_removed_".","no row is cut")
}

/// A critical request with a peak, for the tests that call Texts directly.
ClassMethod PeakRequest(zone As %String) As BasketRisk.Issue.Request
{
    set req=..Req("raise","critical",84.51,"2026-11-22T08:00",zone)
    set req.PeakRh=84.51,req.PeakHour="2026-11-22T08:00",req.CriticalEpisodes=2
    quit req
}

/// A hand-built chain with count lots, units and orders (not from the data), and the given numbers of
/// basket and store rows with distinct ids.
ClassMethod SyntheticChain(zone As %String, count As %Integer, baskets As %Integer, stores As %Integer) As %DynamicObject
{
    set chain={}
    do chain.%Set("zone",zone,"string")
    do chain.%Set("lots",count,"number")
    do chain.%Set("units",count,"number")
    do chain.%Set("orderCount",count,"number")
    do chain.%Set("firstLot",$select(count=0:"",1:"synthetic-lot"),"string")
    set list=[]
    for n=1:1:baskets {
        set row={}
        do row.%Set("id","PROD"_n,"string")
        do row.%Set("orders",1000-n,"number")
        do list.%Push(row)
    }
    do chain.%Set("baskets",list)
    set list=[]
    for n=1:1:stores {
        set row={}
        do row.%Set("id","CUST"_n,"string")
        do row.%Set("orders",n,"number")
        do row.%Set("earliest","2026-12-"_(10+(n#8)),"string")
        do list.%Push(row)
    }
    do chain.%Set("stores",list)
    quit chain
}

/// The sentences of a synthetic chain (99 lots) with its first baskets and stores rows listed.
ClassMethod Shed(chain As %DynamicObject, baskets As %Integer, stores As %Integer) As %String
{
    set text="Critical humidity in DOCK: 84.5% RH, since Nov 22 08:00 UTC (checked Nov 22 08:00). Peak 84.5% on Nov 22 08:00; 2 critical episodes. Exposed: 99 lots, 99 units. Orders at risk: 99."
    set rows=""
    for i=0:1:baskets-1 {
        set row=chain.baskets.%Get(i)
        set rows=rows_$select(rows="":"",1:", ")_row.id_" ("_row.orders_")"
    }
    if rows'="" set text=text_" Baskets (orders): "_rows_"."
    set rows=""
    for i=0:1:stores-1 {
        set row=chain.stores.%Get(i)
        set rows=rows_$select(rows="":"",1:", ")_row.id_" ("_row.orders_", "_..Day(row.earliest)_")"
    }
    if rows'="" set text=text_" Stores (orders, first due): "_rows_"."
    set out=chain.baskets.%Size()-baskets+(chain.stores.%Size()-stores)
    if out>0 set text=text_" Not listed: "_out_"."
    quit text
}

/// The details of a chain that does not fit: exactly the first rows, stores shed before baskets, the
/// count of the rows left out, and no row more would have fitted. baskets and stores are the rows kept.
Method AssertShed(chain As %DynamicObject, tag As %String, Output baskets As %Integer, Output stores As %Integer)
{
    set (baskets,stores)=0
    do ##class(BasketRisk.Issue.Operation).Texts(..PeakRequest(..#ZONE),chain,.description,.text)
    do $$$AssertTrue(text'="",tag_": there is an issueData text")
    quit:text=""
    do $$$AssertTrue($length(text)'>512,tag_": at most 512 characters, it has "_$length(text))
    set out=+$piece(text," Not listed: ",2)
    do $$$AssertTrue(out>0,tag_": something was left out")
    set allBaskets=chain.baskets.%Size(),allStores=chain.stores.%Size()
    set stores=$select(out<allStores:allStores-out,1:0)
    set baskets=$select(out>allStores:allBaskets-(out-allStores),1:allBaskets)
    do $$$AssertEquals(text,..Shed(chain,baskets,stores),tag_": the first rows, whole and in order, stores shed first")
    if stores<allStores,baskets=allBaskets {
        do $$$AssertTrue($length(..Shed(chain,baskets,stores+1))>512,tag_": one store more would not have fitted")
    } else {
        do $$$AssertTrue($length(..Shed(chain,baskets+1,stores))>512,tag_": one basket more would not have fitted")
    }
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
    do $$$AssertEquals(raised("description"),..Headline(..#ZONE,"61.1","critical"),"raise rewrote the description")
    do ..AssertImpact(raised("issueData"),..#ZONE,"raise")
    // D-21: text written by anyone else is replaced by a fresh chain on the next transition
    set body={}
    set body.description="stale"
    set body.issueData="{}"
    do ##class(BasketRisk.Issue.Api).Update(uid,body,.code)
    do $$$AssertEquals(code,200,"the issue text was overwritten")
    do ..Do(..Req("lower","alert",57.4,"2026-11-22T17:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"lower Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.lowered),1,"one issue after lower")
    do $$$AssertEquals(lowered("ID"),first("ID"),"same ID after lower")
    do $$$AssertEquals(lowered("severity"),2,"alert severity again")
    do $$$AssertEquals(lowered("urgency"),2,"alert urgency again")
    do $$$AssertEquals(lowered("status"),"open","still open")
    do $$$AssertEquals(lowered("description"),..Headline(..#ZONE,"57.4","alert"),"lower rewrote the description")
    do ..AssertImpact(lowered("issueData"),..#ZONE,"lower")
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
    do $$$AssertEquals(r("resolutionNote"),"Zone "_..#ZONE_" normalised at 2026-11-21T09:00Z, estimated RH 48.3%","resolutionNote is the comment")
    do $$$AssertEquals(r("issueData"),"Alert humidity in DOCK: 55.2% RH, since Nov 21 03:00 UTC (checked Nov 21 03:00). "_..ImpactSentences(..#ZONE),"a close without a peak keeps the details")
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
    do $$$AssertEquals(reopened("description"),..Headline(..#ZONE,"52.9","alert"),"the text follows the new event")
    do $$$AssertEquals(reopened("issueData"),"Alert humidity in DOCK: 52.9% RH, since Nov 23 17:00 UTC (checked Nov 23 17:00). "_..ImpactSentences(..#ZONE),"the details follow the new event")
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
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00",..#EMPTYZONE),.resp)
    do $$$AssertEquals(resp.Ok,1,"a second zone opened: "_resp.Message)
    do ..Do(..Req("reset"),.resp)
    do $$$AssertEquals(resp.Ok,1,"reset Ok: "_resp.Message)
    do $$$AssertEquals(resp.Message,"deleted 2, failed 0","reset deleted the two zone issues")
    do $$$AssertEquals(..Rows(..#PREFIX_..#ZONE,.r),0,..#ZONE_" issue is gone")
    do $$$AssertEquals(..Rows(..#PREFIX_..#EMPTYZONE,.r),0,..#EMPTYZONE_" issue is gone")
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
        do ##class(BasketRisk.Issue.Operation).Apply(..Req("reset"),.resp,prefix,..#SOURCE,..Window())
        do $$$AssertEquals(resp.Ok,0,"reset with prefix '"_prefix_"' is refused")
        do $$$AssertEquals(..Rows(uid,.r),1,"the issue is still there after the refused prefix '"_prefix_"'")
    }
    // the same guard protects every other action
    do ##class(BasketRisk.Issue.Operation).Apply(..Req("open","alert",55.21,"2026-11-21T03:00",..#EMPTYZONE),.resp,"Basket",..#SOURCE,..Window())
    do $$$AssertEquals(resp.Ok,0,"open with a bad prefix is refused")
    do $$$AssertEquals(..Rows("Basket"_..#EMPTYZONE,.r),0,"nothing was created under the bad prefix")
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
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00",..#ZONE,""),.resp)
    do $$$AssertEquals(resp.Ok,0,"a new issue without AsOf is refused")
    do $$$AssertEquals(..Rows(..#PREFIX_..#ZONE,.r),0,"nothing was created")
}

}
