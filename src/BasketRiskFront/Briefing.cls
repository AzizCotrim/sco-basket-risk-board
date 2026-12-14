/// Dispatch class of the web application /basketrisk. It is the only class of the package
/// BasketRiskFront, which BasketRisk.Setup.Briefing maps from namespace SC to the IRISLOCALDATA database,
/// readable by every process. That lets a request that has not signed in load it, so %CSP.REST answers 401
/// with a Basic challenge and a browser shows its password dialog. The challenge is built before the
/// login, while the SC database, and every class in it, cannot be read.
///
/// Keep it that way: no data, no business rule and nothing secret here. Each route calls the method of the
/// same name of BasketRisk.API.Briefing, which runs after the login with the roles of the web application.
/// The routes must name methods of this class: before the login %CSP.REST calls the class of the matched
/// route, so a route that named a class of the SC database would send no challenge.
///
/// scripts/compile.sh does not compile this class: scripts/setup_briefing.sh does, after the mapping exists.
Class BasketRiskFront.Briefing Extends %CSP.REST
{

Parameter CHARSET = "utf-8";

Parameter CONTENTTYPE = "application/json";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/index.html" Method="GET" Call="Index"/>
  <Route Url="/data" Method="GET" Call="Data"/>
  <Route Url="/history" Method="GET" Call="History"/>
</Routes>
}

/// GET /index.html (not named Page: %CSP.REST.Page is the dispatcher entry point).
ClassMethod Index() As %Status
{
    quit ##class(BasketRisk.API.Briefing).Index()
}

/// GET /data.
ClassMethod Data() As %Status
{
    quit ##class(BasketRisk.API.Briefing).Data()
}

/// GET /history.
ClassMethod History() As %Status
{
    quit ##class(BasketRisk.API.Briefing).History()
}

}
