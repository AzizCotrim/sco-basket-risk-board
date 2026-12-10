/// The web application of the Lot API, created by code so that no Portal click is needed and the
/// bootstrap can call it (D-20, D-23). Password authentication only, no anonymous access (D-21). The
/// only role it adds is conditional, the one the SCO read APIs use: a user who has SC_SC_API_RO also
/// gets SC_SC_Dictionary_Select while using it. No user, role or grant is created (D-22).
///
/// The dispatch class is BasketRiskFront.Lots, the front class that gives a browser its password dialog and
/// the interactive documentation under /docs. It is compiled by the Lot API setup (InstallDocs), not by
/// compile.sh, and must exist before Install runs. An application created with the former dispatch class
/// BasketRisk.API.Lots is upgraded by Ensure under the one exception of D-15, announced by a marker line.
Class BasketRisk.Setup.WebApp Extends %RegisteredObject
{

/// Path of the web application.
Parameter NAME = "/api/SC/basketrisk/v1";

/// The dispatch class of the Lot API before Phase 7: the only stored value Ensure upgrades (D-15).
Parameter OLDDISPATCHCLASS = "BasketRisk.API.Lots";

/// The package of the documentation component (BasketRisk.Docs.REST and BasketRisk.Docs.Builder).
Parameter DOCSPACKAGE = "BasketRisk.Docs";

/// The database DOCSPACKAGE is mapped to, or "" when it stays in the SC database (the spike decided SC,
/// DOCS-STORAGE of 07-NOTES.md: the docs classes are not needed to build the 401 challenge).
Parameter DOCSDATABASE = "";

/// Creates the web application when it does not exist. Idempotent. An existing application whose
/// NameSpace, DispatchClass, AutheEnabled, Enabled or MatchRoles differs is an error naming the first
/// property that differs: it is never silently rewritten.
///
/// The one exception (D-15): when only DispatchClass differs and the stored value is exactly
/// OLDDISPATCHCLASS, DispatchClass alone is rewritten to the current value and upgraded is 1. Any other
/// difference next to it, or any other stored DispatchClass, is the error above and nothing is rewritten.
ClassMethod Ensure(name As %String = {..#NAME}, Output upgraded As %Boolean) As %Status
{
    set upgraded=0
    // everything is gathered before the switch to %SYS, where the classes of this namespace are not
    set props("NameSpace")="SC"
    set props("DispatchClass")="BasketRiskFront.Lots"
    set props("AutheEnabled")=32
    set props("Enabled")=1
    set props("MatchRoles")="SC_SC_API_RO:SC_SC_Dictionary_Select"
    set compare=$listbuild("NameSpace","DispatchClass","AutheEnabled","Enabled","MatchRoles")
    set old=..#OLDDISPATCHCLASS
    new $namespace
    set sc=$$$OK
    try {
        set $namespace="%SYS"
        if '##class(Security.Applications).Exists(name) {
            set props("Type")=2
            set props("CookiePath")=name_"/"
            set props("Description")="BasketRisk Lot API (read only)"
            set sc=##class(Security.Applications).Create(name,.props)
        } else {
            set sc=##class(Security.Applications).Get(name,.have)
            if $$$ISERR(sc) return sc
            // the first difference that is not DispatchClass, and whether DispatchClass differs
            set other="",dispatchDiffers=0
            for i=1:1:$listlength(compare) {
                set property=$list(compare,i)
                if $get(have(property))=props(property) continue
                if property="DispatchClass" {
                    set dispatchDiffers=1
                } elseif other="" {
                    set other=property
                }
            }
            if other'="" {
                set sc=$$$ERROR($$$GeneralError,"web application "_name_" exists with a different "_other_": "_$get(have(other))_" instead of "_props(other))
            } elseif dispatchDiffers {
                if $get(have("DispatchClass"))=old {
                    set change("DispatchClass")=props("DispatchClass")
                    set sc=##class(Security.Applications).Modify(name,.change)
                    if $$$ISOK(sc) set upgraded=1
                } else {
                    set sc=$$$ERROR($$$GeneralError,"web application "_name_" exists with a different DispatchClass: "_$get(have("DispatchClass"))_" instead of "_props("DispatchClass"))
                }
            }
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// Ensure for the Lot API, with marker lines: "@@WEBAPP-UPGRADED <name> DispatchClass BasketRisk.API.Lots to
/// BasketRiskFront.Lots" when the D-15 upgrade ran, then "@@WEBAPP-OK <name>", or "@@WEBAPP-ERROR <text>".
/// upgraded tells the caller whether the application was rewritten.
ClassMethod Install(Output upgraded As %Boolean) As %Status
{
    set sc=..Ensure(,.upgraded)
    if $$$ISOK(sc) {
        if upgraded do ##class(BasketRisk.Setup.Production).Out("@@WEBAPP-UPGRADED "_..#NAME_" DispatchClass "_..#OLDDISPATCHCLASS_" to BasketRiskFront.Lots")
        do ##class(BasketRisk.Setup.Production).Out("@@WEBAPP-OK "_..#NAME)
    } else {
        do ##class(BasketRisk.Setup.Production).Out("@@WEBAPP-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
    }
    quit sc
}

/// Maps DOCSPACKAGE of namespace SC to DOCSDATABASE when it is not mapped. Does nothing when DOCSDATABASE is
/// empty. Idempotent. A mapping to another database is an error: it is never rewritten.
ClassMethod EnsureDocsMapping() As %Status
{
    set package=..#DOCSPACKAGE,database=..#DOCSDATABASE
    if database="" quit $$$OK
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
            if $zconvert($get(have("Database")),"U")'=$zconvert(database,"U") {
                set sc=$$$ERROR($$$GeneralError,"package mapping "_package_" exists with a different Database: "_$get(have("Database"))_" instead of "_database)
            }
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The directory of the database DOCSDATABASE, or "".
ClassMethod DocsDatabaseDirectory() As %String [ Private ]
{
    set database=..#DOCSDATABASE
    if database="" quit ""
    new $namespace
    set $namespace="%SYS"
    set sc=##class(Config.Databases).Get(database,.props)
    quit $select($$$ISOK(sc):$get(props("Directory")),1:"")
}

/// Checks that the documentation classes are compiled and stored where DOCSDATABASE says: with DOCSDATABASE
/// set, the package is mapped, loaded from root_"docs-src/" and compiled into that database; with it empty,
/// the classes were compiled by compile.sh and the package must not be mapped elsewhere than the classes of
/// the other BasketRisk packages.
ClassMethod EnsureDocsClasses(root As %String) As %Status [ Private ]
{
    set rest="BasketRisk.Docs.REST",builder="BasketRisk.Docs.Builder"
    if ..#DOCSDATABASE'="" {
        set sc=..EnsureDocsMapping()
        if $$$ISERR(sc) quit sc
        set want=..DocsDatabaseDirectory(),have=$piece(##class(%SYS.Namespace).GetPackageDest("SC",rest),"^",2)
        if (want="")||(have'=want) quit $$$ERROR($$$GeneralError,"package "_..#DOCSPACKAGE_" is stored in "_have_" instead of "_want)
        set sc=$system.OBJ.LoadDir(root_"docs-src/","ck",.errors,1)
        if $$$ISERR(sc) quit sc
        if +$get(errors) quit $$$ERROR($$$GeneralError,"the documentation classes did not compile")
    } else {
        set want=$piece(##class(%SYS.Namespace).GetPackageDest("SC","BasketRisk.Setup.WebApp"),"^",2)
        set have=$piece(##class(%SYS.Namespace).GetPackageDest("SC",rest),"^",2)
        if have'=want quit $$$ERROR($$$GeneralError,"package "_..#DOCSPACKAGE_" is stored in "_have_" instead of "_want_", where compile.sh puts it")
    }
    if '##class(%Dictionary.CompiledClass).%ExistsId(rest) quit $$$ERROR($$$GeneralError,"the class "_rest_" is not compiled (run scripts/compile.sh first)")
    if '##class(%Dictionary.CompiledClass).%ExistsId(builder) quit $$$ERROR($$$GeneralError,"the class "_builder_" is not compiled (run scripts/compile.sh first)")
    quit $$$OK
}

/// Maps the front package, then loads and compiles BasketRiskFront.Lots into it, in that order (the same
/// rule as BasketRisk.Setup.Briefing.InstallFront). The documentation classes must be compiled first: the
/// front class extends them.
ClassMethod EnsureFrontLots(root As %String) As %Status [ Private ]
{
    set source=root_"front/Lots.cls"
    if '##class(%File).Exists(source) quit $$$ERROR($$$GeneralError,"missing front class file "_source)
    set sc=##class(BasketRisk.Setup.Briefing).EnsureFrontMapping()
    if $$$ISERR(sc) quit sc
    set want=##class(BasketRisk.Setup.Briefing).FrontDatabaseDirectory(),have=##class(BasketRisk.Setup.Briefing).FrontDirectory()
    if (want="")||(have'=want) quit $$$ERROR($$$GeneralError,"package BasketRiskFront is stored in "_have_" instead of "_want)
    set sc=$system.OBJ.Load(source,"ck",.errors)
    if $$$ISERR(sc) quit sc
    if +$get(errors) quit $$$ERROR($$$GeneralError,"the front class did not compile")
    if '##class(%Dictionary.CompiledClass).%ExistsId("BasketRiskFront.Lots") quit $$$ERROR($$$GeneralError,"the front class BasketRiskFront.Lots is not compiled")
    quit $$$OK
}

/// Copies one file and requires the copy to have the size of the source. The target path is one of the
/// constants of InstallFiles, never a request or user value.
ClassMethod CopyChecked(source As %String, target As %String) As %Status [ Private ]
{
    if '##class(%File).Exists(source) quit $$$ERROR($$$GeneralError,"missing file "_source)
    set directory=##class(%File).GetDirectory(target)
    if '##class(%File).DirectoryExists(directory) {
        if '##class(%File).CreateDirectoryChain(directory) quit $$$ERROR($$$GeneralError,"could not create the directory "_directory)
    }
    if '##class(%File).CopyFile(source,target,1,.return) quit $$$ERROR($$$GeneralError,"could not copy "_source_" to "_target_": "_$get(return))
    if ##class(%File).GetFileSize(target)'=##class(%File).GetFileSize(source) quit $$$ERROR($$$GeneralError,"the copy "_target_" has another size than "_source)
    quit $$$OK
}

/// Copies the five vendored Swagger UI files from root_"web/swagger-ui/" into the asset directory of
/// BasketRisk.Docs.REST and the hand-written specification from root_"spec/openapi.json" to the file
/// BasketRiskFront.Lots reads. files is the number of files copied. Both targets come from the methods that
/// serve them (AssetDirectory, DocsSpecFile).
ClassMethod InstallFiles(root As %String = "/tmp/basketrisk-lots/", Output files As %Integer) As %Status
{
    set files=0
    set names=$listbuild("swagger-ui-bundle.js","swagger-ui.css","LICENSE","NOTICE","swagger-ui-bundle.js.LICENSE.txt")
    set directory=##class(BasketRisk.Docs.REST).AssetDirectory()
    for i=1:1:$listlength(names) {
        set name=$list(names,i)
        set sc=..CopyChecked(root_"web/swagger-ui/"_name,directory_name)
        if $$$ISERR(sc) quit
        set files=files+1
    }
    if $$$ISERR(sc) quit sc
    set sc=..CopyChecked(root_"spec/openapi.json",##class(BasketRiskFront.Lots).DocsSpecFile())
    if $$$ISERR(sc) quit sc
    set files=files+1
    quit $$$OK
}

/// The documentation side of the Lot API setup: the documentation classes, the front class and the
/// vendored files, with one marker line: "@@LOTAPI-DOCS-OK storage=<SC|IRISLOCALDATA> files=<n>" or
/// "@@LOTAPI-DOCS-ERROR <text>". Safe to rerun. Run Install after it.
ClassMethod InstallDocs(root As %String = "/tmp/basketrisk-lots/") As %Status
{
    set sc=..EnsureDocsClasses(root)
    if $$$ISOK(sc) set sc=..EnsureFrontLots(root)
    if $$$ISOK(sc) set sc=..InstallFiles(root,.files)
    if $$$ISOK(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@LOTAPI-DOCS-OK storage="_$select(..#DOCSDATABASE="":"SC",1:..#DOCSDATABASE)_" files="_files)
    } else {
        do ##class(BasketRisk.Setup.Production).Out("@@LOTAPI-DOCS-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
    }
    quit sc
}

}
