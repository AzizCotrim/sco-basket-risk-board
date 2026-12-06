/// The briefing application and its setup (D-28, D-47): GET-only routes, the idempotent role and web
/// application, and the comparison of the KPI definition. The live HTTP path (the Basic challenge, the
/// page bytes, the data body) is checked with curl by scripts/setup_briefing.sh and the plan checks, not
/// here. The only role and web application a test changes or deletes are the test ones.
Class BasketRisk.Test.BriefingApiTest Extends %UnitTest.TestCase
{

/// Web application of the tests only.
Parameter TESTAPP = "/basketrisk-test";

/// Role of the tests only.
Parameter TESTROLE = "BasketRiskBriefingTest";

Method OnBeforeAllTests() As %Status
{
    set sc=..DeleteApp(..#TESTAPP)
    if $$$ISERR(sc) quit sc
    quit ..DeleteRole(..#TESTROLE)
}

Method OnAfterAllTests() As %Status
{
    set sc=..DeleteApp(..#TESTAPP)
    if $$$ISERR(sc) quit sc
    quit ..DeleteRole(..#TESTROLE)
}

/// Every route of the compiled UrlMap is a GET, there are exactly two and nothing is forwarded to
/// another class (D-28).
Method TestUrlMapGetOnly()
{
    set xdata=##class(%Dictionary.CompiledXData).%OpenId("BasketRisk.API.Briefing||UrlMap")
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
    do $$$AssertEquals(routes,2,"the page and the data route")
    do $$$AssertEquals(gets,routes,"every route is a GET")
    do $$$AssertEquals(forwards,0,"no route is forwarded")
}

/// The role is created once with one resource, %DB_SC:R, and no granted role; a role of the same kind
/// that differs is reported by the first differing field and not rewritten.
Method TestRoleIdempotent()
{
    set name=##class(BasketRisk.Setup.Briefing).#ROLENAME
    do $$$AssertStatusOK(##class(BasketRisk.Setup.Briefing).EnsureRole(),"first EnsureRole")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.Briefing).EnsureRole(),"second EnsureRole")
    set sc=..ReadRole(name,.role)
    do $$$AssertStatusOK(sc,"the role is there")
    return:$$$ISERR(sc)
    do $$$AssertEquals($get(role("Resources")),"%DB_SC:R","the one resource is read of the SC database")
    do $$$AssertEquals($get(role("GrantedRoles")),"","no granted role")

    set sc=..CreateRole(..#TESTROLE,"%DB_SC:RW")
    do $$$AssertStatusOK(sc,"the test role is created")
    return:$$$ISERR(sc)
    set sc=##class(BasketRisk.Setup.Briefing).EnsureRole(..#TESTROLE)
    do $$$AssertStatusNotOK(sc,"a role with another resource is an error")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["Resources","the error names the field: "_text)
    do $$$AssertStatusOK(..ReadRole(..#TESTROLE,.test),"the test role is readable")
    do $$$AssertEquals($get(test("Resources")),"%DB_SC:RW","it was not rewritten")
    do $$$AssertStatusOK(..DeleteRole(..#TESTROLE),"the test role is deleted")
}

/// EnsureWebApp runs twice and leaves one application with password authentication only, no static
/// files and the briefing role as an unconditional role; an application that differs is reported by the
/// first differing property and not rewritten.
Method TestWebAppIdempotent()
{
    set name=##class(BasketRisk.Setup.Briefing).#APPNAME
    do $$$AssertStatusOK(##class(BasketRisk.Setup.Briefing).EnsureWebApp(),"first EnsureWebApp")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.Briefing).EnsureWebApp(),"second EnsureWebApp")
    set sc=..ReadApp(name,.app)
    do $$$AssertStatusOK(sc,"the application is there")
    return:$$$ISERR(sc)
    do $$$AssertEquals($get(app("NameSpace")),"SC","namespace")
    do $$$AssertEquals($get(app("DispatchClass")),"BasketRisk.API.Briefing","dispatch class")
    do $$$AssertEquals($get(app("AutheEnabled")),32,"password authentication only")
    do $$$AssertEquals($get(app("Enabled")),1,"enabled")
    do $$$AssertEquals($get(app("ServeFiles")),0,"no static files")
    do $$$AssertTrue(##class(BasketRisk.Setup.Briefing).SameSet($get(app("MatchRoles")),##class(BasketRisk.Setup.Briefing).#MATCHROLES),"the roles are the briefing roles: "_$get(app("MatchRoles")))
    do $$$AssertTrue((","_$get(app("MatchRoles"))_",")[",:BasketRiskBriefingRead,","the briefing role is unconditional")
    do $$$AssertTrue((","_$get(app("MatchRoles"))_",")'[",:%DB_SC,","the SC database role is not used")

    set sc=##class(BasketRisk.Setup.Briefing).EnsureWebApp(..#TESTAPP)
    do $$$AssertStatusOK(sc,"the test application is created")
    return:$$$ISERR(sc)
    set sc=..ModifyApp(..#TESTAPP,"DispatchClass","BasketRisk.API.NoSuchClass")
    do $$$AssertStatusOK(sc,"the test application is changed")
    return:$$$ISERR(sc)
    set sc=##class(BasketRisk.Setup.Briefing).EnsureWebApp(..#TESTAPP)
    do $$$AssertStatusNotOK(sc,"a different application is an error")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["DispatchClass","the error names the property: "_text)
    do $$$AssertStatusOK(..ReadApp(..#TESTAPP,.test),"the test application is readable")
    do $$$AssertEquals($get(test("DispatchClass")),"BasketRisk.API.NoSuchClass","it was not rewritten")
    do $$$AssertStatusOK(..DeleteApp(..#TESTAPP),"the test application is deleted")
}

/// SameSet ignores the order of the entries and nothing else.
Method TestSameSet()
{
    do $$$AssertTrue(##class(BasketRisk.Setup.Briefing).SameSet("a:b,c","c,a:b"),"order does not matter")
    do $$$AssertTrue('##class(BasketRisk.Setup.Briefing).SameSet("a,b","a,c"),"another entry")
    do $$$AssertTrue('##class(BasketRisk.Setup.Briefing).SameSet("a","a,b"),"a missing entry")
    do $$$AssertTrue('##class(BasketRisk.Setup.Briefing).SameSet("a,a","a,b"),"a repeated entry")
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

/// props of a role.
ClassMethod ReadRole(name As %String, Output props) As %Status
{
    kill props
    new $namespace
    set $namespace="%SYS"
    quit ##class(Security.Roles).Get(name,.props)
}

/// Creates the test role with the given resource.
ClassMethod CreateRole(name As %String, resource As %String) As %Status
{
    if name'=..#TESTROLE quit $$$ERROR($$$GeneralError,"only the test role may be created")
    new $namespace
    set $namespace="%SYS"
    quit ##class(Security.Roles).Create(name,"BasketRisk test role",resource,"")
}

/// Deletes the test role when it exists.
ClassMethod DeleteRole(name As %String) As %Status
{
    if name'=..#TESTROLE quit $$$ERROR($$$GeneralError,"only the test role may be deleted")
    new $namespace
    set $namespace="%SYS"
    if '##class(Security.Roles).Exists(name) quit $$$OK
    quit ##class(Security.Roles).Delete(name)
}

}
