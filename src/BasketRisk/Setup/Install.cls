/// What the IPM package basket-risk-board runs inside IRIS (module.xml, D-03, D-27).
///
/// The setup classes it calls only add what is missing and report, without rewriting, anything that
/// differs. So the package can be loaded again at any time, and a load that stopped half way is completed
/// by loading it again. No production host is switched on here: that is a separate step.
Class BasketRisk.Setup.Install Extends %RegisteredObject
{

/// The app setup that needs no loaded data. dir is the directory the package copies its files to.
/// Prints "@@INSTALL-APP-OK steps=<list>" after the last step, or returns the status of the failed step.
ClassMethod App(dir As %String) As %Status
{
    set sc=##class(BasketRisk.Setup.WebApp).Install()
    if $$$ISERR(sc) quit sc
    do ##class(BasketRisk.Setup.Production).Out("@@INSTALL-APP-OK steps=webapp")
    quit $$$OK
}

}
