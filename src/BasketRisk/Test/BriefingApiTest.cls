/// The briefing application and its setup (D-28, D-47): GET-only routes, the idempotent role and web
/// application, the front package and the comparison of the KPI definition. The live HTTP path (the Basic
/// challenge, the page bytes, the data body) is checked by scripts/check_briefing.sh, not here. The front
/// class must be installed (scripts/setup_briefing.sh). The only role and web application a test changes
/// or deletes are the test ones.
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

/// Every route of the compiled UrlMap is a GET, there are exactly three, nothing is forwarded and no
/// route names a method of another class (D-28): before the login %CSP.REST calls the class of the
/// matched route, which must be readable then.
Method TestUrlMapGetOnly()
{
    set xdata=##class(%Dictionary.CompiledXData).%OpenId("BasketRiskFront.Briefing||UrlMap")
    do $$$AssertTrue($isobject(xdata),"the compiled class has a UrlMap")
    return:'$isobject(xdata)
    do xdata.Data.Rewind()
    set sc=##class(%XML.TextReader).ParseStream(xdata.Data,.reader)
    do $$$AssertStatusOK(sc,"the UrlMap parses")
    return:$$$ISERR(sc)
    set routes=0,gets=0,forwards=0,elsewhere=0
    while reader.Read() {
        continue:reader.NodeType'="element"
        if reader.LocalName="Map" set forwards=forwards+1
        continue:reader.LocalName'="Route"
        set routes=routes+1
        if reader.MoveToAttributeName("Method"),reader.Value="GET" set gets=gets+1
        if reader.MoveToAttributeName("Call"),reader.Value[":" set elsewhere=elsewhere+1
    }
    do $$$AssertEquals(routes,3,"the page, the data and the history route")
    do $$$AssertEquals(gets,routes,"every route is a GET")
    do $$$AssertEquals(forwards,0,"no route is forwarded")
    do $$$AssertEquals(elsewhere,0,"every route calls the front class itself")
}

/// The front package is mapped once to IRISLOCALDATA, and the front class holds nothing but the three
/// route methods: it is readable before a login, so it has no data and no business rule.
Method TestFrontPackage()
{
    set cls="BasketRisk.Setup.Briefing"
    do $$$AssertStatusOK($classmethod(cls,"EnsureFrontMapping"),"first EnsureFrontMapping")
    do $$$AssertStatusOK($classmethod(cls,"EnsureFrontMapping"),"second EnsureFrontMapping")
    set directory=$classmethod(cls,"FrontDatabaseDirectory")
    do $$$AssertTrue(directory'="","the IRISLOCALDATA database is there")
    do $$$AssertEquals($classmethod(cls,"FrontDirectory"),directory,"the front package is stored in IRISLOCALDATA")

    set definition=##class(%Dictionary.ClassDefinition).%OpenId("BasketRiskFront.Briefing")
    do $$$AssertTrue($isobject(definition),"the front class is installed")
    return:'$isobject(definition)
    set methods=""
    for i=1:1:definition.Methods.Count() set methods=methods_$listbuild(definition.Methods.GetAt(i).Name)
    do $$$AssertEquals($listtostring(methods),"Data,History,Index","only the three route methods")
    do $$$AssertEquals(definition.Properties.Count(),0,"no property")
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
    do $$$AssertEquals($get(app("DispatchClass")),"BasketRiskFront.Briefing","dispatch class")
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

/// KpiDefinition() holds exactly the values of the plan, field by field. The thresholds are the
/// author's numbers (D-07) and issueKpi is false (D-08).
Method TestKpiDefinitionValues()
{
    set d=##class(BasketRisk.Setup.Briefing).KpiDefinition()
    do $$$AssertEquals(d.name,"BasketRiskSupplierLate","name")
    do $$$AssertEquals(d.name,##class(BasketRisk.Setup.Briefing).#KPINAME,"name is the KPINAME parameter")
    do $$$AssertEquals(d.label,"Supplier Late Deliveries","label")
    do $$$AssertEquals(d.description,"Share of delivered supply shipments more than 8 hours after the committed arrival","description")
    do $$$AssertEquals(d.type,"DeepSee","type")
    do $$$AssertEquals(d.baseObject,"SupplyShipment","baseObject")
    do $$$AssertEquals(d.status,"Active","status")
    do $$$AssertEquals(d.watchingThreshold,35,"watching threshold")
    do $$$AssertEquals(d.warningThreshold,40,"warning threshold")
    do $$$AssertEquals(d.issueKpi,0,"issueKpi is false")
    set s=d.deepseeKpiSpec
    do $$$AssertEquals(s.namespace,"SC","namespace")
    do $$$AssertEquals(s.cube,"SupplyShipmentCube","cube")
    do $$$AssertEquals(s.kpiMeasure,"%COUNT","measure")
    do $$$AssertEquals(s.valueType,"percentage","value type")
    do $$$AssertEquals(s.kpiConditions.%ToJSON(),"[""[actualVsCommittedDelivery].[H1].[status].&[Late]""]","the late condition")
    do $$$AssertEquals(s.baseConditions.%ToJSON(),"[""[actualTimeOfArrival].[H1].[value].&[Delivered]""]","the delivered base")
    do $$$AssertEquals(s.kpiDimensions.%ToJSON(),"[{""name"":""supplier"",""label"":""Supplier"",""cubeDimension"":""[supplier].[H1].[name]""}]","the supplier dimension")
}

/// Differs names the path of the first differing field and nothing when the objects are equal.
Method TestKpiDiffers()
{
    set cls="BasketRisk.Setup.Briefing"
    set want=$classmethod(cls,"KpiDefinition")
    do $$$AssertEquals($classmethod(cls,"Differs",$classmethod(cls,"KpiDefinition"),want),"","equal objects")

    set have=$classmethod(cls,"KpiDefinition")
    set have.warningThreshold=41
    do $$$AssertEquals($classmethod(cls,"Differs",have,want),"warningThreshold","threshold")

    set have=$classmethod(cls,"KpiDefinition")
    set have.deepseeKpiSpec.kpiConditions={}.%FromJSON("[""[actualVsCommittedDelivery].[H1].[status].&[OnTime]""]")
    do $$$AssertEquals($classmethod(cls,"Differs",have,want),"deepseeKpiSpec.kpiConditions","member key")

    set have=$classmethod(cls,"KpiDefinition")
    set have.label="Other",have.watchingThreshold=30,have.warningThreshold=45
    do $$$AssertEquals($classmethod(cls,"Differs",have,want),"label","label comes before the thresholds")

    // a number stored as text and a boolean stored as 0 or false are the same value
    set have=$classmethod(cls,"KpiDefinition")
    set have.watchingThreshold="35",have.issueKpi=0
    do $$$AssertEquals($classmethod(cls,"Differs",have,want),"","35 and "_"""35"", false and 0")
    set have.issueKpi=1
    do $$$AssertEquals($classmethod(cls,"Differs",have,want),"issueKpi","issueKpi true")
}

/// EnsureKpi twice is OK and the stored definition equals KpiDefinition(). The KPI is created by this
/// setup only when absent; nothing is updated or deleted.
Method TestKpiEnsureIdempotent()
{
    set cls="BasketRisk.Setup.Briefing"
    do $$$AssertStatusOK($classmethod(cls,"EnsureKpi"),"first EnsureKpi")
    do $$$AssertStatusOK($classmethod(cls,"EnsureKpi"),"second EnsureKpi")
    set sc=$classmethod(cls,"ReadKpi",$parameter(cls,"KPINAME"),.have)
    do $$$AssertStatusOK(sc,"the stored KPI is readable")
    return:$$$ISERR(sc)
    do $$$AssertEquals($classmethod(cls,"Differs",have,$classmethod(cls,"KpiDefinition")),"","the stored definition equals the wanted one")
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
