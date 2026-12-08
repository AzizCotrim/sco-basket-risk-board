Include Ensemble

/// Driver of the evaluation run (EVAL-01, 06-CONTEXT D-14 and D-24): a business service without an
/// adapter that hands one hourly sample to BasketRisk.TestSupport.EvalProcess and waits for the answer,
/// and the classmethods that add and remove the three temporary items EvalTest.* of the production.
/// scripts/run_eval.sh calls them; nothing else does.
///
/// The production is edited through the Ens.Config object API and saved with %Save only: the production
/// class is never rewritten or recompiled. The three real BasketRisk hosts are not touched.
Class BasketRisk.TestSupport.EvalService Extends Ens.BusinessService
{

Parameter SETTINGS = "TargetConfigName:Basic";

/// Config name of this service in the production.
Parameter SERVICE = "EvalTest.Humidity.Service";

/// Config name of the evaluation Process.
Parameter PROCESS = "EvalTest.Humidity.Process";

/// "Today" of the samples, the demo date of the brief. It selects the exposed lots, not the level.
Parameter ASOF = "2026-12-11";

/// Seconds one sample may take through the chain.
Parameter SYNCTIMEOUT = 90;

/// The host that evaluates the samples.
Property TargetConfigName As Ens.DataType.ConfigName [ InitialExpression = "EvalTest.Humidity.Process" ];

/// Forwards the sample and returns when the Process answered, so the whole chain is done.
Method OnProcessInput(pInput As BasketRisk.Humidity.Sample, Output pOutput As BasketRisk.Humidity.SampleResponse) As %Status
{
    quit ..SendRequestSync(..TargetConfigName,pInput,.pOutput,..#SYNCTIMEOUT)
}

/// Sends one hour through the production. hour is written like 2026-12-11T01:00. Prints
/// "@@SENT ok" only when the Process evaluated the zone and its action, if any, was applied; otherwise
/// "@@SENT error <text>".
ClassMethod Send(hour As %String, tempOut As %Double, dewOut As %Double, reset As %Boolean) As %Status
{
    set sample=##class(BasketRisk.Humidity.Sample).%New()
    set sample.Hour=hour
    set sample.TempOut=tempOut
    set sample.DewPointOut=dewOut
    set sample.Reset=reset
    set sample.AsOf=..#ASOF
    set sample.Mode="replay"
    set sc=##class(Ens.Director).CreateBusinessService(..#SERVICE,.service)
    if $$$ISOK(sc) set sc=service.ProcessInput(sample,.answer)
    if $$$ISOK(sc),'$isobject($get(answer)) set sc=$$$ERROR($$$GeneralError,"no answer from the Process")
    if $$$ISOK(sc),answer.Pending||answer.NotEvaluated set sc=$$$ERROR($$$GeneralError,"the Process answered pending="_+answer.Pending_" notEvaluated="_+answer.NotEvaluated)
    write !,"@@SENT ",$select($$$ISOK(sc):"ok",1:"error "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  ")),!
    quit sc
}

/// The three items as $listbuild(config name, class, pool size), receiver first.
ClassMethod Items() As %List
{
    // the service has no adapter: pool 0, no job of its own
    quit $listbuild($listbuild(##class(BasketRisk.TestSupport.EvalProcess).#OPERATION,"BasketRisk.TestSupport.EvalOperation",1),$listbuild(..#PROCESS,"BasketRisk.TestSupport.EvalProcess",1),$listbuild(..#SERVICE,"BasketRisk.TestSupport.EvalService",0))
}

/// Adds the three items disabled, with the wiring service to Process to Operation, then enables them
/// through the director. Needs the running SCO production. Prints "@@ADD ok" or "@@ADD error <text>".
ClassMethod AddItems() As %Status
{
    set sc=..DoAddItems()
    write !,"@@ADD ",$select($$$ISOK(sc):"ok",1:"error "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  ")),!
    quit sc
}

ClassMethod DoAddItems() As %Status
{
    if '##class(BasketRisk.Setup.Production).IsRunning() quit $$$ERROR($$$GeneralError,"the SCO production is not running")
    set sc=..DoRemoveItems()
    if $$$ISERR(sc) quit sc
    set prod=##class(Ens.Config.Production).%OpenId(##class(BasketRisk.Setup.Production).#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"production not found")
    set items=..Items()
    for i=1:1:$listlength(items) {
        set one=$list(items,i)
        set item=##class(Ens.Config.Item).%New()
        set item.Name=$list(one,1)
        set item.ClassName=$list(one,2)
        set item.PoolSize=$list(one,3)
        set item.Enabled=0
        set item.Comment="temporary item of scripts/run_eval.sh"
        if item.Name=..#PROCESS do ##class(BasketRisk.Setup.Production).AddSetting(item,"TargetConfigName","Host",##class(BasketRisk.TestSupport.EvalProcess).#OPERATION)
        if item.Name=..#SERVICE do ##class(BasketRisk.Setup.Production).AddSetting(item,"TargetConfigName","Host",..#PROCESS)
        set sc=prod.Items.Insert(item)
        if $$$ISERR(sc) quit
        // referenced until the save, as in BasketRisk.Setup.Production.AddDefaults
        set held(i)=item
    }
    if $$$ISERR(sc) quit sc
    set sc=prod.%Save()
    if $$$ISERR(sc) quit sc
    for i=1:1:$listlength(items) {
        set sc=##class(Ens.Director).EnableConfigItem($list($list(items,i),1),1,0)
        if $$$ISERR(sc) quit
    }
    if $$$ISERR(sc) quit sc
    quit ##class(BasketRisk.Setup.Production).ApplyWith("Ens.Director")
}

/// Disables and removes exactly the three items; an absent item is skipped. Prints "@@REMOVE ok" or
/// "@@REMOVE error <text>".
ClassMethod RemoveItems() As %Status
{
    set sc=..DoRemoveItems()
    write !,"@@REMOVE ",$select($$$ISOK(sc):"ok",1:"error "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  ")),!
    quit sc
}

ClassMethod DoRemoveItems() As %Status
{
    set production=##class(BasketRisk.Setup.Production).#PRODUCTION
    set items=..Items()
    set prod=##class(Ens.Config.Production).%OpenId(production)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"production not found")
    set sc=$$$OK,changed=0
    // sender first, so nothing is sent to a stopped host
    for i=$listlength(items):-1:1 {
        set name=$list($list(items,i),1)
        set item=prod.FindItemByConfigName(name)
        if '$isobject(item)||'item.Enabled continue
        set sc=##class(Ens.Director).EnableConfigItem(name,0,0)
        if $$$ISERR(sc) quit
        set changed=1
    }
    if $$$ISERR(sc) quit sc
    if changed {
        set sc=##class(BasketRisk.Setup.Production).ApplyWith("Ens.Director")
        if $$$ISERR(sc) quit sc
    }
    // read again: the director saved the production while this object was open
    kill prod,item
    set prod=##class(Ens.Config.Production).%OpenId(production,,.sc)
    if '$isobject(prod) quit sc
    set sc=prod.%Reload()
    if $$$ISERR(sc) quit sc
    set removed=0
    for i=1:1:$listlength(items) {
        set item=prod.FindItemByConfigName($list($list(items,i),1))
        if '$isobject(item) continue
        do prod.RemoveItem(item)
        set removed=removed+1
    }
    if 'removed quit $$$OK
    set sc=prod.%Save()
    if $$$ISERR(sc) quit sc
    quit ##class(BasketRisk.Setup.Production).ApplyWith("Ens.Director")
}

/// Deletes the evaluation issues, through the reset of the Operation limited to its prefix, and the
/// evaluation state row. Prints "@@CLEAN ok <message>" or "@@CLEAN error <text>".
ClassMethod CleanData() As %Status
{
    set request=##class(BasketRisk.Issue.Request).%New()
    set request.Action="reset"
    do ##class(BasketRisk.Issue.Operation).Apply(request,.response,##class(BasketRisk.TestSupport.EvalOperation).#UIDPREFIX,##class(BasketRisk.TestSupport.EvalOperation).#SOURCE,"")
    set sc=##class(BasketRisk.TestSupport.EvalProcess).ResetState()
    set ok=response.Ok&&$$$ISOK(sc)
    write !,"@@CLEAN ",$select(ok:"ok ",1:"error "),response.Message,$select($$$ISERR(sc):" "_$system.Status.GetErrorText(sc),1:""),!
    quit $select(ok:$$$OK,1:$$$ERROR($$$GeneralError,"evaluation cleanup failed"))
}

}
