/// One hourly weather sample, sent by BasketRisk.Humidity.Service to BasketRisk.Humidity.Process (D-24).
/// Reset is 1 on the first sample after the Service started: the Process then asks the Operation to
/// delete the humidity issues and clears the zone state before it evaluates the hour (D-21).
Class BasketRisk.Humidity.Sample Extends Ens.Request
{

/// UTC hour of the sample, for example 2026-11-21T03:00 (no zone suffix, D-13).
Property Hour As %String(MAXLEN = 16);

/// Outside air temperature in degrees Celsius.
Property TempOut As %Double;

/// Outside dew point in degrees Celsius.
Property DewPointOut As %Double;

/// 1 when the Process must reset the issues and the zone state before this hour.
Property Reset As %Boolean [ InitialExpression = 0 ];

/// "Today" as yyyy-mm-dd: the reference date of the impacted lot rule.
Property AsOf As %String(MAXLEN = 10);

/// Where the sample came from.
Property Mode As %String(VALUELIST = ",replay,live");

}
