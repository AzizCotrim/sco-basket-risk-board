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

/// Keeps the zone's peak RH, the hour of that peak and its count of critical episodes (UAT gap
/// G-02-2; author decision of 2026-12-02 and confirmed A2, A4 in 02-NOTES.md). Call it once per
/// hourly sample, after Evaluate, with old = the rule level before the sample and new = the level
/// Evaluate returned (the same level the issue reflects once the Operation answered OK).
/// The peak moves only on hours whose level is critical: peakRh and peakHour take rh and hour when
/// peakHour is empty or rh is higher (on a tie the earlier hour stays). Alert-level hours never
/// count, even at or above the critical threshold. An episode starts when new is critical and old
/// is not (open at critical, or raise) and ends when the level leaves critical, so a level kept
/// critical through the close wait is the same episode. peakRh and peakHour stay empty until the
/// zone first reaches critical. Start all three at empty, empty and 0; an empty episodes counts as
/// 0. Nothing here is a tunable: it only reads the levels Evaluate produced.
ClassMethod Track(rh As %Double, hour As %String, old As %String, new As %String, ByRef peakRh As %Double, ByRef peakHour As %String, ByRef episodes As %Integer)
{
    quit:new'="critical"
    if ($get(peakHour)="")||(rh>peakRh) {
        set peakRh=rh,peakHour=hour
    }
    if old'="critical" set episodes=+$get(episodes)+1
}

}
