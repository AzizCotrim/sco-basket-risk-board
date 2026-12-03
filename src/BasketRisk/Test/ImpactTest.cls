/// The lot to zone link and the impact chain of a zone, compared with the answer key
/// data/zone-expected.json, which scripts/zone_oracle.py wrote from raw rows before this code existed
/// (D-28). Run scripts/setup_zones.sh first. run_tests.sh copies data/ into the container. These
/// tests only read.
Class BasketRisk.Test.ImpactTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/zone-expected.json";

Parameter TODAY = "2026-12-11";

/// Every lot has its zone row, DOCK's exposed lots are the key's in the same order, and the full
/// DOCK chain of a 7-day window equals the key (D-04, D-18, D-19, D-22, D-24).
Method TestDockChainMatchesKey()
{
    set sc=..ReadKey(.key)
    do $$$AssertStatusOK(sc,"the answer key is readable")
    return:$$$ISERR(sc)

    do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone"),key."lot_zones".lots.%Size(),"one lot zone row per lot of the key")
    set iterator=key."lot_zones".counts.%GetIterator()
    while iterator.%GetNext(.zone,.count) {
        do $$$AssertEquals(..Number("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone WHERE zoneId = ?",zone),count,"lots in "_zone)
    }

    set expected=..KeyZone(key,..#TODAY,"DOCK",.run)
    do $$$AssertTrue($isobject(expected),"the key has DOCK at "_..#TODAY)
    return:'$isobject(expected)

    set sc=##class(BasketRisk.Humidity.Exposure).ExposedLots("DOCK",..#TODAY,.lots)
    do $$$AssertStatusOK(sc,"ExposedLots DOCK")
    return:$$$ISERR(sc)
    do $$$AssertEquals(..Values(lots,"uid"),..List(expected.exposed),"DOCK exposed lots in the key's order")
    do ..AssertLotFields(key,lots)

    set sc=##class(BasketRisk.Humidity.Impact).Chain("DOCK",..#TODAY,run."window_days",.chain)
    do $$$AssertStatusOK(sc,"Chain DOCK")
    return:$$$ISERR(sc)
    do $$$AssertEquals(chain.windowEnd,"2026-12-18 00:00:00","window end of 7 days")
    do ..AssertChain(chain,expected,run)
}

/// Every field of a chain against the key's entry of the zone in a run.
Method AssertChain(chain As %DynamicObject, expected As %DynamicObject, run As %DynamicObject)
{
    set zone=expected.zone
    do $$$AssertEquals(chain.zone,zone,zone_" zone")
    do $$$AssertEquals(chain.today,run.today,zone_" today")
    do $$$AssertEquals(chain.windowDays,run."window_days",zone_" windowDays")
    do $$$AssertEquals(chain.windowEnd,run."window_end",zone_" windowEnd")
    do $$$AssertEquals(chain.lots,expected.lots,zone_" lot count")
    do $$$AssertEquals(chain.units,expected.units,zone_" units")
    do $$$AssertEquals(chain.firstLot,expected."first_lot",zone_" first lot")
    do $$$AssertEquals(..List(chain.exposed),..List(expected.exposed),zone_" exposed uids")
    do $$$AssertEquals(..Rows(chain.baskets,"id,orders"),..Rows(expected.baskets,"id,orders"),zone_" baskets with their order counts, in order")
    do $$$AssertEquals(chain.orderCount,expected.orders,zone_" distinct affected orders")
    do $$$AssertEquals(..Values(chain.orders,"uid"),..List(expected."order_uids"),zone_" order uids, sorted")
    do $$$AssertEquals(..Rows(chain.stores,"id,orders,earliest"),..Rows(expected.stores,"id,orders,earliest"),zone_" stores with count and earliest date, in order")
    set incomplete=0
    set iterator=chain.orders.%GetIterator()
    while iterator.%GetNext(.i,.order) {
        if (order.customer="")||(order.requested'?4N1"-"2N1"-"2N1" "2N1":"2N1":"2N.E)||'(run."window_end"]order.requested) set incomplete=incomplete+1
    }
    do $$$AssertEquals(incomplete,0,zone_" orders without a customer or a requested date before the window end")
}

/// item, quantity and expiry of every listed lot equal the key's lot of the same uid.
Method AssertLotFields(key As %DynamicObject, lots As %DynamicArray)
{
    set iterator=key."lot_zones".lots.%GetIterator()
    while iterator.%GetNext(.i,.lot) {
        set known(lot.uid)=lot.item_"|"_(+lot.quantity)_"|"_lot.expires
    }
    set different=0,first=""
    set iterator=lots.%GetIterator()
    while iterator.%GetNext(.i,.lot) {
        if $get(known(lot.uid))'=(lot.item_"|"_(+lot.quantity)_"|"_lot.expires) {
            set different=different+1
            if first="" set first=lot.%ToJSON()
        }
    }
    do $$$AssertEquals(different,0,"exposed lots whose item, quantity or expiry differ from the key, first "_first)
}

ClassMethod ReadKey(Output key As %DynamicObject) As %Status
{
    set key=""
    if '##class(%File).Exists(..#KEYFILE) quit $$$ERROR($$$GeneralError,"missing file "_..#KEYFILE)
    try {
        set key=##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
        set sc=$$$OK
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The key's entry of a zone in the run of today; run is that run.
ClassMethod KeyZone(key As %DynamicObject, today As %String, zone As %String, Output run As %DynamicObject) As %DynamicObject
{
    set run=""
    set runs=key.runs.%GetIterator()
    while runs.%GetNext(.i,.candidate) {
        continue:candidate.today'=today
        set zones=candidate.zones.%GetIterator()
        while zones.%GetNext(.n,.entry) {
            if entry.zone=zone {
                set run=candidate
                return entry
            }
        }
    }
    quit ""
}

/// The values of a JSON array, joined with spaces.
ClassMethod List(array As %DynamicArray) As %String
{
    set text=""
    set iterator=array.%GetIterator()
    while iterator.%GetNext(.i,.value) {
        set text=text_" "_value
    }
    quit array.%Size()_":"_text
}

/// One property of every object of a JSON array, joined with spaces.
ClassMethod Values(array As %DynamicArray, name As %String) As %String
{
    set values=[]
    set iterator=array.%GetIterator()
    while iterator.%GetNext(.i,.object) {
        do values.%Push(object.%Get(name))
    }
    quit ..List(values)
}

/// The named properties of every object of a JSON array, for example "PROD007,13 PROD008,12".
ClassMethod Rows(array As %DynamicArray, names As %String) As %String
{
    set text=""
    set iterator=array.%GetIterator()
    while iterator.%GetNext(.i,.object) {
        set row=""
        for n=1:1:$length(names,",") {
            set row=row_$select(n=1:"",1:",")_object.%Get($piece(names,",",n))
        }
        set text=text_" "_row
    }
    quit array.%Size()_":"_text
}

/// The column n of the first row of a bound statement, "" when it fails.
ClassMethod Number(sql As %String, args...) As %String
{
    set rs=##class(%SQL.Statement).%ExecDirect(,sql,args...)
    if (rs.%SQLCODE<0)||'rs.%Next() quit ""
    quit rs.%Get("n")
}

}
