/// The supplier on-time figures of the Monday briefing, read from the SCO KPI engine (D-05, D-06, D-09,
/// D-10). The KPI BasketRiskSupplierLate counts, over the delivered shipments of the built-in cube,
/// those that arrived more than 8 hours after the committed time: rawValue is the late count and
/// baseValue the delivered count, per supplier and in total. Every percentage here is computed from
/// those two counts (D-48), never from the engine's rounded-up integer value, and never from SQL: the
/// SQL count of delivered shipments is only a guard against a stale or half-built cube (D-49) and is never
/// shown. A failed or doubtful engine answer is an error, so the page prints Unavailable and never a
/// number (D-09, D-29, D-38). D-50: a supplier with shipments but none delivered makes the engine raise
/// <DIVIDE>, which is an error here too.
///
/// The engine reads the request and writes the response of the web request, so every call gets its own
/// (research Pitfalls 6 and 7): a query parameter of the data URL changes nothing. Nothing in this class
/// ever updates or deletes a KPI definition.
Class BasketRisk.Briefing.OnTime Extends %RegisteredObject
{

/// The on-time figures of the KPI kpiName, or an error. result is {delivered, onTime, late, onTimePct,
/// latePct, watching, warning, worst [{supplier, name, onTimePct, latePct, status}], bySupplier {id:
/// {delivered, onTime, late, onTimePct, latePct, status}}}; result is "" for an error. The guards, in
/// order: the stored definition is Active with the status and Pattern 1 spec of Setup.Briefing and has
/// numeric thresholds (they are read from it); the engine answers twice without error (by supplier, and
/// in total); then Parse.
ClassMethod Read(kpiName As %String, Output result As %DynamicObject) As %Status
{
    set result=""
    set sc=..Definition(kpiName,.watching,.warning)
    if $$$ISERR(sc) quit sc
    set sc=..Engine(kpiName,"supplier",.expanded)
    if $$$ISERR(sc) quit sc
    set sc=..Engine(kpiName,"",.total)
    if $$$ISERR(sc) quit sc
    set sc=..DeliveredCount(.delivered)
    if $$$ISERR(sc) quit sc
    set sc=..SupplierNames(.supplierByName)
    if $$$ISERR(sc) quit sc
    quit ..Parse(total,expanded,.supplierByName,delivered,watching,warning,.result)
}

/// Guard 1. The stored definition of the KPI is Active and equals the definition this phase creates in
/// status and deepseeKpiSpec (cube, measure, conditions, supplier dimension: a wrong member key looks
/// perfect, Pitfall 3). The thresholds are read from it and must be numbers. The comparison is
/// Setup.Briefing.Differs on two objects that hold only those two fields.
ClassMethod Definition(kpiName As %String, Output watching As %Numeric, Output warning As %Numeric) As %Status
{
    set (watching,warning)=""
    set sc=##class(BasketRisk.Setup.Briefing).ReadKpi(kpiName,.stored)
    if $$$ISERR(sc) quit sc
    if '$isobject(stored) quit $$$ERROR($$$GeneralError,"KPI "_kpiName_" is not defined")
    if stored.%Get("status")'="Active" quit $$$ERROR($$$GeneralError,"KPI "_kpiName_" is not Active: "_stored.%Get("status"))
    set have={},want={}
    set base=##class(BasketRisk.Setup.Briefing).KpiDefinition()
    do have.%Set("status",stored.%Get("status"),"string")
    do have.%Set("deepseeKpiSpec",stored.%Get("deepseeKpiSpec"))
    do want.%Set("status",base.%Get("status"),"string")
    do want.%Set("deepseeKpiSpec",base.%Get("deepseeKpiSpec"))
    set differs=##class(BasketRisk.Setup.Briefing).Differs(have,want)
    if differs'="" quit $$$ERROR($$$GeneralError,"KPI "_kpiName_" differs from its definition in "_differs)
    if (stored.%GetTypeOf("watchingThreshold")'="number")||(stored.%GetTypeOf("warningThreshold")'="number") quit $$$ERROR($$$GeneralError,"KPI "_kpiName_" has no numeric thresholds")
    set watching=stored.%Get("watchingThreshold"),warning=stored.%Get("warningThreshold")
    quit $$$OK
}

/// One engine call: GetKpiValue of the KPI, expanded by dimension unless dimension is "". The call runs
/// in its own request and response, so no query parameter of the web request filters the KPI and no
/// engine status leaks into our reply (Pitfalls 6 and 7). The engine also writes a dump of its request to
/// the principal device on every call, which in a web request would land in the response body before the
/// JSON: the REST flag %response.IgnoreRESTOutput (the one the dispatcher sets for IgnoreWrites) makes the
/// web layer drop direct writes, and it is set on the caller's response and on the engine's own for the
/// call only. An exception (<DIVIDE> for a supplier without delivered shipments, a lock during a cube
/// rebuild) or an HTTP status of 400 or more in the engine's response is an error; answer is "" then.
ClassMethod Engine(kpiName As %String, dimension As %String, Output answer As %DynamicAbstractObject) As %Status
{
    set answer=""
    set outer=$get(%response),was=""
    if $isobject(outer) {
        set was=outer.IgnoreRESTOutput
        set outer.IgnoreRESTOutput=1
    }
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set %response.IgnoreRESTOutput=1
    set sc=$$$OK
    try {
        if dimension'="" set %request.Data("expandDimension",1)=dimension
        set answer=##class(SC.Core.API.KPI.KpiApiImpl).GetKpiValue(kpiName)
        if +%response.Status>=400 {
            set text=$select($isobject(answer):answer.%ToJSON(),1:$get(answer))
            set answer=""
            set sc=$$$ERROR($$$GeneralError,"GetKpiValue of "_kpiName_" answered "_%response.Status_": "_text)
        }
    } catch ex {
        set answer=""
        set sc=ex.AsStatus()
    }
    if $isobject(outer) set outer.IgnoreRESTOutput=was
    quit sc
}

/// The number of delivered shipments, by SQL. It is only the D-49 guard against a stale or half-built
/// cube: it is compared with the engine's base and never shown.
ClassMethod DeliveredCount(Output n As %Integer) As %Status
{
    set n=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT COUNT(*) FROM SC_Data.SupplyShipment WHERE actualTimeOfArrival IS NOT NULL")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    if 'rs.%Next() quit $$$ERROR($$$GeneralError,"delivered count SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set n=+rs.%GetData(1)
    quit $$$OK
}

/// The suppliers by name, for the labels of the engine rows: supplierByName(name) is the supplier id and
/// supplierByName(name,"n") how many Supplier rows have that name. A supplier without a name cannot be
/// matched and is left out.
ClassMethod SupplierNames(ByRef supplierByName) As %Status
{
    kill supplierByName
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid, name FROM SC_Data.Supplier")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    while rs.%Next() {
        set name=rs.%Get("name")
        if name="" continue
        set supplierByName(name)=rs.%Get("uid")
        set supplierByName(name,"n")=$get(supplierByName(name,"n"))+1
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"supplier names SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    quit $$$OK
}

/// Guards 2 to 6 and D-49, and the figures. Pure. total is the engine answer without expansion,
/// expanded the answer expanded by supplier, supplierByName the array of SupplierNames, delivered the
/// SQL count of delivered shipments and watching and warning the thresholds. An error says which guard
/// failed; result is "" for an error. The guards: both answers are envelopes with a values array (an
/// error envelope has none); the total is the one row "kpi"; the expanded rows are supplier rows, not the
/// single kpi row of a bad dimension; every row has whole numeric counts with 0 <= rawValue <=
/// baseValue and baseValue above 0; every label is exactly one supplier name and appears once; the
/// rows add up to the total; the total base equals the delivered count (D-49).
ClassMethod Parse(total As %DynamicObject, expanded As %DynamicObject, ByRef supplierByName, delivered As %Integer, watching As %Numeric, warning As %Numeric, Output result As %DynamicObject) As %Status
{
    set result=""
    if '$isvalidnum($get(watching))||'$isvalidnum($get(warning)) quit $$$ERROR($$$GeneralError,"the thresholds are not numbers")
    if (watching<0)||(warning>100)||(watching>warning) quit $$$ERROR($$$GeneralError,"the thresholds are not 0 <= watching <= warning <= 100")
    set sc=..Rows(total,"",.totalRows)
    if $$$ISERR(sc) quit sc
    set sc=..Rows(expanded,"supplier",.rows)
    if $$$ISERR(sc) quit sc
    if totalRows.%Size()'=1 quit $$$ERROR($$$GeneralError,"the total answer has "_totalRows.%Size()_" rows, not 1")
    set totalRow=totalRows.%Get(0)
    if totalRow.label'="kpi" quit $$$ERROR($$$GeneralError,"the total answer row is labelled "_totalRow.label_", not kpi")
    if rows.%Size()=0 quit $$$ERROR($$$GeneralError,"the expanded answer has no supplier row")
    if (rows.%Size()=1)&&(rows.%Get(0).label="kpi") quit $$$ERROR($$$GeneralError,"the expanded answer is the single kpi row: the dimension was ignored")
    if totalRow.base'=+$get(delivered) quit $$$ERROR($$$GeneralError,"the engine counts "_totalRow.base_" delivered shipments, SQL counts "_$get(delivered))
    kill seen,worst
    set (sumRaw,sumBase)=0
    set it=rows.%GetIterator()
    while it.%GetNext(.i,.row) {
        set label=row.label
        if $data(seen(label)) return $$$ERROR($$$GeneralError,"the label "_label_" appears twice in the expanded answer")
        set seen(label)=""
        if '$data(supplierByName(label)) return $$$ERROR($$$GeneralError,"the label "_label_" is not a supplier name")
        if $get(supplierByName(label,"n"))'=1 return $$$ERROR($$$GeneralError,"the label "_label_" matches "_$get(supplierByName(label,"n"))_" suppliers, not 1")
        set sumRaw=sumRaw+row.raw,sumBase=sumBase+row.base
    }
    if (sumRaw'=totalRow.raw)||(sumBase'=totalRow.base) quit $$$ERROR($$$GeneralError,"the supplier rows add up to "_sumRaw_" of "_sumBase_", the total says "_totalRow.raw_" of "_totalRow.base)
    set bySupplier={}
    set it=rows.%GetIterator()
    while it.%GetNext(.i,.row) {
        set id=supplierByName(row.label),raw=row.raw,base=row.base
        set entry={}
        do entry.%Set("delivered",base,"number")
        do entry.%Set("onTime",base-raw,"number")
        do entry.%Set("late",raw,"number")
        do entry.%Set("onTimePct",##class(BasketRisk.Briefing.Format).Pct(base-raw,base),"string")
        do entry.%Set("latePct",##class(BasketRisk.Briefing.Format).Pct(raw,base),"string")
        do entry.%Set("status",..Status(raw,base,watching,warning),"string")
        do bySupplier.%Set(id,entry)
        set order=$select($data(worst)=0:1,1:..Worse(raw,base,worstRaw,worstBase))
        if order=1 {
            kill worst
            set worst(id)=row.label,worstRaw=raw,worstBase=base
        } elseif order=0 {
            set worst(id)=row.label
        }
    }
    set worstList=[]
    set id=""
    for {
        set id=$order(worst(id))
        if id="" quit
        set entry=bySupplier.%Get(id)
        set one={}
        do one.%Set("supplier",id,"string")
        do one.%Set("name",worst(id),"string")
        do one.%Set("onTimePct",entry.onTimePct,"string")
        do one.%Set("latePct",entry.latePct,"string")
        do one.%Set("status",entry.status,"string")
        do worstList.%Push(one)
    }
    set result={}
    do result.%Set("delivered",totalRow.base,"number")
    do result.%Set("onTime",totalRow.base-totalRow.raw,"number")
    do result.%Set("late",totalRow.raw,"number")
    do result.%Set("onTimePct",##class(BasketRisk.Briefing.Format).Pct(totalRow.base-totalRow.raw,totalRow.base),"string")
    do result.%Set("latePct",##class(BasketRisk.Briefing.Format).Pct(totalRow.raw,totalRow.base),"string")
    do result.%Set("watching",+watching,"number")
    do result.%Set("warning",+warning,"number")
    do result.%Set("worst",worstList)
    do result.%Set("bySupplier",bySupplier)
    quit $$$OK
}

/// The rows of one engine answer, validated: [{label, raw, base}]. The answer is an object with a values
/// array (an error envelope has none) and the expandDimension that was asked for (none when dimension is
/// ""). Every row has a text label and a details object with whole numeric rawValue and baseValue,
/// baseValue above 0 and 0 <= rawValue <= baseValue. The rounded-up value of the row is never read.
ClassMethod Rows(answer As %DynamicAbstractObject, dimension As %String, Output rows As %DynamicArray) As %Status
{
    set rows=""
    if '$isobject($get(answer))||'answer.%IsA("%Library.DynamicObject") quit $$$ERROR($$$GeneralError,"the engine answer is not an object")
    if answer.%GetTypeOf("values")'="array" quit $$$ERROR($$$GeneralError,"the engine answer has no values: "_answer.%ToJSON())
    if answer.%Get("expandDimension")'=dimension quit $$$ERROR($$$GeneralError,"the engine answer is expanded by '"_answer.%Get("expandDimension")_"', not '"_dimension_"'")
    set found=[]
    set it=answer.values.%GetIterator()
    while it.%GetNext(.i,.row) {
        if '$isobject(row)||'row.%IsA("%Library.DynamicObject") return $$$ERROR($$$GeneralError,"engine row "_i_" is not an object")
        set label=row.%Get("label")
        if (row.%GetTypeOf("label")'="string")||(label="") return $$$ERROR($$$GeneralError,"engine row "_i_" has no label")
        set details=row.%Get("details")
        if '$isobject(details)||'details.%IsA("%Library.DynamicObject") return $$$ERROR($$$GeneralError,"engine row "_label_" has no details")
        if (details.%GetTypeOf("rawValue")'="number")||(details.%GetTypeOf("baseValue")'="number") return $$$ERROR($$$GeneralError,"engine row "_label_" has no numeric counts")
        set raw=details.%Get("rawValue"),base=details.%Get("baseValue")
        if (raw'=(raw\1))||(base'=(base\1)) return $$$ERROR($$$GeneralError,"engine row "_label_" has counts that are not whole numbers")
        if base<1 return $$$ERROR($$$GeneralError,"engine row "_label_" has a base of "_base)
        if (raw<0)||(raw>base) return $$$ERROR($$$GeneralError,"engine row "_label_" has "_raw_" late of "_base)
        do found.%Push({"label":(label),"raw":(raw),"base":(base)})
    }
    set rows=found
    quit $$$OK
}

/// The status of a supplier from the exact late share (D-48): "warning" when the late share is above the
/// warning threshold, "watching" when above the watching threshold, else "below". Strict comparisons on
/// integers, never on a rounded percentage: exactly 35.0 is below and exactly 40.0 is watching.
ClassMethod Status(raw As %Integer, base As %Integer, watching As %Numeric, warning As %Numeric) As %String
{
    if (raw*100)>(warning*base) quit "warning"
    if (raw*100)>(watching*base) quit "watching"
    quit "below"
}

/// Compares two suppliers on their exact on-time share, by cross-multiplying: 1 when the first has the
/// lower on-time share (the worse one), -1 when it has the higher, 0 when they are equal (D-10, D-43).
ClassMethod Worse(raw1 As %Integer, base1 As %Integer, raw2 As %Integer, base2 As %Integer) As %Integer
{
    set first=(base1-raw1)*base2,second=(base2-raw2)*base1
    quit $select(first<second:1,first>second:-1,1:0)
}

}
