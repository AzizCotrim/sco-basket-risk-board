/// Issue lifecycle against the live SCO, on the real zones DOCK (exposed soft lots) and RECEIVING
/// (none). Every uid starts with BasketRisk-test-, so no issue that belongs to SCO or to the real
/// humidity run is touched. Severity and urgency are the author's (02-NOTES.md): alert is 2 / 2,
/// critical is 3 / 3. Every expected impact value (lots, units, orders, basket and store rows, the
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

/// The issueData of a SCO issue row against the key's entry of a zone: the header counts equal the
/// key, the basket and store rows are a prefix of the key's rows in order, stores are shed before
/// baskets, and more is the number of key rows left out (D-22).
Method AssertImpact(text As %String, zone As %String, tag As %String)
{
    do $$$AssertTrue($length(text)'>512,tag_": issueData has at most 512 characters, it has "_$length(text))
    set data={}.%FromJSON(text)
    set entry=..ZoneKey(zone)
    for key="lots","units","orders","baskets","stores","more" {
        do $$$AssertEquals(data.%IsDefined(key),1,tag_": issueData has key "_key)
    }
    return:'data.%IsDefined("baskets")||'data.%IsDefined("stores")
    do $$$AssertEquals(data.lots,entry.lots,tag_": lots")
    do $$$AssertEquals(data.units,entry.units,tag_": units")
    do $$$AssertEquals(data.orders,entry.orders,tag_": affected orders")
    set kept=data.baskets.%Size(),keptStores=data.stores.%Size()
    do $$$AssertTrue(kept'>entry.baskets.%Size(),tag_": no basket beyond the key")
    do $$$AssertTrue(keptStores'>entry.stores.%Size(),tag_": no store beyond the key")
    set different=0
    for i=0:1:kept-1 {
        set row=data.baskets.%Get(i),expected=entry.baskets.%Get(i)
        if (row.%Size()'=2)||(row.%Get(0)'=expected.id)||(row.%Get(1)'=expected.orders) set different=different+1
    }
    do $$$AssertEquals(different,0,tag_": basket rows are the first rows of the key as [id, orders]")
    set different=0
    for i=0:1:keptStores-1 {
        set row=data.stores.%Get(i),expected=entry.stores.%Get(i)
        if (row.%Size()'=3)||(row.%Get(0)'=expected.id)||(row.%Get(1)'=expected.orders)||(row.%Get(2)'=expected.earliest) set different=different+1
    }
    do $$$AssertEquals(different,0,tag_": store rows are the first rows of the key as [id, orders, earliest]")
    do $$$AssertEquals(data.more,entry.baskets.%Size()-kept+(entry.stores.%Size()-keptStores),tag_": more counts the rows left out")
    if kept<entry.baskets.%Size() do $$$AssertEquals(keptStores,0,tag_": a basket is left out only after every store")
}

/// An open for DOCK writes the D-23 headline and the D-22 issueData of the zone's chain, and points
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
    set data={}.%FromJSON(r("issueData"))
    for key="zone","level","rh","since","hour","criticalEpisodes" {
        do $$$AssertEquals(data.%IsDefined(key),1,"issueData keeps "_key)
    }
    do ..AssertImpact(r("issueData"),..#ZONE,"open")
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
    set data={}.%FromJSON(r("issueData"))
    do $$$AssertEquals(data.%Get("lots"),0,"lots")
    do $$$AssertEquals(data.%Get("orders"),0,"orders")
    do ..AssertImpact(r("issueData"),..#EMPTYZONE,"empty zone")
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

/// D-22: with more detail than 512 characters can hold, stores are left out first, from the end, then
/// baskets, never a header key, and more counts the rows left out. A synthetic chain, no SCO call.
Method TestFitStaysUnder512()
{
    // 5 baskets and 30 stores: only stores have to go
    set chain=..SyntheticChain(..#ZONE,99,5,30)
    do ##class(BasketRisk.Issue.Operation).Texts(..PeakRequest(..#ZONE),chain,.description,.data)
    do ..AssertShed(data,chain,"30 stores")
    quit:data=""
    set kept={}.%FromJSON(data)
    do $$$AssertEquals(kept.baskets.%Size(),5,"every basket stays while stores can still be left out")
    do $$$AssertTrue(kept.stores.%Size()>0,"some stores stay")
    // 40 baskets and 3 stores: every store goes, then baskets
    set chain=..SyntheticChain(..#ZONE,99,40,3)
    do ##class(BasketRisk.Issue.Operation).Texts(..PeakRequest(..#ZONE),chain,.description,.data)
    do ..AssertShed(data,chain,"40 baskets")
    quit:data=""
    set kept={}.%FromJSON(data)
    do $$$AssertEquals(kept.stores.%Size(),0,"no store is left")
    do $$$AssertTrue((kept.baskets.%Size()>0)&&(kept.baskets.%Size()<40),"some baskets stay")
    // header keys are never removed: when they alone are too long there is no text at all
    set json={}
    set json.zone=$translate($justify("",600)," ","x")
    set json.stores=[["A",1,"2026-12-11"]]
    set json.baskets=[["B",1]]
    do $$$AssertEquals(##class(BasketRisk.Issue.Operation).Fit(json),"","a header that is too long gives nothing")
    do $$$AssertEquals(json.%IsDefined("zone"),1,"the header key is still there")
    do $$$AssertEquals(json.more,2,"both detail rows were counted")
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
/// final peak fields are merged in and detail rows make room.
Method TestCloseWithLongIssueData()
{
    set uid=..#PREFIX_..#ZONE
    do ..Do(..Req("open","alert",55.21,"2026-11-21T03:00"),.resp)
    do $$$AssertEquals(resp.Ok,1,"open Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.r),1,"one issue")
    set data={}.%FromJSON(r("issueData"))
    do $$$AssertEquals(data.%GetTypeOf("stores"),"array","the open wrote a stores array")
    quit:data.%GetTypeOf("stores")'="array"
    set stores=data.stores,n=0
    while $length(data.%ToJSON())+30'>512 {
        set n=n+1
        set row=[]
        do row.%Push("FILL"_n,"string"),row.%Push(1,"number"),row.%Push("2026-12-17","string")
        do stores.%Push(row)
    }
    set room=512-$length(data.%ToJSON())
    set last=stores.%Get(stores.%Size()-1)
    do last.%Set(0,last.%Get(0)_$translate($justify("",room)," ","X"),"string")
    set long=data.%ToJSON()
    do $$$AssertTrue(($length(long)'<500)&&($length(long)'>512),"the stored issueData is made "_$length(long)_" characters long")
    set body={}
    set body.issueData=long
    do ##class(BasketRisk.Issue.Api).Update(uid,body,.code)
    do $$$AssertEquals(code,200,"the long issueData is stored")
    do ..Rows(uid,.before)
    do $$$AssertTrue($length(before("issueData"))'<500,"read back with "_$length(before("issueData"))_" characters")
    // the close adds peakRh and peakHour, so the merged text is over the limit before it is fitted
    set req=..Req("close","",48.26,"2026-11-21T09:00")
    set req.PeakRh=61.07,req.PeakHour="2026-11-21T08:00",req.CriticalEpisodes=1
    do ..Do(req,.resp)
    do $$$AssertEquals(resp.Ok,1,"close Ok: "_resp.Message)
    do $$$AssertEquals(..Rows(uid,.after),1,"one row")
    do $$$AssertEquals(after("status"),"closed","the issue is closed")
    do $$$AssertTrue($length(after("issueData"))'>512,"issueData has at most 512 characters, it has "_$length(after("issueData")))
    set closed={}.%FromJSON(after("issueData"))
    set entry=..ZoneKey(..#ZONE)
    do $$$AssertEquals(closed.%Get("lots"),entry.lots,"lots survive the close")
    do $$$AssertEquals(closed.%Get("orders"),entry.orders,"orders survive the close")
    do $$$AssertEquals(closed.%Get("zone"),..#ZONE,"zone survives the close")
    do $$$AssertEquals(closed.%Get("peakHour"),"2026-11-21T08:00Z","the final peak is written")
    do $$$AssertTrue(closed.%Get("more")>data.%Get("more"),"the rows shed at the close are counted")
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

/// A shed issueData text against the synthetic chain it came from (D-22).
Method AssertShed(text As %String, chain As %DynamicObject, tag As %String)
{
    do $$$AssertTrue(text'="",tag_": there is an issueData text")
    quit:text=""
    do $$$AssertTrue($length(text)'>512,tag_": at most 512 characters, it has "_$length(text))
    set data={}.%FromJSON(text)
    for key="zone","level","rh","since","hour","peakRh","peakHour","criticalEpisodes","lots","units","orders","baskets","stores","more" {
        do $$$AssertEquals(data.%IsDefined(key),1,tag_": header key "_key)
    }
    do $$$AssertEquals(data.lots_" "_data.units_" "_data.orders,chain.lots_" "_chain.units_" "_chain.orderCount,tag_": header counts are not shed")
    set different=0
    for i=0:1:data.baskets.%Size()-1 {
        if data.baskets.%Get(i).%Get(0)'=chain.baskets.%Get(i).id set different=different+1
    }
    for i=0:1:data.stores.%Size()-1 {
        if data.stores.%Get(i).%Get(0)'=chain.stores.%Get(i).id set different=different+1
    }
    do $$$AssertEquals(different,0,tag_": the rows kept are the first rows, in order")
    set out=chain.baskets.%Size()-data.baskets.%Size()+(chain.stores.%Size()-data.stores.%Size())
    do $$$AssertEquals(data.more,out,tag_": more counts the rows left out")
    do $$$AssertTrue(out>0,tag_": something was left out")
    if data.baskets.%Size()<chain.baskets.%Size() do $$$AssertEquals(data.stores.%Size(),0,tag_": a basket is left out only after every store")
    // no more than needed: with the last row that was left out put back, the text would be too long
    if data.stores.%Size()<chain.stores.%Size() {
        if data.baskets.%Size()=chain.baskets.%Size() {
            set next=chain.stores.%Get(data.stores.%Size())
            do data.stores.%Push([(next.id),(next.orders),(next.earliest)])
        } else {
            set next=chain.baskets.%Get(data.baskets.%Size())
            do data.baskets.%Push([(next.id),(next.orders)])
        }
        set data.more=data.more-1
        do $$$AssertTrue($length(data.%ToJSON())>512,tag_": one row more would not have fitted")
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
    do ..AssertImpact(r("issueData"),..#ZONE,"closed issue")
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
    do ..AssertImpact(reopened("issueData"),..#ZONE,"reopen")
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
