/// What the IPM package basket-risk-board runs inside IRIS (module.xml, D-03, D-27), and the setup that
/// has to wait for the loaded data.
///
/// The setup classes it calls only add what is missing and report, without rewriting, anything that
/// differs. So the package can be loaded again at any time, and a load that stopped half way is completed
/// by loading it again. The front class and the page file belong to the package, so each load takes them
/// from it again. The three production hosts are added switched off: switching them on is a separate step
/// that nothing here does.
Class BasketRisk.Setup.Install Extends %RegisteredObject
{

/// The app setup that needs no loaded data, in this order: data model, briefing role, front class,
/// briefing web application, page file, KPI definition, Lot API documentation (documentation classes, front
/// class and vendored files, which the Lot API application points at), Lot API web application, production
/// hosts. dir is the directory the package copies its files to. Each step prints
/// "@@INSTALL-STEP <name> <created, kept, recompiled, copied or upgraded>"; after the last one comes
/// "@@INSTALL-APP-OK steps=<list>". The first failure prints "@@INSTALL-APP-ERROR step=<name> <text>"
/// and returns an error that names the step.
ClassMethod App(dir As %String) As %Status
{
    if dir="" quit ..Failed("APP","arguments",$$$ERROR($$$GeneralError,"no package file directory"))
    set root=##class(%File).NormalizeDirectory(dir)
    set steps="datamodel,role,front,briefingapp,page,kpi,apidocs,apiapp,production"
    set sc=$$$OK
    for i=1:1:$length(steps,",") {
        set step=$piece(steps,",",i),state=""
        try {
            set sc=..Step(step,root,.state)
        } catch ex {
            set sc=ex.AsStatus()
        }
        quit:$$$ISERR(sc)
        do ##class(BasketRisk.Setup.Production).Out("@@INSTALL-STEP "_step_" "_state)
    }
    if $$$ISERR(sc) quit ..Failed("APP",step,sc)
    do ##class(BasketRisk.Setup.Production).Out("@@INSTALL-APP-OK steps="_steps)
    quit $$$OK
}

/// The setup that needs the SC_Data rows: zone data and lot links, the SupplyShipment cube, the Power BI
/// views. dir holds the copy of the repository data/ directory; the zone loader reads one fixed
/// directory, so any other value is refused. Prints the lines of the called classes,
/// "@@INSTALL-CUBE facts=<n>" and "@@INSTALL-DATA-OK steps=zones,cube,views", or
/// "@@INSTALL-DATA-ERROR step=<name> <text>".
ClassMethod AfterData(dir As %String = "/tmp/basketrisk-data/") As %Status
{
    set step="arguments",sc=$$$OK
    try {
        set wanted=##class(BasketRisk.Setup.ZoneData).#DATADIR
        if ##class(%File).NormalizeDirectory(dir)'=##class(%File).NormalizeDirectory(wanted) {
            set sc=$$$ERROR($$$GeneralError,"the zone data is read from "_wanted_" only, not from "_dir)
        }
        if $$$ISOK(sc) {
            set step="zones"
            set sc=##class(BasketRisk.Setup.ZoneData).Install()
        }
        if $$$ISOK(sc) {
            set step="cube"
            set sc=##class(BasketRisk.Setup.Briefing).BuildCube(.facts)
            if $$$ISOK(sc),facts<1 set sc=$$$ERROR($$$GeneralError,"the cube has no facts: is the dataset loaded?")
            if $$$ISOK(sc) do ##class(BasketRisk.Setup.Production).Out("@@INSTALL-CUBE facts="_facts)
        }
        if $$$ISOK(sc) {
            set step="views"
            set sc=##class(BasketRisk.Setup.BIViews).Install()
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISERR(sc) quit ..Failed("DATA",step,sc)
    do ##class(BasketRisk.Setup.Production).Out("@@INSTALL-DATA-OK steps=zones,cube,views")
    quit $$$OK
}

/// One step of App. state says what was found before it: "kept" when the item was already there.
ClassMethod Step(step As %String, root As %String, Output state As %String) As %Status [ Private ]
{
    set briefing="BasketRisk.Setup.Briefing"
    if step="datamodel" {
        // its own @@DATAMODEL line counts what it created and added
        set state="checked"
        quit ##class(BasketRisk.Setup.DataModel).Install()
    }
    if step="role" {
        set state=..Found(..SecurityHas("Security.Roles",$parameter(briefing,"ROLENAME")))
        quit ##class(BasketRisk.Setup.Briefing).EnsureRole()
    }
    if step="front" {
        set had=##class(%Dictionary.CompiledClass).%ExistsId($parameter(briefing,"FRONTCLASS"))
        set state=$select(had:"recompiled",1:"created")
        quit ##class(BasketRisk.Setup.Briefing).InstallFront(root_"front/Briefing.cls")
    }
    if step="briefingapp" {
        set state=..Found(..SecurityHas("Security.Applications",$parameter(briefing,"APPNAME")))
        quit ##class(BasketRisk.Setup.Briefing).EnsureWebApp()
    }
    if step="page" {
        set state="copied"
        quit ##class(BasketRisk.Setup.Briefing).InstallPage(root_"web/index.html")
    }
    if step="kpi" {
        set sc=##class(BasketRisk.Setup.Briefing).ReadKpi(,.have)
        if $$$ISERR(sc) quit sc
        set state=..Found($isobject(have))
        quit ##class(BasketRisk.Setup.Briefing).EnsureKpi()
    }
    if step="apidocs" {
        // before apiapp: the application points at the front class compiled here
        set state=$select(##class(%Dictionary.CompiledClass).%ExistsId("BasketRiskFront.Lots"):"recompiled",1:"created")
        quit ##class(BasketRisk.Setup.WebApp).InstallDocs(root)
    }
    if step="apiapp" {
        set state=..Found(..SecurityHas("Security.Applications",$parameter("BasketRisk.Setup.WebApp","NAME")))
        set sc=##class(BasketRisk.Setup.WebApp).Install(.upgraded)
        // an application of the former dispatch class was upgraded (D-15), announced by @@WEBAPP-UPGRADED
        if $$$ISOK(sc),upgraded set state="upgraded"
        quit sc
    }
    if step="production" {
        set sc=..CheckHosts(.present)
        if $$$ISERR(sc) quit sc
        set state=..Found(present)
        quit ##class(BasketRisk.Setup.Production).DoInstall()
    }
    quit $$$ERROR($$$GeneralError,"unknown step "_step)
}

ClassMethod Found(there As %Boolean) As %String [ Private ]
{
    quit $select(there:"kept",1:"created")
}

/// 1 when the security class of %SYS has an item of this name.
ClassMethod SecurityHas(class As %String, name As %String) As %Boolean [ Private ]
{
    new $namespace
    set $namespace="%SYS"
    quit +$classmethod(class,"Exists",name)
}

/// present is 1 when the production already has all three hosts. A config item that carries the name of
/// one of them with another class is an error naming it: the setup would keep it and report success.
/// Settings and the on or off state of an existing item belong to whoever changed them.
ClassMethod CheckHosts(Output present As %Boolean) As %Status [ Private ]
{
    set present=0
    set production=##class(Ens.Config.Production).%OpenId($parameter("BasketRisk.Setup.Production","PRODUCTION"))
    // DoInstall reports a missing production
    if '$isobject(production) quit $$$OK
    set items=##class(BasketRisk.Setup.Production).Items(),sc=$$$OK,found=0
    for i=1:1:$listlength(items) {
        set name=$list(items,i)
        set item=production.FindItemByConfigName(name)
        if '$isobject(item) continue
        if item.ClassName'=name {
            set sc=$$$ERROR($$$GeneralError,"production item "_name_" exists with a different ClassName: "_item.ClassName_" instead of "_name)
            quit
        }
        set found=found+1
    }
    set present=(found=$listlength(items))
    quit sc
}

/// Prints the -ERROR line of a failed step and returns an error that names it.
ClassMethod Failed(part As %String, step As %String, sc As %Status) As %Status [ Private ]
{
    set text=$translate($system.Status.GetErrorText(sc),$char(13,10),"  ")
    do ##class(BasketRisk.Setup.Production).Out("@@INSTALL-"_part_"-ERROR step="_step_" "_text)
    quit $$$ERROR($$$GeneralError,"step "_step_": "_text)
}

}
