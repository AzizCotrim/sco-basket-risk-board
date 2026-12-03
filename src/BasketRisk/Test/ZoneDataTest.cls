/// Pins the zone data of Phase 3 in the SCO data model (D-12, D-13, D-14, D-16, D-20): the three
/// approved custom objects, the rows loaded from data/zones.csv and a zone row used as the impacted
/// object of an issue. Run scripts/setup_zones.sh first. run_tests.sh copies data/ into the
/// container. The one test issue has its own uid and source, and is deleted again.
Class BasketRisk.Test.ZoneDataTest Extends %UnitTest.TestCase
{

Parameter DATADIR = "/tmp/basketrisk-data/";

Parameter ISSUEUID = "BasketRisk-test-zone-RECEIVING";

Parameter ISSUESOURCE = "BasketRisk-test";

/// The approved attributes, one item per MODEL_ATTR line of 03-NOTES.md (object.attribute:type:required).
/// Kept here apart from DataModel.Definitions, so the code under test is not its own expectation.
ClassMethod Approved() As %List
{
    quit $listbuild(
        "BasketRiskZone.zoneName:String:1",
        "BasketRiskZone.zoneTempC:Numeric:1",
        "BasketRiskZone.tdBaseC:Numeric:1",
        "BasketRiskZone.draftFactor:Numeric:1",
        "BasketRiskZone.exposureRank:Integer:1",
        "BasketRiskZone.softLotSlots:Integer:0",
        "BasketRiskZone.overflowZone:String:0",
        "BasketRiskSensorReading.zoneId:String:1",
        "BasketRiskSensorReading.hourUtc:String:1",
        "BasketRiskSensorReading.tempC:Numeric:1",
        "BasketRiskLotZone.lotId:String:1",
        "BasketRiskLotZone.zoneId:String:1",
        "BasketRiskLotZone.lotRank:Integer:1",
        "BasketRiskLotZone.placement:String:1")
}

/// Every description sent to SCO is inside the accepted character set (SC-2647), and the check
/// rejects the marks SCO refuses.
Method TestDescriptionsInCharset()
{
    set defs=##class(BasketRisk.Setup.DataModel).Definitions()
    do $$$AssertEquals(defs.%Size(),3,"three object definitions")
    for i=0:1:defs.%Size()-1 {
        set def=defs.%Get(i)
        do $$$AssertEquals(##class(BasketRisk.Setup.DataModel).ValidDescription(def.description),1,def.objectName_" description is accepted")
        for j=0:1:def.attributes.%Size()-1 {
            set attr=def.attributes.%Get(j)
            do $$$AssertEquals(##class(BasketRisk.Setup.DataModel).ValidDescription(attr.description),1,def.objectName_"."_attr.name_" description is accepted")
        }
    }
    for bad="read-only flag","Note: set by the loader","90% of target","zone_id of the lot","two"_$char(10)_"lines" {
        do $$$AssertEquals(##class(BasketRisk.Setup.DataModel).ValidDescription(bad),0,"rejected: "_$translate(bad,$char(10)," "))
    }
}

/// SCO answers 200 for each approved object and lists every approved attribute with its type and
/// required flag. The only other attributes are the ones SCO adds itself.
/// Descriptions are compared with the generated class SC.Data.<objectName>, which holds them exactly.
/// The scmodel read answers them with "/" turned into a space and ";" removed, so it is not used.
Method TestModelReadBack()
{
    set approved=..Approved()
    set defs=##class(BasketRisk.Setup.DataModel).Definitions()
    set seen=0
    for i=0:1:defs.%Size()-1 {
        set def=defs.%Get(i)
        set name=def.objectName
        set live=..ReadObject(name,.status)
        do $$$AssertEquals($extract(status,1,3),"200",name_" is known to SCO")
        continue:$extract(status,1,3)'="200"
        do $$$AssertEquals(..ClassDescription("SC.Data."_name),def.description,name_" object description")
        kill found
        set iterator=live.attributes.%GetIterator()
        while iterator.%GetNext(.k,.attr) {
            set found(attr.name)=attr
        }
        for n=1:1:$listlength(approved) {
            set item=$list(approved,n)
            continue:$piece(item,".",1)'=name
            set rest=$piece(item,".",2,*)
            set attrName=$piece(rest,":",1)
            set seen=seen+1
            do $$$AssertEquals($data(found(attrName))>0,1,name_"."_attrName_" exists")
            continue:'$data(found(attrName))
            do $$$AssertEquals(found(attrName).dataType,$piece(rest,":",2),name_"."_attrName_" type")
            do $$$AssertEquals(+found(attrName).required,+$piece(rest,":",3),name_"."_attrName_" required flag")
            kill found(attrName)
        }
        for system="uid","recordCreatedTime","lastUpdatedTime" kill found(system)
        set extra="",k=""
        for {
            set k=$order(found(k))
            quit:k=""
            set extra=extra_" "_k
        }
        do $$$AssertEquals(extra,"",name_" has no attribute beyond the approved ones and the SCO ones")
        for j=0:1:def.attributes.%Size()-1 {
            set wanted=def.attributes.%Get(j)
            do $$$AssertEquals(..PropertyDescription("SC.Data."_name,wanted.name),wanted.description,name_"."_wanted.name_" description")
        }
    }
    do $$$AssertEquals(seen,$listlength(approved),"every approved attribute was checked")
    do $$$AssertEquals(..CountOwnObjects(),3,"SCO holds exactly three BasketRisk objects")
}

/// SC_Data.BasketRiskZone equals zones.csv field by field; an empty CSV field reads back empty.
Method TestZonesEqualCsv()
{
    set sc=..ReadCsv(..#DATADIR_"zones.csv",.header,.rows)
    do $$$AssertStatusOK(sc,"zones.csv is readable")
    do $$$AssertEquals(header,"zoneId,zoneName,tempC,tdBaseC,draftFactor,exposureRank,softLotSlots,overflowZone","zones.csv header")
    do $$$AssertEquals(+$get(rows),4,"zones.csv has 4 rows")
    for i=1:1:+$get(rows) {
        set expected($piece(rows(i),",",1))=rows(i)
    }
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid, zoneName, zoneTempC, tdBaseC, draftFactor, exposureRank, softLotSlots, overflowZone FROM SC_Data.BasketRiskZone ORDER BY uid")
    do $$$AssertStatusOK(sc,"the zone query prepares")
    return:$$$ISERR(sc)
    set rs=statement.%Execute()
    set count=0
    while rs.%Next() {
        set count=count+1
        set uid=rs.%Get("uid")
        do $$$AssertEquals($data(expected(uid))>0,1,uid_" is in zones.csv")
        continue:'$data(expected(uid))
        set row=expected(uid)
        do $$$AssertEquals(rs.%Get("zoneName"),$piece(row,",",2),uid_" zoneName")
        do ..AssertNumber(rs.%Get("zoneTempC"),$piece(row,",",3),uid_" zoneTempC")
        do ..AssertNumber(rs.%Get("tdBaseC"),$piece(row,",",4),uid_" tdBaseC")
        do ..AssertNumber(rs.%Get("draftFactor"),$piece(row,",",5),uid_" draftFactor")
        do ..AssertNumber(rs.%Get("exposureRank"),$piece(row,",",6),uid_" exposureRank")
        do ..AssertNumber(rs.%Get("softLotSlots"),$piece(row,",",7),uid_" softLotSlots")
        do $$$AssertEquals(rs.%Get("overflowZone"),$piece(row,",",8),uid_" overflowZone")
    }
    do $$$AssertEquals(count,4,"SC_Data.BasketRiskZone has 4 rows")
}

/// SC_Data.BasketRiskSensorReading equals sensor-readings.csv row by row, 528 hours per zone,
/// and every uid is the zone id, a hyphen and the hour (DOCK-20261121T03).
Method TestReadingsEqualCsv()
{
    set sc=..ReadReadings(.expected,.total)
    do $$$AssertStatusOK(sc,"sensor-readings.csv is readable")
    do $$$AssertEquals(total,2112,"sensor-readings.csv has 2112 rows")
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, zoneId, hourUtc, tempC FROM SC_Data.BasketRiskSensorReading ORDER BY uid")
    do $$$AssertTrue(rs.%SQLCODE'<0,"the reading query runs")
    set count=0,mismatches=0,first=""
    while rs.%Next() {
        set count=count+1
        set uid=rs.%Get("uid")
        set same=0
        if $data(expected(uid)) {
            set row=expected(uid)
            set same=(rs.%Get("zoneId")=$piece(row,",",1))&&(rs.%Get("hourUtc")=$piece(row,",",2))&&(+rs.%Get("tempC")=+$piece(row,",",3))
            kill expected(uid)
        }
        if 'same {
            set mismatches=mismatches+1
            if first="" set first=uid
        }
    }
    do $$$AssertEquals(count,2112,"SC_Data.BasketRiskSensorReading has 2112 rows")
    do $$$AssertEquals(mismatches,0,"stored rows that differ from the CSV, first "_first)
    do $$$AssertEquals($order(expected("")),"","no CSV row is missing in the table")
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT zoneId, COUNT(*) AS n FROM SC_Data.BasketRiskSensorReading GROUP BY zoneId")
    set zones=0
    while rs.%Next() {
        set zones=zones+1
        do $$$AssertEquals(rs.%Get("n"),528,rs.%Get("zoneId")_" has 528 readings")
    }
    do $$$AssertEquals(zones,4,"four zones have readings")
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT zoneId, hourUtc FROM SC_Data.BasketRiskSensorReading WHERE uid = ?","DOCK-20261121T03")
    do $$$AssertTrue(rs.%Next(),"DOCK-20261121T03 exists")
    do $$$AssertEquals(rs.%Get("zoneId")_" "_rs.%Get("hourUtc"),"DOCK 2026-11-21T03:00","uid rule")
}

/// Every 2-decimal temperature of the CSV reads back as the same number (A2, Numeric scale 2).
Method TestNumericRoundTrip()
{
    set sc=..ReadReadings(.expected,.total)
    do $$$AssertStatusOK(sc,"sensor-readings.csv is readable")
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT tempC FROM SC_Data.BasketRiskSensorReading WHERE uid = ?")
    do $$$AssertStatusOK(sc,"the reading query prepares")
    return:$$$ISERR(sc)
    set uid="",checked=0,mismatches=0,first=""
    for {
        set uid=$order(expected(uid))
        quit:uid=""
        set text=$piece(expected(uid),",",3)
        set rs=statement.%Execute(uid)
        set stored=$select(rs.%Next():rs.%Get("tempC"),1:"")
        set checked=checked+1
        if (stored="")||(+stored'=+text) {
            set mismatches=mismatches+1
            if first="" set first=uid_" CSV "_text_" stored "_stored
        }
    }
    do $$$AssertEquals(checked,2112,"2112 values checked")
    do $$$AssertEquals(mismatches,0,"values that do not round trip, first: "_first)
}

/// A rerun of the loader gives the same rows and leaves the CrunchCo tables alone (D-17b).
Method TestReloadIsIdempotent()
{
    set before=..CrunchCoCounts()
    do $$$AssertEquals($listget(before,1),120,"SC_Data.ProductInventory has 120 rows before the reload")
    do $$$AssertEquals($listget(before,2),39,"SC_Data.BOM has 39 rows before the reload")
    do $$$AssertTrue($listget(before,3)>0,"SC_Data.SalesOrder has rows before the reload")
    for run=1:1:2 {
        do $$$AssertStatusOK(##class(BasketRisk.Setup.ZoneData).Install(),"reload "_run_" succeeds")
        do $$$AssertStatusOK(##class(BasketRisk.Setup.ZoneData).Counts(.zones,.readings,.lotzones),"counts after reload "_run)
        do $$$AssertEquals(zones,4,"zones after reload "_run)
        do $$$AssertEquals(readings,2112,"readings after reload "_run)
        set print(run)=..Fingerprint()
        do $$$AssertEquals($listtostring(..CrunchCoCounts()),$listtostring(before),"ProductInventory, BOM and SalesOrder counts after reload "_run)
    }
    do $$$AssertEquals(print(2),print(1),"both reloads give the same zone and reading rows")
}

/// Row counts of ProductInventory, BOM and SalesOrder.
ClassMethod CrunchCoCounts() As %List
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT (SELECT COUNT(*) FROM SC_Data.ProductInventory) AS lots, (SELECT COUNT(*) FROM SC_Data.BOM) AS bom, (SELECT COUNT(*) FROM SC_Data.SalesOrder) AS orders")
    if (rs.%SQLCODE<0)||'rs.%Next() quit ""
    quit $listbuild(rs.%Get("lots"),rs.%Get("bom"),rs.%Get("orders"))
}

/// Row count, temperature sum and a chained CRC over the ordered zone and reading rows.
ClassMethod Fingerprint() As %String
{
    set crc=0,count=0,sum=0
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, zoneId, hourUtc, tempC FROM SC_Data.BasketRiskSensorReading ORDER BY uid")
    while rs.%Next() {
        set count=count+1,sum=sum+rs.%Get("tempC")
        set crc=$zcrc(crc_"|"_rs.%Get("uid")_"|"_rs.%Get("zoneId")_"|"_rs.%Get("hourUtc")_"|"_rs.%Get("tempC"),7)
    }
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, zoneName, zoneTempC, tdBaseC, draftFactor, exposureRank, softLotSlots, overflowZone FROM SC_Data.BasketRiskZone ORDER BY uid")
    while rs.%Next() {
        set count=count+1
        set crc=$zcrc(crc_"|"_rs.%Get("uid")_"|"_rs.%Get("zoneName")_"|"_rs.%Get("zoneTempC")_"|"_rs.%Get("tdBaseC")_"|"_rs.%Get("draftFactor")_"|"_rs.%Get("exposureRank")_"|"_rs.%Get("softLotSlots")_"|"_rs.%Get("overflowZone"),7)
    }
    quit count_" "_sum_" "_crc
}

/// sensor-readings.csv as expected(uid) = the CSV line; the uid is built by the zone and hour rule.
ClassMethod ReadReadings(Output expected, Output total As %Integer) As %Status
{
    kill expected
    set total=0
    set sc=..ReadCsv(..#DATADIR_"sensor-readings.csv",.header,.rows)
    if $$$ISERR(sc) quit sc
    if header'="zoneId,hourUtc,tempC" quit $$$ERROR($$$GeneralError,"unexpected header "_header)
    for i=1:1:rows {
        set zone=$piece(rows(i),",",1)
        set uid=zone_"-"_$extract($translate($piece(rows(i),",",2),"-:"),1,11)
        set expected(uid)=rows(i)
    }
    set total=rows
    quit $$$OK
}

/// A zone row is accepted as the impacted object of an issue (D-20, A4).
Method TestZoneCanBeImpactedObject()
{
    do ..CleanIssue()
    set body={}
    set body.uid=..#ISSUEUID
    set body.impactedObjectType="BasketRiskZone"
    set body.impactedObjectId="RECEIVING"
    do body.%Set("severity",2,"number")
    do body.%Set("urgency",2,"number")
    set body.description="Test issue on a zone row"
    set body.issueData="{""zone"":""RECEIVING""}"
    set body.source=..#ISSUESOURCE
    set body.issueRegion="RECEIVING"
    set body.triggerType="API"
    set result=##class(BasketRisk.Issue.Api).Create(body,.code)
    set answer=$select($isobject(result):result.%ToJSON(),1:"")
    do $$$AssertEquals(code,201,"create on a BasketRiskZone row: "_$extract(answer,1,300))
    return:code'=201
    set issue=##class(BasketRisk.Issue.Api).Get(..#ISSUEUID,.gcode)
    do $$$AssertEquals(gcode,200,"the test issue reads back")
    do ##class(BasketRisk.Issue.Api).Delete(..#ISSUEUID,.dcode)
    do $$$AssertEquals(dcode,200,"the test issue is deleted")
}

Method OnAfterAllTests() As %Status
{
    do ..CleanIssue()
    quit $$$OK
}

/// Removes the test issue when an earlier run left it behind.
ClassMethod CleanIssue()
{
    set issue=##class(BasketRisk.Issue.Api).Get(..#ISSUEUID,.code)
    if code=200 do ##class(BasketRisk.Issue.Api).Delete(..#ISSUEUID,.dcode)
}

Method AssertNumber(stored As %String, text As %String, label As %String)
{
    if text="" {
        do $$$AssertEquals(stored,"",label_" is empty")
        quit
    }
    do $$$AssertEquals($select(stored="":"",1:+stored),+text,label)
}

/// The live definition of an object; status is the SCO %response.Status.
ClassMethod ReadObject(name As %String, Output status As %String) As %DynamicObject
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set result=##class(scmodelAPI.impl).GetObjectDefinitionByName(name)
    set status=%response.Status
    quit result
}

/// The description kept in the class dictionary, or "" when the class is absent.
ClassMethod ClassDescription(className As %String) As %String
{
    set def=##class(%Dictionary.ClassDefinition).%OpenId(className)
    if '$isobject(def) quit ""
    quit def.Description
}

ClassMethod PropertyDescription(className As %String, name As %String) As %String
{
    set def=##class(%Dictionary.PropertyDefinition).%OpenId(className_"||"_name)
    if '$isobject(def) quit ""
    quit def.Description
}

/// How many objects of the SCO model start with the project prefix.
ClassMethod CountOwnObjects() As %Integer
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set objects=##class(scmodelAPI.impl).GetObjects()
    set count=0
    set iterator=objects.%GetIterator()
    while iterator.%GetNext(.k,.object) {
        if $extract(object.objectName,1,10)="BasketRisk" set count=count+1
    }
    quit count
}

/// Header line and data lines of a CSV file; rows is the count, rows(i) the i-th data line.
ClassMethod ReadCsv(path As %String, Output header As %String, Output rows) As %Status
{
    kill rows
    set header="",rows=0
    if '##class(%File).Exists(path) quit $$$ERROR($$$GeneralError,"missing file "_path)
    set stream=##class(%Stream.FileCharacter).%New()
    set sc=stream.LinkToFile(path)
    if $$$ISERR(sc) quit sc
    set header=$translate(stream.ReadLine(),$char(13))
    while 'stream.AtEnd {
        set line=$translate(stream.ReadLine(),$char(13))
        continue:line=""
        set rows=rows+1
        set rows(rows)=line
    }
    quit $$$OK
}

}
