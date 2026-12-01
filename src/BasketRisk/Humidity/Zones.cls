/// The one lookup for warehouse zone inputs of the humidity index.
///
/// PROVISIONAL values approved by the author (02-CONTEXT D-14): they are synthetic and may only
/// be changed by the author. This class is the single seam that Phase 3 will back with the real
/// zone dataset; callers never hold zone numbers of their own.
///
/// Zone | zone temperature (C) | Td_base (C) | draft factor
/// DOCK 14 / 5 / 0.8 (most exposed), RECEIVING 16 / 6 / 0.5, STORAGE 18 / 6 / 0.25,
/// PICKING 20 / 7 / 0.1 (most protected).
/// Every zone id fits the 32 character issueRegion limit of the SCO issue.
Class BasketRisk.Humidity.Zones Extends %RegisteredObject
{

/// Zone ids, from the most exposed to the most protected.
ClassMethod List() As %List
{
    quit $listbuild("DOCK","RECEIVING","STORAGE","PICKING")
}

/// Returns 1 and sets the three outputs for a known zone, 0 and empty outputs otherwise.
ClassMethod Get(zoneId As %String, Output tempC As %Double, Output tdBase As %Double, Output factor As %Double) As %Boolean
{
    set (tempC,tdBase,factor)=""
    set row=$case($get(zoneId),
        "DOCK":$listbuild(14,5,0.8),
        "RECEIVING":$listbuild(16,6,0.5),
        "STORAGE":$listbuild(18,6,0.25),
        "PICKING":$listbuild(20,7,0.1),
        :"")
    quit:row="" 0
    set tempC=$listget(row,1),tdBase=$listget(row,2),factor=$listget(row,3)
    quit 1
}

}
