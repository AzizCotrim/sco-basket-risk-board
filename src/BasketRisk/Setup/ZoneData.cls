/// Loads the author's zone data into the BasketRisk custom objects with bound SQL (D-16).
/// The files are the copy of the repository data/ directory that scripts/setup_zones.sh and
/// scripts/run_tests.sh put into the container. A rerun deletes and reloads only the three
/// BasketRisk tables and never touches another table (D-17b).
/// Run BasketRisk.Setup.DataModel.Install first.
Class BasketRisk.Setup.ZoneData Extends %RegisteredObject
{

Parameter DATADIR = "/tmp/basketrisk-data/";

Parameter ZONEHEADER = "zoneId,zoneName,tempC,tdBaseC,draftFactor,exposureRank,softLotSlots,overflowZone";

/// Reloads the zone data in one transaction, so a bad file leaves the former rows in place.
/// Prints one line, "@@ZONEDATA-OK zones=<n> readings=<n> lotzones=<n>" (counts read back by SQL)
/// or "@@ZONEDATA-ERROR <text>".
ClassMethod Install() As %Status
{
    set level=$tlevel
    try {
        tstart
        set sc=..Clear()
        if $$$ISOK(sc) set sc=..LoadZones()
        if $$$ISOK(sc) {
            tcommit
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    while $tlevel>level {
        trollback 1
    }
    if $$$ISOK(sc) set sc=..Counts(.zones,.readings,.lotzones)
    if $$$ISERR(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@ZONEDATA-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
        quit sc
    }
    do ##class(BasketRisk.Setup.Production).Out("@@ZONEDATA-OK zones="_zones_" readings="_readings_" lotzones="_lotzones)
    quit $$$OK
}

/// Deletes the rows of the three BasketRisk tables, lot links first. Plain SQL DELETE: the class
/// extent methods are not used.
ClassMethod Clear() As %Status
{
    set sc=..Delete("DELETE FROM SC_Data.BasketRiskLotZone")
    if $$$ISOK(sc) set sc=..Delete("DELETE FROM SC_Data.BasketRiskSensorReading")
    if $$$ISOK(sc) set sc=..Delete("DELETE FROM SC_Data.BasketRiskZone")
    quit sc
}

/// One fixed DELETE statement. SQLCODE 100 (nothing to delete) is a success.
ClassMethod Delete(sql As %String) As %Status [ Private ]
{
    set rs=##class(%SQL.Statement).%ExecDirect(,sql)
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,sql_" SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    quit $$$OK
}

/// zones.csv into SC_Data.BasketRiskZone; the zone id is the uid. An empty field is stored as NULL.
ClassMethod LoadZones() As %Status
{
    set file=..#DATADIR_"zones.csv"
    set sc=..Open(file,..#ZONEHEADER,.stream)
    if $$$ISERR(sc) quit sc
    set insert=##class(%SQL.Statement).%New()
    set sc=insert.%Prepare("INSERT INTO SC_Data.BasketRiskZone (uid, zoneName, zoneTempC, tdBaseC, draftFactor, exposureRank, softLotSlots, overflowZone) VALUES (?, ?, ?, ?, ?, ?, ?, ?)")
    if $$$ISERR(sc) quit sc
    set number=1,rows=0
    while 'stream.AtEnd {
        set number=number+1
        set sc=..Fields(stream,file,number,8,.f)
        quit:$$$ISERR(sc)
        if (f(1)="")||(f(2)="")||'$isvalidnum(f(3))||'$isvalidnum(f(4))||'$isvalidnum(f(5))||'(f(6)?1.N)||'((f(7)="")||(f(7)?1.N)) {
            set sc=..BadLine(file,number,"a zone field is empty or not a number")
            quit
        }
        set rs=insert.%Execute(f(1),f(2),f(3),f(4),f(5),f(6),f(7),f(8))
        if rs.%SQLCODE<0 {
            set sc=..BadLine(file,number,"insert SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
            quit
        }
        set rows=rows+1
    }
    if $$$ISOK(sc),rows=0 set sc=$$$ERROR($$$GeneralError,file_" has no data rows")
    quit sc
}

/// Opens a CSV file and checks its header line.
ClassMethod Open(file As %String, header As %String, Output stream As %Stream.FileCharacter) As %Status [ Private ]
{
    set stream=""
    if '##class(%File).Exists(file) quit $$$ERROR($$$GeneralError,"missing file "_file)
    set stream=##class(%Stream.FileCharacter).%New()
    set sc=stream.LinkToFile(file)
    if $$$ISERR(sc) quit sc
    set first=$translate(stream.ReadLine(,.readStatus),$char(13))
    if $$$ISERR(readStatus) quit readStatus
    if first'=header quit ..BadLine(file,1,"the header is not "_header)
    quit $$$OK
}

/// The next line split into exactly count fields. The data files hold no quotes and no commas
/// inside a field, so a quote or another field count is an error.
ClassMethod Fields(stream As %Stream.FileCharacter, file As %String, number As %Integer, count As %Integer, Output fields) As %Status [ Private ]
{
    kill fields
    set line=$translate(stream.ReadLine(,.readStatus),$char(13))
    if $$$ISERR(readStatus) quit readStatus
    if (line["""")||($length(line,",")'=count) quit ..BadLine(file,number,"expected "_count_" unquoted fields")
    for i=1:1:count {
        set fields(i)=$piece(line,",",i)
    }
    quit $$$OK
}

ClassMethod BadLine(file As %String, number As %Integer, text As %String) As %Status [ Private ]
{
    quit $$$ERROR($$$GeneralError,file_" line "_number_": "_text)
}

/// Row counts of the three tables, read back by SQL.
ClassMethod Counts(Output zones As %Integer, Output readings As %Integer, Output lotzones As %Integer) As %Status
{
    set sc=..Count("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskZone",.zones)
    if $$$ISOK(sc) set sc=..Count("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskSensorReading",.readings)
    if $$$ISOK(sc) set sc=..Count("SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone",.lotzones)
    quit sc
}

ClassMethod Count(sql As %String, Output n As %Integer) As %Status [ Private ]
{
    set n=""
    set rs=##class(%SQL.Statement).%ExecDirect(,sql)
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,sql_" SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if 'rs.%Next() quit $$$ERROR($$$GeneralError,sql_" returned no row")
    set n=rs.%Get("n")
    quit $$$OK
}

}
