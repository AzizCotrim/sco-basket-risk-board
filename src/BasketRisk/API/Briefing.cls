/// The Monday briefing application under /basketrisk (D-28, D-47), created by
/// BasketRisk.Setup.Briefing. GET only and read only: GET /index.html serves the one page file and
/// GET /data answers the JSON of the briefing. Authentication is the web application's job: password
/// only, so one browser login covers both routes.
///
/// This class is thin on purpose: it reads the request, calls the service classes and turns their
/// answer into an HTTP status and a body. An error body is always the fixed internal body: no status
/// text ever reaches the client, it goes to the application error log.
Class BasketRisk.API.Briefing Extends %CSP.REST
{

Parameter CHARSET = "utf-8";

Parameter CONTENTTYPE = "application/json";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/index.html" Method="GET" Call="Index"/>
  <Route Url="/data" Method="GET" Call="Data"/>
</Routes>
}

/// GET /index.html (not named Page: %CSP.REST.Page is the dispatcher entry point): streams the one fixed page file. Nothing from the request reaches the path.
ClassMethod Index() As %Status
{
    try {
        do %response.SetHeader("Cache-Control","no-store")
        set file=##class(BasketRisk.Setup.Briefing).PageFile()
        if '##class(%File).Exists(file) {
            set %response.Status="503 Service Unavailable"
            set %response.ContentType="text/plain"
            write "The briefing page is not installed. Run scripts/setup_briefing.sh."
            quit
        }
        set stream=##class(%Stream.FileBinary).%New()
        $$$ThrowOnError(stream.LinkToFile(file))
        set %response.ContentType="text/html"
        $$$ThrowOnError(stream.OutputToDevice())
    } catch ex {
        do ..Record(ex.AsStatus())
        set %response.Status="500 Internal Server Error"
        set %response.ContentType="application/json"
        write "{""error"":""internal"",""message"":""internal error""}"
    }
    quit $$$OK
}

/// GET /data: {contract, meta}. 05-04 replaces the body builder.
ClassMethod Data() As %Status
{
    set (status,body)=""
    try {
        do %response.SetHeader("Cache-Control","no-store")
        set sc=##class(BasketRisk.Lot.Stock).Context(.today,.windowDays,.uidPrefix,.boardComplete,.boardHour)
        if $$$ISOK(sc) set sc=..OrderWindowDays(.orderDays)
        if $$$ISOK(sc) {
            set status="200 OK"
            set body=..Body(today,windowDays,orderDays)
        } else {
            do ..Record(sc)
            do ..Problem(.status,.body)
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        do ..Problem(.status,.body)
    }
    quit ..Send(status,body)
}

/// The data body: contract 1 and the meta block. today is yyyy-mm-dd and already a real date.
ClassMethod Body(today As %String, expiryWindowDays As %Integer, orderWindowDays As %Integer) As %DynamicObject
{
    set horolog=$zdateh(today,3)
    set meta={}
    do meta.%Set("state","ok","string")
    do meta.%Set("fix","","null")
    do meta.%Set("today",today,"string")
    do meta.%Set("todayText",$zdate(horolog,11)_", "_$zdate(horolog,5),"string")
    do meta.%Set("expiryWindowDays",expiryWindowDays,"number")
    do meta.%Set("orderWindowDays",orderWindowDays,"number")
    do meta.%Set("orderWindowEnd",$zdate(horolog+orderWindowDays,3),"string")
    set body={}
    do body.%Set("contract",1,"number")
    do body.%Set("meta",meta)
    quit body
}

/// The OrderWindowDays setting of the issue Operation, read as the Lot API reads its settings: the
/// effective value of the running production, class default included. A missing item or setting or a
/// value that is not 1 to 999 is an error, never a fallback. Public only until 05-06 moves it into the
/// stock settings.
ClassMethod OrderWindowDays(Output days As %Integer) As %Status
{
    set days=""
    set prod=##class(Ens.Config.Production).%OpenId(##class(BasketRisk.Setup.Production).#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"Production "_##class(BasketRisk.Setup.Production).#PRODUCTION_" not found")
    set item=prod.FindItemByConfigName("BasketRisk.Issue.Operation")
    if '$isobject(item) quit $$$ERROR($$$GeneralError,"production item BasketRisk.Issue.Operation not found")
    if 'item.GetModifiedSetting("OrderWindowDays",.value) quit $$$ERROR($$$GeneralError,"setting OrderWindowDays of BasketRisk.Issue.Operation not found")
    if '##class(BasketRisk.Lot.Stock).ValidWindow($get(value)) quit $$$ERROR($$$GeneralError,"the OrderWindowDays setting must be 1 to 999 days: "_$get(value))
    set days=+value
    quit $$$OK
}

/// The HTTP status and the fixed error body: no status text reaches the client.
ClassMethod Problem(Output status As %String, Output body As %DynamicObject)
{
    set status="500 Internal Server Error"
    set body={"error":"internal","message":"internal error"}
}

/// Writes the internal error text to the application error log, the only place it goes. A failure to
/// log never stops the reply.
ClassMethod Record(sc As %Status) [ Private ]
{
    try {
        do ##class(%Exception.StatusException).CreateFromStatus(sc).Log()
    } catch ex {
    }
}

/// Sets the HTTP status and writes the JSON body.
ClassMethod Send(status As %String, body As %DynamicObject) As %Status
{
    set %response.Status=status
    do body.%ToJSON()
    quit $$$OK
}

}
