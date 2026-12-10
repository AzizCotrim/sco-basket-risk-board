/// The web application of the Lot API, created by code so that no Portal click is needed and the
/// bootstrap can call it (D-20, D-23). Password authentication only, no anonymous access (D-21). The
/// only role it adds is conditional, the one the SCO read APIs use: a user who has SC_SC_API_RO also
/// gets SC_SC_Dictionary_Select while using it. No user, role or grant is created (D-22).
///
/// The dispatch class is BasketRiskFront.Lots, the front class that gives a browser its password dialog and
/// the interactive documentation under /docs. It is compiled by the Lot API setup, not by compile.sh, and
/// must exist before this method runs. Upgrading an application created with the former dispatch class
/// BasketRisk.API.Lots is not done here yet (D-15, plan 07-03).
Class BasketRisk.Setup.WebApp Extends %RegisteredObject
{

/// Path of the web application.
Parameter NAME = "/api/SC/basketrisk/v1";

/// Creates the web application when it does not exist. Idempotent. An existing application whose
/// NameSpace, DispatchClass, AutheEnabled, Enabled or MatchRoles differs is an error naming the first
/// property that differs: it is never silently rewritten.
ClassMethod Ensure(name As %String = {..#NAME}) As %Status
{
    // everything is gathered before the switch to %SYS, where the classes of this namespace are not
    set props("NameSpace")="SC"
    set props("DispatchClass")="BasketRiskFront.Lots"
    set props("AutheEnabled")=32
    set props("Enabled")=1
    set props("MatchRoles")="SC_SC_API_RO:SC_SC_Dictionary_Select"
    set compare=$listbuild("NameSpace","DispatchClass","AutheEnabled","Enabled","MatchRoles")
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
            for i=1:1:$listlength(compare) {
                set property=$list(compare,i)
                if $get(have(property))'=props(property) {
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

/// Ensure for the Lot API, with one marker line: "@@WEBAPP-OK <name>" or "@@WEBAPP-ERROR <text>".
ClassMethod Install() As %Status
{
    set sc=..Ensure()
    if $$$ISOK(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@WEBAPP-OK "_..#NAME)
    } else {
        do ##class(BasketRisk.Setup.Production).Out("@@WEBAPP-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
    }
    quit sc
}

}
