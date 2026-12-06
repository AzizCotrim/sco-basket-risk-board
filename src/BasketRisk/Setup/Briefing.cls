/// Setup of the Monday briefing: the minimal role, the web application and the page file (D-47, D-28).
/// Everything is created by code so that no Portal click is needed and the bootstrap can call it. An
/// existing role or application that differs is reported by its first differing field and never
/// rewritten. No user is created and no existing role is changed (D-22).
///
/// The role BasketRiskBriefingRead holds one resource, %DB_SC:R, and is applied to the web application
/// unconditionally: it lets the anonymous request enter namespace SC far enough for the browser to be
/// challenged with Basic authentication, and it never grants a write. The application allows password
/// authentication only, so an anonymous request still cannot reach a route.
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

/// Creates the web application when it does not exist. Idempotent. An existing application whose
/// NameSpace, DispatchClass, AutheEnabled, Enabled, ServeFiles or MatchRoles differs is an error naming
/// the first property that differs: it is never silently rewritten. MatchRoles is compared as a set of
/// comma entries.
ClassMethod EnsureWebApp(name As %String = {..#APPNAME}) As %Status
{
    // everything is gathered before the switch to %SYS, where the classes of this namespace are not
    set props("NameSpace")="SC"
    set props("DispatchClass")="BasketRisk.API.Briefing"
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

/// Role, web application and page file, each with one marker line: "@@BRIEFING-ROLE-OK",
/// "@@BRIEFING-WEBAPP-OK <name>", "@@BRIEFING-PAGE-OK <bytes>" or the matching "-ERROR <text>" line.
/// Stops at the first error.
ClassMethod Install() As %Status
{
    set sc=..EnsureRole()
    if $$$ISERR(sc) quit ..Fail("ROLE",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-ROLE-OK")
    set sc=..EnsureWebApp()
    if $$$ISERR(sc) quit ..Fail("WEBAPP",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-WEBAPP-OK "_..#APPNAME)
    set sc=..InstallPage(,.bytes)
    if $$$ISERR(sc) quit ..Fail("PAGE",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-PAGE-OK "_bytes)
    quit $$$OK
}

/// Prints the -ERROR marker line of one step and returns its status.
ClassMethod Fail(step As %String, sc As %Status) As %Status [ Private ]
{
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-"_step_"-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
    quit sc
}

}
