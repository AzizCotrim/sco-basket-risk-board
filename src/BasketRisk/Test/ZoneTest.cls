/// Pins the zone lookup, the hourly temperature and the Process preflight to the author's data files
/// (03-CONTEXT D-07, D-10, D-17). The expected values are read from data/zones.csv and the generated
/// data/sensor-readings.csv, which scripts/run_tests.sh copies to /tmp/basketrisk-data/; the lookup
/// reads the BasketRisk objects that scripts/setup_zones.sh loads from the same files. No zone value
/// is typed here: a value change comes from the author's CSV, followed by the setup.
Class BasketRisk.Test.ZoneTest Extends %UnitTest.TestCase
{

Parameter DATADIR = "/tmp/basketrisk-data/";

/// A replay hour that has a reading for every zone.
Parameter HOUR = "2026-11-21T03:00";

/// A later hour than the last reading.
Parameter NOREADING = "2026-12-12T00:00";

/// First recorded replay hour, with a reading for every zone.
Parameter FIRSTHOUR = "2026-11-20T00:00";

/// Transaction level before the running test, for the guard in OnAfterOneTest.
Property Level As %Integer;

Method OnBeforeOneTest(testname As %String) As %Status
{
    set ..Level=$tlevel
    quit $$$OK
}

/// Rolls back any transaction a failed test left open, so a deleted lot to zone link never stays.
Method OnAfterOneTest(testname As %String) As %Status
{
    while $tlevel>..Level {
        trollback 1
    }
    quit $$$OK
}

/// uid of the first lot by uid that has stock and is (soft) or is not (soft=0) a soft item, "" when
/// there is none or the read fails.
ClassMethod FirstLot(soft As %Boolean) As %String
{
    set items=$listfromstring(##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS)
    if soft {
        set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 uid FROM SC_Data.ProductInventory WHERE productId %INLIST ? AND quantity > ? ORDER BY uid",items,0)
    } else {
        set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 uid FROM SC_Data.ProductInventory WHERE NOT (productId %INLIST ?) AND quantity > ? ORDER BY uid",items,0)
    }
    if (rs.%SQLCODE<0)||'rs.%Next() quit ""
    quit rs.%GetData(1)
}

/// Deletes the zone link of one lot and returns the number of rows deleted. Call it only inside a
/// transaction that is rolled back: the table is the live one.
ClassMethod DeleteLink(lotUid As %String) As %Integer
{
    if $tlevel=0 quit 0
    set rs=##class(%SQL.Statement).%ExecDirect(,"DELETE FROM SC_Data.BasketRiskLotZone WHERE lotId = ?",lotUid)
    if rs.%SQLCODE<0 quit 0
    quit rs.%ROWCOUNT
}

/// The data rows of a CSV file of the data directory as rows(n, column name) = value, with the
/// count in rows. An unreadable or empty file gives 0.
ClassMethod ReadCsv(name As %String, Output rows) As %Integer
{
    kill rows
    set rows=0
    set stream=##class(%Stream.FileCharacter).%New()
    if $$$ISERR(stream.LinkToFile(..#DATADIR_name)) quit 0
    set header=$translate(stream.ReadLine(),$char(13))
    while 'stream.AtEnd {
        set line=$translate(stream.ReadLine(),$char(13))
        if line="" continue
        set rows=rows+1
        for i=1:1:$length(header,",") {
            set rows(rows,$piece(header,",",i))=$piece(line,",",i)
        }
    }
    quit rows
}

/// The zone ids of zones.csv ordered by exposureRank, and each zone's row as zone(id, column).
ClassMethod CsvZones(Output zone) As %List
{
    kill zone
    set count=..ReadCsv("zones.csv",.rows)
    for n=1:1:count {
        set id=rows(n,"zoneId")
        set ranked(+rows(n,"exposureRank"),id)=""
        merge zone(id)=rows(n)
    }
    set list="",rank=""
    for {
        set rank=$order(ranked(rank))
        quit:rank=""
        set id=""
        for {
            set id=$order(ranked(rank,id))
            quit:id=""
            set list=list_$listbuild(id)
        }
    }
    quit list
}

/// The readings of one hour in sensor-readings.csv as temp(zone id) = temperature.
ClassMethod CsvReadingsAt(hour As %String, Output temp)
{
    kill temp
    set count=..ReadCsv("sensor-readings.csv",.rows)
    for n=1:1:count {
        if rows(n,"hourUtc")=hour set temp(rows(n,"zoneId"))=+rows(n,"tempC")
    }
}

/// Order is the exposure rank of zones.csv.
Method TestList()
{
    set expected=..CsvZones(.zone)
    do $$$AssertTrue($listlength(expected)>0,"zones.csv has zones")
    do $$$AssertEquals($listtostring(##class(BasketRisk.Humidity.Zones).List()),$listtostring(expected),"List() is the zone ids of zones.csv by exposureRank")
}

/// Constant temperature (C), base dew point (C) and draft factor of every zones.csv row.
Method TestValues()
{
    set ids=..CsvZones(.zone)
    do $$$AssertTrue($listlength(ids)>0,"zones.csv has zones")
    for i=1:1:$listlength(ids) {
        set id=$list(ids,i)
        do $$$AssertEquals(##class(BasketRisk.Humidity.Zones).Get(id,.t,.b,.f),1,id_" is known")
        do $$$AssertEquals(t,+zone(id,"tempC"),id_" zone temperature")
        do $$$AssertEquals(b,+zone(id,"tdBaseC"),id_" Td_base")
        do $$$AssertEquals(f,+zone(id,"draftFactor"),id_" draft factor")
    }
}

/// An unknown zone returns 0 and empty outputs.
Method TestUnknown()
{
    do $$$AssertEquals(##class(BasketRisk.Humidity.Zones).Get("NOPE",.t,.b,.f),0,"Get(NOPE) returns 0")
    do $$$AssertEquals(t_b_f,"","outputs are empty for an unknown zone")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Zones).TempAt("NOPE",..#HOUR,.reading),0,"TempAt(NOPE) returns 0")
    do $$$AssertEquals(reading,"","no temperature for an unknown zone")
}

/// issueRegion holds at most 32 characters.
Method TestIdLength()
{
    set list=##class(BasketRisk.Humidity.Zones).List()
    do $$$AssertTrue($listlength(list)>0,"List() is not empty")
    for i=1:1:$listlength(list) {
        set id=$listget(list,i)
        do $$$AssertTrue($length(id)<=32,"zone id "_id_" has "_$length(id)_" characters (limit 32)")
    }
}

/// TempAt equals every DOCK row of sensor-readings.csv, and an hour without a reading gives 0.
Method TestTempAtEqualsCsv()
{
    set count=..ReadCsv("sensor-readings.csv",.rows)
    set seen=0,wrong=0,first=""
    for n=1:1:count {
        if rows(n,"zoneId")'="DOCK" continue
        set seen=seen+1
        set found=##class(BasketRisk.Humidity.Zones).TempAt("DOCK",rows(n,"hourUtc"),.t)
        if found,t=+rows(n,"tempC") continue
        set wrong=wrong+1
        if first="" set first=rows(n,"hourUtc")_" got """_t_""", file "_rows(n,"tempC")
    }
    do $$$AssertTrue(seen>0,"sensor-readings.csv has DOCK rows: "_seen)
    do $$$AssertEquals(wrong,0,"DOCK rows that TempAt does not reproduce, first: "_first)
    do $$$AssertEquals(##class(BasketRisk.Humidity.Zones).TempAt("DOCK",..#NOREADING,.t),0,"no reading at "_..#NOREADING)
    do $$$AssertEquals(t,"","no temperature without a reading")
}

/// Replay: one entry per zone, in List() order, with that hour's reading.
Method TestZoneInputsReplay()
{
    set ids=..CsvZones(.zone)
    do ..CsvReadingsAt(..#HOUR,.temp)
    set sc=##class(BasketRisk.Humidity.Process).ZoneInputs(..#HOUR,"replay",.inputs)
    do $$$AssertStatusOK(sc,"every zone has a reading at "_..#HOUR)
    do $$$AssertEquals($get(inputs),$listlength(ids),"one entry per zone")
    for i=1:1:$listlength(ids) {
        set id=$list(ids,i),row=$get(inputs(i))
        do $$$AssertEquals($listget(row,1),id,"zone of entry "_i)
        do $$$AssertEquals($listget(row,2),$get(temp(id)),id_" temperature is the reading")
        do $$$AssertEquals($listget(row,3),+zone(id,"tdBaseC"),id_" Td_base")
        do $$$AssertEquals($listget(row,4),+zone(id,"draftFactor"),id_" draft factor")
    }
}

/// Replay: an hour without a reading is an error that names the zone and the hour (D-17).
Method TestMissingReadingFailsLoud()
{
    set ids=..CsvZones(.zone)
    set sc=##class(BasketRisk.Humidity.Process).ZoneInputs(..#NOREADING,"replay",.inputs)
    do $$$AssertStatusNotOK(sc,"a missing reading is an error")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text[$list(ids,1),"the error names the zone: "_text)
    do $$$AssertTrue(text[..#NOREADING,"the error names the hour: "_text)
    do $$$AssertEquals($get(inputs),0,"no input is handed out")
    do $$$AssertEquals($data(inputs(1)),0,"no entry is handed out")
}

/// Live: there are no readings, every zone has its constant temperature (D-10).
Method TestLiveUsesConstant()
{
    set ids=..CsvZones(.zone)
    set sc=##class(BasketRisk.Humidity.Process).ZoneInputs(..#NOREADING,"live",.inputs)
    do $$$AssertStatusOK(sc,"live mode needs no reading")
    do $$$AssertEquals($get(inputs),$listlength(ids),"one entry per zone")
    for i=1:1:$listlength(ids) {
        set id=$list(ids,i),row=$get(inputs(i))
        do $$$AssertEquals($listget(row,1),id,"zone of entry "_i)
        do $$$AssertEquals($listget(row,2),+zone(id,"tempC"),id_" temperature is the constant")
    }
}

/// An empty zone table stops the hour in both modes (D-17).
Method TestNoZonesFailsLoud()
{
    for mode="replay","live" {
        set sc=##class(BasketRisk.Humidity.Process).ZoneInputsFrom("",..#HOUR,mode,.inputs)
        do $$$AssertStatusNotOK(sc,mode_": no zones is an error")
        do $$$AssertTrue($system.Status.GetErrorText(sc)["BasketRiskZone",mode_": the error names BasketRiskZone")
        do $$$AssertEquals($get(inputs),0,mode_": no input is handed out")
    }
}

/// A zone that is not in BasketRiskZone is an error that names it, never a skipped zone.
Method TestUnknownZoneFailsLoud()
{
    set zones=$listbuild($list(##class(BasketRisk.Humidity.Zones).List(),1),"NOPE")
    set sc=##class(BasketRisk.Humidity.Process).ZoneInputsFrom(zones,..#HOUR,"replay",.inputs)
    do $$$AssertStatusNotOK(sc,"an unknown zone is an error")
    do $$$AssertTrue($system.Status.GetErrorText(sc)["NOPE","the error names the zone")
    do $$$AssertEquals($get(inputs),0,"no input is handed out, also for the zones before it")
    do $$$AssertEquals($data(inputs(1)),0,"no entry is handed out")
}

/// On the loaded data every soft lot with stock has a zone link (D-30).
Method TestCheckLinksOk()
{
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Exposure).CheckLinks(),"every soft lot with stock has a zone link")
}

/// A soft lot with stock and no zone link is an error that names the count and the setup script, for
/// the check and for the Process preflight (D-30). The link is deleted in a transaction that is rolled
/// back; the assertions run after the rollback, which would otherwise remove their results.
Method TestMissingLinkFailsLoud()
{
    set lot=..FirstLot(1)
    do $$$AssertTrue(lot'="","a soft lot with stock exists")
    quit:lot=""
    set level=$tlevel
    set deleted=0,failure="",count="",entry=""
    set check=$$$OK,preflight=$$$OK
    try {
        tstart
        set deleted=..DeleteLink(lot)
        set check=##class(BasketRisk.Humidity.Exposure).CheckLinks()
        set preflight=##class(BasketRisk.Humidity.Process).ZoneInputs(..#FIRSTHOUR,"replay",.inputs)
        set count=$get(inputs),entry=$data(inputs(1))
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    set restored=##class(BasketRisk.Humidity.Exposure).CheckLinks()

    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals(deleted,1,"one link was deleted")
    do $$$AssertStatusNotOK(check,"the check reports the missing link")
    set text=$system.Status.GetErrorText(check)
    do $$$AssertTrue(text["1 soft lot","the error counts the lots: "_text)
    do $$$AssertTrue(text["setup_zones.sh","the error names the setup script: "_text)
    do $$$AssertStatusNotOK(preflight,"the preflight fails")
    set text=$system.Status.GetErrorText(preflight)
    do $$$AssertTrue(text["setup_zones.sh","the preflight returns the link error: "_text)
    do $$$AssertEquals(count,0,"no input is handed out")
    do $$$AssertEquals(entry,0,"no entry is handed out")
    do $$$AssertStatusOK(restored,"the link is back after the rollback")
}

/// Only soft lots are held or exposed (D-06): a missing link of another lot does not fail the check.
Method TestNonSoftLinkIgnored()
{
    set lot=..FirstLot(0)
    do $$$AssertTrue(lot'="","a non-soft lot with stock exists")
    quit:lot=""
    set level=$tlevel
    set deleted=0,failure=""
    set check=$$$ERROR($$$GeneralError,"CheckLinks did not run")
    try {
        tstart
        set deleted=..DeleteLink(lot)
        set check=##class(BasketRisk.Humidity.Exposure).CheckLinks()
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }

    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals(deleted,1,"one link was deleted")
    do $$$AssertStatusOK(check,"a lot that is not soft needs no link for this check")
}

}
