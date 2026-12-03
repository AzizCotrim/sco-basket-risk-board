/// One production update per change, reported and not retried, for Apply, Enable and several
/// settings at once (gap G-02-3, debug session humidity-replay-not-advancing, author answer Q1 in
/// 02-NOTES.md).
///
/// This class is also the test double for Ens.Director: it has the three class methods that
/// BasketRisk.Setup.Production calls (UpdateProduction, ProductionNeedsUpdate, EnableConfigItem), and
/// they record what they were asked under the process-private global ^||BasketRiskFakeDirector. The
/// tests call ApplyWith and EnableWith with this class as the director; no test calls Apply, Enable,
/// SetSetting, SetSettings or Install, because those act on the running production.
Class BasketRisk.Test.ProductionTest Extends %UnitTest.TestCase
{

/// The fake director starts empty in every test.
Method OnBeforeOneTest(testname As %String) As %Status
{
    kill ^||BasketRiskFakeDirector
    quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    kill ^||BasketRiskFakeDirector
    quit $$$OK
}

/// Double of Ens.Director.UpdateProduction: counts the calls, keeps the arguments, answers what the
/// test put under "answer" (OK by default).
ClassMethod UpdateProduction(pTimeout As %Numeric = 10, pForce As %Boolean = 0, pCalledByScheduleHandler As %Boolean = 0) As %Status
{
    set ^||BasketRiskFakeDirector("calls")=$get(^||BasketRiskFakeDirector("calls"))+1
    set ^||BasketRiskFakeDirector("timeout")=pTimeout
    set ^||BasketRiskFakeDirector("force")=pForce
    quit $get(^||BasketRiskFakeDirector("answer"),$$$OK)
}

/// Double of Ens.Director.ProductionNeedsUpdate: pending when the test put 1 under "pending".
ClassMethod ProductionNeedsUpdate(Output pReason As %String, pQuickLock As %Boolean = 0) As %Boolean
{
    set pReason=$get(^||BasketRiskFakeDirector("reason"))
    quit +$get(^||BasketRiskFakeDirector("pending"))
}

/// Double of Ens.Director.EnableConfigItem: records name, enable and doUpdate in call order.
ClassMethod EnableConfigItem(pConfigItemName As %String, pEnable As %Boolean = 1, pDoUpdate As %Boolean = 1) As %Status
{
    set n=$get(^||BasketRiskFakeDirector("enables"))+1
    set ^||BasketRiskFakeDirector("enables")=n
    set ^||BasketRiskFakeDirector("enable",n)=$listbuild(pConfigItemName,pEnable,pDoUpdate)
    quit $get(^||BasketRiskFakeDirector("enableAnswer",pConfigItemName),$$$OK)
}

/// A successful update with nothing pending is one call of APPLYUPDATETIMEOUT seconds, no force.
Method TestApplyOneCallOnSuccess()
{
    set sc=##class(BasketRisk.Setup.Production).ApplyWith("BasketRisk.Test.ProductionTest")
    do $$$AssertTrue($$$ISOK(sc),"ApplyWith is OK when the update is OK and nothing is pending")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("calls")),1,"exactly one UpdateProduction call")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("timeout")),##class(BasketRisk.Setup.Production).#APPLYUPDATETIMEOUT,"the call uses APPLYUPDATETIMEOUT")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("timeout")),120,"the timeout is 120 s")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("force")),0,"the call does not force")
}

/// The real Ensemble error and the pending reason are reported, and nothing is retried.
Method TestApplyReportsJobNotStopped()
{
    set reason="1 new job for config item 'BasketRisk.Humidity.Process' needs to be started."
    set ^||BasketRiskFakeDirector("answer")=$system.Status.Error("<Ens>ErrJobNotStopped","1755",120)
    set ^||BasketRiskFakeDirector("pending")=1
    set ^||BasketRiskFakeDirector("reason")=reason
    set sc=##class(BasketRisk.Setup.Production).ApplyWith("BasketRisk.Test.ProductionTest")
    do $$$AssertTrue($$$ISERR(sc),"ApplyWith returns an error")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["ErrJobNotStopped","the text carries the Ensemble error")
    do $$$AssertTrue(text[reason,"the text carries the pending reason")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("calls")),1,"exactly one call, no retry")
}

/// An OK update that leaves a change pending is still reported, with one call.
Method TestApplyReportsStillPending()
{
    set reason="1 new job for config item 'BasketRisk.Issue.Operation' needs to be started."
    set ^||BasketRiskFakeDirector("pending")=1
    set ^||BasketRiskFakeDirector("reason")=reason
    set sc=##class(BasketRisk.Setup.Production).ApplyWith("BasketRisk.Test.ProductionTest")
    do $$$AssertTrue($$$ISERR(sc),"a pending update is an error")
    do $$$AssertTrue($system.Status.GetErrorText(sc)[reason,"the text carries the pending reason")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("calls")),1,"exactly one call, no retry")
}

/// 120 s stays above one full Service cycle: CallInterval 30 + Weather TIMEOUT 15 + Service SYNCTIMEOUT 30
/// = 75 s, so a stop request that reaches the Service during a cycle is still pending when it checks.
Method TestApplyTimeoutAboveOneCycle()
{
    set apply=##class(BasketRisk.Setup.Production).#APPLYUPDATETIMEOUT
    set sync=##class(BasketRisk.Humidity.Service).#SYNCTIMEOUT
    set http=##class(BasketRisk.Humidity.Weather).#TIMEOUT
    do $$$AssertEquals(apply,120,"APPLYUPDATETIMEOUT is 120 s")
    do $$$AssertEquals(sync,30,"SYNCTIMEOUT is 30 s")
    set interval=""
    set defaults=##class(BasketRisk.Setup.Production).Defaults("BasketRisk.Humidity.Service")
    for i=1:1:$listlength(defaults) {
        set one=$list(defaults,i)
        if ($list(one,1)="Adapter")&&($list(one,2)="CallInterval") set interval=$list(one,3)
    }
    do $$$AssertEquals(interval,30,"the default CallInterval is 30 s")
    do $$$AssertTrue(apply>(interval+http+sync),"120 s is above one cycle of "_(interval+http+sync)_" s")
    // the saved configuration, read only, never saved
    set saved=""
    set prod=##class(Ens.Config.Production).%OpenId(##class(BasketRisk.Setup.Production).#PRODUCTION)
    if $isobject(prod) {
        set item=prod.FindItemByConfigName("BasketRisk.Humidity.Service")
        if $isobject(item) {
            set setting=##class(BasketRisk.Setup.Production).FindSetting(item,"CallInterval","Adapter")
            if $isobject(setting) set saved=setting.Value
        }
    }
    if saved="" {
        do $$$LogMessage("no saved CallInterval for the Service, only the default was checked")
    } else {
        do $$$AssertTrue(apply>(saved+http+sync),"120 s is above one cycle with the saved CallInterval "_saved)
    }
}

/// Enabling saves the flags Operation, Process, Service and disabling the reverse, each without an
/// update of its own, and never runs an update (Q1).
Method TestEnableOrderWithoutUpdate()
{
    set sc=##class(BasketRisk.Setup.Production).EnableWith(1,"BasketRisk.Test.ProductionTest")
    do $$$AssertTrue($$$ISOK(sc),"EnableWith(1) is OK")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("enables")),3,"three EnableConfigItem calls when enabling")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("enable",1)),$listbuild("BasketRisk.Issue.Operation",1,0),"first the Operation, enable 1, no update")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("enable",2)),$listbuild("BasketRisk.Humidity.Process",1,0),"then the Process, enable 1, no update")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("enable",3)),$listbuild("BasketRisk.Humidity.Service",1,0),"then the Service, enable 1, no update")
    do $$$AssertEquals(+$get(^||BasketRiskFakeDirector("calls")),0,"no UpdateProduction call when enabling")
    kill ^||BasketRiskFakeDirector
    set sc=##class(BasketRisk.Setup.Production).EnableWith(0,"BasketRisk.Test.ProductionTest")
    do $$$AssertTrue($$$ISOK(sc),"EnableWith(0) is OK")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("enables")),3,"three EnableConfigItem calls when disabling")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("enable",1)),$listbuild("BasketRisk.Humidity.Service",0,0),"first the Service, enable 0, no update")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("enable",2)),$listbuild("BasketRisk.Humidity.Process",0,0),"then the Process, enable 0, no update")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("enable",3)),$listbuild("BasketRisk.Issue.Operation",0,0),"then the Operation, enable 0, no update")
    do $$$AssertEquals(+$get(^||BasketRiskFakeDirector("calls")),0,"no UpdateProduction call when disabling")
}

/// The first error stops the loop and names the item; the Service is not touched.
Method TestEnableStopsOnError()
{
    set ^||BasketRiskFakeDirector("enableAnswer","BasketRisk.Humidity.Process")=$$$ERROR($$$GeneralError,"boom")
    set sc=##class(BasketRisk.Setup.Production).EnableWith(1,"BasketRisk.Test.ProductionTest")
    do $$$AssertTrue($$$ISERR(sc),"EnableWith returns an error")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["BasketRisk.Humidity.Process","the error names the Process")
    do $$$AssertTrue(text["boom","the error carries the director's text")
    do $$$AssertEquals($get(^||BasketRiskFakeDirector("enables")),2,"the Service was never called")
    do $$$AssertEquals(+$get(^||BasketRiskFakeDirector("calls")),0,"no UpdateProduction call")
}

/// A setting that exists is updated in place, a new one is added.
Method TestPutSettingsUpdatesAndAdds()
{
    set item=##class(Ens.Config.Item).%New()
    do ##class(BasketRisk.Setup.Production).AddSetting(item,"Today","Host","2026-12-11")
    set settings=$listbuild($listbuild("Adapter","CallInterval","1"),$listbuild("Host","Today","2026-11-26"))
    set sc=##class(BasketRisk.Setup.Production).PutSettings(item,settings)
    do $$$AssertTrue($$$ISOK(sc),"PutSettings is OK")
    do $$$AssertEquals(item.Settings.Count(),2,"two settings, Today was updated and not duplicated")
    set today=##class(BasketRisk.Setup.Production).FindSetting(item,"Today","Host")
    set interval=##class(BasketRisk.Setup.Production).FindSetting(item,"CallInterval","Adapter")
    do $$$AssertTrue($isobject(today),"Host Today is there")
    do $$$AssertTrue($isobject(interval),"Adapter CallInterval is there")
    if $isobject(today) do $$$AssertEquals(today.Value,"2026-11-26","Today has the new value")
    if $isobject(interval) do $$$AssertEquals(interval.Value,"1","CallInterval was added")
}

/// Bad input is refused as a whole: every element is checked before any change.
Method TestPutSettingsRefusesBadInput()
{
    set item=##class(Ens.Config.Item).%New()
    do ##class(BasketRisk.Setup.Production).AddSetting(item,"Today","Host","2026-12-11")
    set before=..Snapshot(item)
    set bad=$listbuild("empty list",
        "",
        "an element with two parts",
        $listbuild($listbuild("Host","Today")),
        "a target other than Host or Adapter",
        $listbuild($listbuild("Production","Today","2026-11-26")),
        "an empty name",
        $listbuild($listbuild("Host","","2026-11-26")),
        "a valid first element and an invalid second one",
        $listbuild($listbuild("Host","Today","2026-11-26"),$listbuild("Host","Bad Name","1")))
    for i=1:2:$listlength(bad) {
        set sc=##class(BasketRisk.Setup.Production).PutSettings(item,$list(bad,i+1))
        do $$$AssertTrue($$$ISERR(sc),$list(bad,i)_" is refused")
        do $$$AssertEquals(..Snapshot(item),before,$list(bad,i)_" leaves the settings as they were")
    }
}

/// An item with no job counts 0 and leaves status, detail and state empty (read only, G-02-3).
Method TestJobsUnknownItemIsZero()
{
    set status="x",detail="x",state="x"
    set n=##class(BasketRisk.Setup.Production).Jobs("BasketRisk.Test.NoSuchItem",.status,.detail,.state)
    do $$$AssertEquals(n,0,"an item without a job has 0 jobs")
    do $$$AssertEquals(status,"","the status is empty")
    do $$$AssertEquals(detail,"","the detail is empty")
    do $$$AssertEquals(state,"","the state is empty")
}

/// Double of BasketRisk.Setup.Production.Defaults: one probe setting per item, with a name no host has.
ClassMethod Defaults(item As %String) As %List
{
    quit $listbuild($listbuild("Host","BasketRiskProbe",item))
}

/// A default added to an item that already exists is still on the item when the caller saves (03-08:
/// an upgrade install lost the Operation's OrderWindowDays). Opens the saved production and changes it
/// in memory only: it is never saved. An item that is not installed yet is inserted by AddDefaults and
/// would keep its setting anyway, so that case is logged.
Method TestAddDefaultsKeepsSettingsOnExistingItems()
{
    set prod=##class(Ens.Config.Production).%OpenId(##class(BasketRisk.Setup.Production).#PRODUCTION)
    do $$$AssertTrue($isobject(prod),"the production opens")
    quit:'$isobject(prod)
    set items=##class(BasketRisk.Setup.Production).Items()
    for i=1:1:$listlength(items) {
        if '$isobject(prod.FindItemByConfigName($list(items,i))) do $$$LogMessage($list(items,i)_" is not installed, the existing item case is not covered for it")
    }
    set sc=##class(BasketRisk.Setup.Production).AddDefaults(prod,.held,"BasketRisk.Test.ProductionTest")
    do $$$AssertTrue($$$ISOK(sc),"AddDefaults is OK")
    for i=1:1:$listlength(items) {
        set name=$list(items,i)
        set item=prod.FindItemByConfigName(name)
        do $$$AssertTrue($isobject(item),name_" is on the production")
        if '$isobject(item) continue
        set probe=##class(BasketRisk.Setup.Production).FindSetting(item,"BasketRiskProbe","Host")
        do $$$AssertTrue($isobject(probe),name_" keeps the added default until the save")
        set probe="",item=""
    }
}

/// The expiry window is a Basic Integer setting of the Operation with the author's default 21 (D-05),
/// and Defaults installs it next to the 7-day order window.
Method TestExpiryWindowSetting()
{
    set settings=","_##class(BasketRisk.Issue.Operation).#SETTINGS_","
    do $$$AssertTrue(settings[",ExpiryWindowDays:Basic,","ExpiryWindowDays is a Basic setting")
    do $$$AssertTrue(settings[",OrderWindowDays:Basic,","OrderWindowDays is still a Basic setting")

    set property=##class(%Dictionary.CompiledProperty).%OpenId("BasketRisk.Issue.Operation||ExpiryWindowDays")
    do $$$AssertTrue($isobject(property),"the compiled class has the ExpiryWindowDays property")
    if $isobject(property) {
        do $$$AssertEquals(property.Type,"%Library.Integer","ExpiryWindowDays is an integer")
        do $$$AssertEquals(property.InitialExpression,21,"the compiled default is 21 days")
    }

    set defaults=##class(BasketRisk.Setup.Production).Defaults("BasketRisk.Issue.Operation")
    do $$$AssertTrue($listfind(defaults,$listbuild("Host","ExpiryWindowDays","21"))>0,"Defaults installs ExpiryWindowDays 21")
    do $$$AssertTrue($listfind(defaults,$listbuild("Host","OrderWindowDays","7"))>0,"Defaults still installs OrderWindowDays 7")
}

/// The settings of an item as one string, to compare before and after.
ClassMethod Snapshot(item As Ens.Config.Item) As %String
{
    set text=""
    for k=1:1:item.Settings.Count() {
        set setting=item.Settings.GetAt(k)
        set text=text_"|"_setting.Target_"/"_setting.Name_"="_setting.Value
    }
    quit text
}

}
