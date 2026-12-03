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

/// The chain of every zone of the run equals the key; a zone without exposed lots gives an empty
/// chain, not an error.
Method TestChainMatchesKeyAllZones()
{
    set sc=..ReadKey(.key)
    do $$$AssertStatusOK(sc,"the answer key is readable")
    return:$$$ISERR(sc)
    set zones=0,empty=0
    set iterator=key.runs.%Get(0).zones.%GetIterator()
    while iterator.%GetNext(.i,.entry) {
        set expected=..KeyZone(key,..#TODAY,entry.zone,.run)
        do $$$AssertTrue($isobject(expected),"the key has "_entry.zone_" at "_..#TODAY)
        continue:'$isobject(expected)
        set sc=##class(BasketRisk.Humidity.Impact).Chain(expected.zone,..#TODAY,run."window_days",.chain)
        do $$$AssertStatusOK(sc,"Chain "_expected.zone)
        continue:$$$ISERR(sc)
        set zones=zones+1
        do ..AssertChain(chain,expected,run)
        if expected.lots=0 {
            set empty=empty+1
            do $$$AssertEquals(chain.lots_" ["_chain.firstLot_"] "_chain.exposed.%Size()_" "_chain.baskets.%Size()_" "_chain.orderCount_" "_chain.orders.%Size()_" "_chain.stores.%Size(),"0 [] 0 0 0 0 0",expected.zone_" has an empty chain")
        }
    }
    do $$$AssertEquals(zones,4,"four zones compared")
    do $$$AssertTrue((empty>0)&&(empty<zones),"the run has zones with and without exposed lots")
}

/// Only lots of the five soft items are ever exposed (D-06, ZONE-04), checked on the stored lots.
Method TestSoftOnly()
{
    set soft=","_##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS_","
    set checked=0,other=""
    for zone="DOCK","RECEIVING","STORAGE","PICKING" {
        set sc=##class(BasketRisk.Humidity.Impact).Chain(zone,..#TODAY,7,.chain)
        do $$$AssertStatusOK(sc,"Chain "_zone)
        continue:$$$ISERR(sc)
        set iterator=chain.exposed.%GetIterator()
        while iterator.%GetNext(.i,.uid) {
            set checked=checked+1
            set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT productId FROM SC_Data.ProductInventory WHERE uid = ?",uid)
            set item=$select(rs.%Next():rs.%Get("productId"),1:"")
            if (item="")||'(soft[(","_item_",")) set other=other_" "_zone_":"_uid_":"_item
        }
    }
    do $$$AssertTrue(checked>0,"some lot is exposed")
    do $$$AssertEquals(other,"","exposed lots that are not of a soft item")
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone z JOIN SC_Data.ProductInventory p ON p.uid = z.lotId WHERE z.zoneId = ? AND p.quantity > ?","RECEIVING",0)
    do $$$AssertTrue(rs.%Next()&&(rs.%Get("n")>0),"RECEIVING holds lots in stock, none of them soft")
}

/// The number of affected DOCK orders, counted by a second SQL with its own joins that uses
/// neither Impact nor Exposure (D-18, D-19, D-28).
Method TestOrderCountIndependentSql()
{
    set sc=##class(BasketRisk.Humidity.Impact).Chain("DOCK",..#TODAY,7,.chain)
    do $$$AssertStatusOK(sc,"Chain DOCK")
    return:$$$ISERR(sc)
    set count=..IndependentOrderCount("DOCK",..#TODAY_" 00:00:00","2026-12-18 00:00:00")
    do $$$AssertTrue(count>0,"the independent SQL finds orders")
    do $$$AssertEquals(chain.orderCount,count,"DOCK affected orders equal the independent count")
}

/// An order with lines of two affected baskets counts once.
Method TestTotalIsDistinct()
{
    set sc=##class(BasketRisk.Humidity.Impact).Chain("DOCK",..#TODAY,7,.chain)
    do $$$AssertStatusOK(sc,"Chain DOCK")
    return:$$$ISERR(sc)
    set sum=0
    set iterator=chain.baskets.%GetIterator()
    while iterator.%GetNext(.i,.basket) {
        set sum=sum+basket.orders
    }
    set iterator=chain.orders.%GetIterator()
    while iterator.%GetNext(.i,.order) {
        set seen(order.uid)=""
    }
    set uid="",distinct=0
    for {
        set uid=$order(seen(uid))
        quit:uid=""
        set distinct=distinct+1
    }
    do $$$AssertTrue(chain.orderCount<sum,"the total "_chain.orderCount_" is below the sum of the basket counts "_sum)
    do $$$AssertEquals(chain.orderCount,distinct,"the total is the number of distinct order uids")
    do $$$AssertEquals(chain.orders.%Size(),distinct,"no order is listed twice")
    set perStore=0
    set iterator=chain.stores.%GetIterator()
    while iterator.%GetNext(.i,.store) {
        set perStore=perStore+store.orders
    }
    do $$$AssertEquals(perStore,distinct,"the store counts add up to the total")
}

/// The window is a parameter: 8 days end one day later and agree with the independent count.
Method TestWindowDays()
{
    set sc=##class(BasketRisk.Humidity.Impact).Chain("DOCK",..#TODAY,7,.week)
    do $$$AssertStatusOK(sc,"Chain DOCK, 7 days")
    return:$$$ISERR(sc)
    set sc=##class(BasketRisk.Humidity.Impact).Chain("DOCK",..#TODAY,8,.longer)
    do $$$AssertStatusOK(sc,"Chain DOCK, 8 days")
    return:$$$ISERR(sc)
    do $$$AssertEquals(longer.windowDays,8,"windowDays")
    do $$$AssertEquals(longer.windowEnd,"2026-12-19 00:00:00","window end of 8 days")
    do $$$AssertTrue(longer.orderCount'<week.orderCount,"a longer window keeps every order")
    do $$$AssertEquals(longer.orderCount,..IndependentOrderCount("DOCK",..#TODAY_" 00:00:00","2026-12-19 00:00:00"),"8-day orders equal the independent count")
}

/// Bad input is refused and no chain is returned.
Method TestInputErrors()
{
    do ..AssertRefused("NOZONE",..#TODAY,7,"unknown zone")
    do ..AssertRefused("",..#TODAY,7,"empty zone")
    do ..AssertRefused("DOCK","2026-13-01",7,"today that is no date")
    do ..AssertRefused("DOCK","",7,"empty today")
    for days=0,"",-1,1.5,1000,"7a" {
        do ..AssertRefused("DOCK",..#TODAY,days,"window of """_days_""" days")
    }
    set sc=##class(BasketRisk.Humidity.Exposure).ExposedLots("DOCK","2026-13-01",.lots)
    do $$$AssertStatusNotOK(sc,"ExposedLots refuses a date that is no date")
}

Method AssertRefused(zone As %String, today As %String, days As %String, label As %String)
{
    set sc=##class(BasketRisk.Humidity.Impact).Chain(zone,today,days,.chain)
    do $$$AssertStatusNotOK(sc,label_" is an error")
    do $$$AssertEquals($isobject($get(chain)),0,label_" gives no chain")
}

/// Distinct OPEN orders requested before windowEnd with a line of a basket whose BOM uses an item
/// that has, in the zone, a soft lot in stock and not expired at todayStart.
ClassMethod IndependentOrderCount(zone As %String, todayStart As %String, windowEnd As %String) As %String
{
    quit ..Number("SELECT COUNT(DISTINCT o.uid) AS n FROM SC_Data.SalesOrder o JOIN SC_Data.SalesOrderLine l ON l.salesOrderId = o.uid JOIN SC_Data.BOM b ON b.productId = l.productId JOIN SC_Data.ProductInventory p ON p.productId = b.itemId JOIN SC_Data.BasketRiskLotZone z ON z.lotId = p.uid WHERE z.zoneId = ? AND p.productId IN (?,?,?,?,?) AND p.quantity > ? AND p.expirationDate >= ? AND o.orderStatus = ? AND o.requestedDeliveryDate < ?",zone,"PART001","PART003","PART004","PART005","PART006",0,todayStart,"OPEN",windowEnd)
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
