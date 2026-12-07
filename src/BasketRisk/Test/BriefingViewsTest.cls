/// The SQL views Power BI imports (BRF-06, D-32) against the bi section of the answer key
/// data/briefing-expected.json (D-35). The key tests read the installed views, the live tables and the
/// running production, so run scripts/setup_briefing.sh first and keep the production at the today of the
/// key. The boundary tests run the SELECT text of a view with every SC_Data table replaced by literal
/// rows, so the rule under test is the installed one and no row of SC_Data is written.
Class BasketRisk.Test.BriefingViewsTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/briefing-expected.json";

Parameter TODAY = "2026-12-11";

ClassMethod Key() As %DynamicObject
{
    quit ##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
}

/// A business today that cannot be read, for the test of the views when BusinessToday fails.
ClassMethod FailingDay() As %String [ SqlName = BriefingViewsTestFailingDay, SqlProc ]
{
    quit ##class(BasketRisk.Setup.BIViews).RequireDay($$$ERROR($$$GeneralError,"no today"),"")
}

/// The rows of a constant query in ODBC select mode, as objects with the column names; a NULL is JSON
/// null and every other value is text. error is "" or the SQL error.
ClassMethod Query(sql As %String, Output error As %String) As %DynamicArray
{
    set error="",rows=[]
    set statement=##class(%SQL.Statement).%New()
    set statement.%SelectMode=1
    set sc=statement.%Prepare(sql)
    if $$$ISERR(sc) {
        set error=$system.Status.GetErrorText(sc)
        quit rows
    }
    set rs=statement.%Execute()
    if rs.%SQLCODE<0 {
        set error="SQLCODE "_rs.%SQLCODE_" "_rs.%Message
        quit rows
    }
    set columns=statement.%Metadata.columns
    while rs.%Next() {
        set row={}
        for i=1:1:columns.Count() {
            set value=rs.%GetData(i)
            do row.%Set(columns.GetAt(i).colName,value,$select(value="":"null",1:"string"))
        }
        do rows.%Push(row)
    }
    if rs.%SQLCODE<0 set error="SQLCODE "_rs.%SQLCODE_" "_rs.%Message
    quit rows
}

/// A key value or a view cell as comparable text: NULL is "<null>", a boolean is 1 or 0.
ClassMethod Cell(row As %DynamicObject, field As %String) As %String
{
    set type=row.%GetTypeOf(field)
    if type="unassigned" quit "<missing>"
    if type="null" quit "<null>"
    quit row.%Get(field)
}

/// The view rows equal the expected rows, in order, in every named field.
Method AssertRows(sql As %String, expected As %DynamicArray, fields As %String, what As %String)
{
    set rows=..Query(sql,.error)
    do $$$AssertEquals(error,"",what_": the query runs")
    do $$$AssertEquals(rows.%Size(),expected.%Size(),what_": row count")
    if rows.%Size()'=expected.%Size() quit
    set differ=0,first=""
    for i=0:1:expected.%Size()-1 {
        for j=1:1:$length(fields,",") {
            set field=$piece(fields,",",j)
            set want=..Cell(expected.%Get(i),field),have=..Cell(rows.%Get(i),field)
            if want'=have {
                set differ=differ+1
                if first="" set first="row "_i_" "_field_": expected "_want_", got "_have
            }
        }
    }
    do $$$AssertEquals(differ,0,what_": every field equals "_$select(first="":"the expected one",1:"("_first_")"))
}

/// The SELECT of a view parameter, with BasketRisk_Setup.BusinessToday() kept.
ClassMethod ViewSelect(name As %String) As %String
{
    quit $piece($parameter("BasketRisk.Setup.BIViews",name)," AS ",2,*)
}

/// A derived table of literal rows. columns is a comma list of name:type (s text, t timestamp, n
/// number); every row is a $listbuild of the same length, "" for NULL.
ClassMethod Derived(columns As %String, rows...) As %String
{
    set text=""
    for r=1:1:$get(rows) {
        set one=""
        for c=1:1:$length(columns,",") {
            set name=$piece($piece(columns,",",c),":",1),type=$piece($piece(columns,",",c),":",2)
            set value=$list(rows(r),c)
            set literal=$select(value="":"NULL",type="n":+value,1:"'"_value_"'")
            if type="t" set literal="CAST("_literal_" AS TIMESTAMP)"
            if type="n",value="" set literal="CAST(NULL AS INTEGER)"
            set one=one_$select(c=1:"",1:", ")_literal_" AS "_name
        }
        set text=text_$select(r=1:"",1:" UNION ALL ")_"SELECT "_one
    }
    quit "("_text_")"
}

/// The SELECT of a view with each SC_Data table of tables(name) replaced by its derived rows.
Method Synthetic(view As %String, ByRef tables) As %String
{
    set sql=..ViewSelect(view)
    for table="SupplyShipmentLine","SupplyShipment","Supplier","Product","BOM" {
        if $data(tables(table)) set sql=$replace(sql,"SC_Data."_table_" ",tables(table)_" ")
    }
    do $$$AssertNotEquals(sql,"",view_" has a SELECT")
    do $$$AssertTrue(sql'["SC_Data.",view_": no live table is left in the synthetic query")
    quit sql
}

Method TestBusinessToday()
{
    set rows=..Query("SELECT BasketRisk_Setup.BusinessToday() AS today",.error)
    do $$$AssertEquals(error,"","BusinessToday runs")
    if error'="" quit
    do $$$AssertEquals(rows.%Get(0).today,..#TODAY,"the business today of the key")
    set sc=##class(BasketRisk.Lot.Stock).Settings(.today,.expiry,.order,.prefix)
    do $$$AssertStatusOK(sc,"the settings are readable")
    do $$$AssertEquals(rows.%Get(0).today,today,"equal to Stock.Settings today")
}

/// A today that cannot be read raises, so no view can answer with a NULL today and zero overdue
/// (T-05-39).
Method TestTodayNeverNull()
{
    set thrown=0
    try {
        do ##class(BasketRisk.Setup.BIViews).RequireDay($$$ERROR($$$GeneralError,"no setting"),"2026-12-11")
    } catch ex {
        set thrown=ex.AsStatus()["no setting"
    }
    do $$$AssertTrue(thrown,"a failed read raises its status")
    set thrown=0
    try {
        do ##class(BasketRisk.Setup.BIViews).RequireDay($$$OK,"")
    } catch ex {
        set thrown=1
    }
    do $$$AssertTrue(thrown,"an empty today raises")
    for view="CONTEXT","SUPPLIERRANKING","LATEPOLINE","SUPPLIERBASKET" {
        do ..AssertFailsWithoutToday(view)
    }
}

/// The view's own SELECT, with a today that raises, is an SQL error and not an answer.
Method AssertFailsWithoutToday(view As %String)
{
    set sql=..ViewSelect(view)
    do $$$AssertTrue(sql["BasketRisk_Setup.BusinessToday()",view_" reads the business today")
    set sql=$replace(sql,"BasketRisk_Setup.BusinessToday()","BasketRisk_Test.BriefingViewsTestFailingDay()")
    do ..Query(sql,.error)
    do $$$AssertTrue((error["SQLCODE -149")&&(error["no today"),view_" fails without a today: "_error)
}

/// The strict comparison of the page (D-48): a late share of exactly 35.0 is below, exactly 40.0 is
/// watching.
Method TestStatusBoundary()
{
    for case=$listbuild(14,40,"below"),$listbuild(16,40,"watching"),$listbuild(401,1000,"warning"),$listbuild(5,0,"<null>") {
        set rows=..Query("SELECT BasketRisk_Setup.BriefingStatus("_$list(case,1)_","_$list(case,2)_",35,40) AS status",.error)
        do $$$AssertEquals(error,"","BriefingStatus runs")
        if error'="" quit
        do $$$AssertEquals(..Cell(rows.%Get(0),"status"),$list(case,3),$list(case,1)_" late of "_$list(case,2))
    }
    do ..Query("SELECT BasketRisk_Setup.BriefingStatus(1,2,NULL,NULL) AS status",.error)
    do $$$AssertTrue((error["SQLCODE -149")&&(error["thresholds are not numbers"),"a status without thresholds is an error, not a colour: "_error)
}

/// One decimal, half up, from the same formatter as the page.
Method TestPct()
{
    for case=$listbuild(994,1667,"59.6"),$listbuild(1,3000,"<0.1"),$listbuild(0,5,"0.0"),$listbuild(1,16,"6.3"),$listbuild(0,0,"<null>") {
        set rows=..Query("SELECT BasketRisk_Setup.BriefingPct("_$list(case,1)_","_$list(case,2)_") AS pct",.error)
        do $$$AssertEquals(error,"","BriefingPct runs")
        if error'="" quit
        do $$$AssertEquals(..Cell(rows.%Get(0),"pct"),$list(case,3),$list(case,1)_" of "_$list(case,2))
    }
}

Method TestContextRow()
{
    do ..AssertRows("SELECT businessToday, watching, warning FROM BasketRisk_BI.Context",[(..Key().bi.context)],"businessToday,watching,warning","Context")
    do $$$AssertTrue($parameter("BasketRisk.Setup.BIViews","CONTEXT")[("'"_##class(BasketRisk.Setup.Briefing).#KPINAME_"'"),"the thresholds come from the briefing KPI")
}

Method TestRankingRows()
{
    set expected=..Key().bi.supplierRanking
    do ..AssertRows("SELECT supplier, name, overduePos, promisedLatePos, delivered, lateDelivered, onTimePct, status, chaseRank FROM BasketRisk_BI.SupplierRanking ORDER BY chaseRank",expected,"supplier,name,overduePos,promisedLatePos,delivered,lateDelivered,onTimePct,status,chaseRank","SupplierRanking")
}

/// 28800 seconds after committed is on time and 28801 is late (D-45); a late share of exactly 40.0 is
/// watching; a committed day equal to today is not overdue and equal days are not promised late (D-02);
/// a supplier without a delivery has no percentage and no status; ties are ranked by supplier id.
Method TestRankingBoundaries()
{
    set tables("Supplier")=..Derived("uid:s,name:s",$listbuild("SUP-A","Alpha"),$listbuild("SUP-B","Beta"),$listbuild("SUP-C","Gamma"))
    set tables("SupplyShipment")=..Derived("uid:s,supplierId:s,committedTimeOfArrival:t,requestedTimeOfArrival:t,actualTimeOfArrival:t",
        $listbuild("D1","SUP-A","2026-12-01 09:00:00","2026-12-01 09:00:00","2026-12-01 17:00:00"),
        $listbuild("D2","SUP-A","2026-12-01 09:00:00","2026-12-01 09:00:00","2026-12-01 17:00:01"),
        $listbuild("D3","SUP-A","2026-12-01 09:00:00","2026-12-01 09:00:00","2026-12-02 09:00:00"),
        $listbuild("D4","SUP-A","2026-12-01 09:00:00","2026-12-01 09:00:00","2026-12-01 09:00:00"),
        $listbuild("D5","SUP-A","2026-12-01 09:00:00","2026-12-01 09:00:00","2026-11-30 09:00:00"),
        $listbuild("T1","SUP-B","2026-12-11 00:00:00","2026-12-11 23:00:00",""),
        $listbuild("T2","SUP-C","2026-12-10 23:59:59","2026-12-09 09:00:00",""))
    set tables("SupplyShipmentLine")=..Derived("supplyShipmentId:s,purchaseOrderId:s",
        $listbuild("T1","PO-1"),$listbuild("T2","po-2"),$listbuild("T2","po-2"),$listbuild("T2","PO-2"))
    set expected=[
        {"supplier":"SUP-C","overduePos":"2","promisedLatePos":"2","delivered":"0","lateDelivered":"0","onTimePct":null,"status":null,"chaseRank":"1"},
        {"supplier":"SUP-A","overduePos":"0","promisedLatePos":"0","delivered":"5","lateDelivered":"2","onTimePct":"60.0","status":"watching","chaseRank":"2"},
        {"supplier":"SUP-B","overduePos":"0","promisedLatePos":"0","delivered":"0","lateDelivered":"0","onTimePct":null,"status":null,"chaseRank":"3"}
    ]
    set sql=..Synthetic("SUPPLIERRANKING",.tables)
    do ..AssertRows("SELECT * FROM ("_sql_") v ORDER BY v.chaseRank",expected,"supplier,overduePos,promisedLatePos,delivered,lateDelivered,onTimePct,status,chaseRank","synthetic SupplierRanking")
}

/// One row per late PO and item, names included.
Method TestLatePOLineRows()
{
    set fields="po,supplier,item,itemName,units,requested,committed,overdue,promisedLate"
    do ..AssertRows("SELECT po, supplier, item, itemName, units, requested, committed, overdue, promisedLate FROM BasketRisk_BI.LatePOLine ORDER BY %EXACT(po), %EXACT(item)",..Key().bi.latePoLines,fields,"LatePOLine")
}

/// A committed day equal to today is not overdue and equal days are not promised late (D-02); lines of
/// one PO and item are one row; a delivered shipment is not listed; an item without a Product row has no
/// name; ids keep their case.
Method TestLatePOLineBoundaries()
{
    set tables("SupplyShipment")=..Derived("uid:s,supplierId:s,committedTimeOfArrival:t,requestedTimeOfArrival:t,actualTimeOfArrival:t",
        $listbuild("T1","SUP-A","2026-12-11 09:00:00","2026-12-11 23:00:00",""),
        $listbuild("T2","SUP-A","2026-12-11 00:00:00","2026-12-09 09:00:00",""),
        $listbuild("T3","SUP-A","2026-12-10 23:59:59","2026-12-10 00:00:00",""),
        $listbuild("D1","SUP-A","2026-12-01 09:00:00","2026-11-30 09:00:00","2026-12-02 09:00:00"))
    set tables("SupplyShipmentLine")=..Derived("supplyShipmentId:s,purchaseOrderId:s,productId:s,quantityShipped:n",
        $listbuild("T1","po-c","Part1",7),$listbuild("T2","po-b","Part1",100),$listbuild("T2","po-b","Part1",20),
        $listbuild("T3","po-a","Part2",5),$listbuild("D1","po-d","Part1",9))
    set tables("Product")=..Derived("uid:s,name:s",$listbuild("Part1","Item one"))
    set expected=[
        {"po":"po-a","supplier":"SUP-A","item":"Part2","itemName":null,"units":"5","requested":"2026-12-10","committed":"2026-12-10","overdue":"1","promisedLate":"0"},
        {"po":"po-b","supplier":"SUP-A","item":"Part1","itemName":"Item one","units":"120","requested":"2026-12-09","committed":"2026-12-11","overdue":"0","promisedLate":"1"}
    ]
    set sql=..Synthetic("LATEPOLINE",.tables)
    do ..AssertRows("SELECT * FROM ("_sql_") v ORDER BY v.po",expected,"po,supplier,item,itemName,units,requested,committed,overdue,promisedLate","synthetic LatePOLine")
}

/// One row per supplier and basket with late units, names included.
Method TestSupplierBasketRows()
{
    do ..AssertRows("SELECT supplier, basket, basketName, lateUnits, latePos, nextDate FROM BasketRisk_BI.SupplierBasket ORDER BY %EXACT(supplier), %EXACT(basket)",..Key().bi.supplierBaskets,"supplier,basket,basketName,lateUnits,latePos,nextDate","SupplierBasket")
}

/// A line both overdue and promised late counts its units once (D-41), also with a repeated bill of
/// materials row; the next date is the earliest committed day today or later of a shipment in transit of
/// that supplier with a component, or none (D-44); a basket without late units has no row.
Method TestSupplierBasketRules()
{
    set tables("SupplyShipment")=..Derived("uid:s,supplierId:s,committedTimeOfArrival:t,requestedTimeOfArrival:t,actualTimeOfArrival:t",
        $listbuild("T1","SUP-A","2026-12-09 09:00:00","2026-12-08 09:00:00",""),
        $listbuild("T2","SUP-A","2026-12-11 09:00:00","2026-12-11 09:00:00",""),
        $listbuild("T3","SUP-A","2026-12-14 09:00:00","2026-12-12 09:00:00",""),
        $listbuild("T4","SUP-B","2026-12-10 09:00:00","2026-12-10 09:00:00",""),
        $listbuild("D1","SUP-B","2026-12-20 09:00:00","2026-12-20 09:00:00","2026-12-05 09:00:00"))
    set tables("SupplyShipmentLine")=..Derived("supplyShipmentId:s,purchaseOrderId:s,productId:s,quantityShipped:n",
        $listbuild("T1","po-1","PART1",100),$listbuild("T1","po-1","PART2",50),$listbuild("T2","po-2","PART2",3),
        $listbuild("T3","po-3","PART2",10),$listbuild("T4","po-4","PART1",8),$listbuild("D1","po-5","PART1",9))
    set tables("BOM")=..Derived("productId:s,itemId:s",
        $listbuild("BSK1","PART1"),$listbuild("BSK1","PART1"),$listbuild("BSK1","PART2"),$listbuild("BSK2","PART2"),$listbuild("BSK3","PART9"))
    set tables("Product")=..Derived("uid:s,name:s",$listbuild("BSK1","Basket one"))
    set expected=[
        {"supplier":"SUP-A","basket":"BSK1","basketName":"Basket one","lateUnits":"160","latePos":"2","nextDate":"2026-12-11"},
        {"supplier":"SUP-A","basket":"BSK2","basketName":null,"lateUnits":"60","latePos":"2","nextDate":"2026-12-11"},
        {"supplier":"SUP-B","basket":"BSK1","basketName":"Basket one","lateUnits":"8","latePos":"1","nextDate":"none"}
    ]
    set sql=..Synthetic("SUPPLIERBASKET",.tables)
    do ..AssertRows("SELECT * FROM ("_sql_") v ORDER BY v.supplier, v.basket",expected,"supplier,basket,basketName,lateUnits,latePos,nextDate","synthetic SupplierBasket")
}

}
