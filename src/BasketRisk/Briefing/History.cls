/// The humidity history behind "Play the week" (quick 261214-ont, CONTEXT data source): the zone
/// changes of the current replay, read from the Interoperability message archive. Read only.
///
/// A change is a BasketRisk.Issue.Request that the humidity Process sent to the issue Operation after
/// the last reset the Process sent it. Requests of other hosts, and of older replays, do not count. A
/// failed action is sent again, so a row that leaves a zone at the level it already had is collapsed.
/// The timeline starts at 00:00 of the day of the first change and ends at the last hour the board
/// evaluated, or at the last change when the board cannot be read.
///
/// Embedded SQL only: the public demo account may read the SC database but holds no SQL privilege on
/// these tables, and embedded SQL checks none. No new privilege is granted anywhere. Nothing from an
/// HTTP request reaches this class.
///
/// Fail closed, never a guess: a row that is not a known change, a change of a zone that is not listed
/// and a board hour before the last change are errors. No change is reordered or dropped.
Class BasketRisk.Briefing.History Extends %RegisteredObject
{

/// The host that sends the changes of the current replay.
Parameter SOURCE = "BasketRisk.Humidity.Process";

/// The host that receives them.
Parameter TARGET = "BasketRisk.Issue.Operation";

/// The message body class of a change.
Parameter BODYCLASS = "BasketRisk.Issue.Request";

/// {zones:[{id,name}], start, end, changes:[{zone,hour,level}]}. zones are all the warehouse zones by
/// exposure rank. level is normal, alert or critical. Without a change (no reset in the archive, or
/// nothing after it) start and end are null and changes is empty. On any error body is "".
ClassMethod Build(Output body As %DynamicObject) As %Status
{
    set body=""
    set sc=..Zones(.zones)
    if $$$ISERR(sc) quit sc
    set sc=..Rows(.rows)
    if $$$ISERR(sc) quit sc
    set sc=..Collapse(rows,.changes)
    if $$$ISERR(sc) quit sc

    set iterator=zones.%GetIterator()
    while iterator.%GetNext(.index,.zone) {
        set listed(zone.id)=""
    }
    set unlisted=""
    set iterator=changes.%GetIterator()
    while iterator.%GetNext(.index,.change) {
        set id=change.zone
        if (id="")||'$data(listed(id)) set unlisted=id_" at "_change.hour
    }
    if unlisted'="" quit $$$ERROR($$$GeneralError,"the humidity history has a change of a zone that is not listed: "_unlisted)

    set sc=..Window(changes,..BoardHour(),.start,.end)
    if $$$ISERR(sc) quit sc
    set body={}
    do body.%Set("zones",zones)
    do body.%Set("start",start,$select(start="":"null",1:"string"))
    do body.%Set("end",end,$select(end="":"null",1:"string"))
    do body.%Set("changes",changes)
    quit $$$OK
}

/// The zones of BasketRisk.Humidity.Zones.List (exposure rank, then id), with their names.
ClassMethod Zones(Output zones As %DynamicArray) As %Status [ Private ]
{
    set zones=[]
    &sql(DECLARE ZoneCursor CURSOR FOR
        SELECT uid, zoneName INTO :id, :name FROM SC_Data.BasketRiskZone ORDER BY exposureRank, uid)
    &sql(OPEN ZoneCursor)
    if SQLCODE<0 quit ..SqlError("zones",SQLCODE,$get(%msg))
    for {
        &sql(FETCH ZoneCursor)
        quit:SQLCODE'=0
        set zone={}
        do zone.%Set("id",id,"string")
        do zone.%Set("name",name,"string")
        do zones.%Push(zone)
    }
    // read before CLOSE, which sets SQLCODE again
    set code=SQLCODE,message=$get(%msg)
    &sql(CLOSE ZoneCursor)
    if code<0 quit ..SqlError("zones",code,message)
    quit $$$OK
}

/// The requests of the current replay in the order they were sent: {zone, action, level, hour}. Empty
/// without a reset in the archive.
ClassMethod Rows(Output rows As %DynamicArray) As %Status [ Private ]
{
    set rows=[]
    set bodyClass=..#BODYCLASS,source=..#SOURCE,target=..#TARGET
    set lastReset=""
    &sql(SELECT MAX(r.ID) INTO :lastReset
        FROM BasketRisk_Issue.Request r
        WHERE r."Action" = 'reset'
          AND EXISTS (SELECT 1 FROM Ens.MessageHeader h
                      WHERE h.MessageBodyId = r.ID AND h.MessageBodyClassName = :bodyClass
                        AND h.SourceConfigName = :source AND h.TargetConfigName = :target))
    if SQLCODE<0 quit ..SqlError("last reset",SQLCODE,$get(%msg))
    if (SQLCODE=100)||(lastReset="") quit $$$OK

    &sql(DECLARE RowCursor CURSOR FOR
        SELECT r.ZoneId, r."Action", r."Level", r."Hour" INTO :zoneId, :action, :level, :hour
        FROM BasketRisk_Issue.Request r
        WHERE r.ID > :lastReset AND r."Action" <> 'reset'
          AND EXISTS (SELECT 1 FROM Ens.MessageHeader h
                      WHERE h.MessageBodyId = r.ID AND h.MessageBodyClassName = :bodyClass
                        AND h.SourceConfigName = :source AND h.TargetConfigName = :target)
        ORDER BY r.ID)
    &sql(OPEN RowCursor)
    if SQLCODE<0 quit ..SqlError("changes",SQLCODE,$get(%msg))
    for {
        &sql(FETCH RowCursor)
        quit:SQLCODE'=0
        set row={}
        do row.%Set("zone",zoneId,"string")
        do row.%Set("action",action,"string")
        do row.%Set("level",level,"string")
        do row.%Set("hour",hour,"string")
        do rows.%Push(row)
    }
    set code=SQLCODE,message=$get(%msg)
    &sql(CLOSE RowCursor)
    if code<0 quit ..SqlError("changes",code,message)
    quit $$$OK
}

/// The error status of a failed query, for the application error log.
ClassMethod SqlError(query As %String, code As %Integer, message As %String) As %Status [ Private ]
{
    quit $$$ERROR($$$GeneralError,"humidity history "_query_": SQLCODE "_code_" "_message)
}

/// The changes of the rows [{zone,action,level,hour}], in their order: [{zone,hour,level}], where level
/// is what the zone shows after the row (close gives normal; open, raise and lower give the row's alert
/// or critical). A row that gives the level of the previous row of the same zone is dropped; the first
/// row of a zone is kept. An unknown action, a missing or unknown level, an hour that is not a real hour
/// and an hour before the previous change are errors, and changes is then empty.
ClassMethod Collapse(rows As %DynamicArray, Output changes As %DynamicArray) As %Status
{
    set changes=[]
    set kept=[]
    set previous=""
    set problem=""
    set iterator=rows.%GetIterator()
    while iterator.%GetNext(.index,.row) {
        set zone=row.zone,action=row.action,hour=row.hour,level=""
        if action="close" {
            set level="normal"
        } elseif (action="open")||(action="raise")||(action="lower") {
            set level=row.level
            if (level'="alert")&&(level'="critical") set problem="level '"_level_"' of action "_action
        } else {
            set problem="action '"_action_"'"
        }
        if problem="",'##class(BasketRisk.Humidity.Weather).ValidHour(hour) set problem="hour '"_hour_"'"
        quit:problem'=""
        continue:(zone'="")&&($get(shown(zone))=level)
        if previous]hour {
            set problem="hour "_hour_" after "_previous
            quit
        }
        set previous=hour
        if zone'="" set shown(zone)=level
        set change={}
        do change.%Set("zone",zone,"string")
        do change.%Set("hour",hour,"string")
        do change.%Set("level",level,"string")
        do kept.%Push(change)
    }
    if problem'="" quit $$$ERROR($$$GeneralError,"humidity history: a request cannot be read: "_problem)
    set changes=kept
    quit $$$OK
}

/// start is 00:00 of the day of the first change; end is boardHour, or the last change hour when
/// boardHour is "". Both are "" without a change. A boardHour before the last change is an error.
ClassMethod Window(changes As %DynamicArray, boardHour As %String, Output start As %String, Output end As %String) As %Status
{
    set (start,end)=""
    set count=changes.%Size()
    if 'count quit $$$OK
    set first=changes.%Get(0).hour
    set last=changes.%Get(count-1).hour
    set board=$get(boardHour)
    if board'="",last]board quit $$$ERROR($$$GeneralError,"humidity history: the board hour "_board_" is before the last change "_last)
    set start=$piece(first,"T",1)_"T00:00"
    set end=$select(board="":last,1:board)
    quit $$$OK
}

/// The last evaluated hour of the humidity board, read as the briefing reads it (LiveContext); "" when
/// the board cannot be read, is not valid or has no hour. A failure goes to the application error log.
ClassMethod BoardHour() As %String [ Private ]
{
    set hour=""
    try {
        set sc=##class(BasketRisk.Humidity.BoardState).Read(##class(BasketRisk.Lot.Stock).#SERVICE,.complete,.lastHour)
        if $$$ISOK(sc)&&'##class(BasketRisk.Lot.Stock).ValidBoard(complete,lastHour) {
            set sc=$$$ERROR($$$GeneralError,"the humidity board is not valid: complete="_complete_" lastHour="_lastHour)
        }
        if $$$ISOK(sc) {
            set hour=lastHour
        } else {
            do ##class(BasketRisk.Briefing.Data).Record(sc)
        }
    } catch ex {
        do ##class(BasketRisk.Briefing.Data).Record(ex.AsStatus())
    }
    quit hour
}

}
