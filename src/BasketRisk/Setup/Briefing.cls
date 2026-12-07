/// Setup of the Monday briefing: the minimal role, the front dispatch class, the web application and the
/// page file (D-47, D-28). Everything is created by code so that no Portal click is needed and the
/// bootstrap can call it. An existing role, package mapping or application that differs is reported by its
/// first differing field and never rewritten. No user is created and no existing role is changed (D-22).
///
/// The role BasketRiskBriefingRead holds one resource, %DB_SC:R, and is applied to the web application
/// unconditionally; it never grants a write. The application allows password authentication only, so an
/// anonymous request cannot reach a route: it gets 401 with an empty body and a Basic challenge, so a
/// browser asks for the user name and password.
///
/// The challenge needs a dispatch class that a request can load before it signs in. The role is not held
/// then and the SC database cannot be read, so the dispatch class BasketRiskFront.Briefing sits in its own
/// package, mapped from namespace SC to the IRISLOCALDATA database, whose public permission is read (see
/// 05-FIX-signin.md). The mapping must exist before that class is compiled.
Class BasketRisk.Setup.Briefing Extends %RegisteredObject
{

/// Path of the web application.
Parameter APPNAME = "/basketrisk";

/// The role of the web application (D-47).
Parameter ROLENAME = "BasketRiskBriefingRead";

/// The one resource of the role: read of the SC database.
Parameter RESOURCE = "%DB_SC:R";

/// The application roles: the unconditional briefing role first, then the conditional SCO read roles
/// that a Phase 6 read-only user can hold (as the Lot API and scbi do).
Parameter MATCHROLES = ":BasketRiskBriefingRead,SC_SC_API_RO:SC_SC_Dictionary_Select,SC_SC_API_Analytics:SC_SC_KPI_Select";

/// The dispatch class of the web application: it only calls BasketRisk.API.Briefing.
Parameter FRONTCLASS = "BasketRiskFront.Briefing";

/// The package of FRONTCLASS, mapped to FRONTDATABASE.
Parameter FRONTPACKAGE = "BasketRiskFront";

/// The database the front package is stored in: part of every IRIS instance, readable before a login.
Parameter FRONTDATABASE = "IRISLOCALDATA";

/// Name of the SCO KPI definition the on-time card reads.
Parameter KPINAME = "BasketRiskSupplierLate";

/// Creates the role when it does not exist. Idempotent. An existing role whose Resources or
/// GrantedRoles differ from the briefing role is an error naming the first difference: it is never
/// rewritten.
ClassMethod EnsureRole(name As %String = {..#ROLENAME}) As %Status
{
    set resource=..#RESOURCE
    set description="BasketRisk briefing: read the SC database (D-47)"
    new $namespace
    set sc=$$$OK
    try {
        set $namespace="%SYS"
        if '##class(Security.Roles).Exists(name) {
            set sc=##class(Security.Roles).Create(name,description,resource,"")
        } else {
            set sc=##class(Security.Roles).Get(name,.have)
            if $$$ISERR(sc) return sc
            if '..SameSet($get(have("Resources")),resource) {
                set sc=$$$ERROR($$$GeneralError,"role "_name_" exists with different Resources: "_$get(have("Resources"))_" instead of "_resource)
            } elseif $get(have("GrantedRoles"))'="" {
                set sc=$$$ERROR($$$GeneralError,"role "_name_" exists with different GrantedRoles: "_$get(have("GrantedRoles"))_" instead of none")
            }
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// Maps the front package of namespace SC to the IRISLOCALDATA database when it is not mapped.
/// Idempotent. A mapping to another database is an error: it is never rewritten. No grant is made: the
/// public read permission of that database is the one IRIS ships with.
ClassMethod EnsureFrontMapping() As %Status
{
    set package=..#FRONTPACKAGE,database=..#FRONTDATABASE
    new $namespace
    set sc=$$$OK
    try {
        set $namespace="%SYS"
        if '##class(Config.MapPackages).Exists("SC",package) {
            set props("Database")=database
            set sc=##class(Config.MapPackages).Create("SC",package,.props)
        } else {
            set sc=##class(Config.MapPackages).Get("SC",package,.have)
            if $$$ISERR(sc) return sc
            if $zconvert($get(have("Database")),"U")'=database {
                set sc=$$$ERROR($$$GeneralError,"package mapping "_package_" exists with a different Database: "_$get(have("Database"))_" instead of "_database)
            }
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The directory of the database that namespace SC stores the front package in.
ClassMethod FrontDirectory() As %String
{
    quit $piece(##class(%SYS.Namespace).GetPackageDest("SC",..#FRONTPACKAGE),"^",2)
}

/// The directory of the database FRONTDATABASE, or "".
ClassMethod FrontDatabaseDirectory() As %String
{
    set database=..#FRONTDATABASE
    new $namespace
    set $namespace="%SYS"
    set sc=##class(Config.Databases).Get(database,.props)
    quit $select($$$ISOK(sc):$get(props("Directory")),1:"")
}

/// Maps the front package and then loads and compiles the front class from source, in that order: a class
/// compiled before the mapping would be stored in the SC database, where no request can load it before its
/// login. Safe to rerun.
ClassMethod InstallFront(source As %String = "/tmp/basketrisk-front/Briefing.cls") As %Status
{
    if '##class(%File).Exists(source) quit $$$ERROR($$$GeneralError,"missing front class file "_source)
    set sc=..EnsureFrontMapping()
    if $$$ISERR(sc) quit sc
    set want=..FrontDatabaseDirectory(),have=..FrontDirectory()
    if (want="")||(have'=want) quit $$$ERROR($$$GeneralError,"package "_..#FRONTPACKAGE_" is stored in "_have_" instead of "_want)
    set sc=$system.OBJ.Load(source,"ck",.errors)
    if $$$ISERR(sc) quit sc
    if +$get(errors) quit $$$ERROR($$$GeneralError,"the front class did not compile")
    if '##class(%Dictionary.CompiledClass).%ExistsId(..#FRONTCLASS) quit $$$ERROR($$$GeneralError,"the front class "_..#FRONTCLASS_" is not compiled")
    quit $$$OK
}

/// Creates the web application when it does not exist. Idempotent. An existing application whose
/// NameSpace, DispatchClass, AutheEnabled, Enabled, ServeFiles or MatchRoles differs is an error naming
/// the first property that differs: it is never silently rewritten. MatchRoles is compared as a set of
/// comma entries.
ClassMethod EnsureWebApp(name As %String = {..#APPNAME}) As %Status
{
    // everything is gathered before the switch to %SYS, where the classes of this namespace are not
    set props("NameSpace")="SC"
    set props("DispatchClass")=..#FRONTCLASS
    set props("AutheEnabled")=32
    set props("Enabled")=1
    set props("ServeFiles")=0
    set props("MatchRoles")=..#MATCHROLES
    set compare=$listbuild("NameSpace","DispatchClass","AutheEnabled","Enabled","ServeFiles","MatchRoles")
    new $namespace
    set sc=$$$OK
    try {
        set $namespace="%SYS"
        if '##class(Security.Applications).Exists(name) {
            set props("Type")=2
            set props("CookiePath")=name_"/"
            set props("Description")="BasketRisk Monday briefing (read only)"
            set sc=##class(Security.Applications).Create(name,.props)
        } else {
            set sc=##class(Security.Applications).Get(name,.have)
            if $$$ISERR(sc) return sc
            for i=1:1:$listlength(compare) {
                set property=$list(compare,i)
                if property="MatchRoles" {
                    set same=..SameSet($get(have(property)),props(property))
                } else {
                    set same=($get(have(property))=props(property))
                }
                if 'same {
                    set sc=$$$ERROR($$$GeneralError,"web application "_name_" exists with a different "_property_": "_$get(have(property))_" instead of "_props(property))
                    quit
                }
            }
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// 1 when two comma separated lists hold the same entries, in any order.
ClassMethod SameSet(have As %String, want As %String) As %Boolean
{
    set have=$get(have),want=$get(want)
    if $length(have,",")'=$length(want,",") quit 0
    for i=1:1:$length(want,",") {
        set entry=$piece(want,",",i)
        set found=0
        for j=1:1:$length(have,",") {
            if $piece(have,",",j)=entry set found=1 quit
        }
        if 'found quit
    }
    quit +$get(found)
}

/// The one file the page route serves, under the durable data directory so that it survives the
/// recreation of the container. A constant: no request value reaches the path (T-05-07).
ClassMethod PageFile() As %String
{
    quit ##class(%File).NormalizeFilename($system.Util.DataDirectory()_"basketrisk-web/index.html")
}

/// Copies the page file from source into PageFile() and requires the copy to have the same size.
ClassMethod InstallPage(source As %String = "/tmp/basketrisk-web/index.html", Output bytes As %Integer) As %Status
{
    set bytes=0
    if '##class(%File).Exists(source) quit $$$ERROR($$$GeneralError,"missing page file "_source)
    set target=..PageFile()
    set directory=##class(%File).GetDirectory(target)
    if '##class(%File).DirectoryExists(directory) {
        if '##class(%File).CreateDirectoryChain(directory) quit $$$ERROR($$$GeneralError,"could not create the directory "_directory)
    }
    if '##class(%File).CopyFile(source,target,1,.return) quit $$$ERROR($$$GeneralError,"could not copy the page file to "_target_": "_$get(return))
    set size=##class(%File).GetFileSize(target)
    if size'=##class(%File).GetFileSize(source) quit $$$ERROR($$$GeneralError,"the copied page file has another size than "_source)
    set bytes=size
    quit $$$OK
}

/// The KPI definition of the on-time card (D-05, D-06, D-07, D-08). The thresholds are the author's
/// numbers and the base condition keeps the real clock out of the KPI: only delivered shipments are
/// counted, and a delivered shipment depends on stored dates only.
ClassMethod KpiDefinition() As %DynamicObject
{
    quit {
        "name": (..#KPINAME),
        "label": "Supplier Late Deliveries",
        "description": "Share of delivered supply shipments more than 8 hours after the committed arrival",
        "type": "DeepSee",
        "baseObject": "SupplyShipment",
        "status": "Active",
        "watchingThreshold": 35,
        "warningThreshold": 40,
        "issueKpi": false,
        "deepseeKpiSpec": {
            "namespace": "SC",
            "cube": "SupplyShipmentCube",
            "kpiMeasure": "%COUNT",
            "valueType": "percentage",
            "kpiConditions": ["[actualVsCommittedDelivery].[H1].[status].&[Late]"],
            "baseConditions": ["[actualTimeOfArrival].[H1].[value].&[Delivered]"],
            "kpiDimensions": [{"name": "supplier", "label": "Supplier", "cubeDimension": "[supplier].[H1].[name]"}]
        }
    }
}

/// The path of the first field in which two KPI definitions differ, or "". The order is name, label,
/// description, type, baseObject, status, watchingThreshold, warningThreshold, issueKpi, then the
/// members of deepseeKpiSpec. Numbers compare numerically, booleans as 0 or 1, arrays by their JSON text.
ClassMethod Differs(have As %DynamicObject, want As %DynamicObject) As %String
{
    set top=$listbuild("name","label","description","type","baseObject","status","watchingThreshold","warningThreshold","issueKpi")
    for i=1:1:$listlength(top) {
        set field=$list(top,i)
        if '..SameValue(have.%Get(field),want.%Get(field)) return field
    }
    set haveSpec=have.%Get("deepseeKpiSpec"),wantSpec=want.%Get("deepseeKpiSpec")
    if '$isobject(haveSpec) quit "deepseeKpiSpec"
    set inner=$listbuild("namespace","cube","kpiMeasure","valueType","kpiConditions","baseConditions","kpiDimensions")
    for i=1:1:$listlength(inner) {
        set field=$list(inner,i)
        if '..SameValue(haveSpec.%Get(field),wantSpec.%Get(field)) return "deepseeKpiSpec."_field
    }
    quit ""
}

/// 1 when two JSON values are the same: numbers numerically, other scalars as text, arrays and
/// objects by their JSON text.
ClassMethod SameValue(a, b) As %Boolean [ Private ]
{
    if $isobject(a)||$isobject(b) {
        if '$isobject(a)||'$isobject(b) quit 0
        quit a.%ToJSON()=b.%ToJSON()
    }
    if $isvalidnum(a),$isvalidnum(b) quit +a=+b
    quit a=b
}

/// Reads the stored KPI definition by name into def (a %DynamicObject), or "" when it does not exist.
/// The engine reads and writes %request and %response, so it gets its own.
ClassMethod ReadKpi(name As %String = {..#KPINAME}, Output def As %DynamicObject) As %Status
{
    set def=""
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set sc=$$$OK
    try {
        set stored=##class(SC.Core.API.KPI.KpiApiImpl).GetKpiDefinitionByName(name)
        if $isobject(stored) {
            set sc=stored.%JSONExportToString(.json)
            if $$$ISOK(sc) set def={}.%FromJSON(json)
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// Creates the KPI definition when it does not exist. Idempotent. A stored definition that differs is
/// an error naming the first differing field: it is never updated or deleted (T-05-09). After a create
/// the stored definition is read back and must equal KpiDefinition().
ClassMethod EnsureKpi(name As %String = {..#KPINAME}) As %Status
{
    set want=..KpiDefinition()
    set sc=..ReadKpi(name,.have)
    if $$$ISERR(sc) quit sc
    if '$isobject(have) {
        set sc=..CreateKpi(want)
        if $$$ISERR(sc) quit sc
        set sc=..ReadKpi(name,.have)
        if $$$ISERR(sc) quit sc
        if '$isobject(have) quit $$$ERROR($$$GeneralError,"KPI "_name_" is not stored after the create")
    }
    set differs=..Differs(have,want)
    if differs'="" quit $$$ERROR($$$GeneralError,"KPI "_name_" exists with a different "_differs_": "_..Show(have,differs)_" instead of "_..Show(want,differs))
    quit $$$OK
}

/// The one SCO call that creates a KPI definition. An object answer is an error text.
ClassMethod CreateKpi(definition As %DynamicObject) As %Status [ Private ]
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set sc=$$$OK
    try {
        set result=##class(SC.Core.API.KPI.KpiApiImpl).CreateKpiDefinition(definition)
        set code=+%response.Status
        if code>=400 {
            set text=$select($isobject(result):result.%ToJSON(),1:$get(result))
            set sc=$$$ERROR($$$GeneralError,"CreateKpiDefinition answered "_code_": "_text)
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The value of one path of a definition, as text, for an error message.
ClassMethod Show(def As %DynamicObject, path As %String) As %String [ Private ]
{
    set value=def
    for i=1:1:$length(path,".") {
        if '$isobject(value) quit
        set value=value.%Get($piece(path,".",i))
    }
    quit $select($isobject(value):value.%ToJSON(),1:value)
}

/// Builds the SupplyShipment cube synchronously. The minute synch task may hold the cube: a failed
/// build is an error and is not retried. Prints nothing; the fact count is returned in facts.
ClassMethod BuildCube(Output facts As %Integer) As %Status
{
    set facts=0
    set sc=##class(%DeepSee.Utils).%BuildCube("SupplyShipmentCube",0,0)
    if $$$ISERR(sc) quit sc
    set facts=##class(%DeepSee.Utils).%GetCubeFactCount("SupplyShipmentCube")
    quit $$$OK
}

/// Role, front class, web application, page file, KPI definition and cube build, each with one marker line:
/// "@@BRIEFING-ROLE-OK", "@@BRIEFING-FRONT-OK <class>", "@@BRIEFING-WEBAPP-OK <name>", "@@BRIEFING-PAGE-OK <bytes>",
/// "@@BRIEFING-KPI-OK <name>", "@@BRIEFING-CUBE-OK facts=<n>" or the matching "-ERROR <text>" line.
/// Stops at the first error.
ClassMethod Install() As %Status
{
    set sc=..EnsureRole()
    if $$$ISERR(sc) quit ..Fail("ROLE",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-ROLE-OK")
    set sc=..InstallFront()
    if $$$ISERR(sc) quit ..Fail("FRONT",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-FRONT-OK "_..#FRONTCLASS)
    set sc=..EnsureWebApp()
    if $$$ISERR(sc) quit ..Fail("WEBAPP",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-WEBAPP-OK "_..#APPNAME)
    set sc=..InstallPage(,.bytes)
    if $$$ISERR(sc) quit ..Fail("PAGE",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-PAGE-OK "_bytes)
    set sc=..EnsureKpi()
    if $$$ISERR(sc) quit ..Fail("KPI",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-KPI-OK "_..#KPINAME)
    set sc=..BuildCube(.facts)
    if $$$ISERR(sc) quit ..Fail("CUBE",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-CUBE-OK facts="_facts)
    quit $$$OK
}

/// Prints the -ERROR marker line of one step and returns its status.
ClassMethod Fail(step As %String, sc As %Status) As %Status [ Private ]
{
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-"_step_"-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
    quit sc
}

}
