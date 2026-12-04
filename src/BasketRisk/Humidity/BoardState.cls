/// State of the humidity board for the Lot API (D-38): whether the replay, or the last live sample,
/// left the board fully evaluated, and the last evaluated hour. One row per Service config name,
/// queryable through the table BasketRisk_Humidity.BoardState.
///
/// It is persisted because "no issue row" only means "no hold" once the board is complete: while the
/// Service rebuilds the board after a start, the issues are not all there yet (UAT gap G-04-2).
///
/// Written only by BasketRisk.Humidity.Service.
Class BasketRisk.Humidity.BoardState Extends %Persistent
{

/// Config name of the Service host that wrote the row.
Property ConfigName As %String(MAXLEN = 128) [ Required ];

/// 1 when the board is fully evaluated (D-38).
Property Complete As %Boolean [ InitialExpression = 0 ];

/// Last evaluated hour, for example 2026-11-26T17:00; empty when nothing was ever evaluated.
Property LastHour As %String(MAXLEN = 16);

Index ConfigNameIdx On ConfigName [ Unique ];

/// The saved state of the config name. Without a row the board is not complete and lastHour is empty,
/// and the status is OK. A blank config name, or a row that cannot be opened, is an error and leaves
/// both outputs empty.
ClassMethod Read(configName As %String, Output complete As %Boolean, Output lastHour As %String) As %Status
{
    set complete="",lastHour=""
    set sc=..Row(configName,.row)
    if $$$ISERR(sc) quit sc
    set complete=+row.Complete
    set lastHour=row.LastHour
    quit $$$OK
}

/// Saves the board of the config name as not complete. The last evaluated hour is kept.
ClassMethod MarkIncomplete(configName As %String) As %Status
{
    set sc=..Row(configName,.row)
    if $$$ISERR(sc) quit sc
    set row.Complete=0
    quit row.%Save()
}

/// Saves the last evaluated hour and whether the board is complete after it. hour must pass
/// BasketRisk.Humidity.Weather.ValidHour and complete must be 0 or 1, else nothing is saved.
ClassMethod MarkEvaluated(configName As %String, hour As %String, complete As %Boolean) As %Status
{
    if '##class(BasketRisk.Humidity.Weather).ValidHour($get(hour)) quit $$$ERROR($$$GeneralError,"the humidity board hour '"_$get(hour)_"' is not a valid hour (yyyy-mm-ddThh:00)")
    if ($get(complete)'=0)&&($get(complete)'=1) quit $$$ERROR($$$GeneralError,"the humidity board complete flag '"_$get(complete)_"' is not 0 or 1")
    set sc=..Row(configName,.row)
    if $$$ISERR(sc) quit sc
    set row.LastHour=hour
    set row.Complete=complete
    quit row.%Save()
}

/// The saved row of the config name, or a new unsaved object with ConfigName set when there is none.
ClassMethod Row(configName As %String, Output row As BasketRisk.Humidity.BoardState) As %Status [ Private ]
{
    set row=""
    if $get(configName)="" quit $$$ERROR($$$GeneralError,"the humidity board state needs a config name")
    if ..ConfigNameIdxExists(configName,.id) {
        set row=..%OpenId(id,,.sc)
        if '$isobject(row) quit $$$ERROR($$$GeneralError,"the humidity board state of "_configName_" cannot be opened: "_$system.Status.GetErrorText(sc))
        quit $$$OK
    }
    set row=..%New()
    set row.ConfigName=configName
    quit $$$OK
}

}
