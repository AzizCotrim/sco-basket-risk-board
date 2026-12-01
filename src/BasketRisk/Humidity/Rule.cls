/// Event rule of the humidity pipeline as a pure state machine (no SQL, no globals, no production).
///
/// Decisions this class implements: D-10 (alert after N consecutive hours at or above the alert
/// threshold, critical after N consecutive hours at or above the critical threshold, each level
/// counted separately), D-11 (critical lowers to alert as soon as the critical streak breaks while
/// RH stays at or above the alert threshold; a zone that jumps straight above the critical
/// threshold opens directly at critical) and D-08 (a level closes after hoursToClose consecutive
/// hours below the alert threshold).
///
/// The author's GRACE answer (02-NOTES.md, line GRACE=keep): while RH is below the alert
/// threshold for fewer than hoursToClose hours, the level is KEPT until the close.
///
/// Every threshold and duration is an argument (D-23, single source of tunables): this class
/// holds no value of its own except the recorded GRACE answer. RH is compared unrounded, a value
/// exactly equal to a threshold counts as at or above it (RESEARCH Pitfall 10).
///
/// Per zone and per hourly sample the caller keeps three counters (start them at 0) and the level
/// the issue currently reflects (the empty string while no issue is open), calls Evaluate, then
/// Action with the applied and the desired level, and sets the applied level once the Operation
/// has answered OK.
Class BasketRisk.Humidity.Rule Extends %RegisteredObject
{

/// The author's answer to the grace question, recorded in 02-NOTES.md: keep, alert or custom.
Parameter GRACE = "keep";

/// The recorded GRACE answer, for tests and for the Process to pass into Evaluate.
ClassMethod Grace() As %String
{
    quit ..#GRACE
}

/// Updates the three counters with one hourly sample and returns the desired level:
/// the empty string (no issue), "alert" or "critical".
/// rh: estimated RH in percent, unrounded. level: the level the issue reflects now (empty if none).
/// ha: consecutive hours at or above alertTh. hc: consecutive hours at or above critTh.
/// hb: consecutive hours below alertTh. All three are updated in place; start them at 0.
/// grace: keep (level unchanged during the close wait) or alert (a critical level drops to alert
/// while RH is below critTh). Any other value is a programming error and throws.
ClassMethod Evaluate(rh As %Double, level As %String, ByRef ha As %Integer, ByRef hc As %Integer, ByRef hb As %Integer, alertTh As %Double, critTh As %Double, hours As %Integer, hoursToClose As %Integer, grace As %String) As %String
{
    if (grace'="keep")&&(grace'="alert") {
        throw ##class(%Exception.General).%New("BasketRisk.Humidity.Rule","5001",,"unsupported grace mode: "_grace)
    }
    if rh>=alertTh {
        set ha=+$get(ha)+1,hb=0
    } else {
        set ha=0,hb=+$get(hb)+1
    }
    if rh>=critTh {
        set hc=+$get(hc)+1
    } else {
        set hc=0
    }
    quit:hc>=hours "critical"
    quit:ha>=hours "alert"
    quit:(level'="")&&(hb>=hoursToClose) ""
    if (grace="alert")&&(level="critical")&&(rh<critTh) quit "alert"
    quit level
}

/// What to tell the Operation so that the issue goes from the applied level to the desired one:
/// the empty string (nothing), "open", "raise" (alert to critical), "lower" (critical to alert)
/// or "close". A zone that closed and becomes humid again yields "open" on the same zone;
/// the Operation reopens the closed issue (D-04).
ClassMethod Action(applied As %String, desired As %String) As %String
{
    quit:applied=desired ""
    quit:applied="" "open"
    quit:desired="" "close"
    quit:(applied="alert")&&(desired="critical") "raise"
    quit "lower"
}

}
