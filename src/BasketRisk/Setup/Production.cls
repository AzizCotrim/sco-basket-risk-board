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

/// Seconds the one production update of Apply may take. Author decision APPLY_UPDATE_TIMEOUT_SECONDS=120
/// (02-NOTES.md, G-02-3). It must stay above one full Service cycle, CallInterval 30 + Weather TIMEOUT 15
/// + Service SYNCTIMEOUT 30 = 75 s, so a stop request that reaches the Service during a cycle is still
/// pending when the Service next checks it (ProductionTest.TestApplyTimeoutAboveOneCycle).
Parameter APPLYUPDATETIMEOUT = 120;

/// Our three hosts, in the order they are enabled (Operation first, Service last).
ClassMethod Items() As %List
{
    quit $listbuild("BasketRisk.Issue.Operation","BasketRisk.Humidity.Process","BasketRisk.Humidity.Service")
}

/// The decided default settings of an item as a list of $listbuild(target, name, value). Only the
/// author's decided values appear here (D-10, D-08, D-21, D-23, from Phase 3 the 7-day order window
/// of D-19 and the replay-until hour of D-26, and from Phase 4 the 21-day expiry window of D-05);
/// nothing else is introduced.
ClassMethod Defaults(item As %String) As %List
{
    if item="BasketRisk.Humidity.Service" {
        quit $listbuild($listbuild("Host","Today","2026-12-11"),$listbuild("Host","ReplayUntil","2026-11-26T17:00"),$listbuild("Host","LivePollSeconds","3600"),$listbuild("Host","SSLConfig",..#SSLNAME),$listbuild("Host","TargetConfigName","BasketRisk.Humidity.Process"),$listbuild("Adapter","CallInterval","30"))
    }
    if item="BasketRisk.Humidity.Process" {
        quit $listbuild($listbuild("Host","AlertThreshold","50"),$listbuild("Host","CriticalThreshold","60"),$listbuild("Host","ConsecutiveHours","2"),$listbuild("Host","HoursToClose","2"),$listbuild("Host","TargetConfigName","BasketRisk.Issue.Operation"))
    }
    if item="BasketRisk.Issue.Operation" {
        quit $listbuild($listbuild("Host","OrderWindowDays","7"),$listbuild("Host","ExpiryWindowDays","21"))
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
    set sc=..AddDefaults(prod,.held)
    if $$$ISERR(sc) quit sc
    // config store only: never the class-rewriting save that recompiles the production
    set sc=prod.%Save()
    if $$$ISERR(sc) quit sc
    quit ..Apply()
}

/// Puts the three hosts and their missing default settings on an opened production, in memory: an
/// absent host is inserted disabled with PoolSize 1, a setting that exists is left alone. source is the
/// class whose Defaults() gives the settings (a double in BasketRisk.Test.ProductionTest). The caller
/// saves, and must keep held until then: held(name) references every item, because a setting added to
/// an item that already exists is lost when the last reference to the item goes away before the save.
ClassMethod AddDefaults(prod As Ens.Config.Production, Output held, source As %String = "BasketRisk.Setup.Production") As %Status
{
    kill held
    set sc=$$$OK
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
        set held(name)=item
        set defaults=$classmethod(source,"Defaults",name)
        for j=1:1:$listlength(defaults) {
            set one=$list(defaults,j)
            if '$isobject(..FindSetting(item,$list(one,2),$list(one,1))) {
                do ..AddSetting(item,$list(one,2),$list(one,1),$list(one,3))
            }
        }
    }
    quit sc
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

/// Reconciles the running production with the saved configuration: ONE update call of
/// APPLYUPDATETIMEOUT seconds and no retry (G-02-3). It does nothing when the production is not
/// running. It prints one line, @@APPLY-OK or @@APPLY-ERROR with the Ensemble error text and the pending
/// reason, because callers run it through do in scripts/iris.sh, which drops the returned status.
ClassMethod Apply() As %Status
{
    if '..IsRunning() quit $$$OK
    set sc=..ApplyWith("Ens.Director")
    if $$$ISOK(sc) {
        do ..Out("@@APPLY-OK")
    } else {
        do ..Out("@@APPLY-ERROR "_$system.Status.GetErrorText(sc))
    }
    quit sc
}

/// The update itself, with the director as a parameter: Ens.Director in production and the test double
/// in BasketRisk.Test.ProductionTest. Calls the update once with APPLYUPDATETIMEOUT seconds and no
/// force, then asks once whether a change is still pending. OK only when the update was OK and nothing
/// is pending; otherwise an error with the timeout, the update's error text (for example
/// ErrJobNotStopped) and the pending reason. No loop, no second update, no output.
ClassMethod ApplyWith(director As %String) As %Status
{
    set sc=$classmethod(director,"UpdateProduction",..#APPLYUPDATETIMEOUT,0)
    set pending=$classmethod(director,"ProductionNeedsUpdate",.reason)
    if $$$ISOK(sc),'pending quit $$$OK
    set text="the production update (timeout "_..#APPLYUPDATETIMEOUT_" s) did not finish cleanly."
    if $$$ISERR(sc) set text=text_" Update error: "_$system.Status.GetErrorText(sc)
    if pending set text=text_" Still pending: "_$translate($get(reason),$char(13,10),"  ")
    quit $$$ERROR($$$GeneralError,text)
}

/// Sets one setting of one item (creating it when absent), saves the configuration and applies it.
/// Changing a Service setting restarts that Service, which restarts the replay (RESEARCH Pitfall 4).
/// For several settings of one item use SetSettings: one save and one restart.
ClassMethod SetSetting(itemName As %String, name As %String, value As %String, target As %String = "Host") As %Status
{
    quit ..SetSettings(itemName,$listbuild($listbuild(target,name,value)))
}

/// Changes several settings of one item with one configuration save and one Apply, so a Service
/// restarts once (G-02-3, Q3). settings is shaped like Defaults(): $listbuild($listbuild(target, name,
/// value), ...). Changing a Service setting restarts the replay (RESEARCH Pitfall 4). A failure before
/// Apply prints @@SETTINGS-ERROR and the text, for the same reason as Apply.
ClassMethod SetSettings(itemName As %String, settings As %List) As %Status
{
    set prod=##class(Ens.Config.Production).%OpenId(..#PRODUCTION)
    if '$isobject(prod) quit ..SettingsError($$$ERROR($$$GeneralError,"Production "_..#PRODUCTION_" not found"))
    set item=prod.FindItemByConfigName(itemName)
    if '$isobject(item) quit ..SettingsError($$$ERROR($$$GeneralError,"Item "_itemName_" not found in "_..#PRODUCTION))
    set sc=..PutSettings(item,settings)
    if $$$ISERR(sc) quit ..SettingsError(sc)
    set sc=prod.%Save()
    if $$$ISERR(sc) quit ..SettingsError(sc)
    quit ..Apply()
}

/// Prints @@SETTINGS-ERROR and the error text; returns the status unchanged.
ClassMethod SettingsError(sc As %Status) As %Status
{
    do ..Out("@@SETTINGS-ERROR "_$system.Status.GetErrorText(sc))
    quit sc
}

/// Puts settings (a non-empty %List of $listbuild(target, name, value), the shape Defaults() returns)
/// on an item in memory: the value of a setting that exists is updated, a new one is added. Every
/// element is checked first (3 parts, target Host or Adapter, a name of letters and digits starting with
/// a letter) and nothing changes when one is bad. The caller saves.
ClassMethod PutSettings(item As Ens.Config.Item, settings As %List) As %Status
{
    if ('$listvalid(settings))||($listlength(settings)<1) quit $$$ERROR($$$GeneralError,"settings must be a non-empty list of $listbuild(target, name, value)")
    for i=1:1:$listlength(settings) {
        set one=$list(settings,i)
        if ('$listvalid(one))||($listlength(one)'=3) return ..BadSetting(i)
        if ($list(one,1)'="Host")&&($list(one,1)'="Adapter") return ..BadSetting(i)
        if $list(one,2)'?1A.AN return ..BadSetting(i)
    }
    for i=1:1:$listlength(settings) {
        set one=$list(settings,i)
        set setting=..FindSetting(item,$list(one,2),$list(one,1))
        if $isobject(setting) {
            set setting.Value=$list(one,3)
        } else {
            do ..AddSetting(item,$list(one,2),$list(one,1),$list(one,3))
        }
    }
    quit $$$OK
}

/// The error PutSettings returns for the element at this position.
ClassMethod BadSetting(position As %Integer) As %Status
{
    quit $$$ERROR($$$GeneralError,"setting "_position_" is not $listbuild(target Host or Adapter, name of letters and digits, value)")
}

/// Enables (on=1) or disables (on=0) the three hosts: the flags are saved first, then ONE update starts
/// or stops the hosts (G-02-3, author answer Q1 of 2026-12-02): Operation, Process, Service when
/// enabling and the reverse when disabling. An item already in the requested state returns Ensemble's
/// "already enabled/disabled" error. Prints @@ENABLE-ERROR and the text when the flags cannot be saved;
/// the running production is then untouched and Status shows the saved flags and @@NEEDSUPDATE. Not
/// called by plan 02-07: the author approves the enabling in 02-08.
ClassMethod Enable(on As %Boolean) As %Status
{
    set sc=..EnableWith(on,"Ens.Director")
    if $$$ISERR(sc) {
        do ..Out("@@ENABLE-ERROR "_$system.Status.GetErrorText(sc))
        quit sc
    }
    quit ..Apply()
}

/// Saves the Enabled flags of the three hosts through the director's enable method, with the director as
/// a parameter (Ens.Director in production, the test double in BasketRisk.Test.ProductionTest). Ensemble
/// still handles an Enabled override in System Default Settings, the temporarily-stopped flag, the log
/// line and the audit entry; the third argument 0 asks for no update of its own, so nothing reaches the
/// running hosts until Apply. Stops at the first error, naming the item. No update, no output (Q1).
ClassMethod EnableWith(on As %Boolean, director As %String) As %Status
{
    set items=..Items()
    set from=$select(on:1,1:$listlength(items)),to=$select(on:$listlength(items),1:1),by=$select(on:1,1:-1)
    for i=from:by:to {
        set name=$list(items,i)
        set sc=$classmethod(director,"EnableConfigItem",name,+on,0)
        if $$$ISERR(sc) return $$$ERROR($$$GeneralError,name_": "_$system.Status.GetErrorText(sc))
    }
    quit $$$OK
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

/// The number of running jobs of a config item, and the status, detail and state of the first one ("" when
/// there is none). Read only: the Ens.Job Enumerate class query. Returns -1 when the query cannot be
/// prepared or run. Lets Status show a host that is enabled without a job (G-02-3).
ClassMethod Jobs(item As %String, Output status As %String, Output detail As %String, Output state As %String) As %Integer
{
    set status="",detail="",state=""
    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%PrepareClassQuery("Ens.Job","Enumerate")
    if $$$ISERR(sc) quit -1
    set rs=stmt.%Execute()
    if '$isobject(rs) quit -1
    set n=0
    while rs.%Next(.sc) {
        if rs.%Get("ConfigName")'=item continue
        set n=n+1
        if n=1 set status=rs.%Get("Status"),detail=rs.%Get("Detail"),state=rs.%Get("State")
    }
    if $$$ISERR(sc) quit -1
    quit n
}

/// Prints the production state for 02-08, one line each: @@ITEMS, @@ITEM, @@SETTING and @@JOB per
/// item, then @@JOBS-MISSING (enabled items without a job), @@RUNNING, @@NEEDSUPDATE (followed by
/// @@NEEDSUPDATE-REASON when it is 1), @@SSL. Read only: no update, no enable, no setting change.
ClassMethod Status() As %Status
{
    set prod=##class(Ens.Config.Production).%OpenId(..#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"Production "_..#PRODUCTION_" not found")
    do ..Out("@@ITEMS "_prod.Items.Count())
    set ours=..Items()
    set missing=0
    for i=1:1:prod.Items.Count() {
        set item=prod.Items.GetAt(i)
        if '$listfind(ours,item.Name) continue
        do ..Out("@@ITEM "_item.Name_" class="_item.ClassName_" enabled="_+item.Enabled_" pool="_item.PoolSize)
        for k=1:1:item.Settings.Count() {
            set setting=item.Settings.GetAt(k)
            do ..Out("@@SETTING "_item.Name_" "_setting.Target_" "_setting.Name_"="_setting.Value)
        }
        set jobs=..Jobs(item.Name,.status,.detail,.state)
        do ..Out("@@JOB "_item.Name_" enabled="_+item.Enabled_" jobs="_jobs_" status="_..Word(status)_" detail="_..Word(detail)_" state="_..Word(state))
        if item.Enabled&&(jobs<1) set missing=missing+1
    }
    do ..Out("@@JOBS-MISSING "_missing)
    set running=..IsRunning()
    do ..Out("@@RUNNING "_+running)
    set needs=$select(running:+##class(Ens.Director).ProductionNeedsUpdate(.reason),1:0)
    do ..Out("@@NEEDSUPDATE "_needs)
    if needs do ..Out("@@NEEDSUPDATE-REASON "_$translate($get(reason),$char(13,10),"  "))
    do ..Out("@@SSL "_..SslExists())
    quit $$$OK
}

/// One value of a Status line: "-" when empty, spaces turned into underscores.
ClassMethod Word(value As %String) As %String
{
    quit $translate(..Dash(value)," ","_")
}

/// 1 when the client TLS configuration of the live path exists.
ClassMethod SslExists() As %Boolean
{
    new $namespace
    set $namespace="%SYS"
    quit +##class(Security.SSLConfigs).Exists(..#SSLNAME)
}

/// Prints the run state for 02-08: @@SOURCE, @@COMPLETE, @@MAP, @@ZONE, @@ISSUE, @@DUP, @@REQ,
/// @@OTHER and @@REPORT-END. Bound SQL only; empty values print as "-". Since 02-10 every @@ZONE,
/// @@ISSUE and @@REQ line ends with the zone's critical-level peak and the critical episode count
/// (G-02-2): " peak=<RH>" (three decimals on @@ZONE and @@REQ, one decimal on @@ISSUE, "-" when the zone
/// has no peak), " peakh=<hour>" ("-" when none) and " ce=<count>". @@ZONE reads ZoneState, @@REQ the
/// persisted Issue.Request, @@ISSUE the parts of the issue's issueData (see IssuePeakTail).
/// Since 03-08 every @@ISSUE line then ends with the issue's impact (D-22, D-23):
/// " lots=<n> units=<n> orders=<n> more=<n> dlen=<n> jlen=<n>" (see IssueImpactTail).
ClassMethod Report() As %Status
{
    set sc=..DoReport()
    if $$$ISERR(sc) do ..Out("@@REPORT-ERROR "_$system.Status.GetErrorText(sc))
    quit sc
}

/// " peak=<RH> peakh=<hour> ce=<count>" for a ZoneState or Request row: the RH with three decimals and the
/// hour, "-" when empty, and the count (0 when empty).
ClassMethod PeakTail(peak As %String, hour As %String, episodes As %String) As %String
{
    quit " peak="_..Dash($select(peak="":"",1:$justify(peak,0,3)))_" peakh="_..Dash(hour)_" ce="_+episodes
}

/// " peak=<RH> peakh=<MM-DDThh:00Z> ce=<count>" read from the PEAK part of an issue's issueData
/// (BasketRisk.Issue.Details, which also reads the sentences and the old short JSON). The details name
/// no year, so peakh has none. Details without a PEAK part print peak=- peakh=- ce=0 (the zone never reached
/// critical). A text that cannot be read prints three dashes and never stops the report.
ClassMethod IssuePeakTail(data As %String) As %String
{
    set peak="-",hour="-",episodes="-"
    try {
        if $isobject(data) {
            do data.Rewind()
            set data=data.Read(32000)
        }
        if ##class(BasketRisk.Issue.Details).Read(data,.parts) {
            set part=parts.peak
            if part="" {
                set episodes=0
            } else {
                // "▸ PEAK: 72.3% on Nov 22 10:00, 3 critical episodes"
                set peak=$piece($piece(part,"PEAK: ",2),"%",1)
                set on=$piece($piece(part," on ",2),",",1)
                set month=$listfind($listfromstring(##class(BasketRisk.Issue.Details).#MONTHS),$piece(on," ",1))
                set hour=$translate($justify(month,2)," ","0")_"-"_$translate($justify($piece(on," ",2),2)," ","0")_"T"_$piece(on," ",3)_"Z"
                set episodes=+$piece(part,", ",2)
            }
        }
    } catch ex {
        set peak="-",hour="-",episodes="-"
    }
    quit " peak="_peak_" peakh="_hour_" ce="_episodes
}

/// " lots=<n> units=<n> orders=<n> more=<n> dlen=<n> jlen=<n>" of an issue: the exposed lots, their
/// units, the affected orders and the basket and store rows left out, read from the parts of the
/// issueData (all four "-" when it cannot be read or has no counts), then the lengths of the stored
/// description (dlen) and issueData (jlen); the SCO limits are 128 and 512. The text is parsed as data,
/// never executed, and a bad value never stops the report.
ClassMethod IssueImpactTail(data As %String, description As %String) As %String
{
    set (lots,units,orders,more)="-",text=""
    try {
        if $isobject(data) {
            do data.Rewind()
            set text=data.Read(32000)
        } else {
            set text=data
        }
        if ##class(BasketRisk.Issue.Details).Read(text,.parts),parts.counts'="" {
            // "▸ EXPOSED: 15 lots, 11,563 units ▸ ORDERS AT RISK: 29"
            set counts=parts.counts
            set lots=+$piece(counts,"EXPOSED: ",2)
            set units=+$translate($piece($piece(counts,", ",2)," unit",1),",")
            set orders=+$piece(counts,"ORDERS AT RISK: ",2)
            set more=parts.more
        }
    } catch ex {
        set (lots,units,orders,more)="-"
    }
    quit " lots="_lots_" units="_units_" orders="_orders_" more="_more_" dlen="_$length(description)_" jlen="_$length(text)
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
    set sc=stmt.%Prepare("SELECT ZoneId, ""Level"", AppliedLevel, HoursAlert, HoursCritical, HoursBelow, LastHour, LastRh, IssueUid, PeakRh, PeakHour, CriticalEpisodes FROM BasketRisk_Humidity.ZoneState ORDER BY ZoneId")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute()
    while rs.%Next() {
        set rh=rs.%Get("LastRh")
        do ..Out("@@ZONE "_rs.%Get("ZoneId")_" level="_..Dash(rs.%Get("Level"))_" applied="_..Dash(rs.%Get("AppliedLevel"))_" ha="_rs.%Get("HoursAlert")_" hc="_rs.%Get("HoursCritical")_" hb="_rs.%Get("HoursBelow")_" last="_..Dash(rs.%Get("LastHour"))_" rh="_..Dash($select(rh="":"",1:$justify(rh,0,3)))_" uid="_..Dash(rs.%Get("IssueUid"))_..PeakTail(rs.%Get("PeakRh"),rs.%Get("PeakHour"),rs.%Get("CriticalEpisodes")))
    }

    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT uid, issueRegion, status, severity, urgency, source, impactedObjectId, issueData, description FROM SC_Data.Issue WHERE uid %STARTSWITH ? ORDER BY uid")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute(prefix)
    while rs.%Next() {
        do ..Out("@@ISSUE "_rs.%Get("uid")_" region="_..Dash(rs.%Get("issueRegion"))_" status="_..Dash(rs.%Get("status"))_" severity="_..Dash(rs.%Get("severity"))_" urgency="_..Dash(rs.%Get("urgency"))_" source="_..Dash(rs.%Get("source"))_" lot="_..Dash(rs.%Get("impactedObjectId"))_..IssuePeakTail(rs.%Get("issueData"))_..IssueImpactTail(rs.%Get("issueData"),rs.%Get("description")))
    }

    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT issueRegion, COUNT(*) AS n FROM SC_Data.Issue WHERE uid %STARTSWITH ? GROUP BY issueRegion HAVING COUNT(*) > 1")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute(prefix)
    while rs.%Next() {
        do ..Out("@@DUP "_..Dash(rs.%Get("issueRegion"))_" "_rs.%Get("n"))
    }

    // the requests the Operation received since its last reset. The message header names the target, so
    // requests to another host of the same type (the temporary items of scripts/run_eval.sh) are not
    // counted and do not move the reset.
    set operation="BasketRisk.Issue.Operation"
    set sent=" AND EXISTS (SELECT 1 FROM Ens.MessageHeader h WHERE h.MessageBodyId = r.ID AND h.MessageBodyClassName = ? AND h.TargetConfigName = ?)"
    set lastReset=0
    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT MAX(r.ID) FROM BasketRisk_Issue.Request r WHERE r.""Action"" = ?"_sent)
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute("reset","BasketRisk.Issue.Request",operation)
    if rs.%Next() set lastReset=+rs.%GetData(1)
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"request SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set stmt=##class(%SQL.Statement).%New()
    set sc=stmt.%Prepare("SELECT r.ID, r.ZoneId, r.""Action"", r.""Level"", r.""Hour"", r.PeakRh, r.PeakHour, r.CriticalEpisodes FROM BasketRisk_Issue.Request r WHERE r.ID > ? AND r.""Action"" <> ?"_sent_" ORDER BY r.ID")
    if $$$ISERR(sc) quit sc
    set rs=stmt.%Execute(lastReset,"reset","BasketRisk.Issue.Request",operation)
    while rs.%Next() {
        do ..Out("@@REQ "_rs.%Get("ID")_" "_..Dash(rs.%Get("ZoneId"))_" "_..Dash(rs.%Get("Action"))_" "_..Dash(rs.%Get("Level"))_" "_..Dash(rs.%Get("Hour"))_..PeakTail(rs.%Get("PeakRh"),rs.%Get("PeakHour"),rs.%Get("CriticalEpisodes")))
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
