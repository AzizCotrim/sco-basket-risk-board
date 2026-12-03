/// The one lookup for warehouse zone inputs of the humidity index. Its only source is the author's
/// zone data in SCO (03-CONTEXT D-17): the BasketRiskZone object (SC_Data.BasketRiskZone) for the
/// zones and the BasketRiskSensorReading object (SC_Data.BasketRiskSensorReading) for the hourly
/// zone temperature (D-07). BasketRisk.Setup.ZoneData loads both from data/zones.csv and the
/// generated sensor readings.
///
/// The class holds no zone values and has no fallback: with empty tables List() is "" and the
/// lookups answer 0, and the Process stops the hour. Callers never hold zone numbers of their own.
/// Every zone id fits the 32 character issueRegion limit of the SCO issue.
Class BasketRisk.Humidity.Zones Extends %RegisteredObject
{

/// Zone ids by exposure rank, from the most exposed to the most protected. "" when the table is
/// empty or cannot be read.
ClassMethod List() As %List
{
    set zones=""
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT uid FROM SC_Data.BasketRiskZone ORDER BY exposureRank, uid")
    while rs.%Next() {
        set zones=zones_$listbuild(rs.%Get("uid"))
    }
    // a fetch error must not look like a shorter zone list
    if rs.%SQLCODE<0 quit ""
    quit zones
}

/// Returns 1 and sets the three outputs for a known zone, 0 and empty outputs otherwise.
/// tempC is the zone's constant temperature (C), tdBase its base dew point (C), factor its draft
/// factor. In replay the temperature of an hour comes from TempAt; the constant is for live mode.
ClassMethod Get(zoneId As %String, Output tempC As %Double, Output tdBase As %Double, Output factor As %Double) As %Boolean
{
    set (tempC,tdBase,factor)=""
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT zoneTempC, tdBaseC, draftFactor FROM SC_Data.BasketRiskZone WHERE uid = ?",$get(zoneId))
    quit:'rs.%Next() 0
    set tempC=+rs.%Get("zoneTempC"),tdBase=+rs.%Get("tdBaseC"),factor=+rs.%Get("draftFactor")
    quit 1
}

/// Returns 1 and the zone temperature (C) of the sensor reading for that zone and hour (written
/// like 2026-11-21T03:00), 0 and an empty temperature otherwise (D-07). The reading is fetched by
/// its primary key (the zone id, a hyphen and the hour without separators) and its zone and hour
/// must equal the arguments.
ClassMethod TempAt(zoneId As %String, hour As %String, Output tempC As %Double) As %Boolean
{
    set tempC=""
    set key=$get(zoneId)_"-"_$extract($translate($get(hour),"-:"),1,11)
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT zoneId, hourUtc, tempC FROM SC_Data.BasketRiskSensorReading WHERE uid = ?",key)
    quit:'rs.%Next() 0
    quit:(rs.%Get("zoneId")'=$get(zoneId))||(rs.%Get("hourUtc")'=$get(hour)) 0
    set value=rs.%Get("tempC")
    quit:value="" 0
    set tempC=+value
    quit 1
}

}
