/// The REST layer of the Lot API and its web application: the mapping of a service answer to an HTTP
/// status and body, GET-only routes (D-22) and the idempotent setup (D-21, D-23). The live HTTP path
/// is checked with curl by the shell checks, not here. The error bodies of cases 6 and 7 come from
/// data/lot-expected.json. The replies get the humidity board of the key's state A. The only web
/// application a test changes or deletes is the test one.
Class BasketRisk.Test.LotApiTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/lot-expected.json";

/// A prefix without any issue: state B.
Parameter NONE = "BasketRisk-test-lots-none-";

Parameter TODAY = "2026-12-11";

Parameter WINDOW = 21;

/// Web application of the tests only.
Parameter TESTAPP = "/api/SC/basketrisk-test/v1";

Method OnBeforeAllTests() As %Status
{
    quit ..DeleteApp(..#TESTAPP)
}

Method OnAfterAllTests() As %Status
{
    quit ..DeleteApp(..#TESTAPP)
}

/// NextReply answers the key's 404 and 400 and a 200 with a lot.
Method TestNextReplyMapping()
{
    set key=##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
    do ..Board(.complete,.hour)
    set found=0
    set cases=key.cases.%GetIterator()
    while cases.%GetNext(.i,.case) {
        continue:(case.n'=6)&&(case.n'=7)
        set found=found+1
        do ##class(BasketRisk.API.Lots).NextReply(case.arg,case.today,case.expiryWindowDays,..#NONE,complete,hour,.status,.body)
        do $$$AssertEquals(+status,case.status,"case "_case.n_" status")
        do $$$AssertEquals(body.%ToJSON(),case.body.%ToJSON(),"case "_case.n_" body")
    }
    do $$$AssertEquals(found,2,"cases 6 and 7 are in the key")

    do ##class(BasketRisk.API.Lots).NextReply("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"200 OK","a known item")
    do $$$AssertEquals(body.item,"PART002","the item")
    do $$$AssertEquals(body.%GetTypeOf("lot"),"object","with a lot")
}

/// PackableReply answers the 404 basket body for an unknown basket, the fixed 500 body for a date that
/// does not exist and 200 with a count for a known basket.
Method TestPackableReplyMapping()
{
    do ..Board(.complete,.hour)
    do ##class(BasketRisk.API.Lots).PackableReply("PROD999",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"404 Not Found","an unknown basket: status")
    do $$$AssertEquals(body.%ToJSON(),"{""error"":""notFound"",""message"":""basket has no bill of materials""}","an unknown basket: body")

    do ##class(BasketRisk.API.Lots).PackableReply("PROD002","2026-02-30",..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"500 Internal Server Error","a date that does not exist: status")
    do $$$AssertEquals(body.%ToJSON(),"{""error"":""internal"",""message"":""internal error""}","a date that does not exist: body")

    do ##class(BasketRisk.API.Lots).PackableReply("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"200 OK","a known basket")
    do $$$AssertEquals(body.basket,"PROD002","the basket")
    do $$$AssertEquals(body.%GetTypeOf("packable"),"number","with a count")
}

/// Every problem kind has its status and fixed body; anything unknown is a generic 500.
Method TestProblemKinds()
{
    do ..AssertProblem("badRequest","item","400 Bad Request","{""error"":""badRequest"",""message"":""query parameter item is required""}")
    do ..AssertProblem("notFound","item","404 Not Found","{""error"":""notFound"",""message"":""item is not a basket component with a product record""}")
    do ..AssertProblem("notFound","basket","404 Not Found","{""error"":""notFound"",""message"":""basket has no bill of materials""}")
    do ..AssertProblem("linkIncomplete","item","503 Service Unavailable","{""error"":""linkIncomplete"",""message"":""a soft lot with stock has no zone link: run scripts/setup_zones.sh""}")
    do ..AssertProblem("","item","500 Internal Server Error","{""error"":""internal"",""message"":""internal error""}")
    do ..AssertProblem("somethingElse","basket","500 Internal Server Error","{""error"":""internal"",""message"":""internal error""}")
}

/// Every route of the compiled UrlMap of the dispatch class is a GET, and nothing is forwarded to another
/// class (D-22, D-05). The routes are read twice: from the XData of BasketRiskFront.Lots, and through
/// ParseUrlMap, which is what the router uses and which also sees inherited and extended routes. Each call
/// names a method of the front class itself (no ":"), and the only verbs are GET and the OPTIONS that IRIS
/// appends.
Method TestUrlMapGetOnly()
{
    set xdata=##class(%Dictionary.CompiledXData).%OpenId("BasketRiskFront.Lots||UrlMap")
    do $$$AssertTrue($isobject(xdata),"the compiled class has a UrlMap")
    return:'$isobject(xdata)
    do xdata.Data.Rewind()
    set sc=##class(%XML.TextReader).ParseStream(xdata.Data,.reader)
    do $$$AssertStatusOK(sc,"the UrlMap parses")
    return:$$$ISERR(sc)
    set routes=0,gets=0,forwards=0
    while reader.Read() {
        continue:reader.NodeType'="element"
        if reader.LocalName="Map" set forwards=forwards+1
        continue:reader.LocalName'="Route"
        set routes=routes+1
        if reader.MoveToAttributeName("Method"),reader.Value="GET" set gets=gets+1
    }
    do $$$AssertTrue(routes>0,"there is a route")
    do $$$AssertEquals(gets,routes,"every route is a GET")
    do $$$AssertEquals(forwards,0,"no route is forwarded")

    set sc=##class(%CSP.REST).ParseUrlMap("BasketRiskFront.Lots",.parsed)
    do $$$AssertStatusOK(sc,"ParseUrlMap reads the dispatch class")
    return:$$$ISERR(sc)
    set entries=0,typeR=0,own=0,verbsOk=0
    set n=""
    for {
        set n=$order(parsed(n))
        quit:n=""
        set entries=entries+1
        set entry=parsed(n)
        if entry.type="R" set typeR=typeR+1
        if (entry.call'="")&&(entry.call'[":") set own=own+1
        set verbs=""
        for i=1:1:entry.verbs.%Size() set verbs=verbs_$listbuild(entry.verbs.%Get(i-1))
        if verbs=$listbuild("GET","OPTIONS") set verbsOk=verbsOk+1
    }
    do $$$AssertEquals(entries,routes,"ParseUrlMap finds the same routes as the XData")
    do $$$AssertEquals(typeR,entries,"every entry is a route, none is a forward")
    do $$$AssertEquals(own,entries,"every call names a method of the front class")
    do $$$AssertEquals(verbsOk,entries,"every route has the verbs GET and OPTIONS only")
}

/// Ensure runs twice and leaves one application with password authentication only; an application that
/// differs is reported by the first differing property and not rewritten.
Method TestWebAppIdempotent()
{
    set name=##class(BasketRisk.Setup.WebApp).#NAME
    do $$$AssertStatusOK(##class(BasketRisk.Setup.WebApp).Ensure(),"first Ensure")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.WebApp).Ensure(),"second Ensure")
    set sc=..ReadApp(name,.app)
    do $$$AssertStatusOK(sc,"the application is there")
    return:$$$ISERR(sc)
    do $$$AssertEquals($get(app("NameSpace")),"SC","namespace")
    do $$$AssertEquals($get(app("DispatchClass")),"BasketRiskFront.Lots","dispatch class")
    do $$$AssertEquals($get(app("AutheEnabled")),32,"password authentication only")
    do $$$AssertEquals($get(app("Enabled")),1,"enabled")
    do $$$AssertEquals($get(app("MatchRoles")),"SC_SC_API_RO:SC_SC_Dictionary_Select","only the conditional SCO read role")

    set sc=##class(BasketRisk.Setup.WebApp).Ensure(..#TESTAPP)
    do $$$AssertStatusOK(sc,"the test application is created")
    return:$$$ISERR(sc)
    set sc=..ModifyApp(..#TESTAPP,"DispatchClass","BasketRisk.API.NoSuchClass")
    do $$$AssertStatusOK(sc,"the test application is changed")
    return:$$$ISERR(sc)
    set sc=##class(BasketRisk.Setup.WebApp).Ensure(..#TESTAPP)
    do $$$AssertStatusNotOK(sc,"a different application is an error")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["DispatchClass","the error names the property: "_text)
    do $$$AssertStatusOK(..ReadApp(..#TESTAPP,.test),"the test application is readable")
    do $$$AssertEquals($get(test("DispatchClass")),"BasketRisk.API.NoSuchClass","it was not rewritten")
    do $$$AssertStatusOK(..DeleteApp(..#TESTAPP),"the test application is deleted")
}

/// D-15: an application with the former dispatch class BasketRisk.API.Lots and every other property as Ensure
/// wants is upgraded, DispatchClass only, once; with any other property different it is an error naming that
/// property and nothing is rewritten. Only the test application is touched.
Method TestWebAppUpgrade()
{
    set old=##class(BasketRisk.Setup.WebApp).#OLDDISPATCHCLASS
    set sc=##class(BasketRisk.Setup.WebApp).Ensure(..#TESTAPP)
    do $$$AssertStatusOK(sc,"the test application is created")
    return:$$$ISERR(sc)
    do $$$AssertStatusOK(..ModifyApp(..#TESTAPP,"DispatchClass",old),"the test application gets the former dispatch class")
    set sc=##class(BasketRisk.Setup.WebApp).Ensure(..#TESTAPP,.up)
    do $$$AssertStatusOK(sc,"the former dispatch class is upgraded")
    do $$$AssertEquals(up,1,"the first Ensure reports the upgrade")
    do $$$AssertStatusOK(..ReadApp(..#TESTAPP,.test),"the test application is readable")
    do $$$AssertEquals($get(test("DispatchClass")),"BasketRiskFront.Lots","the dispatch class is the front class")
    do $$$AssertEquals($get(test("MatchRoles")),"SC_SC_API_RO:SC_SC_Dictionary_Select","MatchRoles is as it was")
    do $$$AssertEquals($get(test("AutheEnabled")),32,"AutheEnabled is as it was")
    set sc=##class(BasketRisk.Setup.WebApp).Ensure(..#TESTAPP,.up)
    do $$$AssertStatusOK(sc,"the second Ensure is OK")
    do $$$AssertEquals(up,0,"the second Ensure reports no upgrade")

    do $$$AssertStatusOK(..ModifyApp(..#TESTAPP,"DispatchClass",old),"the former dispatch class again")
    do $$$AssertStatusOK(..ModifyApp(..#TESTAPP,"MatchRoles","SC_SC_API_RO"),"and a different MatchRoles")
    set sc=##class(BasketRisk.Setup.WebApp).Ensure(..#TESTAPP,.up)
    do $$$AssertStatusNotOK(sc,"another difference next to the former dispatch class is an error")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["MatchRoles","the error names MatchRoles: "_text)
    do $$$AssertEquals(up,0,"no upgrade is reported")
    do $$$AssertStatusOK(..ReadApp(..#TESTAPP,.test),"the test application is readable again")
    do $$$AssertEquals($get(test("DispatchClass")),old,"DispatchClass was not rewritten")
    do $$$AssertEquals($get(test("MatchRoles")),"SC_SC_API_RO","MatchRoles was not rewritten")
    do $$$AssertStatusOK(..DeleteApp(..#TESTAPP),"the test application is deleted")
}

/// The front class of the Lot API is thin and stored in the IRISLOCALDATA database, like the briefing one.
Method TestLotsFrontPackage()
{
    set definition=##class(%Dictionary.ClassDefinition).%OpenId("BasketRiskFront.Lots")
    do $$$AssertTrue($isobject(definition),"the front class is installed")
    return:'$isobject(definition)
    set methods=""
    for i=1:1:definition.Methods.Count() set methods=methods_$listbuild(definition.Methods.GetAt(i).Name)
    do $$$AssertEquals($listtostring(methods),"DocsSpecFile,Next,Packable","only the specification file and the two route methods")
    do $$$AssertEquals(definition.Properties.Count(),0,"no property")
    set directory=##class(BasketRisk.Setup.Briefing).FrontDatabaseDirectory()
    do $$$AssertTrue(directory'="","the IRISLOCALDATA database is there")
    do $$$AssertEquals(##class(BasketRisk.Setup.Briefing).FrontDirectory(),directory,"the front package is stored in IRISLOCALDATA")
}

Method AssertProblem(kind As %String, subject As %String, expected As %String, text As %String)
{
    do ##class(BasketRisk.API.Lots).Problem(kind,subject,.status,.body)
    set what="kind '"_kind_"' for the "_subject
    do $$$AssertEquals(status,expected,what_": status")
    do $$$AssertEquals(body.%ToJSON(),text,what_": body")
}

/// The board of the key's state A, as the replies take it: complete 1 or 0, hour "" for a null
/// lastHour.
ClassMethod Board(Output complete As %Boolean, Output hour As %String)
{
    set board=##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE).states.A.board
    set complete=+board.complete,hour=board.lastHour
}

/// props of a web application.
ClassMethod ReadApp(name As %String, Output props) As %Status
{
    kill props
    new $namespace
    set $namespace="%SYS"
    quit ##class(Security.Applications).Get(name,.props)
}

/// Changes one property of the test application.
ClassMethod ModifyApp(name As %String, property As %String, value As %String) As %Status
{
    if name'=..#TESTAPP quit $$$ERROR($$$GeneralError,"only the test application may be changed")
    set props(property)=value
    new $namespace
    set $namespace="%SYS"
    quit ##class(Security.Applications).Modify(name,.props)
}

/// Deletes the test application when it exists.
ClassMethod DeleteApp(name As %String) As %Status
{
    if name'=..#TESTAPP quit $$$ERROR($$$GeneralError,"only the test application may be deleted")
    new $namespace
    set $namespace="%SYS"
    if '##class(Security.Applications).Exists(name) quit $$$OK
    quit ##class(Security.Applications).Delete(name)
}

}
