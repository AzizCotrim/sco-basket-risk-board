/// State of one warehouse zone between hourly samples (D-22): one row per zone, queryable through
/// the table BasketRisk_Humidity.ZoneState.
///
/// Besides the counters it holds the zone's peak RH, the hour of that peak and its count of critical
/// episodes since the replay reset (UAT gap G-02-2); a close does not clear them, only ResetState does.
///
/// Written only by BasketRisk.Humidity.Process (Step, MarkApplied, ResetState). Level is what the
/// rule wants now; AppliedLevel is what SCO is known to show, moved only after the Operation answered
/// OK, so a failed call is re-sent on the next hour (D-05).
Class BasketRisk.Humidity.ZoneState Extends %Persistent
{

Property ZoneId As %String(MAXLEN = 32) [ Required ];

/// Level the rule wants: empty (no event), alert or critical.
Property Level As %String(VALUELIST = ",alert,critical");

/// Level the issue in SCO shows: empty (no open issue), alert or critical.
Property AppliedLevel As %String(VALUELIST = ",alert,critical");

/// Consecutive hours at or above the alert threshold.
Property HoursAlert As %Integer [ InitialExpression = 0 ];

/// Consecutive hours at or above the critical threshold.
Property HoursCritical As %Integer [ InitialExpression = 0 ];

/// Consecutive hours below the alert threshold.
Property HoursBelow As %Integer [ InitialExpression = 0 ];

/// Last hour processed, for example 2026-11-21T03:00; an hour not later than this one is ignored.
Property LastHour As %String(MAXLEN = 16);

/// Estimated RH of the last hour processed, unrounded.
Property LastRh As %Double;

/// Hour the current event started.
Property Since As %String(MAXLEN = 16);

/// Uid of the SCO issue the last applied change addressed.
Property IssueUid As %String(MAXLEN = 256);

/// Highest unrounded RH of a critical-level hour since the replay reset; empty when the zone never reached critical (G-02-2).
Property PeakRh As %Double;

/// Hour of PeakRh, for example 2026-11-26T17:00; empty when there is no peak (G-02-2).
Property PeakHour As %String(MAXLEN = 16);

/// Critical episodes since the replay reset (G-02-2).
Property CriticalEpisodes As %Integer [ InitialExpression = 0 ];

Index ZoneIdIdx On ZoneId [ Unique ];

/// The row of the zone, or a new unsaved object with ZoneId set when there is none.
ClassMethod ForZone(zoneId As %String) As BasketRisk.Humidity.ZoneState
{
    set id=..ZoneIdIdxExists(zoneId,.rowId)
    if id {
        set state=..%OpenId(rowId)
        if $isobject(state) quit state
    }
    set state=..%New()
    set state.ZoneId=zoneId
    quit state
}

}
