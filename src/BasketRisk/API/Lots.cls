/// The Lot API replies (D-20, D-24) under /api/SC/basketrisk/v1, created by BasketRisk.Setup.WebApp. GET only
/// and read only (D-22); authentication is the web application's job (D-21).
///
/// This class is no longer the dispatch class: BasketRiskFront.Lots is, so that a browser gets its password
/// dialog (the routes, the class parameters and the documentation live there). Each route of that class
/// calls the method of the same name here, which runs after the login.
///
/// This class is thin on purpose (LOT-04): it reads the request, calls the service classes of
/// BasketRisk.Lot and turns their answer into an HTTP status and a JSON body. It holds no business
/// rule and no query. An error body is always {error, message} with a fixed message: no status text
/// ever reaches the client.
Class BasketRisk.API.Lots Extends %RegisteredObject
{

/// GET /lots/next?item=
ClassMethod Next() As %Status
{
    set (status,body)=""
    try {
        set itemText=$get(%request.Data("item",1))
        set sc=##class(BasketRisk.Lot.Stock).Context(.today,.windowDays,.uidPrefix,.boardComplete,.boardHour)
        if $$$ISOK(sc) {
            do ..NextReply(itemText,today,windowDays,uidPrefix,boardComplete,boardHour,.status,.body,##class(BasketRisk.Lot.Stock).#SERVICE)
        } else {
            do ..Record(sc)
            do ..Problem("","item",.status,.body)
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        do ..Problem("","item",.status,.body)
    }
    quit ..Send(status,body)
}

/// The HTTP status and body of /lots/next for one item text in the given context. boardSource goes to
/// the service as it is. Writes nothing to the device.
ClassMethod NextReply(itemText As %String, today As %String, windowDays As %Integer, uidPrefix As %String, boardComplete As %Boolean, boardHour As %String, Output status As %String, Output body As %DynamicObject, boardSource As %String = "")
{
    set (status,body)=""
    try {
        set sc=##class(BasketRisk.Lot.Next).Next(itemText,today,windowDays,uidPrefix,boardComplete,boardHour,.result,.kind,boardSource)
        if $$$ISOK(sc) {
            set status="200 OK",body=result
        } else {
            if kind="" do ..Record(sc)
            do ..Problem(kind,"item",.status,.body)
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        do ..Problem("","item",.status,.body)
    }
}

/// GET /baskets/{id}/packable
ClassMethod Packable(id As %String) As %Status
{
    set (status,body)=""
    try {
        set sc=##class(BasketRisk.Lot.Stock).Context(.today,.windowDays,.uidPrefix,.boardComplete,.boardHour)
        if $$$ISOK(sc) {
            do ..PackableReply($get(id),today,windowDays,uidPrefix,boardComplete,boardHour,.status,.body,##class(BasketRisk.Lot.Stock).#SERVICE)
        } else {
            do ..Record(sc)
            do ..Problem("","basket",.status,.body)
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        do ..Problem("","basket",.status,.body)
    }
    quit ..Send(status,body)
}

/// The HTTP status and body of /baskets/{id}/packable for one basket text in the given context.
/// boardSource goes to the service as it is. Writes nothing to the device.
ClassMethod PackableReply(basketText As %String, today As %String, windowDays As %Integer, uidPrefix As %String, boardComplete As %Boolean, boardHour As %String, Output status As %String, Output body As %DynamicObject, boardSource As %String = "")
{
    set (status,body)=""
    try {
        set sc=##class(BasketRisk.Lot.Packable).Packable(basketText,today,windowDays,uidPrefix,boardComplete,boardHour,.result,.kind,boardSource)
        if $$$ISOK(sc) {
            set status="200 OK",body=result
        } else {
            if kind="" do ..Record(sc)
            do ..Problem(kind,"basket",.status,.body)
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        do ..Problem("","basket",.status,.body)
    }
}

/// The HTTP status and error body for a problem kind of the services. subject is "item" or "basket".
/// Any kind that is not named here is an internal error.
ClassMethod Problem(kind As %String, subject As %String, Output status As %String, Output body As %DynamicObject)
{
    if kind="badRequest" {
        set status="400 Bad Request"
        set body={"error":"badRequest","message":"query parameter item is required"}
    } elseif kind="notFound" {
        set status="404 Not Found"
        if subject="basket" {
            set body={"error":"notFound","message":"basket has no bill of materials"}
        } else {
            set body={"error":"notFound","message":"item is not a basket component with a product record"}
        }
    } elseif kind="linkIncomplete" {
        set status="503 Service Unavailable"
        set body={"error":"linkIncomplete","message":"a soft lot with stock has no zone link: run scripts/setup_zones.sh"}
    } else {
        set status="500 Internal Server Error"
        set body={"error":"internal","message":"internal error"}
    }
}

/// Writes the internal error text to the application error log, the only place it goes. A failure to
/// log never stops the reply.
ClassMethod Record(sc As %Status) [ Private ]
{
    try {
        do ##class(%Exception.StatusException).CreateFromStatus(sc).Log()
    } catch ex {
    }
}

/// Sets the HTTP status and writes the JSON body.
ClassMethod Send(status As %String, body As %DynamicObject) As %Status
{
    set %response.Status=status
    do body.%ToJSON()
    quit $$$OK
}

}
