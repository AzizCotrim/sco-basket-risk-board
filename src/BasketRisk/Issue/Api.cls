/// The only wrapper over the SCO issue implementation classes (D-06, 02-CONTEXT).
///
/// Every call creates fresh %request/%response stubs, because the SCO methods read them and a
/// stale %response.Status gives a wrong code (RESEARCH Pitfall 1). Get and Close return their
/// HTTP-style code in the output argument; Create, Update and Delete return it in %response.Status.
/// Only Create and the partial Update write issue fields; the full-replace call is not wrapped.
/// Direct calls skip the REST SC_Data_API:WRITE check, so only BasketRisk.Issue.Operation and
/// the tests call this class, with uids built from a validated zone id and a fixed prefix.
Class BasketRisk.Issue.Api Extends %RegisteredObject
{

/// Reads one issue by uid. code is 200 or 404. The result is an object, or "" when SCO gave none.
ClassMethod Get(uid As %String, Output code As %Integer) As %DynamicObject
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set code=""
    set result=##class(SC.Core.API.Data.IssueApiImpl).GetIssueById(uid,.code)
    if '$isobject(result) quit ""
    quit result
}

/// Creates an issue. A string answer is the JSON of the new issue (code 201); an object answer is
/// an error and carries the code of %response.Status (400 uid exists, 404 impacted object not found).
ClassMethod Create(body As %DynamicObject, Output code As %Integer) As %DynamicObject
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set code=""
    set result=##class(SC.Core.API.Data.IssueApiImpl).CreateIssue(body)
    if '$isobject(result) {
        set code=201
        quit {}.%FromJSON(result)
    }
    set code=+%response.Status
    quit result
}

/// Partial update: only the fields in body change. A string answer is success (code 200).
ClassMethod Update(uid As %String, body As %DynamicObject, Output code As %Integer) As %DynamicObject
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set code=""
    set result=##class(SC.Core.API.Data.IssueApiImpl).UpdateIssue(uid,body)
    if '$isobject(result) {
        set code=200
        quit {}.%FromJSON(result)
    }
    set code=+%response.Status
    quit result
}

/// Closes an issue with a comment. code 200 closed, 400 already closed, 404 absent. A comment of
/// more than 512 characters answers 200 and leaves the issue open, so the caller reads it back.
ClassMethod Close(uid As %String, comment As %String, Output code As %Integer) As %DynamicObject
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set code=""
    set body={}
    set body.comment=comment
    set result=##class(SC.Core.API.KPI.IssueApiImpl).CloseIssue(uid,body,.code)
    if '$isobject(result) quit ""
    quit result
}

/// Deletes an issue. code 200 when SCO answers Status=Success, else the code of %response.Status.
ClassMethod Delete(uid As %String, Output code As %Integer) As %DynamicObject
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set code=""
    set result=##class(SC.Core.API.Data.IssueApiImpl).DeleteIssue(uid)
    if '$isobject(result) quit ""
    if result.%Get("Status")="Success" {
        set code=200
    } else {
        set code=+%response.Status
    }
    quit result
}

/// Collects the uids that start with prefix, in uid order, as a dynamic array of strings.
/// The prefix is a bound parameter. The caller still checks every uid before it acts on it.
ClassMethod ListUids(prefix As %String, Output uids As %DynamicArray) As %Status
{
    set uids=[]
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid FROM SC_Data.Issue WHERE uid %STARTSWITH ? ORDER BY uid")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(prefix)
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"ListUids SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    while rs.%Next() {
        do uids.%Push(rs.%Get("uid"))
    }
    quit $$$OK
}

}
