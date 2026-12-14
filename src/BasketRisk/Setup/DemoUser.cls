/// The IRIS account behind the public demo (D-08, D-26). The demo asks the visitor for no login: the
/// reverse proxy forwards each request with the login of this account, whose password is generated on the
/// machine and never printed. The account holds the two SCO read roles and nothing else. Used by
/// scripts/demo_up.sh only; installing the app creates no account.
Class BasketRisk.Setup.DemoUser Extends %RegisteredObject
{

/// The roles of the account, no more and no fewer: the SCO read API and the KPI read.
Parameter ROLES = "SC_SC_API_RO,SC_SC_KPI_Select";

/// The namespace of the account.
Parameter HOMENAMESPACE = "SC";

/// The accepted account names.
Parameter NAMEPATTERN = "[A-Za-z][A-Za-z0-9_.\-]{2,31}";

/// The password every account of the image starts with.
Parameter SHIPPED = "SYS";

/// The globals of the Analytics result cache.
Parameter CACHEGLOBAL = "DeepSee.Cache.*";

/// Where demo mode keeps those globals: the temporary database, which every account may write.
Parameter CACHEDATABASE = "IRISTEMP";

/// Demo mode only: maps the Analytics result cache of namespace SC to the temporary database. A KPI query
/// stores its result in that cache, and the demo account may not write the SC database, so without the
/// mapping the on-time card answers "unavailable". The cache is rebuilt from the data when it is empty,
/// which it is after every start. Idempotent. A mapping to another database is an error: it is never
/// rewritten. No privilege is granted. Prints "@@DEMO-CACHE-OK global=<name> database=<name>" or
/// "@@DEMO-CACHE-ERROR <text>".
ClassMethod EnsureCacheMapping() As %Status
{
    // read before the switch to %SYS, where the parameters of this class are not visible
    set global=..#CACHEGLOBAL,database=..#CACHEDATABASE,home=..#HOMENAMESPACE
    new $namespace
    set sc=$$$OK
    try {
        set $namespace="%SYS"
        if '##class(Config.MapGlobals).Exists(home,global) {
            set props("Database")=database
            set sc=##class(Config.MapGlobals).Create(home,global,.props)
        } else {
            set sc=##class(Config.MapGlobals).Get(home,global,.have)
            if $$$ISOK(sc),$zconvert($get(have("Database")),"U")'=database {
                set sc=$$$ERROR($$$GeneralError,"global mapping "_global_" exists with a different Database: "_$get(have("Database"))_" instead of "_database)
            }
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISOK(sc) {
        write !,"@@DEMO-CACHE-OK global=",global," database=",database,!
    } else {
        write !,"@@DEMO-CACHE-ERROR ",$translate($system.Status.GetErrorText(sc),$char(13,10),"  "),!
    }
    quit sc
}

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

/// Proves that the account is read only: it exists, holds exactly the two roles and no escalation role, is
/// enabled, and neither its roles (granted roles included) nor a public permission give %All or a write on a
/// database resource other than %DB_IRISTEMP. The temporary database is accepted (author's decision):
/// SC_SC_API_RO itself and every account of an instance may write it, and it holds no data of the app.
/// Prints "@@DEMO-VERIFY-OK name=<name> roles=2 write=0" or "@@DEMO-VERIFY-ERROR <text>". Changes nothing.
ClassMethod Verify(name As %String) As %Status
{
    set sc=$$$OK
    try {
        set sc=..Read(name,.exists,.have)
        if $$$ISOK(sc),'exists set sc=$$$ERROR($$$GeneralError,"no account "_name)
        if $$$ISOK(sc) {
            if ..Sorted($get(have("Roles")))'=..Sorted(..#ROLES) {
                set sc=$$$ERROR($$$GeneralError,"account "_name_" holds roles "_$get(have("Roles"))_" instead of "_..#ROLES)
            } elseif $get(have("EscalationRoles"))'="" {
                set sc=$$$ERROR($$$GeneralError,"account "_name_" holds escalation roles "_have("EscalationRoles"))
            } elseif '$get(have("Enabled")) {
                set sc=$$$ERROR($$$GeneralError,"account "_name_" is disabled")
            }
        }
        if $$$ISOK(sc) set sc=..Writes(have("Roles"),.byRole)
        if $$$ISOK(sc) set sc=..PublicWrites(.byPublic)
        if $$$ISOK(sc),(byRole'="")||(byPublic'="") {
            set sc=$$$ERROR($$$GeneralError,"account "_name_" may write: roles ["_byRole_"] public ["_byPublic_"]")
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISOK(sc) {
        write !,"@@DEMO-VERIFY-OK name=",name," roles=",$length(..#ROLES,",")," write=0",!
    } else {
        write !,"@@DEMO-VERIFY-ERROR ",$translate($system.Status.GetErrorText(sc),$char(13,10),"  "),!
    }
    quit sc
}

/// The write privileges that a comma list of roles gives, following granted roles: "%All", or
/// "<resource> via <role>" for each database resource with W other than %DB_IRISTEMP. "" when there is none.
/// An unknown role is an error.
ClassMethod Writes(roles As %String, Output grants As %String) As %Status
{
    set grants=""
    // read before the switch to %SYS, where the parameters of this class are not visible
    set temporary="%DB_"_$zconvert(..#CACHEDATABASE,"U")
    set pending=..Sorted(roles)
    new $namespace
    set $namespace="%SYS"
    set sc=$$$OK
    for {
        quit:pending=""
        set role=$piece(pending,",",1),pending=$piece(pending,",",2,*)
        continue:role=""
        continue:$data(seen($zconvert(role,"U")))
        set seen($zconvert(role,"U"))=""
        if $zconvert(role,"U")="%ALL" {
            set grants=grants_$select(grants="":"",1:",")_"%All"
            continue
        }
        kill have
        set sc=##class(Security.Roles).Get(role,.have)
        quit:$$$ISERR(sc)
        set resources=$get(have("Resources"))
        for i=1:1:$length(resources,",") {
            set resource=$piece($piece(resources,",",i),":",1)
            set permission=$zconvert($piece($piece(resources,",",i),":",2),"U")
            continue:$zconvert($extract(resource,1,4),"U")'="%DB_"
            continue:permission'["W"
            continue:$zconvert(resource,"U")=temporary
            set grants=grants_$select(grants="":"",1:",")_resource_" via "_role
        }
        set granted=$get(have("GrantedRoles"))
        if granted'="" set pending=pending_$select(pending="":"",1:",")_granted
    }
    quit sc
}

/// The database resources other than %DB_IRISTEMP that everybody may write, as a comma list, or "". Every
/// account holds a public permission without any role.
ClassMethod PublicWrites(Output grants As %String) As %Status
{
    set grants=""
    set temporary="%DB_"_$zconvert(..#CACHEDATABASE,"U")
    new $namespace
    set $namespace="%SYS"
    set rows=##class(%ResultSet).%New("Security.Resources:List")
    set sc=rows.Execute("*")
    if $$$ISERR(sc) quit sc
    set examined=0
    while rows.Next(.sc) {
        set resource=rows.Get("Name")
        continue:$zconvert($extract(resource,1,4),"U")'="%DB_"
        set examined=examined+1
        continue:$zconvert(rows.Get("PublicPermission"),"U")'["W"
        continue:$zconvert(resource,"U")=temporary
        set grants=grants_$select(grants="":"",1:",")_resource
    }
    if $$$ISOK(sc),'examined set sc=$$$ERROR($$$GeneralError,"no database resource was examined")
    quit sc
}

/// Checks, without a login, that accounts no longer have the password the image ships with: each account's
/// stored hash is compared with the hash of that password under the account's own salt and algorithm
/// (Security.Users.CheckPassword, which counts no login attempt). names is a comma list; "" means every
/// enabled account. Prints "@@DEMO-DEFAULTS-OK accounts=<examined> open=0",
/// "@@DEMO-DEFAULTS-OPEN open=<n> names=<list>" (with an error status) or "@@DEMO-DEFAULTS-ERROR <text>".
/// Examining no account is an error, and so is a name with no account.
ClassMethod CheckDefaults(names As %String = "", Output examined As %Integer, Output open As %Integer, Output openNames As %String) As %Status
{
    set examined=0,open=0,openNames=""
    set shipped=..#SHIPPED
    set sc=$$$OK
    try {
        set list=..Sorted(names)
        if names="" set sc=..EnabledAccounts(.list)
        if $$$ISOK(sc) set sc=..Compare(list,shipped,.examined,.open,.openNames)
        if $$$ISOK(sc),'examined set sc=$$$ERROR($$$GeneralError,"no account was examined")
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISERR(sc) {
        write !,"@@DEMO-DEFAULTS-ERROR ",$translate($system.Status.GetErrorText(sc),$char(13,10),"  "),!
        quit sc
    }
    if open {
        write !,"@@DEMO-DEFAULTS-OPEN open=",open," names=",openNames,!
        quit $$$ERROR($$$GeneralError,"accounts with the shipped password: "_openNames)
    }
    write !,"@@DEMO-DEFAULTS-OK accounts=",examined," open=0",!
    quit $$$OK
}

/// The names of the enabled accounts, as a comma list.
ClassMethod EnabledAccounts(Output list As %String) As %Status [ Private ]
{
    set list=""
    new $namespace
    set $namespace="%SYS"
    set rows=##class(%ResultSet).%New("Security.Users:List")
    set sc=rows.Execute("*")
    if $$$ISERR(sc) quit sc
    while rows.Next(.sc) {
        set name=rows.Get("Name")
        set user=##class(Security.Users).%OpenId($zconvert(name,"L"),,.opened)
        if '$isobject(user) {
            set sc=opened
            quit
        }
        if user.Enabled set list=list_$select(list="":"",1:",")_name
    }
    quit sc
}

/// Counts the accounts of the list and those whose password is the given one.
ClassMethod Compare(list As %String, password As %String, ByRef examined As %Integer, ByRef open As %Integer, ByRef openNames As %String) As %Status [ Private ]
{
    new $namespace
    set $namespace="%SYS"
    set sc=$$$OK
    for i=1:1:$length(list,",") {
        set name=$piece(list,",",i)
        continue:name=""
        set user=##class(Security.Users).%OpenId($zconvert(name,"L"))
        if '$isobject(user) {
            set sc=$$$ERROR($$$GeneralError,"no account "_name)
            quit
        }
        set examined=examined+1
        if ##class(Security.Users).CheckPassword(.user,password) {
            set open=open+1
            set openNames=openNames_$select(openNames="":"",1:",")_name
        }
    }
    quit sc
}

/// Demo mode only: gives an account a random password that is neither stored nor printed. Used for
/// UnknownUser, which has no role, so the first-start password file leaves it with the shipped one. The
/// account is not created, enabled or given anything. Prints "@@DEMO-PASSWORD-OK name=<name>" or
/// "@@DEMO-PASSWORD-ERROR <text>".
ClassMethod ReplacePassword(name As %String = "UnknownUser") As %Status
{
    set sc=$$$OK
    try {
        set sc=..Read(name,.exists,.have)
        if $$$ISOK(sc),'exists set sc=$$$ERROR($$$GeneralError,"no account "_name)
        if $$$ISOK(sc) set sc=..SetRandomPassword(name)
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISOK(sc) {
        write !,"@@DEMO-PASSWORD-OK name=",name,!
    } else {
        write !,"@@DEMO-PASSWORD-ERROR ",$translate($system.Status.GetErrorText(sc),$char(13,10),"  "),!
    }
    quit sc
}

/// Sets 32 random bytes, as text, as the password of an existing account.
ClassMethod SetRandomPassword(name As %String) As %Status [ Private ]
{
    set props("Password")=$system.Encryption.Base64Encode($system.Encryption.GenCryptRand(32),1)
    new $namespace
    set $namespace="%SYS"
    quit ##class(Security.Users).Modify(name,.props)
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
