Include Ensemble

/// The one writer of humidity issues: one SCO issue per zone, uid = prefix + zone id (D-03).
///
/// Apply turns one BasketRisk.Issue.Request into create or partial update calls through
/// BasketRisk.Issue.Api. It never writes a uid that does not start with the prefix it was given,
/// and the prefix itself must start with BasketRisk- and end with a hyphen (T-02-14).
/// Severity and urgency come from the author's mapping in 02-NOTES.md (D-01): alert 2 / 2,
/// critical 3 / 3, a higher number is worse in the Workbench.
///
/// What the zone puts at risk comes from BasketRisk.Humidity.Impact.Chain, computed once on every
/// open, raise, lower and reopen, and rewrites the description and issueData (D-21, D-24). The
/// description is a headline of at most 128 characters (D-23); issueData is a summary of at most 512
/// characters (D-22). A new issue points at the zone's earliest-expiring exposed lot, or at the zone's
/// own BasketRiskZone row when the zone has none (D-20).
///
/// issueData also carries criticalEpisodes (always), peakRh and peakHour (only once the zone reached
/// critical): written on open, raise and lower, and merged in before the close (G-02-2, A1).
Class BasketRisk.Issue.Operation Extends Ens.BusinessOperation
{

Parameter INVOCATION = "Queue";

Parameter SETTINGS = "OrderWindowDays:Basic,ExpiryWindowDays:Basic";

/// Order window of the impact chain in days (D-19, the author's number): an open order counts when it
/// is requested before Today plus this many days; overdue orders count too. 1 to 999.
Property OrderWindowDays As %Integer [ InitialExpression = 7 ];

/// Expiry window in days at Today (D-01): a lot expiring before Today plus this many days at 00:00 is
/// expiring soon; a lot expiring exactly on day 21 is good. 21 is the author's default (D-05). Read by
/// the Lot API through BasketRisk.Lot.Stock.Context and later by the briefing; the Operation itself does
/// not use it. It sits on this host so that changing it restarts only the Operation and not the weather
/// replay (planner choice; research proposed the Service).
Property ExpiryWindowDays As %Integer [ InitialExpression = 21 ];

/// Every humidity issue uid starts with this prefix (D-03).
Parameter UIDPREFIX = "BasketRisk-humidity-";

/// Value of the issue field source (D-07).
Parameter SOURCE = "BasketRisk-humidity";

Parameter ALERTSEVERITY = 2;

Parameter CRITICALSEVERITY = 3;

Parameter ALERTURGENCY = 2;

Parameter CRITICALURGENCY = 3;

/// Message map: one request type, one handler.
XData MessageMap
{
<MapItems>
  <MapItem MessageType="BasketRisk.Issue.Request">
    <Method>OnMessage</Method>
  </MapItem>
</MapItems>
}

/// Applies the request and returns $$$OK so the Process reads resp.Ok; a failure is logged here.
Method OnMessage(pRequest As BasketRisk.Issue.Request, Output pResponse As BasketRisk.Issue.Response) As %Status
{
    set sc=..Apply(pRequest,.pResponse,..#UIDPREFIX,..#SOURCE,..OrderWindowDays)
    if $$$ISOK(sc),'pResponse.Ok {
        $$$LOGERROR("Issue "_pRequest.Action_" "_pRequest.ZoneId_" failed: "_pResponse.Message)
    }
    quit sc
}

/// The whole action table. Always returns $$$OK; the outcome is resp.Ok and resp.Message.
/// uidPrefix, source and windowDays have no defaults on purpose: the caller says which issues it
/// owns and which order window applies. windowDays is used by open, raise and lower only.
ClassMethod Apply(req As BasketRisk.Issue.Request, Output resp As BasketRisk.Issue.Response, uidPrefix As %String, source As %String, windowDays As %String) As %Status
{
    set resp=##class(BasketRisk.Issue.Response).%New()
    set resp.Ok=0
    try {
        do ..Run(req,resp,$get(uidPrefix),$get(source),$get(windowDays))
    } catch ex {
        do ..Fail(resp,"exception: "_ex.DisplayString())
    }
    quit $$$OK
}

/// Validation and dispatch.
ClassMethod Run(req As BasketRisk.Issue.Request, resp As BasketRisk.Issue.Response, uidPrefix As %String, source As %String, windowDays As %String)
{
    if '..ValidPrefix(uidPrefix) {
        do ..Fail(resp,"invalid uid prefix, it must start with BasketRisk- and end with a hyphen")
        quit
    }
    set action=req.Action
    if action="reset" {
        do ..DoReset(resp,uidPrefix)
        quit
    }
    if $find(",open,raise,lower,close,",","_action_",")=0 {
        do ..Fail(resp,"action '"_action_"' is not supported")
        quit
    }
    if source="" {
        do ..Fail(resp,"source is required")
        quit
    }
    set zone=req.ZoneId
    if '(zone?1.32(1U,1N,1"_")) {
        do ..Fail(resp,"invalid zone id, use 1 to 32 upper-case letters, digits or underscore")
        quit
    }
    set uid=uidPrefix_zone
    set resp.Uid=uid
    if action="close" {
        do ..DoClose(req,resp,uid)
        quit
    }
    if (windowDays'?1.3N)||(+windowDays=0) {
        do ..Fail(resp,"invalid order window, use 1 to 999 days: '"_windowDays_"'")
        quit
    }
    // open, raise and lower share one path: the issue is created when it is absent, reopened when
    // it is closed, and updated in place otherwise, so a zone never has two issues (ISS-02)
    do ..Upsert(req,resp,uid,source,windowDays)
}

/// 1 when the prefix starts with BasketRisk-, ends with a hyphen and has at least 12 characters.
ClassMethod ValidPrefix(prefix As %String) As %Boolean
{
    if $length(prefix)<12 quit 0
    if $extract(prefix,1,11)'="BasketRisk-" quit 0
    quit ($extract(prefix,$length(prefix))="-")
}

/// Sets Ok=0 and the message.
ClassMethod Fail(resp As BasketRisk.Issue.Response, message As %String)
{
    set resp.Ok=0
    set resp.Message=$extract(message,1,512)
}

/// severity for a level (the author's mapping).
ClassMethod Severity(level As %String) As %Integer
{
    quit $case(level,"alert":..#ALERTSEVERITY,"critical":..#CRITICALSEVERITY,:"")
}

/// urgency for a level (the author's mapping).
ClassMethod Urgency(level As %String) As %Integer
{
    quit $case(level,"alert":..#ALERTURGENCY,"critical":..#CRITICALURGENCY,:"")
}

/// Builds the description (at most 128 characters) and the issueData JSON (at most 512) from the
/// request and the zone's chain (BasketRisk.Humidity.Impact.Chain).
/// The description is the headline "<zone> <rh>% <level>: <n> lots, <n> baskets, <n> orders", or
/// "...: no exposed soft lots" (D-23). issueData holds zone, level, rh, since, hour, the peak fields,
/// lots, units, orders (distinct affected orders), baskets as [id, orders], stores as
/// [id, orders, earliest] and more, the number of basket and store rows left out (D-22).
/// RH is rounded to one decimal here and in the close comment only (RESEARCH Pitfall 10).
/// data comes back empty when even the header keys do not fit.
ClassMethod Texts(req As BasketRisk.Issue.Request, chain As %DynamicObject, Output description As %String, Output data As %String)
{
    set rh=$justify(req.Rh,0,1)
    if chain.lots=0 {
        set impact="no exposed soft lots"
    } else {
        set impact=..Counted(chain.lots,"lot")_", "_..Counted(chain.baskets.%Size(),"basket")_", "_..Counted(chain.orderCount,"order")
    }
    set description=$extract(req.ZoneId_" "_rh_"% "_req.Level_": "_impact,1,128)
    set since=$select(req.Since="":req.Hour,1:req.Since)
    set json={}
    set json.zone=req.ZoneId
    set json.level=req.Level
    do json.%Set("rh",rh,"number")
    set json.since=since_"Z"
    set json.hour=req.Hour_"Z"
    do ..PeakFields(req,json)
    do json.%Set("lots",chain.lots,"number")
    do json.%Set("units",chain.units,"number")
    do json.%Set("orders",chain.orderCount,"number")
    do json.%Set("baskets",..Pairs(chain.baskets,$listbuild("id","orders")))
    do json.%Set("stores",..Pairs(chain.stores,$listbuild("id","orders","earliest")))
    do json.%Set("more",0,"number")
    set data=..Fit(json)
}

/// "1 lot", "2 lots", "0 lots".
ClassMethod Counted(count As %Integer, word As %String) As %String
{
    quit count_" "_word_$select(count=1:"",1:"s")
}

/// The chain objects as short arrays that hold the named properties in that order. The property
/// orders is a number, the others are strings.
ClassMethod Pairs(objects As %DynamicArray, names As %List) As %DynamicArray
{
    set list=[]
    set iterator=objects.%GetIterator()
    while iterator.%GetNext(.i,.object) {
        set row=[]
        for n=1:1:$listlength(names) {
            set name=$list(names,n)
            do row.%Push(object.%Get(name),$select(name="orders":"number",1:"string"))
        }
        do list.%Push(row)
    }
    quit list
}

/// The JSON text of an issueData object, at most 512 characters (D-22). While the whole serialized
/// object is too long, the last stores row is removed, and once there is no store the last baskets
/// row; more grows by 1 for each removed row. Header keys are never removed and the JSON is never
/// cut. json is changed. Returns "" when nothing is left to remove and it still does not fit.
ClassMethod Fit(json As %DynamicObject) As %String
{
    set text=json.%ToJSON()
    while $length(text)>512 {
        if '..DropLast(json,"stores"),'..DropLast(json,"baskets") return ""
        do json.%Set("more",+json.%Get("more")+1,"number")
        set text=json.%ToJSON()
    }
    quit text
}

/// Removes the last element of the array under key; 0 when there is no such array or it is empty.
ClassMethod DropLast(json As %DynamicObject, key As %String) As %Boolean
{
    if json.%GetTypeOf(key)'="array" quit 0
    set array=json.%Get(key)
    if array.%Size()=0 quit 0
    do array.%Remove(array.%Size()-1)
    quit 1
}

/// Sets criticalEpisodes (always), peakRh (one decimal, number) and peakHour (UTC hour with Z) in the
/// issueData object. With no peak (the zone never reached critical) both peak keys are removed (G-02-2, A1).
ClassMethod PeakFields(req As BasketRisk.Issue.Request, json As %DynamicObject)
{
    if req.PeakHour'="" {
        do json.%Set("peakRh",$justify(req.PeakRh,0,1),"number")
        set json.peakHour=req.PeakHour_"Z"
    } else {
        do json.%Remove("peakRh")
        do json.%Remove("peakHour")
    }
    do json.%Set("criticalEpisodes",+req.CriticalEpisodes,"number")
}

/// The issueData JSON of an existing issue with the request's peak fields merged in, other keys
/// untouched unless the result would exceed 512 characters: then Fit leaves out store and basket rows,
/// so a long issueData never keeps an issue from closing (RESEARCH Pitfall 5). The issue's issueData is
/// parsed as data (never executed); when it is empty or does not parse, a fresh object with the zone is
/// used. Returns "" only when it cannot be made to fit.
ClassMethod MergedData(issue As %DynamicObject, req As BasketRisk.Issue.Request) As %String
{
    set json=""
    try {
        set type=issue.%GetTypeOf("issueData")
        if type="object" {
            set json=issue.%Get("issueData")
        } elseif type="string" {
            set text=issue.%Get("issueData")
            if text'="" set json={}.%FromJSON(text)
        }
    } catch ex {
        set json=""
    }
    if '$isobject(json)||('json.%IsA("%Library.DynamicObject")) {
        set json={}
        set json.zone=req.ZoneId
    }
    do ..PeakFields(req,json)
    quit ..Fit(json)
}

/// open, raise, lower: create the issue, or update the one that exists (reopening it when it is not open).
ClassMethod Upsert(req As BasketRisk.Issue.Request, resp As BasketRisk.Issue.Response, uid As %String, source As %String, windowDays As %String)
{
    if (req.Level'="alert")&&(req.Level'="critical") {
        do ..Fail(resp,"level alert or critical is required")
        quit
    }
    if '$isvalidnum(req.Rh) {
        do ..Fail(resp,"rh is required")
        quit
    }
    if req.Hour="" {
        do ..Fail(resp,"hour is required")
        quit
    }
    set sc=##class(BasketRisk.Humidity.Impact).Chain(req.ZoneId,req.AsOf,windowDays,.chain)
    if $$$ISERR(sc) {
        do ..Fail(resp,"impact of "_req.ZoneId_" failed: "_$system.Status.GetErrorText(sc))
        quit
    }
    do ..Texts(req,chain,.description,.data)
    if data="" {
        do ..Fail(resp,"issueData would be longer than 512 characters")
        quit
    }
    set issue=##class(BasketRisk.Issue.Api).Get(uid,.code)
    if code=404 {
        do ..CreateNew(req,resp,uid,source,description,data,chain)
        quit
    }
    if (code'=200)||('$isobject(issue)) {
        do ..Fail(resp,"read of "_uid_" answered "_code)
        quit
    }
    set reopen=(issue.%Get("status")'="open")
    set body={}
    if reopen {
        // D-04: a reopened issue must not look resolved, so the close data is cleared
        set body.status="open"
        set body.resolutionNote=""
        set body.resolutionType=""
    }
    do body.%Set("severity",..Severity(req.Level),"number")
    do body.%Set("urgency",..Urgency(req.Level),"number")
    set body.description=description
    set body.issueData=data
    set result=##class(BasketRisk.Issue.Api).Update(uid,body,.ucode)
    if ucode=404 {
        // the issue vanished between the read and the write (RESEARCH Pitfall 9)
        do ..CreateNew(req,resp,uid,source,description,data,chain)
        quit
    }
    if ucode'=200 {
        do ..Fail(resp,"update of "_uid_" answered "_ucode_" "_..MessageOf(result))
        quit
    }
    set resp.Ok=1
    set resp.Message=$select(reopen:"reopened",1:"updated")
}

/// Creates the issue with the full D-07 body. The impacted object is the zone's earliest-expiring
/// exposed lot (chain.firstLot), or the zone's BasketRiskZone row when it has none (D-20).
ClassMethod CreateNew(req As BasketRisk.Issue.Request, resp As BasketRisk.Issue.Response, uid As %String, source As %String, description As %String, data As %String, chain As %DynamicObject)
{
    set asOf=req.AsOf
    if '(asOf?4N1"-"2N1"-"2N) {
        do ..Fail(resp,"asOf (yyyy-mm-dd) is required to pick the impacted lot")
        quit
    }
    set body={}
    set body.uid=uid
    if chain.firstLot="" {
        set body.impactedObjectType="BasketRiskZone"
        set body.impactedObjectId=req.ZoneId
    } else {
        set body.impactedObjectType="ProductInventory"
        set body.impactedObjectId=chain.firstLot
    }
    do body.%Set("severity",..Severity(req.Level),"number")
    do body.%Set("urgency",..Urgency(req.Level),"number")
    set body.description=description
    set body.issueData=data
    set body.source=source
    set body.issueRegion=req.ZoneId
    set body.triggerType="API"
    set result=##class(BasketRisk.Issue.Api).Create(body,.code)
    if code'=201 {
        do ..Fail(resp,"create of "_uid_" answered "_code_" "_..MessageOf(result))
        quit
    }
    set resp.Ok=1
    set resp.Message="created"
}

/// close: an absent or already closed issue is a success; otherwise close with a short comment and
/// read the issue back (D-05). Ok=0 when the issue is still open, so the caller retries next cycle.
ClassMethod DoClose(req As BasketRisk.Issue.Request, resp As BasketRisk.Issue.Response, uid As %String)
{
    set issue=##class(BasketRisk.Issue.Api).Get(uid,.code)
    if code=404 {
        set resp.Ok=1
        set resp.Message="absent"
        quit
    }
    if (code'=200)||('$isobject(issue)) {
        do ..Fail(resp,"read of "_uid_" answered "_code)
        quit
    }
    if issue.%Get("status")="closed" {
        set resp.Ok=1
        set resp.Message="already closed"
        quit
    }
    // G-02-2: the final peak and count go into the issue before it closes, so a closed issue still shows them
    set data=..MergedData(issue,req)
    if data="" {
        do ..Fail(resp,"issueData would be longer than 512 characters")
        quit
    }
    set body={}
    set body.issueData=data
    set result=##class(BasketRisk.Issue.Api).Update(uid,body,.ucode)
    if ucode'=200 {
        do ..Fail(resp,"update of "_uid_" before the close answered "_ucode_" "_..MessageOf(result))
        quit
    }
    set comment=$extract("Zone "_req.ZoneId_" normalised at "_req.Hour_"Z, estimated RH "_$justify(+req.Rh,0,1)_"%",1,199)
    set sc=..CloseAndConfirm(uid,comment)
    if $$$ISERR(sc) {
        do ..Fail(resp,$system.Status.GetErrorText(sc))
        quit
    }
    set resp.Ok=1
    set resp.Message="closed"
}

/// Closes the issue and reads it back. Error status when the issue is not closed afterwards: SCO
/// answers success and leaves the issue open when the comment is over 512 characters (D-05).
/// A 400 "already closed" answer counts only because the read-back shows closed.
ClassMethod CloseAndConfirm(uid As %String, comment As %String) As %Status
{
    set result=##class(BasketRisk.Issue.Api).Close(uid,comment,.code)
    if (code'=200)&&(code'=400) {
        quit $$$ERROR($$$GeneralError,"close of "_uid_" answered "_code_" "_..MessageOf(result))
    }
    set issue=##class(BasketRisk.Issue.Api).Get(uid,.readCode)
    if (readCode'=200)||('$isobject(issue)) {
        quit $$$ERROR($$$GeneralError,"read-back of "_uid_" after the close answered "_readCode)
    }
    if issue.%Get("status")'="closed" {
        quit $$$ERROR($$$GeneralError,"close reported success but issue "_uid_" is still open")
    }
    quit $$$OK
}

/// The Message of an SCO answer object, or "".
ClassMethod MessageOf(result As %DynamicObject) As %String
{
    if '$isobject(result) quit ""
    quit result.%Get("Message")
}

/// reset: delete every issue whose uid starts with uidPrefix and nothing else (D-21).
/// Ok=1 only when every delete answered 200.
ClassMethod DoReset(resp As BasketRisk.Issue.Response, uidPrefix As %String)
{
    set sc=##class(BasketRisk.Issue.Api).ListUids(uidPrefix,.uids)
    if $$$ISERR(sc) {
        do ..Fail(resp,"listing failed: "_$system.Status.GetErrorText(sc))
        quit
    }
    set deleted=0,failed=0
    set iterator=uids.%GetIterator()
    while iterator.%GetNext(,.uid) {
        // the SQL prefix match may be looser than a plain string compare, so check each uid again
        if $extract(uid,1,$length(uidPrefix))'=uidPrefix {
            set failed=failed+1
            continue
        }
        do ##class(BasketRisk.Issue.Api).Delete(uid,.code)
        if code=200 {
            set deleted=deleted+1
        } else {
            set failed=failed+1
        }
    }
    set resp.Ok=(failed=0)
    set resp.Message="deleted "_deleted_", failed "_failed
}

}
