/// Computes the lot to zone link from the loaded lots and stores it in SC_Data.BasketRiskLotZone
/// (D-05). It is static: it changes only when setup runs.
///
/// The rule (D-02 to D-04):
/// - every item has a home zone in item-zones.csv;
/// - the lots of an item are ranked from 1 by expirationDate, then uid;
/// - a lot of a soft item (the list is BasketRisk.Humidity.Exposure SOFTPRODUCTS) ranked above the
///   softLotSlots of its home zone goes to that zone's overflowZone, for lack of space
///   (placement "overflow"); every other lot stays at home (placement "normal"). A zone without
///   softLotSlots has no limit;
/// - every lot gets a zone, and a lot with quantity 0 still takes a rank and a slot.
/// softLotSlots and overflowZone are read from SC_Data.BasketRiskZone, so run
/// BasketRisk.Setup.ZoneData first.
Class BasketRisk.Setup.LotZone Extends %RegisteredObject
{

Parameter ITEMHEADER = "itemId,zoneId";

/// Rebuilds every link in one transaction; only SC_Data.BasketRiskLotZone is written. Prints one
/// line, "@@LOTZONE-OK lots=<n> <zone>=<n> ..." (counts read back by SQL, zones in exposureRank
/// order) or "@@LOTZONE-ERROR <text>".
ClassMethod Build() As %Status
{
    set level=$tlevel
    try {
        tstart
        set sc=..ReadZones(.zones)
        if $$$ISOK(sc) set sc=..ReadItemZones(.zones,.home)
        if $$$ISOK(sc) set sc=..Place(.zones,.home,.links)
        if $$$ISOK(sc) set sc=..Store(.links)
        if $$$ISOK(sc) set sc=..Summary(.line)
        if $$$ISOK(sc) {
            tcommit
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    while $tlevel>level {
        trollback 1
    }
    if $$$ISERR(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@LOTZONE-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
        quit sc
    }
    do ##class(BasketRisk.Setup.Production).Out("@@LOTZONE-OK "_line)
    quit $$$OK
}

/// zones(uid) = $listbuild(softLotSlots, overflowZone). A zone with one of the two must have both,
/// and the overflow zone must be a zone.
ClassMethod ReadZones(Output zones) As %Status [ Private ]
{
    kill zones
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid, softLotSlots, overflowZone FROM SC_Data.BasketRiskZone")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    while rs.%Next() {
        set zones(rs.%Get("uid"))=$listbuild(rs.%Get("softLotSlots"),rs.%Get("overflowZone"))
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"zones SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if '$data(zones) quit $$$ERROR($$$GeneralError,"SC_Data.BasketRiskZone is empty")
    set uid="",sc=$$$OK
    for {
        set uid=$order(zones(uid))
        quit:uid=""
        set slots=$listget(zones(uid),1),overflow=$listget(zones(uid),2)
        continue:(slots="")&&(overflow="")
        if (slots="")||(overflow="")||'$data(zones(overflow)) {
            set sc=$$$ERROR($$$GeneralError,"zone "_uid_": softLotSlots """_slots_""" needs an overflowZone that is a zone, found """_overflow_"""")
            quit
        }
    }
    quit sc
}

/// home(itemId) = zone id, from item-zones.csv.
ClassMethod ReadItemZones(ByRef zones, Output home) As %Status [ Private ]
{
    kill home
    set file=##class(BasketRisk.Setup.ZoneData).#DATADIR_"item-zones.csv"
    set sc=##class(BasketRisk.Setup.ZoneData).Open(file,..#ITEMHEADER,.stream)
    if $$$ISERR(sc) quit sc
    set number=1
    while 'stream.AtEnd {
        set number=number+1
        set sc=##class(BasketRisk.Setup.ZoneData).Fields(stream,file,number,2,.f)
        quit:$$$ISERR(sc)
        if (f(1)="")||(f(2)="")||'$data(zones(f(2))) {
            set sc=##class(BasketRisk.Setup.ZoneData).BadLine(file,number,"an item id is empty or its zone is unknown")
            quit
        }
        if $data(home(f(1))) {
            set sc=##class(BasketRisk.Setup.ZoneData).BadLine(file,number,"item "_f(1)_" appears twice")
            quit
        }
        set home(f(1))=f(2)
    }
    quit sc
}

/// links(lot uid) = $listbuild(zone id, rank, placement) for every lot of the inventory.
ClassMethod Place(ByRef zones, ByRef home, Output links) As %Status [ Private ]
{
    kill links
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid, productId, expirationDate FROM SC_Data.ProductInventory ORDER BY productId, expirationDate, uid")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute()
    set soft=","_##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS_","
    set previous="",rank=0
    while rs.%Next() {
        set uid=rs.%Get("uid"),item=rs.%Get("productId")
        if (item="")||'$data(home(item)) {
            set sc=$$$ERROR($$$GeneralError,"item """_item_""" of lot "_uid_" has no zone in item-zones.csv")
            quit
        }
        if rs.%Get("expirationDate")="" {
            set sc=$$$ERROR($$$GeneralError,"lot "_uid_" has no expirationDate and cannot be ranked")
            quit
        }
        set rank=$select(item=previous:rank+1,1:1),previous=item
        set zone=home(item),placement="normal"
        set slots=$listget(zones(zone),1)
        if (soft[(","_item_",")),slots'="",rank>slots {
            set zone=$listget(zones(zone),2),placement="overflow"
        }
        set links(uid)=$listbuild(zone,rank,placement)
    }
    if $$$ISERR(sc) quit sc
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"lots SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if '$data(links) quit $$$ERROR($$$GeneralError,"SC_Data.ProductInventory has no lot")
    quit $$$OK
}

/// Replaces the rows of SC_Data.BasketRiskLotZone; the lot uid is the row uid.
ClassMethod Store(ByRef links) As %Status [ Private ]
{
    set deleted=##class(%SQL.Statement).%ExecDirect(,"DELETE FROM SC_Data.BasketRiskLotZone")
    if deleted.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"lot zone delete SQLCODE "_deleted.%SQLCODE_" "_deleted.%Message)
    set insert=##class(%SQL.Statement).%New()
    set sc=insert.%Prepare("INSERT INTO SC_Data.BasketRiskLotZone (uid, lotId, zoneId, lotRank, placement) VALUES (?, ?, ?, ?, ?)")
    if $$$ISERR(sc) quit sc
    set uid=""
    for {
        set uid=$order(links(uid))
        quit:uid=""
        set rs=insert.%Execute(uid,uid,$list(links(uid),1),$list(links(uid),2),$list(links(uid),3))
        if rs.%SQLCODE<0 {
            set sc=$$$ERROR($$$GeneralError,"lot zone insert of "_uid_" SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
            quit
        }
    }
    quit sc
}

/// "lots=<n> <zone>=<n> ...", counted by SQL after the rows are written.
ClassMethod Summary(Output line As %String) As %Status [ Private ]
{
    set line=""
    set total=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.BasketRiskLotZone")
    if (total.%SQLCODE<0)||'total.%Next() quit $$$ERROR($$$GeneralError,"lot zone count SQLCODE "_total.%SQLCODE_" "_total.%Message)
    set line="lots="_total.%Get("n")
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT z.uid, (SELECT COUNT(*) FROM SC_Data.BasketRiskLotZone l WHERE l.zoneId = z.uid) AS n FROM SC_Data.BasketRiskZone z ORDER BY z.exposureRank")
    while rs.%Next() {
        set line=line_" "_rs.%Get("uid")_"="_rs.%Get("n")
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"lot zone counts SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    quit $$$OK
}

}
