/// Interactive API documentation for a %CSP.REST dispatch class. A class that extends this one instead of
/// %CSP.REST answers GET <DOCSPATH> (default /docs) with a Swagger UI page, with no route in its UrlMap:
/// the developer only changes the Extends line. The component is generic: it holds no data, no rule and no
/// secret, and names no project (D-03).
///
/// How it works. %CSP.REST calls OnPreDispatch before it matches any route. This class overrides it, answers
/// the fixed set of documentation names itself and sets pContinue to 0; every other request goes on to
/// the normal routing through ##super. A subclass that overrides OnPreDispatch itself must call ##super,
/// or the documentation stops answering. The Parameter DOCSPATH moves the documentation (a class that
/// already owns /docs) or switches it off when it is empty.
///
/// Who may see it. %CSP.REST never calls OnPreDispatch before the login, so the page, its script, the
/// assets and the specification answer only to a request that signed in to the web application, with the
/// same login as the API. An application that allows unauthenticated access would show the documentation
/// to everyone: set DOCSPATH to "" there.
///
/// Limits (D-19): a route that forwards to another class is not expanded in the specification, and a class
/// without a hand-written specification (the method DocsSpecFile) gets no query parameters and no schemas,
/// only what the UrlMap says. "Try it out" is limited to GET in the page script.
///
/// Third parties: none. The page, the script and the assets come from this server; the page asks the
/// browser to contact no other host. Nothing from the request reaches a file name, the page or the
/// specification: DocsName compares the path with a fixed table.
Class BasketRisk.Docs.REST Extends %CSP.REST
{

/// Where the documentation answers, below the application path. Empty switches it off.
Parameter DOCSPATH = "/docs";

/// The kind of documentation request for a path and method, from a fixed table, or "-" when it is not a
/// documentation request at all. "index" is DOCSPATH, "index/" is DOCSPATH with a trailing slash, then the
/// four fixed names, and "?" is any other name below DOCSPATH. Exact comparison only: no file name is ever
/// derived from pUrl. Pure: it reads no request.
ClassMethod DocsName(pUrl As %String, pMethod As %String) As %String
{
    set root=..#DOCSPATH
    if (root="")||(pMethod'="GET") quit "-"
    if pUrl=root quit "index"
    if $extract(pUrl,1,$length(root)+1)'=(root_"/") quit "-"
    set name=$extract(pUrl,$length(root)+2,*)
    if name="" quit "index/"
    if (name="init.js")||(name="swagger-ui-bundle.js")||(name="swagger-ui.css")||(name="openapi.json") quit name
    quit "?"
}

/// Answers the documentation requests and passes everything else on to the normal routing.
ClassMethod OnPreDispatch(pUrl As %String, pMethod As %String, ByRef pContinue As %Boolean) As %Status
{
    set name=..DocsName($get(pUrl),$get(pMethod))
    if name="-" quit ##super(.pUrl,.pMethod,.pContinue)
    set pContinue=0
    quit ..DocsServe(name)
}

/// Writes the answer for one name of DocsName. Any failure answers a fixed 500 and goes to the error log.
ClassMethod DocsServe(name As %String) As %Status
{
    try {
        if (name="index")||(name="index/") {
            do ..DocsPageSend(name)
        } elseif name="init.js" {
            do ..DocsInitSend()
        } elseif name="openapi.json" {
            do ..DocsSpecSend()
        } elseif ..DocsAsset(name,.file,.type) {
            do ..DocsAssetSend(file,type)
        } else {
            do ..DocsEmpty("404 Not Found")
        }
    } catch ex {
        do ..DocsRecord(ex.AsStatus())
        do ..DocsFail()
    }
    quit $$$OK
}

/// The directory of the vendored Swagger UI files, below the durable data directory of the instance.
/// A constant: no request value is part of it.
ClassMethod AssetDirectory() As %String
{
    quit ##class(%File).NormalizeDirectory($system.Util.DataDirectory()_"basketrisk-docs/swagger-ui/")
}

/// The fixed table of served files: 1 with the file and the content type for the two Swagger UI assets,
/// 0 for any other name. The file is AssetDirectory() plus a constant of this table.
ClassMethod DocsAsset(name As %String, Output file As %String, Output type As %String) As %Boolean
{
    set (file,type)=""
    if name="swagger-ui-bundle.js" {
        set type="application/javascript"
    } elseif name="swagger-ui.css" {
        set type="text/css"
    } else {
        quit 0
    }
    set file=..AssetDirectory()_name
    quit 1
}

/// The hand-written OpenAPI document of the API, or "" when there is none. A subclass that has one returns
/// the full file name; the generated specification then takes its details from it.
ClassMethod DocsSpecFile() As %String
{
    quit ""
}

/// The application path of this request without its trailing slash, in the letter case the client used.
/// %request.Application is lower-cased by the web server, while a browser keeps the case of the URL it
/// was given and stores a Basic login per path, so the first characters of %request.URL (the same
/// length as the application path, which the URL matched) are used. The value goes into the JSON
/// document only, where %ToJSON escapes it.
ClassMethod ApplicationPath() As %String [ Private ]
{
    set app=%request.Application
    set path=$extract(%request.URL,1,$length(app))
    if $zconvert(path,"L")'=$zconvert(app,"L") set path=app
    if $extract(path,*)="/" set path=$extract(path,1,*-1)
    quit path
}

/// One asset, streamed byte for byte (no character set conversion, so the sha256 stays the file's).
ClassMethod DocsAssetSend(file As %String, type As %String) [ Private ]
{
    if '##class(%File).Exists(file) $$$ThrowStatus($$$ERROR($$$GeneralError,"documentation asset is missing: "_file))
    set stream=##class(%Stream.FileBinary).%New()
    $$$ThrowOnError(stream.LinkToFile(file))
    set %response.ContentType=type
    set %response.CharSet="utf-8"
    set %response.NoCharSetConvert=1
    do ..DocsHeaders("private, max-age=3600")
    $$$ThrowOnError(stream.OutputToDevice())
}

/// The page script, from the XData DocsInit. It reads the specification URL from the page.
ClassMethod DocsInitSend() [ Private ]
{
    set xdata=##class(%Dictionary.CompiledXData).%OpenId("BasketRisk.Docs.REST||DocsInit")
    if '$isobject(xdata) $$$ThrowStatus($$$ERROR($$$GeneralError,"documentation script is missing"))
    set script=xdata.Data.Read($$$MaxStringLength)
    set %response.ContentType="application/javascript"
    set %response.CharSet="utf-8"
    do ..DocsHeaders("no-store")
    write script
}

/// The OpenAPI document: the routes of this class from BasketRisk.Docs.Builder, with the details of the
/// hand-written file laid over them. The server URL is the application path of this request without its
/// trailing slash, a path only, so it holds on any port and behind a proxy that keeps paths.
ClassMethod DocsSpecSend() [ Private ]
{
    set hand=""
    set file=..DocsSpecFile()
    if file'="" {
        if '##class(%File).Exists(file) $$$ThrowStatus($$$ERROR($$$GeneralError,"hand-written specification is missing: "_file))
        set hand=##class(%DynamicAbstractObject).%FromJSONFile(file)
    }
    set app=..ApplicationPath()
    $$$ThrowOnError(##class(BasketRisk.Docs.Builder).Build($classname(),app,hand,.spec))
    set %response.ContentType="application/json"
    set %response.CharSet="utf-8"
    do ..DocsHeaders("no-store")
    do spec.%ToJSON()
}

/// The HTML page. The four references are relative and share one prefix: a page at <app>/docs resolves
/// them against <app>/, a page at <app>/docs/ against <app>/docs/. The prefix comes from DOCSPATH, never
/// from the request.
ClassMethod DocsPageSend(name As %String) [ Private ]
{
    set last=$piece(..#DOCSPATH,"/",$length(..#DOCSPATH,"/"))
    set prefix=$select(name="index":last_"/",1:"")
    set xdata=##class(%Dictionary.CompiledXData).%OpenId("BasketRisk.Docs.REST||DocsPage")
    if '$isobject(xdata) $$$ThrowStatus($$$ERROR($$$GeneralError,"documentation page is missing"))
    set html=xdata.Data.Read($$$MaxStringLength)
    set html=$replace(html,"@@PREFIX@@",prefix)
    set %response.ContentType="text/html"
    set %response.CharSet="utf-8"
    do ..DocsHeaders("no-store")
    do %response.SetHeader("Content-Security-Policy","default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:")
    write html
}

/// Headers every documentation answer carries.
ClassMethod DocsHeaders(cache As %String) [ Private ]
{
    do %response.SetHeader("X-Content-Type-Options","nosniff")
    do %response.SetHeader("Cache-Control",cache)
}

/// An answer with a status and no body.
ClassMethod DocsEmpty(status As %String) [ Private ]
{
    set %response.Status=status
    set %response.ContentType="text/plain"
    do ..DocsHeaders("no-store")
}

/// The fixed answer of an internal failure: no status text reaches the client.
ClassMethod DocsFail() [ Private ]
{
    set %response.Status="500 Internal Server Error"
    set %response.ContentType="text/plain"
    do ..DocsHeaders("no-store")
    write "internal error"
}

/// Writes the internal error text to the application error log, the only place it goes. A failure to log
/// never stops the reply.
ClassMethod DocsRecord(sc As %Status) [ Private ]
{
    try {
        do ##class(%Exception.StatusException).CreateFromStatus(sc).Log()
    } catch ex {
    }
}

XData DocsPage [ MimeType = text/html ]
{
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>API documentation</title>
<link rel="stylesheet" href="@@PREFIX@@swagger-ui.css">
</head>
<body>
<div id="swagger-ui" data-spec="@@PREFIX@@openapi.json"></div>
<script src="@@PREFIX@@swagger-ui-bundle.js"></script>
<script src="@@PREFIX@@init.js"></script>
</body>
</html>
}

XData DocsInit [ MimeType = application/javascript ]
{
(function () {
  var holder = document.getElementById("swagger-ui");
  window.ui = SwaggerUIBundle({
    url: holder.getAttribute("data-spec"),
    dom_id: "#swagger-ui",
    supportedSubmitMethods: ["get"],
    validatorUrl: null
  });
})();
}

}
