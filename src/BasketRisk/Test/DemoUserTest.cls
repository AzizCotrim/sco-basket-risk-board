/// Pins the account behind the public demo (D-08, D-26): Ensure creates or refuses, Verify proves the
/// account is read only and CheckDefaults finds an account that kept the shipped password. It works only on
/// accounts, roles and one resource of its own, which it deletes again, and it never logs in with a
/// password, so no invalid login attempt is counted. The scratch account that holds %All is disabled.
Class BasketRisk.Test.DemoUserTest Extends %UnitTest.TestCase
{

/// The password every account of the image starts with.
Parameter SHIPPED = "SYS";

Parameter ROLES = "SC_SC_API_RO,SC_SC_KPI_Select";

/// Names of this run's scratch objects.
Property Account As %String;

Property WriteRole As %String;

Property ParentRole As %String;

Property TempRole As %String;

Property Resource As %String;

Method OnBeforeOneTest(testname As %String) As %Status
{
    set suffix=$job_"x"_$random(100000)
    set ..Account="brtest"_suffix
    set ..WriteRole="BasketRiskTestWrite"_suffix
    set ..ParentRole="BasketRiskTestParent"_suffix
    set ..TempRole="BasketRiskTestTemp"_suffix
    set ..Resource="%DB_BRTEST"_suffix
    quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    set account=..Account,parent=..ParentRole,writer=..WriteRole,temp=..TempRole,resource=..Resource
    new $namespace
    set $namespace="%SYS"
    if ##class(Security.Users).Exists(account) do ##class(Security.Users).Delete(account)
    for role=parent,writer,temp {
        if ##class(Security.Roles).Exists(role) do ##class(Security.Roles).Delete(role)
    }
    if ##class(Security.Resources).Exists(resource) do ##class(Security.Resources).Delete(resource)
    quit $$$OK
}

Method TestEnsureCreatesAndRepeats()
{
    set file=..PasswordFile(..Random())
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Ensure(..Account,file),"the account is created")
    do $$$AssertEquals(##class(%File).Exists(file),0,"the password file is deleted")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Verify(..Account),"the created account passes Verify")
    set password=..Random()
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Ensure(..Account,..PasswordFile(password)),"a rerun passes")
    do $$$AssertEquals(..HasPassword(..Account,password),1,"a rerun sets the password")
}

Method TestEnsureRefusesOtherRoles()
{
    set password=..Random()
    set roles=..#ROLES_",SC_SC_API_Analytics"
    do ..CreateAccount(roles,password,0)
    set before=..Roles(..Account)
    set sc=##class(BasketRisk.Setup.DemoUser).Ensure(..Account,..PasswordFile(..Random()))
    do $$$AssertStatusNotOK(sc,"an account with another role is refused")
    do $$$AssertTrue($system.Status.GetErrorText(sc)["SC_SC_API_Analytics","the error names the extra role")
    do $$$AssertEquals(..Roles(..Account),before,"the roles are unchanged")
    do $$$AssertEquals(..HasPassword(..Account,password),1,"the password is unchanged")
}

Method TestEnsureRejectsBadInput()
{
    set file=..PasswordFile(..Random())
    for name="a","1abc","bad name","x,y" {
        do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).Ensure(name,file),"refused name: "_name)
    }
    do ##class(%File).Delete(file)
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).Ensure(..Account,file),"a missing password file is refused")
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).Ensure(..Account,""),"no password file is refused")
    do $$$AssertEquals(..Exists(..Account),0,"no account was created")
}

Method TestVerifyRefusesMoreThanTheTwoRoles()
{
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).Verify(..Account),"a missing account fails")
    do ..CreateRole(..WriteRole,"%DB_SC:RW","")
    for extra="%All",..WriteRole,"SC_SC_API_Analytics" {
        do ..CreateAccount(..#ROLES_","_extra,..Random(),0)
        set sc=##class(BasketRisk.Setup.DemoUser).Verify(..Account)
        do $$$AssertStatusNotOK(sc,"fails with "_extra)
        do $$$AssertTrue($system.Status.GetErrorText(sc)[extra,"the error names "_extra)
        do ..DeleteAccount()
    }
    do ..CreateAccount("SC_SC_API_RO",..Random(),1)
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).Verify(..Account),"fails with one role missing")
    do ..DeleteAccount()
    do ..CreateAccount(..#ROLES,..Random(),0)
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).Verify(..Account),"a disabled account fails")
    do ..DeleteAccount()
    do ..CreateAccount(..#ROLES,..Random(),1)
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Verify(..Account),"exactly the two roles pass")
}

/// The write detection itself, which Verify applies to the two roles: a change of their grants must fail.
Method TestWriteGrants()
{
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Writes(..#ROLES,.grants))
    do $$$AssertEquals(grants,"","the two roles write no database but the temporary one")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Writes("%All",.grants))
    do $$$AssertTrue(grants["%All","%All is reported")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Writes("SC_SC_API_Analytics",.grants))
    do $$$AssertTrue(grants["%DB_SC","SC_SC_API_Analytics writes the SC database")
    do ..CreateRole(..TempRole,"%DB_IRISTEMP:RW,%DB_SC:R","")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Writes(..TempRole,.grants))
    do $$$AssertEquals(grants,"","write on the temporary database is accepted")
    do ..CreateRole(..WriteRole,"%DB_IRISTEMP:RW,%DB_USER:RW","")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Writes(..WriteRole,.grants))
    do $$$AssertTrue(grants["%DB_USER","a write on another database is reported")
    do ..CreateRole(..ParentRole,"",..WriteRole)
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).Writes(..ParentRole,.grants))
    do $$$AssertTrue(grants["%DB_USER","a write through a granted role is reported")
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).Writes("BasketRiskTestNoSuchRole",.grants),"an unknown role is an error")
}

/// A database resource open to everybody for writing is a write privilege of the demo account too.
Method TestPublicWrites()
{
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).PublicWrites(.grants))
    do $$$AssertEquals(grants,"","only the temporary database is writable by everybody")
    do ..CreateResource(..Resource,"RW")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).PublicWrites(.grants))
    do $$$AssertTrue($zconvert(grants,"U")[$zconvert(..Resource,"U"),"a public write is reported")
    do ..CreateAccount(..#ROLES,..Random(),1)
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).Verify(..Account),"Verify fails with it")
}

Method TestCheckDefaultsCanFail()
{
    do ..CreateAccount("",..#SHIPPED,1)
    set sc=##class(BasketRisk.Setup.DemoUser).CheckDefaults(..Account,.examined,.open,.names)
    do $$$AssertStatusNotOK(sc,"the shipped password is reported")
    do $$$AssertEquals(examined,1,"one account examined")
    do $$$AssertEquals(open,1,"one account open")
    do $$$AssertEquals($zconvert(names,"L"),..Account,"the account is named")
    set sc=..SetPassword(..Account,..Random())
    do $$$AssertStatusOK(sc)
    set sc=##class(BasketRisk.Setup.DemoUser).CheckDefaults(..Account,.examined,.open,.names)
    do $$$AssertStatusOK(sc,"a changed password is not reported")
    do $$$AssertEquals(examined,1,"one account examined")
    do $$$AssertEquals(open,0,"none open")
    do $$$AssertEquals(..InvalidAttempts(..Account),0,"no login was attempted")
}

Method TestCheckDefaultsNeverPassesEmpty()
{
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).CheckDefaults(",",.examined),"nothing to examine is an error")
    do $$$AssertEquals(examined,0)
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).CheckDefaults(..Account),"a missing account is an error")
}

/// What demo mode does to UnknownUser, tried on a scratch account.
Method TestReplacePassword()
{
    do ..CreateAccount("",..#SHIPPED,1)
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).ReplacePassword(..Account))
    do $$$AssertStatusOK(##class(BasketRisk.Setup.DemoUser).CheckDefaults(..Account),"the shipped password is gone")
    do $$$AssertEquals(..HasPassword(..Account,""),0,"the password is not empty")
    do ..DeleteAccount()
    do $$$AssertStatusNotOK(##class(BasketRisk.Setup.DemoUser).ReplacePassword(..Account),"a missing account is an error")
    do $$$AssertEquals(..Exists(..Account),0,"and it is not created")
}

// --- helpers: each one switches to %SYS and back, because the assert macros need this namespace ---------

Method Random() As %String
{
    quit "Aa1-"_$system.Util.CreateGUID()
}

Method PasswordFile(password As %String) As %String
{
    set file=##class(%File).TempFilename("pwd")
    set stream=##class(%Stream.FileCharacter).%New()
    do stream.LinkToFile(file)
    do stream.WriteLine(password)
    do stream.%Save()
    quit file
}

Method CreateAccount(roles As %String, password As %String, enabled As %Boolean)
{
    set account=..Account,list=roles
    if $extract(list,*)="," set list=$extract(list,1,*-1)
    new $namespace
    set $namespace="%SYS"
    $$$ThrowOnError(##class(Security.Users).Create(account,list,password))
    set props("Enabled")=enabled
    set props("NameSpace")="SC"
    set props("PasswordNeverExpires")=1
    set props("ChangePassword")=0
    $$$ThrowOnError(##class(Security.Users).Modify(account,.props))
}

Method DeleteAccount()
{
    set account=..Account
    new $namespace
    set $namespace="%SYS"
    $$$ThrowOnError(##class(Security.Users).Delete(account))
}

Method SetPassword(account As %String, password As %String) As %Status
{
    new $namespace
    set $namespace="%SYS"
    set props("Password")=password
    quit ##class(Security.Users).Modify(account,.props)
}

Method Exists(account As %String) As %Boolean
{
    new $namespace
    set $namespace="%SYS"
    quit ##class(Security.Users).Exists(account)
}

Method Roles(account As %String) As %String
{
    new $namespace
    set $namespace="%SYS"
    $$$ThrowOnError(##class(Security.Users).Get(account,.have))
    quit have("Roles")
}

/// Compares with the stored hash. It is not a login.
Method HasPassword(account As %String, password As %String) As %Boolean
{
    new $namespace
    set $namespace="%SYS"
    set user=##class(Security.Users).%OpenId($zconvert(account,"L"))
    quit ##class(Security.Users).CheckPassword(.user,password)
}

Method InvalidAttempts(account As %String) As %Integer
{
    new $namespace
    set $namespace="%SYS"
    set user=##class(Security.Users).%OpenId($zconvert(account,"L"))
    quit +user.InvalidLoginAttempts
}

Method CreateRole(name As %String, resources As %String, granted As %String)
{
    new $namespace
    set $namespace="%SYS"
    $$$ThrowOnError(##class(Security.Roles).Create(name,"BasketRisk test role",resources,granted))
}

Method CreateResource(name As %String, public As %String)
{
    new $namespace
    set $namespace="%SYS"
    $$$ThrowOnError(##class(Security.Resources).Create(name,"BasketRisk test resource",public))
}

}
