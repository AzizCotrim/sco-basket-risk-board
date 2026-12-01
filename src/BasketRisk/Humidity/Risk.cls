/// Estimated relative humidity (RH) inside a warehouse zone, computed in Embedded Python.
///
/// Model (02-CONTEXT D-09): the zone air mixes outside dew point with a per-zone base dew point,
///   Td_zone = factor * Td_out + (1 - factor) * Td_base
///   RH      = 100 * es(Td_zone) / es(T_zone)
/// with es() from the Magnus formula (constants 17.625 / 243.04, the Alduchov-Eskridge set;
/// the 6.1094 pre-factor cancels in the ratio).
/// Units: degrees Celsius. factor 0 = sealed zone (outside air ignored), 1 = fully exposed.
///
/// This class is a pure function: no state, no I/O, only the stdlib math module.
/// Identical inputs always give the identical double.
Class BasketRisk.Humidity.Risk Extends %RegisteredObject [ Language = python ]
{

/// Estimated in-zone RH in percent, NOT rounded (thresholds are compared on the raw double,
/// RESEARCH Pitfall 10). Round only when building text.
/// tdOut: outside dew point (C). tZone: zone air temperature (C).
/// factor: draft factor 0..1. tdBase: zone base dew point (C).
ClassMethod Rh(tdOut As %Double, tZone As %Double, factor As %Double, tdBase As %Double) As %Double
{
    import math
    A = 17.625
    B = 243.04
    def es(t):
        return math.exp(A * t / (B + t))
    td = factor * tdOut + (1.0 - factor) * tdBase
    return 100.0 * es(td) / es(tZone)
}

}
