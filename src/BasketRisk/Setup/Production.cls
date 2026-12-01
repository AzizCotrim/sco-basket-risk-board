/// Puts the three humidity hosts into the active SCO production, DISABLED, and prints what 02-08 checks.
///
/// Follows the manage-production flow of the SCO Workbench: configure first, enable only after the
/// author says yes. The production is edited through the Ens.Config.Production / Ens.Config.Item object
/// API and saved with %Save only: the production class is never rewritten or recompiled (a recompile
/// would restart every SCO host), and the running production is reconciled with UpdateProduction.
/// Install never changes an existing item's Enabled flag or PoolSize and never overwrites a setting the
/// author already changed in the Portal.
Class BasketRisk.Setup.Production Extends %RegisteredObject
{

/// The SCO production the hosts join.
Parameter PRODUCTION = "SC.Core.BP.SCDefaultProduction";

/// Client TLS configuration of the live weather path (BasketRisk.Setup.SSL).
Parameter SSLNAME = "BasketRisk.OpenMeteo";

/// Our three hosts, in the order they are enabled (Operation first, Service last).
ClassMethod Items() As %List
{
    quit $listbuild("BasketRisk.Issue.Operation","BasketRisk.Humidity.Process","BasketRisk.Humidity.Service")
}

/// The decided default settings of an item as a list of $listbuild(target, name, value). Only the
/// author's decided values appear here (D-10, D-08, D-21, D-23); nothing else is introduced.
ClassMethod Defaults(item As %String) As %List
{
    if item="BasketRisk.Humidity.Service" {
        quit $listbuild($listbuild("Host","Today","2026-12-11"),$listbuild("Host","LivePollSeconds","3600"),$listbuild("Host","SSLConfig",..#SSLNAME),$listbuild("Host","TargetConfigName","BasketRisk.Humidity.Process"),$listbuild("Adapter","CallInterval","30"))
    }
    if item="BasketRisk.Humidity.Process" {
        quit $listbuild($listbuild("Host","AlertThreshold","50"),$listbuild("Host","CriticalThreshold","60"),$listbuild("Host","ConsecutiveHours","2"),$listbuild("Host","HoursToClose","2"),$listbuild("Host","TargetConfigName","BasketRisk.Issue.Operation"))
    }
    quit ""
}

/// Adds the three hosts disabled with PoolSize 1 and the missing default settings. Idempotent.
/// Does not enable anything.
ClassMethod Install() As %Status
{
    set sc=..DoInstall()
    if $$$ISERR(sc) write !,"INSTALL-FAILED ",$system.Status.GetErrorText(sc),!
    if $$$ISOK(sc) write !,"INSTALL-OK",!
    quit sc
}

ClassMethod DoInstall() As %Status
{
    set sc=##class(BasketRisk.Setup.SSL).Ensure(..#SSLNAME)
    if $$$ISERR(sc) quit sc
    set prod=##class(Ens.Config.Production).%OpenId(..#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"Production "_..#PRODUCTION_" not found")
    set items=..Items()
    for i=1:1:$listlength(items) {
        set name=$list(items,i)
        set item=prod.FindItemByConfigName(name)
        if '$isobject(item) {
            set item=##class(Ens.Config.Item).%New()
            set item.Name=name
            set item.ClassName=name
            set item.Enabled=0
            set item.PoolSize=1
            set sc=prod.Items.Insert(item)
            if $$$ISERR(sc) quit
        }
        set defaults=..Defaults(name)
        for j=1:1:$listlength(defaults) {
            set one=$list(defaults,j)
            if '$isobject(..FindSetting(item,$list(one,2),$list(one,1))) {
                do ..AddSetting(item,$list(one,2),$list(one,1),$list(one,3))
            }
        }
    }
    if $$$ISERR(sc) quit sc
    // config store only: never the class-rewriting save that recompiles the production
    set sc=prod.%Save()
    if $$$ISERR(sc) quit sc
    quit ..Apply()
}

/// The Ens.Config.Setting of an item with this name and target, or "".
ClassMethod FindSetting(item As Ens.Config.Item, name As %String, target As %String) As Ens.Config.Setting
{
    for k=1:1:item.Settings.Count() {
        set setting=item.Settings.GetAt(k)
        if (setting.Name=name)&&(setting.Target=target) return setting
    }
    quit ""
}

/// Appends one setting to an item (the caller saves the production).
ClassMethod AddSetting(item As Ens.Config.Item, name As %String, target As %String, value As %String)
{
    set setting=##class(Ens.Config.Setting).%New()
    set setting.Name=name
    set setting.Target=target
    set setting.Value=value
    do item.Settings.Insert(setting)
}

/// 1 when SCO's production is the running one.
ClassMethod IsRunning() As %Boolean
{
    set running=##class(Ens.Director).IsProductionRunning(.current)
    quit +running&&($get(current)=..#PRODUCTION)
}

/// Reconciles the running production with the saved configuration: UpdateProduction, then longer
/// waits up to five times while it still reports a pending update. Does nothing when the production
/// is not running.
ClassMethod Apply() As %Status
{
    if '..IsRunning() quit $$$OK
    set sc=##class(Ens.Director).UpdateProduction(10,0)
    set tries=0
    while ##class(Ens.Director).ProductionNeedsUpdate(.reason) {
        set tries=tries+1
        if tries>5 quit
        set sc=##class(Ens.Director).UpdateProduction(10+(10*tries),0)
    }
    if ##class(Ens.Director).ProductionNeedsUpdate(.reason) {
        quit $$$ERROR($$$GeneralError,"The production still needs an update: "_$get(reason)_" "_$select($$$ISERR(sc):$system.Status.GetErrorText(sc),1:""))
    }
    quit $$$OK
}

/// Sets one setting of one item (creating it when absent), saves the configuration and applies it.
/// Changing a Service setting restarts that Service, which restarts the replay (RESEARCH Pitfall 4).
ClassMethod SetSetting(itemName As %String, name As %String, value As %String, target As %String = "Host") As %Status
{
    set prod=##class(Ens.Config.Production).%OpenId(..#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"Production "_..#PRODUCTION_" not found")
    set item=prod.FindItemByConfigName(itemName)
    if '$isobject(item) quit $$$ERROR($$$GeneralError,"Item "_itemName_" not found in "_..#PRODUCTION)
    set setting=..FindSetting(item,name,target)
    if $isobject(setting) {
        set setting.Value=value
    } else {
        do ..AddSetting(item,name,target,value)
    }
    set sc=prod.%Save()
    if $$$ISERR(sc) quit sc
    quit ..Apply()
}

/// Enables (on=1) or disables (on=0) the three hosts: Operation, Process, Service when enabling and
/// the reverse when disabling. Not called by plan 02-07: the author approves the enabling in 02-08.
ClassMethod Enable(on As %Boolean) As %Status
{
    set items=..Items()
    set from=$select(on:1,1:$listlength(items)),to=$select(on:$listlength(items),1:1),by=$select(on:1,1:-1)
    for i=from:by:to {
        set name=$list(items,i)
        set sc=##class(Ens.Director).EnableConfigItem(name,+on,1)
        if $$$ISOK(sc) continue
        set text=$system.Status.GetErrorText(sc)
        if text["ErrJobNotStopped" {
            write !,"WARNING ",name," ",$select(on:"enabled",1:"disabled"),", but some host did not stop in time: ",text,!
            continue
        }
        quit
    }
    if $$$ISERR(sc),$system.Status.GetErrorText(sc)'["ErrJobNotStopped" quit sc
    quit ..Apply()
}

/// One output line: a new line first and last so it starts at column 1 behind a terminal prompt.
ClassMethod Out(text As %String)
{
    write !,text,!
}

/// "-" for an empty value.
ClassMethod Dash(value As %String) As %String
{
    quit $select(value="":"-",1:value)
}

/// Prints the production state for 02-08, one line each: @@ITEMS, @@ITEM, @@SETTING, @@RUNNING,
/// @@NEEDSUPDATE, @@SSL.
ClassMethod Status() As %Status
{
    set prod=##class(Ens.Config.Production).%OpenId(..#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"Production "_..#PRODUCTION_" not found")
    do ..Out("@@ITEMS "_prod.Items.Count())
    set ours=..Items()
    for i=1:1:prod.Items.Count() {
        set item=prod.Items.GetAt(i)
        if '$listfind(ours,item.Name) continue
        do ..Out("@@ITEM "_item.Name_" class="_item.ClassName_" enabled="_+item.Enabled_" pool="_item.PoolSize)
        for k=1:1:item.Settings.Count() {
            set setting=item.Settings.GetAt(k)
            do ..Out("@@SETTING "_item.Name_" "_setting.Target_" "_setting.Name_"="_setting.Value)
        }
    }
    set running=..IsRunning()
    do ..Out("@@RUNNING "_+running)
    set needs=$select(running:+##class(Ens.Director).ProductionNeedsUpdate(.reason),1:0)
    do ..Out("@@NEEDSUPDATE "_needs)
    do ..Out("@@SSL "_..SslExists())
    quit $$$OK
}

/// 1 when the client TLS configuration of the live path exists.
ClassMethod SslExists() As %Boolean
{
    new $namespace
    set $namespace="%SYS"
    quit +##class(Security.SSLConfigs).Exists(..#SSLNAME)
}

/// Prints the run state for 02-08: @@SOURCE, @@COMPLETE, @@MAP, @@ZONE, @@ISSUE, @@DUP, @@REQ,
/// @@OTHER and @@REPORT-END. Bound SQL only; empty values print as "-".
ClassMethod Report() As %Status
{
    set sc=..DoReport()
    if $$$ISERR(sc) do ..Out("@@REPORT-ERROR "_$system.Status.GetErrorText(sc))
    quit sc
}

ClassMethod DoReport() As %Status
{
    set prefix=##class(BasketRisk.Issue.Operation).#UIDPREFIX
    // the Service start line and a replay complete line after it
    set sourceId=0,source=""
    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT TOP 1 ID, Text FROM Ens_Util.Log WHERE ConfigName = ? AND Text %STARTSWITH ? ORDER BY ID DESC")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute("BasketRisk.Humidity.Service","BasketRisk weather source")
    if rs.%Next() set sourceId=rs.%GetData(1),source=rs.%GetData(2)
    do ..Out("@@SOURCE "_..Dash(source))
    set complete=0
    if sourceId {
        set stmt=##class(%SQL.Statement).%New()
        set sc=stmt.%Prepare("SELECT TOP 1 ID FROM Ens_Util.Log WHERE ConfigName = ? AND Text %STARTSWITH ? AND ID > ? ORDER BY ID DESC")
        if $$$ISERR(sc) quit sc
        set rs=stmt.%Execute("BasketRisk.Humidity.Service","BasketRisk replay complete",sourceId)
        if rs.%Next() set complete=1
    }
    do ..Out("@@COMPLETE "_complete)
    do ..Out("@@MAP alert="_##class(BasketRisk.Issue.Operation).#ALERTSEVERITY_" critical="_##class(BasketRisk.Issue.Operation).#CRITICALSEVERITY)

    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT ZoneId, ""Level"", AppliedLevel, HoursAlert, HoursCritical, HoursBelow, LastHour, LastRh, IssueUid FROM BasketRisk_Humidity.ZoneState ORDER BY ZoneId")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute()
    while rs.%Next() {
        set rh=rs.%Get("LastRh")
        do ..Out("@@ZONE "_rs.%Get("ZoneId")_" level="_..Dash(rs.%Get("Level"))_" applied="_..Dash(rs.%Get("AppliedLevel"))_" ha="_rs.%Get("HoursAlert")_" hc="_rs.%Get("HoursCritical")_" hb="_rs.%Get("HoursBelow")_" last="_..Dash(rs.%Get("LastHour"))_" rh="_..Dash($select(rh="":"",1:$justify(rh,0,3)))_" uid="_..Dash(rs.%Get("IssueUid")))
    }

    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT uid, issueRegion, status, severity, urgency, source, impactedObjectId FROM SC_Data.Issue WHERE uid %STARTSWITH ? ORDER BY uid")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute(prefix)
    while rs.%Next() {
        do ..Out("@@ISSUE "_rs.%Get("uid")_" region="_..Dash(rs.%Get("issueRegion"))_" status="_..Dash(rs.%Get("status"))_" severity="_..Dash(rs.%Get("severity"))_" urgency="_..Dash(rs.%Get("urgency"))_" source="_..Dash(rs.%Get("source"))_" lot="_..Dash(rs.%Get("impactedObjectId")))
    }

    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT issueRegion, COUNT(*) AS n FROM SC_Data.Issue WHERE uid %STARTSWITH ? GROUP BY issueRegion HAVING COUNT(*) > 1")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute(prefix)
    while rs.%Next() {
        do ..Out("@@DUP "_..Dash(rs.%Get("issueRegion"))_" "_rs.%Get("n"))
    }

    // the requests the Operation received since the last reset
    set lastReset=0
    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT MAX(ID) FROM BasketRisk_Issue.Request WHERE ""Action"" = ?")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute("reset")
    if rs.%Next() set lastReset=+rs.%GetData(1)
    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT ID, ZoneId, ""Action"", ""Level"", ""Hour"" FROM BasketRisk_Issue.Request WHERE ID > ? AND ""Action"" <> ? ORDER BY ID")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute(lastReset,"reset")
    while rs.%Next() {
        do ..Out("@@REQ "_rs.%Get("ID")_" "_..Dash(rs.%Get("ZoneId"))_" "_..Dash(rs.%Get("Action"))_" "_..Dash(rs.%Get("Level"))_" "_..Dash(rs.%Get("Hour")))
    }

    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT COUNT(*) FROM SC_Data.Issue WHERE uid IS NULL OR NOT (uid %STARTSWITH ?)")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute(prefix)
    set other=0
    if rs.%Next() set other=+rs.%GetData(1)
    do ..Out("@@OTHER "_other)
    do ..Out("@@REPORT-END")
    quit $$$OK
}

}
