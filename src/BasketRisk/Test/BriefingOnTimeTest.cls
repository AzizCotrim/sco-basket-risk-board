/// The on-time figures of the briefing (D-05 to D-10, D-48 to D-50): the guards on the SCO KPI answer,
/// the statuses, the percentages and the ties, tested with synthetic engine answers, and the live KPI
/// against the answer key data/briefing-expected.json (D-35). The live tests need scripts/setup_briefing.sh
/// (the KPI and the cube) and the humidity state A for the context. They never change or delete the real
/// KPI BasketRiskSupplierLate: a missing KPI is tested with a name that does not exist (Data.OnTimeFacts
/// reads the name from the context). run_tests.sh copies data/ into the container.
Class BasketRisk.Test.BriefingOnTimeTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/briefing-expected.json";

ClassMethod Key() As %DynamicObject
{
    quit ##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
}

/// An engine answer: dim is "" for the total or "supplier"; rows is a $listbuild of $listbuild(label,
/// rawValue, baseValue). The rounded-up value is a decoy that Parse must never read.
ClassMethod Answer(dim As %String, rows As %List) As %DynamicObject
{
    set values=[]
    for i=1:1:$listlength(rows) {
        set one=$list(rows,i)
        set details={}
        do details.%Set("rawValue",$list(one,2),$select($isvalidnum($list(one,2)):"number",1:"string"))
        do details.%Set("baseValue",$list(one,3),$select($isvalidnum($list(one,3)):"number",1:"string"))
        do values.%Push({"label":($list(one,1)),"value":99,"details":(details)})
    }
    set answer={"kpiName":"BasketRiskSupplierLate"}
    if dim'="" do answer.%Set("expandDimension",dim)
    do answer.%Set("values",values)
    quit answer
}

/// Three suppliers, each name once.
ClassMethod Names(ByRef names)
{
    kill names
    set names("Alpha")="SUP-1",names("Alpha","n")=1
    set names("Beta")="SUP-2",names("Beta","n")=1
    set names("Gamma")="SUP-3",names("Gamma","n")=1
}

/// Parse of the good case: Alpha 10 of 100, Beta 40 of 100, Gamma 35 of 100, total 85 of 300.
Method Good(Output result As %DynamicObject) As %Status
{
    do ..Names(.names)
    set expanded=..Answer("supplier",$listbuild($listbuild("Alpha",10,100),$listbuild("Beta",40,100),$listbuild("Gamma",35,100)))
    set total=..Answer("",$listbuild($listbuild("kpi",85,300)))
    quit ##class(BasketRisk.Briefing.OnTime).Parse(total,expanded,.names,300,35,40,.result)
}

/// The statuses use the exact share and a strict comparison (D-48): exactly 35 is below, exactly 40 is
/// watching.
Method TestStatusBoundaries()
{
    set class="BasketRisk.Briefing.OnTime"
    do $$$AssertEquals($classmethod(class,"Status",35,100,35,40),"below","exactly 35.0 is below")
    do $$$AssertEquals($classmethod(class,"Status",40,100,35,40),"watching","exactly 40.0 is watching")
    do $$$AssertEquals($classmethod(class,"Status",401,1000,35,40),"warning","40.1 is warning")
    do $$$AssertEquals($classmethod(class,"Status",107,269,35,40),"watching","39.8 is watching")
    do $$$AssertEquals($classmethod(class,"Status",91,276,35,40),"below","33.0 is below")
    do $$$AssertEquals($classmethod(class,"Status",351,1000,35,40),"watching","35.1 is watching")
}

/// One decimal from exact counts, half up; a value above 0 that rounds to 0.0 is "<0.1".
Method TestPct()
{
    set class="BasketRisk.Briefing.Format"
    do $$$AssertEquals($classmethod(class,"Pct",994,1667),"59.6","994 of 1667 is 59.6")
    do $$$AssertEquals($classmethod(class,"Pct",1,16),"6.3","6.25 rounds half up to 6.3")
    do $$$AssertEquals($classmethod(class,"Pct",1,3000),"<0.1","a tiny share is <0.1")
    do $$$AssertEquals($classmethod(class,"Pct",0,5),"0.0","zero is 0.0")
    do $$$AssertEquals($classmethod(class,"Pct",5,5),"100.0","all is 100.0")
    do $$$AssertEquals($classmethod(class,"Pct",1,0),"","no denominator has no percentage")
    do $$$AssertEquals($classmethod(class,"TodayText","2026-12-11"),"Fri, Dec 11, 2026","today text")
    do $$$AssertEquals($classmethod(class,"Count",12840),"12,840","count")
}

/// A good answer is parsed; every doubtful answer is an error and no result (D-09, D-49).
Method TestGuards()
{
    set sc=..Good(.result)
    do $$$AssertStatusOK(sc,"the good answer parses")
    do $$$AssertEquals(result.delivered,300,"delivered")
    do $$$AssertEquals(result.onTime,215,"on time")
    do $$$AssertEquals(result.onTimePct,"71.7","on-time percent from the counts")
    do $$$AssertEquals(result.bySupplier."SUP-2".status,"watching","Beta is watching")
    do $$$AssertEquals(result.bySupplier."SUP-3".status,"below","Gamma is below")
    do $$$AssertEquals(result.bySupplier."SUP-1".onTimePct,"90.0","Alpha 90.0")
    do $$$AssertEquals(result.worst.%Size(),1,"one worst supplier")
    do $$$AssertEquals(result.worst.%Get(0).name,"Beta","Beta is the worst")
    do ..Names(.names)
    set class="BasketRisk.Briefing.OnTime"
    set rows3=$listbuild($listbuild("Alpha",10,100),$listbuild("Beta",40,100),$listbuild("Gamma",35,100))
    set good=..Answer("supplier",rows3),goodTotal=..Answer("",$listbuild($listbuild("kpi",85,300)))
    // 1: an error envelope
    set sc=$classmethod(class,"Parse",{"Status":"Error","Message":"KPI not defined"},good,.names,300,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"an error envelope for the total is refused")
    do $$$AssertEquals(r,"","no result for an error")
    set sc=$classmethod(class,"Parse",goodTotal,{"Status":"Error","Message":"boom"},.names,300,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"an error envelope for the rows is refused")
    // 2: the single kpi row of an ignored dimension
    set sc=$classmethod(class,"Parse",goodTotal,..Answer("supplier",$listbuild($listbuild("kpi",85,300))),.names,300,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"a single kpi row in the expanded answer is refused")
    set sc=$classmethod(class,"Parse",goodTotal,..Answer("",rows3),.names,300,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"an expanded answer that names no dimension is refused")
    // 3: a zero base
    set sc=$classmethod(class,"Parse",..Answer("",$listbuild($listbuild("kpi",0,0))),..Answer("supplier",$listbuild($listbuild("Alpha",0,0))),.names,0,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"a zero base is refused")
    // 4: raw above base
    set sc=$classmethod(class,"Parse",..Answer("",$listbuild($listbuild("kpi",110,100))),..Answer("supplier",$listbuild($listbuild("Alpha",110,100))),.names,100,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"a late count above the delivered count is refused")
    // 5: a count that is not a number
    set sc=$classmethod(class,"Parse",goodTotal,..Answer("supplier",$listbuild($listbuild("Alpha","abc",100),$listbuild("Beta",40,100),$listbuild("Gamma",35,100))),.names,300,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"a non-numeric count is refused")
    // 6: an unknown label
    set sc=$classmethod(class,"Parse",goodTotal,..Answer("supplier",$listbuild($listbuild("Alpha",10,100),$listbuild("Delta",40,100),$listbuild("Gamma",35,100))),.names,300,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"a label that is no supplier is refused")
    // 7: a label matching two suppliers
    set names("Alpha","n")=2
    set sc=$classmethod(class,"Parse",goodTotal,good,.names,300,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"a label matching two suppliers is refused")
    do ..Names(.names)
    // 8: rows that do not add up to the total
    set sc=$classmethod(class,"Parse",..Answer("",$listbuild($listbuild("kpi",86,300))),good,.names,300,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"rows that do not add up to the total are refused")
    // 9: a total base that is not the SQL delivered count (a stale cube)
    set sc=$classmethod(class,"Parse",goodTotal,good,.names,299,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"a base different from the delivered count is refused")
    // a label twice
    set sc=$classmethod(class,"Parse",..Answer("",$listbuild($listbuild("kpi",20,200))),..Answer("supplier",$listbuild($listbuild("Alpha",10,100),$listbuild("Alpha",10,100))),.names,200,35,40,.r)
    do $$$AssertTrue($$$ISERR(sc),"a label twice is refused")
    // thresholds that are not numbers
    set sc=$classmethod(class,"Parse",goodTotal,good,.names,300,"x",40,.r)
    do $$$AssertTrue($$$ISERR(sc),"a threshold that is not a number is refused")
}

/// Suppliers tied at the lowest exact on-time share are all worst, by supplier id (D-10, D-43): 1 of 2 and
/// 50 of 100 are the same share although the percentages are printed from different counts.
Method TestWorstTies()
{
    do ..Names(.names)
    set expanded=..Answer("supplier",$listbuild($listbuild("Beta",50,100),$listbuild("Gamma",10,100),$listbuild("Alpha",1,2)))
    set total=..Answer("",$listbuild($listbuild("kpi",61,202)))
    set sc=##class(BasketRisk.Briefing.OnTime).Parse(total,expanded,.names,202,35,40,.result)
    do $$$AssertStatusOK(sc,"the tied answer parses")
    do $$$AssertEquals(result.worst.%Size(),2,"two suppliers are tied")
    do $$$AssertEquals(result.worst.%Get(0).supplier,"SUP-1","the lower supplier id first")
    do $$$AssertEquals(result.worst.%Get(1).supplier,"SUP-2","then the next id")
    do $$$AssertEquals(##class(BasketRisk.Briefing.OnTime).Worse(1,2,50,100),0,"equal exact shares tie")
    do $$$AssertEquals(##class(BasketRisk.Briefing.OnTime).Worse(40,100,60,100),-1,"a better share (40 late of 100) is not worse than 60 late of 100")
    do $$$AssertEquals(##class(BasketRisk.Briefing.OnTime).Worse(60,100,40,100),1,"a worse share (60 late of 100) is worse than 40 late of 100")
}

/// The live KPI gives the figures of the key, and Data.Build gives cards.onTime and suppliers equal to the
/// key (D-35).
Method TestKeyOnTime()
{
    set key=..Key().data
    set sc=##class(BasketRisk.Briefing.OnTime).Read(##class(BasketRisk.Setup.Briefing).#KPINAME,.result)
    do $$$AssertStatusOK(sc,"the live KPI is read with every guard")
    return:$$$ISERR(sc)
    set card=key.cards.onTime
    do $$$AssertEquals(result.delivered,card.delivered,"delivered equals the key")
    do $$$AssertEquals(result.onTime,card.onTime,"on time equals the key")
    do $$$AssertEquals(result.late,card.late,"late equals the key")
    do $$$AssertEquals(result.onTimePct,card.onTimePct,"on-time percent equals the key")
    do $$$AssertEquals(result.latePct,card.latePct,"late percent equals the key")
    do $$$AssertEquals(result.worst.%ToJSON(),card.worst.%ToJSON(),"worst equals the key")
    set rows=key.suppliers.rows.%GetIterator()
    while rows.%GetNext(.i,.row) {
        set one=result.bySupplier.%Get(row.supplier)
        do $$$AssertTrue($isobject(one),"the engine has "_row.supplier)
        continue:'$isobject(one)
        do $$$AssertEquals(one.delivered,row.onTime.delivered,row.supplier_" delivered")
        do $$$AssertEquals(one.onTime,row.onTime.onTime,row.supplier_" on time")
        do $$$AssertEquals(one.status,row.onTime.status,row.supplier_" status")
    }
    do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
    do $$$AssertEquals(ctx.settingsError,"","the live settings are readable")
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertStatusOK(sc,"Build answers")
    do $$$AssertEquals(body.cards.onTime.%ToJSON(),card.%ToJSON(),"cards.onTime equals the key")
    do $$$AssertEquals(body.suppliers.%ToJSON(),key.suppliers.%ToJSON(),"suppliers equals the key")
    do $$$AssertEquals(body.cards.late.%ToJSON(),key.cards.late.%ToJSON(),"cards.late equals the key")
}

/// A KPI that is not stored leaves the on-time card and every on-time cell unavailable with the KPI fix
/// line, and leaves the PO columns and the late card as they are (D-09, D-29).
Method TestMissingKpi()
{
    set key=..Key().data
    do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
    set ctx.kpiName="BasketRiskNoSuchKpi"
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertStatusOK(sc,"Build answers")
    set fix=##class(BasketRisk.Briefing.Data).#FIXKPI
    set expected={"state":"unavailable","fix":(fix)}.%ToJSON()
    do $$$AssertEquals(body.cards.onTime.%ToJSON(),expected,"cards.onTime is unavailable with the KPI line")
    do $$$AssertEquals(body.cards.late.%ToJSON(),key.cards.late.%ToJSON(),"cards.late is unchanged")
    do $$$AssertEquals(body.suppliers.state,"ok","the supplier table still stands")
    do $$$AssertEquals(body.suppliers.rows.%Size(),key.suppliers.rows.%Size(),"every supplier is still a row")
    set rows=key.suppliers.rows.%GetIterator()
    while rows.%GetNext(.i,.row) {
        set got=body.suppliers.rows.%Get(i)
        do $$$AssertEquals(got.supplier,row.supplier,"row "_i_" is the same supplier")
        do $$$AssertEquals(got.overduePos,row.overduePos,row.supplier_" overdue POs stay")
        do $$$AssertEquals(got.promisedLatePos,row.promisedLatePos,row.supplier_" promised late POs stay")
        do $$$AssertEquals(got.onTime.%ToJSON(),expected,row.supplier_" on-time cell is unavailable with the KPI line")
    }
}

/// The states of the on-time blocks without a KPI call (D-29, D-50): no shipment at all is noData before
/// any KPI call, an uncountable table is unavailable with OTHER, a failed KPI is unavailable with KPI, a
/// supplier the engine has no delivered shipment for is noData, and a settings failure makes the supplier
/// table unavailable with PRODUCTION while cards.onTime does not need today (D-06).
Method TestBlockStates()
{
    set class="BasketRisk.Briefing.Data"
    set other={"state":"unavailable","fix":($classmethod(class,"Fix","OTHER"))}.%ToJSON()
    set kpi={"state":"unavailable","fix":($classmethod(class,"Fix","KPI"))}.%ToJSON()
    set nodata={"state":"noData","fix":null}.%ToJSON()
    set ctx={"settingsError":"","today":"2026-12-11"}
    set none={"shipments":0,"kpi":"","kpiFailed":0},broken={"shipments":-1,"kpi":"","kpiFailed":0},failed={"shipments":5,"kpi":"","kpiFailed":1}
    do $$$AssertEquals($classmethod(class,"OnTimeCard",none).%ToJSON(),nodata,"no shipment: the on-time card is noData")
    do $$$AssertEquals($classmethod(class,"OnTimeCard",broken).%ToJSON(),other,"an uncountable table: the on-time card is unavailable with OTHER")
    do $$$AssertEquals($classmethod(class,"OnTimeCard",failed).%ToJSON(),kpi,"a failed KPI: the on-time card is unavailable with KPI")
    do $$$AssertEquals($classmethod(class,"SuppliersBlock",ctx,none).%ToJSON(),nodata,"no shipment: the supplier table is noData")
    do $$$AssertEquals($classmethod(class,"SuppliersBlock",ctx,broken).%ToJSON(),other,"an uncountable table: the supplier table is unavailable with OTHER")
    set production={"state":"unavailable","fix":($classmethod(class,"Fix","PRODUCTION"))}.%ToJSON()
    do $$$AssertEquals($classmethod(class,"SuppliersBlock",{"settingsError":"x"},failed).%ToJSON(),production,"no business today: the supplier table is unavailable with PRODUCTION")
    do $$$AssertEquals($classmethod(class,"OnTimeCell",failed,"SUP-1").%ToJSON(),kpi,"a failed KPI: the cell is unavailable with KPI")
    set facts={"shipments":5,"kpi":{"bySupplier":{}},"kpiFailed":0}
    do $$$AssertEquals($classmethod(class,"OnTimeCell",facts,"SUP-9").%ToJSON(),nodata,"a supplier absent from the engine answer is noData")
}

/// A request parameter on the data URL changes nothing: the engine runs in its own request.
Method TestRequestIsolated()
{
    set key=..Key().data
    do ##class(BasketRisk.Briefing.Data).LiveContext(.ctx)
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set %request.Data("supplier",1)="x"
    set %request.Data("expandDimension",1)="nonsense"
    set sc=##class(BasketRisk.Briefing.Data).Build(ctx,.body)
    do $$$AssertStatusOK(sc,"Build answers with a request parameter")
    do $$$AssertEquals(body.cards.onTime.%ToJSON(),key.cards.onTime.%ToJSON(),"cards.onTime is the key's")
    do $$$AssertEquals(body.suppliers.%ToJSON(),key.suppliers.%ToJSON(),"suppliers is the key's")
    do $$$AssertEquals($get(%request.Data("supplier",1)),"x","the request of the caller is untouched")
}

}
