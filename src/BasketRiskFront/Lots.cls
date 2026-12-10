/// Dispatch class of the Lot API web application /api/SC/basketrisk/v1. Like BasketRiskFront.Briefing it is
/// a class of the package BasketRiskFront, which BasketRisk.Setup.Briefing maps from namespace SC to the
/// IRISLOCALDATA database, readable by every process. That lets a request that has not signed in load it,
/// so %CSP.REST answers 401 with a Basic challenge and a browser shows its password dialog. The challenge
/// is built before the login, while the SC database, and every class in it, cannot be read.
///
/// It extends BasketRisk.Docs.REST instead of %CSP.REST, which is the whole change a developer makes to get
/// the interactive documentation under /docs (D-01): no route of the UrlMap is added for it.
///
/// Keep it thin: no data, no business rule and nothing secret here. Each route calls the method of the same
/// name of BasketRisk.API.Lots, which runs after the login with the roles of the web application. The
/// routes must name methods of this class: before the login %CSP.REST calls the class of the matched route,
/// so a route that named a class of the SC database would send no challenge.
///
/// scripts/compile.sh does not compile this class: the setup of the Lot API does, after the mapping exists.
Class BasketRiskFront.Lots Extends BasketRisk.Docs.REST
{

Parameter CHARSET = "utf-8";

Parameter CONTENTTYPE = "application/json";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/lots/next" Method="GET" Call="Next"/>
  <Route Url="/baskets/:id/packable" Method="GET" Call="Packable"/>
</Routes>
}

/// GET /lots/next?item=
ClassMethod Next() As %Status
{
    quit ##class(BasketRisk.API.Lots).Next()
}

/// GET /baskets/{id}/packable
ClassMethod Packable(id As %String) As %Status
{
    quit ##class(BasketRisk.API.Lots).Packable(id)
}

/// The hand-written specification of this API: the details the UrlMap cannot give (query parameters,
/// descriptions, response schemas). docs/openapi.json is copied here at install.
ClassMethod DocsSpecFile() As %String
{
    quit ##class(%File).NormalizeFilename($system.Util.DataDirectory()_"basketrisk-docs/lot-api/openapi.json")
}

}
