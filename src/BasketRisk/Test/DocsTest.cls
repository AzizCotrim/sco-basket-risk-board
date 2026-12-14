/// Tests of the interactive documentation component (BasketRisk.Docs.REST and BasketRisk.Docs.Builder) and of
/// where its classes are stored. It covers the fixed table of documentation names (D-01), the skeleton the
/// builder makes from the routes of a class that has no hand-written specification (D-19), the overlay of a
/// hand-written specification, the pruning of schemas no path uses (D-02, D-04), the specification the front
/// class has installed, and the storage of the docs and front packages (D-16). The HTTP behavior (page,
/// assets, login, status codes) is checked from the outside by scripts/check_docs.sh.
///
/// The classes under test are called by class name only: nothing here subclasses a docs class, so a fresh
/// compile of src/BasketRisk/ never depends on the front package. BasketRiskFront.Briefing is read-only
/// input (its routes), and nothing here changes an application or a mapping.
Class BasketRisk.Test.DocsTest Extends %UnitTest.TestCase
{

/// The classes of the docs package.
Parameter DOCSPACKAGE = "BasketRisk.Docs.";

/// The documentation names for a path and method come from a fixed table; everything else is "-" or "?".
Method TestDocsName()
{
    do $$$AssertEquals(##class(BasketRisk.Docs.REST).#DOCSPATH,"/docs","the default DOCSPATH")
    do ..AssertName("/docs","GET","index")
    do ..AssertName("/docs/","GET","index/")
    do ..AssertName("/docs/init.js","GET","init.js")
    do ..AssertName("/docs/openapi.json","GET","openapi.json")
    do ..AssertName("/docs/swagger-ui-bundle.js","GET","swagger-ui-bundle.js")
    do ..AssertName("/docs/swagger-ui.css","GET","swagger-ui.css")
    do ..AssertName("/docs/../x","GET","?")
    do ..AssertName("/docs/x","GET","?")
    do ..AssertName("/docs/Init.js","GET","?")
    do ..AssertName("/docs/openapi.json/x","GET","?")
    do ..AssertName("/docs","POST","-")
    do ..AssertName("/docs/init.js","POST","-")
    do ..AssertName("/lots/next","GET","-")
    do ..AssertName("/docsx","GET","-")
    do ..AssertName("","GET","-")
}

/// A class with no hand-written specification gets its GET routes as paths and nothing else: no query
/// parameters, no response schemas, no components (the limits of D-19).
Method TestSkeleton()
{
    set sc=##class(BasketRisk.Docs.Builder).Build("BasketRiskFront.Briefing","/basketrisk","",.spec)
    do $$$AssertStatusOK(sc,"Build reads the routes of the briefing front class")
    return:$$$ISERR(sc)
    do $$$AssertEquals(spec.openapi,"3.0.3","the OpenAPI version")
    do $$$AssertEquals(..Keys(spec.paths),"/data,/history,/index.html","one path per route")
    do $$$AssertEquals(spec.servers.%Size(),1,"one server")
    do $$$AssertEquals(spec.servers.%Get(0).url,"/basketrisk","the server is the application path")
    do $$$AssertEquals(spec.%IsDefined("components"),0,"no components without a hand-written specification")
    do $$$AssertEquals(spec.info.title,"BasketRiskFront.Briefing","the title falls back to the class name")
    set paths=spec.paths.%GetIterator()
    while paths.%GetNext(.path,.item) {
        do $$$AssertEquals(..Keys(item),"get","only get on "_path)
        set operation=item.get
        do $$$AssertEquals(operation.%IsDefined("parameters"),0,"no query parameters on "_path)
        do $$$AssertEquals(..Keys(operation.responses),"200","only the plain 200 on "_path)
        do $$$AssertEquals(operation.responses."200".%IsDefined("content"),0,"no response schema on "_path)
    }
}

/// The hand-written specification of the Lot API laid over its two routes: exactly the two paths, the
/// query parameter, the responses of the hand specification and no "servers" key in any operation.
Method TestOverlay()
{
    set hand=..HandSpec()
    do $$$AssertTrue($isobject(hand),"the installed hand-written specification reads")
    return:'$isobject(hand)
    set sc=##class(BasketRisk.Docs.Builder).Build("BasketRiskFront.Lots","/x",hand,.spec)
    do $$$AssertStatusOK(sc,"Build of the Lot API front class")
    return:$$$ISERR(sc)
    do $$$AssertEquals(spec.openapi,"3.0.3","the OpenAPI version")
    do $$$AssertEquals(spec.info.title,"BasketRisk Lot API","the info comes from the hand-written specification")
    do $$$AssertEquals(spec.servers.%Size(),1,"one server")
    do $$$AssertEquals(spec.servers.%Get(0).url,"/x","the server is the one asked for, not the hand-written one")
    do $$$AssertEquals(..Keys(spec.paths),"/baskets/{id}/packable,/lots/next","exactly the two Lot paths")
    set next=spec.paths.%Get("/lots/next")
    do $$$AssertEquals(..Keys(next),"get","/lots/next has only get")
    do $$$AssertEquals(next.get.parameters.%Get(0).name,"item","the item query parameter")
    do $$$AssertEquals(next.get.parameters.%Get(0).in,"query","item is a query parameter")
    do $$$AssertEquals(..Keys(next.get.responses),"200,400,401,404,500,503","the responses of /lots/next")
    set packable=spec.paths.%Get("/baskets/{id}/packable")
    do $$$AssertEquals(..Keys(packable),"get","packable has only get")
    do $$$AssertEquals(packable.get.parameters.%Get(0).name,"id","the id path parameter")
    set servers=0
    set paths=spec.paths.%GetIterator()
    while paths.%GetNext(.path,.item) {
        set methods=item.%GetIterator()
        while methods.%GetNext(.method,.operation) {
            if operation.%IsDefined("servers") set servers=servers+1
        }
    }
    do $$$AssertEquals(servers,0,"no operation carries a servers key")
}

/// Schemas no path uses are dropped, transitively. The Lot spec keeps the 11 schemas its two paths reach
/// and loses BriefingData and BlockState; a small spec in memory shows the transitive rule, a reference
/// inside an array, a cycle, an unused chain and a component that is not a schema.
Method TestPrune()
{
    set hand=..HandSpec()
    do $$$AssertTrue($isobject(hand),"the installed hand-written specification reads")
    return:'$isobject(hand)
    set sc=##class(BasketRisk.Docs.Builder).Build("BasketRiskFront.Lots","/x",hand,.spec)
    do $$$AssertStatusOK(sc,"Build of the Lot API front class")
    return:$$$ISERR(sc)
    do $$$AssertEquals(..Keys(spec.components.schemas),"Component,Error,ExcludedLot,HeldLot,HumidityBoard,Lot,NextResponse,PackableResponse,SkippedLot,UsedLot,ZoneIssue","the 11 schemas the Lot paths reach")
    do $$$AssertEquals(spec.components.schemas.%IsDefined("BriefingData"),0,"BriefingData is gone")
    do $$$AssertEquals(spec.components.schemas.%IsDefined("BlockState"),0,"BlockState is gone")
    do $$$AssertEquals(spec.components.%IsDefined("securitySchemes"),1,"the security schemes stay")

    // A -> B (property), B -> D (inside an array), D -> A (a cycle); C -> E is an unused chain
    set small={"paths":{"/lots/next":{"get":{"responses":{"200":{"description":"ok","content":{"application/json":{"schema":{"$ref":"#/components/schemas/A"}}}}}}}},"components":{"schemas":{"A":{"type":"object","properties":{"b":{"$ref":"#/components/schemas/B"}}},"B":{"allOf":[{"$ref":"#/components/schemas/D"}]},"C":{"type":"object","properties":{"e":{"$ref":"#/components/schemas/E"}}},"D":{"type":"object","properties":{"a":{"$ref":"#/components/schemas/A"}}},"E":{"type":"string"}},"securitySchemes":{"basicAuth":{"type":"http","scheme":"basic"}}}}
    set sc=##class(BasketRisk.Docs.Builder).Build("BasketRiskFront.Lots","/x",small,.built)
    do $$$AssertStatusOK(sc,"Build with a small specification")
    return:$$$ISERR(sc)
    do $$$AssertEquals(..Keys(built.components.schemas),"A,B,D","A and what it reaches stay, the unused chain C and E goes")
    do $$$AssertEquals(..Keys(built.components),"schemas,securitySchemes","other component kinds are kept")

    // a hand-written specification with components but no schemas does not fail
    set bare={"components":{"securitySchemes":{"basicAuth":{"type":"http","scheme":"basic"}}}}
    set sc=##class(BasketRisk.Docs.Builder).Build("BasketRiskFront.Lots","/x",bare,.built)
    do $$$AssertStatusOK(sc,"Build with components that have no schemas")
    return:$$$ISERR(sc)
    do $$$AssertEquals(..Keys(built.components),"securitySchemes","the security schemes are all that is left")
}

/// The front class has the specification file installed and it is a parseable OpenAPI document.
Method TestInstalledSpec()
{
    set file=$classmethod("BasketRiskFront.Lots","DocsSpecFile")
    do $$$AssertTrue(file'="","the front class names a specification file")
    do $$$AssertTrue(##class(%File).Exists(file),"the specification file is installed (run scripts/setup_lots.sh)")
    return:'##class(%File).Exists(file)
    set hand=..HandSpec()
    do $$$AssertTrue($isobject(hand),"the file parses as JSON")
    return:'$isobject(hand)
    do $$$AssertEquals(hand.info.version,"1","info.version")
}

/// The docs package is stored where DOCSDATABASE says (the SC database when it is empty), has no
/// property, and the front package of the Lot API is stored in the IRISLOCALDATA database (D-16).
Method TestStorage()
{
    set database=##class(BasketRisk.Setup.WebApp).#DOCSDATABASE
    if database="" {
        set want=$piece(##class(%SYS.Namespace).GetPackageDest("SC","BasketRisk.Setup.WebApp"),"^",2)
    } else {
        set want=..DatabaseDirectory(database)
    }
    do $$$AssertTrue(want'="","the expected database directory is known")
    set have=$piece(##class(%SYS.Namespace).GetPackageDest("SC","BasketRisk.Docs.REST"),"^",2)
    do $$$AssertEquals(have,want,"BasketRisk.Docs.REST is stored in the expected database")
    set have=$piece(##class(%SYS.Namespace).GetPackageDest("SC","BasketRisk.Docs.Builder"),"^",2)
    do $$$AssertEquals(have,want,"BasketRisk.Docs.Builder is stored in the expected database")

    set classes=0,withProperty=0
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT Name FROM %Dictionary.ClassDefinition WHERE Name %STARTSWITH ?")
    do $$$AssertStatusOK(sc,"the class list query prepares")
    return:$$$ISERR(sc)
    set result=statement.%Execute(..#DOCSPACKAGE)
    while result.%Next() {
        set classes=classes+1
        set definition=##class(%Dictionary.ClassDefinition).%OpenId(result.%Get("Name"))
        if $isobject(definition),definition.Properties.Count()>0 set withProperty=withProperty+1
    }
    do $$$AssertEquals(classes,2,"the docs package has two classes, REST and Builder")
    do $$$AssertEquals(withProperty,0,"no class of the docs package has a property")

    set front=$piece(##class(%SYS.Namespace).GetPackageDest("SC","BasketRiskFront.Lots"),"^",2)
    do $$$AssertEquals(front,##class(BasketRisk.Setup.Briefing).FrontDatabaseDirectory(),"BasketRiskFront.Lots is stored in the IRISLOCALDATA database")
}

/// One DocsName case.
Method AssertName(url As %String, method As %String, expected As %String)
{
    do $$$AssertEquals(##class(BasketRisk.Docs.REST).DocsName(url,method),expected,method_" '"_url_"' is '"_expected_"'")
}

/// The keys of a dynamic object, sorted and comma separated.
ClassMethod Keys(object As %DynamicObject) As %String
{
    kill keys
    set iterator=object.%GetIterator()
    while iterator.%GetNext(.key) {
        set keys(key)=""
    }
    set list="",key=""
    for {
        set key=$order(keys(key))
        quit:key=""
        set list=list_$select(list="":"",1:",")_key
    }
    quit list
}

/// The installed hand-written specification of the Lot API, parsed, or "" when it cannot be read.
ClassMethod HandSpec() As %DynamicObject
{
    set file=$classmethod("BasketRiskFront.Lots","DocsSpecFile")
    if (file="")||'##class(%File).Exists(file) quit ""
    quit ##class(%DynamicAbstractObject).%FromJSONFile(file)
}

/// The directory of a database of the instance, or "".
ClassMethod DatabaseDirectory(database As %String) As %String
{
    new $namespace
    set $namespace="%SYS"
    set sc=##class(Config.Databases).Get(database,.props)
    quit $select($$$ISOK(sc):$get(props("Directory")),1:"")
}

}
