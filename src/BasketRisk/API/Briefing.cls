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

/// GET /data: the briefing body of BasketRisk.Briefing.Data. The request never reaches the services: a
/// query parameter changes nothing (the KPI engine runs in its own request). An error status of Build
/// answers 500 with the fixed internal body.
ClassMethod Data() As %Status
{
    set (status,body)=""
    try {
        do %response.SetHeader("Cache-Control","no-store")
        do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
        set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.built)
        if $$$ISOK(sc) {
            set status="200 OK"
            set body=built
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
