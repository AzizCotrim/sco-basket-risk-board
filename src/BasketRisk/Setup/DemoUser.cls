/// The IRIS account behind the public demo (D-08, D-26). The reverse proxy checks the published login and
/// forwards each request with the login of this account, whose password is generated on the machine and
/// never printed. The account holds the two SCO read roles and nothing else. Used by scripts/demo_up.sh
/// only; installing the app creates no account.
Class BasketRisk.Setup.DemoUser Extends %RegisteredObject
{

/// The roles of the account, no more and no fewer: the SCO read API and the KPI read.
Parameter ROLES = "SC_SC_API_RO,SC_SC_KPI_Select";

/// The namespace of the account.
Parameter HOMENAMESPACE = "SC";

/// The accepted account names.
Parameter NAMEPATTERN = "[A-Za-z][A-Za-z0-9_.\-]{2,31}";

/// Creates the account when it does not exist, or sets its password when it exists as this method creates
/// it. Idempotent. An existing account that differs (roles, escalation roles, enabled, namespace, password
/// expiry) is an error naming the first difference, and nothing of it is changed.
///
/// The password is the first line of passwordFile, which is deleted after it is read. Prints
/// "@@DEMO-USER-OK name=<name> roles=<roles>" or "@@DEMO-USER-ERROR <text>", never the password.
ClassMethod Ensure(name As %String, passwordFile As %String) As %Status
{
    set sc=$$$OK
    try {
        if '$match(name,..#NAMEPATTERN) {
            set sc=$$$ERROR($$$GeneralError,"not an accepted account name")
        }
        if $$$ISOK(sc) set sc=..TakePassword(passwordFile,.password)
        if $$$ISOK(sc) set sc=..Apply(name,password)
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISOK(sc) {
        write !,"@@DEMO-USER-OK name=",name," roles=",..#ROLES,!
    } else {
        write !,"@@DEMO-USER-ERROR ",$translate($system.Status.GetErrorText(sc),$char(13,10),"  "),!
    }
    quit sc
}

/// Reads the first line of the file into password and deletes the file.
ClassMethod TakePassword(file As %String, Output password As %String) As %Status [ Private ]
{
    set password=""
    if (file="")||('##class(%File).Exists(file)) quit $$$ERROR($$$GeneralError,"missing password file")
    set stream=##class(%Stream.FileCharacter).%New()
    set sc=stream.LinkToFile(file)
    if $$$ISERR(sc) quit sc
    set password=$zstrip(stream.ReadLine(),"<>C")
    kill stream
    if '##class(%File).Delete(file) quit $$$ERROR($$$GeneralError,"the password file could not be deleted")
    if password="" quit $$$ERROR($$$GeneralError,"the password file is empty")
    quit $$$OK
}

/// Creates the account or, when it is already as wanted, sets its password.
ClassMethod Apply(name As %String, password As %String) As %Status [ Private ]
{
    set sc=..Read(name,.exists,.have)
    if $$$ISERR(sc) quit sc
    // read before the switch to %SYS, where the parameters of this class are not visible
    set roles=..#ROLES,home=..#HOMENAMESPACE
    if exists {
        set difference=..Difference(.have)
        if difference'="" quit $$$ERROR($$$GeneralError,"account "_name_" exists with "_difference)
    }
    new $namespace
    set $namespace="%SYS"
    if exists {
        set props("Password")=password
        quit ##class(Security.Users).Modify(name,.props)
    }
    set sc=##class(Security.Users).Create(name,roles,password)
    if $$$ISERR(sc) quit sc
    set props("NameSpace")=home
    set props("Enabled")=1
    set props("PasswordNeverExpires")=1
    set props("ChangePassword")=0
    set props("Comment")="BasketRisk public demo, read only (D-08)"
    quit ##class(Security.Users).Modify(name,.props)
}

/// Whether the account exists and, when it does, its security properties.
ClassMethod Read(name As %String, Output exists As %Boolean, Output have) As %Status [ Private ]
{
    new $namespace
    set $namespace="%SYS"
    set exists=##class(Security.Users).Exists(name)
    quit $select(exists:##class(Security.Users).Get(name,.have),1:$$$OK)
}

/// The first way in which an existing account differs from the one Ensure creates, or "".
ClassMethod Difference(ByRef have) As %String [ Private ]
{
    if ..Sorted($get(have("Roles")))'=..Sorted(..#ROLES) {
        quit "roles "_$get(have("Roles"))_" instead of "_..#ROLES
    }
    if $get(have("EscalationRoles"))'="" quit "escalation roles "_have("EscalationRoles")_" instead of none"
    if '$get(have("Enabled")) quit "the account disabled"
    if $zconvert($get(have("NameSpace")),"U")'=..#HOMENAMESPACE {
        quit "namespace "_$get(have("NameSpace"))_" instead of "_..#HOMENAMESPACE
    }
    if '$get(have("PasswordNeverExpires")) quit "a password that expires"
    quit ""
}

/// A comma list without empty or repeated items, in collating order.
ClassMethod Sorted(list As %String) As %String
{
    for i=1:1:$length(list,",") {
        set item=$zstrip($piece(list,",",i),"<>W")
        if item'="" set found(item)=""
    }
    set item="",out=""
    for {
        set item=$order(found(item))
        quit:item=""
        set out=out_$select(out="":"",1:",")_item
    }
    quit out
}

}
