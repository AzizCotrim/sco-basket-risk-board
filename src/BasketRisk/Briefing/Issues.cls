/// The Open issues card of the Monday briefing (D-13, D-19, D-40): every SCO issue whose status is not
/// "closed" (the rule of Stock.Holds, an empty status is open), split into humidity and other, with the
/// baskets that hold units in each humidity zone. An issue is a humidity issue when its uid is the issue
/// prefix followed by a zone id of SC_Data.BasketRiskZone, exactly the issues Stock.Holds reads; every
/// other open issue is "other" with its SCO description as label.
///
/// Every query is bound, every method only reads, and a failed read is an error, never an empty list.
Class BasketRisk.Briefing.Issues Extends %RegisteredObject
{

/// Every row of SC_Data.Issue as {uid, status, description}; the open ones are chosen by Card. An error for a
/// failed read; rows is then "".
ClassMethod Rows(Output rows As %DynamicArray) As %Status
{
    set rows=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid, status, description FROM SC_Data.Issue")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    set found=[]
    while rs.%Next() {
        set row={}
        do row.%Set("uid",rs.%Get("uid"),"string")
        do row.%Set("status",rs.%Get("status"),"string")
        do row.%Set("description",rs.%Get("description"),"string")
        do found.%Push(row)
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"issue SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set rows=found
    quit $$$OK
}

/// The zone ids of SC_Data.BasketRiskZone as zones(zone id)="" (the zones Stock.Holds reads).
ClassMethod Zones(Output zones) As %Status
{
    kill zones
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid FROM SC_Data.BasketRiskZone WHERE uid IS NOT NULL")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    while rs.%Next() {
        set found(rs.%Get("uid"))=""
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"zone SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    merge zones=found
    quit $$$OK
}

/// The card for rows (the shape of Rows), the issue uid prefix, zones(zone id), holds(zone) = level (as
/// Stock.Holds gives them) and answers ({basket id: Lot.Packable result}). Pure. card is {state, fix,
/// total, humidity, other, noBaskets, rows [{uid, type, label, status, level, baskets [{basket, name,
/// units}]}]}. rows are the humidity issues by zone, then the other issues by uid. A humidity row has the
/// level of its zone in holds, "" when that is not known (the row is kept, never dropped), and the
/// baskets with lots held in that zone, units being the quantity of their heldLots in it, most units
/// first, then basket id. An other row has level null and no baskets; its label is the SCO description
/// (the uid when that is empty). noBaskets are the labels of the rows with no basket, in rows order.
/// An error, with card "", when rows, answers or the prefix are missing.
ClassMethod Card(rows As %DynamicArray, uidPrefix As %String, ByRef zones, ByRef holds, answers As %DynamicObject, Output card As %DynamicObject) As %Status
{
    set card=""
    if ('$isobject($get(rows)))||('$isobject($get(answers)))||($get(uidPrefix)="") quit $$$ERROR($$$GeneralError,"no issues, answers or issue prefix to build the card")
    kill held,names,humidity,other
    set it=answers.%GetIterator()
    while it.%GetNext(.key,.answer) {
        set basket=answer.%Get("basket"),names(basket)=answer.%Get("name")
        set lots=answer.heldLots.%GetIterator()
        while lots.%GetNext(.i,.lot) {
            set held(lot.%Get("zone"),basket)=$get(held(lot.%Get("zone"),basket))+lot.%Get("quantity")
        }
    }
    set length=$length(uidPrefix)
    set it=rows.%GetIterator()
    while it.%GetNext(.i,.row) {
        set status=row.%Get("status")
        if status="closed" continue
        set uid=row.%Get("uid")
        set zone=$select($extract(uid,1,length)=uidPrefix:$extract(uid,length+1,*),1:"")
        if (zone'="")&&$data(zones(zone)) {
            set humidity(zone)=$listbuild(uid,status)
        } else {
            set label=row.%Get("description")
            set other(uid)=$listbuild(status,$select(label="":uid,1:label))
        }
    }
    set list=[],noBaskets=[],(totalHumidity,totalOther)=0
    set zone=""
    for {
        set zone=$order(humidity(zone),1,data)
        if zone="" quit
        set totalHumidity=totalHumidity+1
        set row={}
        do row.%Set("uid",$list(data,1),"string")
        do row.%Set("type","humidity","string")
        do row.%Set("label",zone,"string")
        do row.%Set("status",$list(data,2),"string")
        do row.%Set("level",$get(holds(zone)),"string")
        set baskets=..Baskets(zone,.held,.names)
        do row.%Set("baskets",baskets)
        if baskets.%Size()=0 do noBaskets.%Push(zone)
        do list.%Push(row)
    }
    set uid=""
    for {
        set uid=$order(other(uid),1,data)
        if uid="" quit
        set totalOther=totalOther+1
        set row={}
        do row.%Set("uid",uid,"string")
        do row.%Set("type","other","string")
        do row.%Set("label",$list(data,2),"string")
        do row.%Set("status",$list(data,1),"string")
        do row.%Set("level","","null")
        do row.%Set("baskets",[])
        do noBaskets.%Push($list(data,2))
        do list.%Push(row)
    }
    set card={}
    do card.%Set("state","ok","string")
    do card.%Set("fix","","null")
    do card.%Set("total",totalHumidity+totalOther,"number")
    do card.%Set("humidity",totalHumidity,"number")
    do card.%Set("other",totalOther,"number")
    do card.%Set("noBaskets",noBaskets)
    do card.%Set("rows",list)
    quit $$$OK
}

/// The baskets with units held in one zone, most units first, then basket id: [{basket, name, units}].
/// held(zone, basket) is the units and names(basket) the name ("" has no name and is null).
ClassMethod Baskets(zone As %String, ByRef held, ByRef names) As %DynamicArray [ Private ]
{
    kill sorted
    set basket=""
    for {
        set basket=$order(held(zone,basket),1,units)
        if basket="" quit
        if units>0 set sorted(-units,basket)=""
    }
    set list=[]
    set units=""
    for {
        set units=$order(sorted(units))
        if units="" quit
        set basket=""
        for {
            set basket=$order(sorted(units,basket))
            if basket="" quit
            set one={}
            do one.%Set("basket",basket,"string")
            set name=$get(names(basket))
            do one.%Set("name",name,$select(name="":"null",1:"string"))
            do one.%Set("units",-units,"number")
            do list.%Push(one)
        }
    }
    quit list
}

}
