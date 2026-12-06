/// The late supply rule of the Monday briefing (D-01 to D-04), read from the supply shipments in SC_Data.
/// Only shipments in transit count (no actual arrival, D-01). Days are calendar days, the first 10
/// characters of the stored times: a shipment is overdue when its committed day is before today (D-02),
/// promised late when its committed day is after its requested day (D-03). The numbers are purchase
/// orders, large, with the units of their lines beside them; one PO that is both is counted in both
/// numbers and in bothPos (D-04).
///
/// Every query is bound, every method only reads, and a failed read or a row that cannot be trusted is an
/// error, never a smaller count (D-29).
Class BasketRisk.Briefing.Supply Extends %RegisteredObject
{

/// The lines of the shipments in transit, one element per line: {shipment, supplier, committed,
/// requested, item, po, units}. A shipment without a line comes back once with empty item and po, so
/// Classify can refuse it. An error for a failed read.
ClassMethod Lines(Output rows As %DynamicArray) As %Status
{
    set rows=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT s.uid, s.supplierId, s.committedTimeOfArrival, s.requestedTimeOfArrival, l.productId, l.purchaseOrderId, l.quantityShipped FROM SC_Data.SupplyShipment s LEFT OUTER JOIN SC_Data.SupplyShipmentLine l ON l.supplyShipmentId = s.uid WHERE s.actualTimeOfArrival IS NULL")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    set found=[]
    while rs.%Next() {
        set row={}
        do row.%Set("shipment",rs.%Get("uid"),"string")
        do row.%Set("supplier",rs.%Get("supplierId"),"string")
        do row.%Set("committed",rs.%Get("committedTimeOfArrival"),"string")
        do row.%Set("requested",rs.%Get("requestedTimeOfArrival"),"string")
        do row.%Set("item",rs.%Get("productId"),"string")
        do row.%Set("po",rs.%Get("purchaseOrderId"),"string")
        do row.%Set("units",rs.%Get("quantityShipped"),"string")
        do found.%Push(row)
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"supply lines SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set rows=found
    quit $$$OK
}

/// The number of supply shipments, delivered or not. 0 means no data was loaded (the no-data rule).
ClassMethod ShipmentCount(Output n As %Integer) As %Status
{
    set n=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT COUNT(*) FROM SC_Data.SupplyShipment")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    if 'rs.%Next() quit $$$ERROR($$$GeneralError,"shipment count SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set n=+rs.%GetData(1)
    quit $$$OK
}

/// Classifies the lines of rows (the shape of Lines) at today (yyyy-mm-dd). Pure. late is {overduePos,
/// overdueUnits, promisedLatePos, promisedLateUnits, bothPos, bySupplier {id: {overduePos,
/// promisedLatePos}}, lines [{po, supplier, item, units, requested, committed, overdue, promisedLate}]}:
/// lines holds the lines that are overdue or promised late, in the order of rows, days as yyyy-mm-dd.
/// A row that cannot be trusted is an error naming its shipment: no committed or requested day, no line
/// (no item), no PO id, no supplier or units that are not a whole number. late is then "".
ClassMethod Classify(rows As %DynamicArray, today As %String, Output late As %DynamicObject) As %Status
{
    set late=""
    if '$isobject($get(rows)) quit $$$ERROR($$$GeneralError,"no supply rows to classify")
    if '##class(BasketRisk.Humidity.Weather).ValidToday($get(today)) quit $$$ERROR($$$GeneralError,"today is not a real date (yyyy-mm-dd): "_$get(today))
    set todayH=$zdateh(today,3)
    kill over,prom,sup
    set (overduePos,promisedLatePos,bothPos,overdueUnits,promisedLateUnits)=0
    set lines=[]
    set it=rows.%GetIterator()
    while it.%GetNext(.i,.row) {
        set why=..Untrusted(row)
        if why'="" return $$$ERROR($$$GeneralError,"supply shipment "_row.%Get("shipment")_" cannot be trusted: "_why)
        set committed=$extract(row.%Get("committed"),1,10),requested=$extract(row.%Get("requested"),1,10)
        set supplier=row.%Get("supplier"),item=row.%Get("item"),po=row.%Get("po"),units=row.%Get("units")
        set committedH=$zdateh(committed,3),requestedH=$zdateh(requested,3)
        set isOverdue=(committedH<todayH),isPromised=(committedH>requestedH)
        if isOverdue {
            set overdueUnits=overdueUnits+units
            if '$data(over(po)) set over(po)="",overduePos=overduePos+1
            if '$data(sup(supplier,"o",po)) set sup(supplier,"o",po)="",sup(supplier,"o")=$get(sup(supplier,"o"))+1
        }
        if isPromised {
            set promisedLateUnits=promisedLateUnits+units
            if '$data(prom(po)) set prom(po)="",promisedLatePos=promisedLatePos+1
            if '$data(sup(supplier,"p",po)) set sup(supplier,"p",po)="",sup(supplier,"p")=$get(sup(supplier,"p"))+1
        }
        if isOverdue||isPromised {
            set line={}
            do line.%Set("po",po,"string")
            do line.%Set("supplier",supplier,"string")
            do line.%Set("item",item,"string")
            do line.%Set("units",+units,"number")
            do line.%Set("requested",requested,"string")
            do line.%Set("committed",committed,"string")
            do line.%Set("overdue",isOverdue,"boolean")
            do line.%Set("promisedLate",isPromised,"boolean")
            do lines.%Push(line)
        }
    }
    set po=""
    for {
        set po=$order(over(po))
        if po="" quit
        if $data(prom(po)) set bothPos=bothPos+1
    }
    set bySupplier={}
    set id=""
    for {
        set id=$order(sup(id))
        if id="" quit
        set entry={}
        do entry.%Set("overduePos",+$get(sup(id,"o")),"number")
        do entry.%Set("promisedLatePos",+$get(sup(id,"p")),"number")
        do bySupplier.%Set(id,entry)
    }
    set late={}
    do late.%Set("overduePos",overduePos,"number")
    do late.%Set("overdueUnits",overdueUnits,"number")
    do late.%Set("promisedLatePos",promisedLatePos,"number")
    do late.%Set("promisedLateUnits",promisedLateUnits,"number")
    do late.%Set("bothPos",bothPos,"number")
    do late.%Set("bySupplier",bySupplier)
    do late.%Set("lines",lines)
    quit $$$OK
}

/// The reason a row cannot be trusted, or "": no committed or requested day, no supplier, no line (no
/// item), no PO id, or units that are not a whole number of 0 or more.
ClassMethod Untrusted(row As %DynamicObject) As %String [ Private ]
{
    if '##class(BasketRisk.Humidity.Weather).ValidToday($extract(row.%Get("committed"),1,10)) quit "no committed time of arrival"
    if '##class(BasketRisk.Humidity.Weather).ValidToday($extract(row.%Get("requested"),1,10)) quit "no requested time of arrival"
    if row.%Get("supplier")="" quit "no supplier"
    if row.%Get("item")="" quit "no shipment line"
    if row.%Get("po")="" quit "a line without a purchase order id"
    if '$isvalidnum(row.%Get("units"),0,0) quit "units that are not a whole number"
    quit ""
}

/// The late supply of the shipments in transit at today: Lines and Classify.
ClassMethod Late(today As %String, Output late As %DynamicObject) As %Status
{
    set late=""
    set sc=..Lines(.rows)
    if $$$ISERR(sc) quit sc
    quit ..Classify(rows,today,.late)
}

}
