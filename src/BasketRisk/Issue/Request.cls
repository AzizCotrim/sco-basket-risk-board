/// One state change of one zone, sent by the humidity Process to BasketRisk.Issue.Operation.
/// The Operation turns it into exactly one create or one partial update of the zone's SCO issue.
Class BasketRisk.Issue.Request Extends Ens.Request
{

/// What to do with the zone's issue. reset ignores ZoneId and removes every issue of the uid prefix.
Property Action As %String(VALUELIST = ",open,raise,lower,close,reset");

/// Warehouse zone id (upper-case letters, digits, underscore; 1 to 32 characters, the issueRegion limit).
Property ZoneId As %String(MAXLEN = 32);

/// Level the issue must show after this action (open, raise, lower). Empty for close and reset.
Property Level As %String(VALUELIST = ",alert,critical");

/// Estimated in-zone relative humidity, unrounded. Rounded only when it is written into text.
Property Rh As %Double;

/// Hour of the sample that caused the change, for example 2026-11-21T03:00 (UTC, no zone suffix).
Property Hour As %String(MAXLEN = 16);

/// Hour the current event started, same format as Hour.
Property Since As %String(MAXLEN = 16);

/// "Today" as yyyy-mm-dd: the reference date of the impacted lot rule.
Property AsOf As %String(MAXLEN = 10);

/// Highest unrounded RH of a critical-level hour of the zone as of this request's hour; empty when the zone never reached critical (G-02-2). The Operation writes it into issueData.
Property PeakRh As %Double;

/// Hour of PeakRh, same format as Hour; empty when there is no peak (G-02-2).
Property PeakHour As %String(MAXLEN = 16);

/// Critical episodes of the zone as of this request's hour (G-02-2). The Operation writes it into issueData.
Property CriticalEpisodes As %Integer;

}
