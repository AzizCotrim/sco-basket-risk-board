Include Ensemble

/// The humidity business service: reads the weather and sends one hourly sample per successful cycle
/// to BasketRisk.Humidity.Process (D-24).
///
/// Replay (default, no BASKETRISK_WEATHER_URL): the service starts at the first recorded hour and
/// advances one simulated hour per successful cycle, up to ReplayUntil when it is set, else to the last
/// hour of Today (HUM-05, D-25), then logs "replay complete" once and sends nothing more. Today stays
/// the business date of every sample either way. A ReplayUntil that Weather.ReplayStop refuses is
/// logged at start and the replay sends nothing. Live (the variable names a real Open-Meteo): it uses
/// the real UTC hour, polls at most once per LivePollSeconds and never sends the same hour twice
/// (D-19, D-21).
///
/// A failed fetch or a failed send is logged and changes nothing: the cursor stays and the next cycle
/// retries (D-20). A send without an answer within SYNCTIMEOUT seconds counts as a failed send; the
/// Process ignores the late duplicate hour (RESEARCH Pitfall 6) and Ensemble discards the late reply.
/// The cursor and the reset flag live in memory on purpose: a restart of this host
/// restarts the replay, and the first sample after the start carries Reset (D-21).
Class BasketRisk.Humidity.Service Extends Ens.BusinessService
{

Parameter ADAPTER = "Ens.InboundAdapter";

Parameter SETTINGS = "Today:Basic,ReplayUntil:Basic,LivePollSeconds:Basic,SSLConfig:Basic,TargetConfigName:Basic";

/// Seconds the Service waits for the Process to answer one sample. Author decision
/// SYNC_TIMEOUT_SECONDS=30 (02-NOTES.md, G-02-3). A wait without a limit cannot be ended by a
/// production update, which is how the replay froze on 2026-12-02.
Parameter SYNCTIMEOUT = 30;

/// "Today" as yyyy-mm-dd: the business date. The replay stops after 23:00 of this day (HUM-05) unless
/// ReplayUntil stops it earlier.
Property Today As %String [ InitialExpression = "2026-12-11" ];

/// Last replay hour to send, as yyyy-mm-ddThh:00 (UTC), not later than 23:00 of Today (D-25). Empty
/// means the end of Today. The default 2026-11-26T17:00, the hour the demo board shows, was approved by
/// the author (D-26, .planning/phases/03-zones-and-impact/03-NOTES.md, "Author decision: replay
/// until"). Replay mode only: live mode ignores it.
Property ReplayUntil As %String [ InitialExpression = "2026-11-26T17:00" ];

/// Seconds between two live polls (D-21: the live interval is one hour).
Property LivePollSeconds As %Integer [ InitialExpression = 3600 ];

/// Client TLS configuration for an https weather source (BasketRisk.Setup.SSL).
Property SSLConfig As %String [ InitialExpression = "BasketRisk.OpenMeteo" ];

/// The host that evaluates the samples.
Property TargetConfigName As Ens.DataType.ConfigName [ InitialExpression = "BasketRisk.Humidity.Process" ];

/// Array index of the next replay hour.
Property Cursor As %Integer [ InitialExpression = 0 ];

/// 1 until a sample carrying Reset reached the Process.
Property NeedsReset As %Boolean [ InitialExpression = 1 ];

/// 1 once the replay reached its stop hour.
Property ReplayDone As %Boolean [ InitialExpression = 0 ];

/// Last hour handed to the Process (for the replay complete line).
Property LastHour As %String;

/// Last live hour handed to the Process.
Property LastLiveHour As %String;

/// Clock seconds of the last live poll that finished its work, "" before the first one.
Property LastLiveCall As %Integer;

Method OnInit() As %Status
{
    set ..Cursor=0,..NeedsReset=1,..ReplayDone=0,..LastHour="",..LastLiveHour="",..LastLiveCall=""
    $$$LOGINFO("BasketRisk weather source: "_##class(BasketRisk.Humidity.Weather).Describe()_" today="_..Today_" until="_$select(..ReplayUntil="":"-",1:..ReplayUntil))
    if '##class(BasketRisk.Humidity.Weather).ValidToday(..Today) {
        $$$LOGERROR("BasketRisk setting Today is not a valid date (yyyy-mm-dd): "_..Today)
    }
    set sc=##class(BasketRisk.Humidity.Weather).ReplayStop(..Today,..ReplayUntil,.stop)
    if $$$ISERR(sc) {
        $$$LOGERROR("BasketRisk setting ReplayUntil: "_$system.Status.GetErrorText(sc))
    }
    quit $$$OK
}

Method OnProcessInput(pInput As %RegisteredObject, Output pOutput As %RegisteredObject, ByRef pHint As %String) As %Status
{
    set pOutput=""
    set mode=##class(BasketRisk.Humidity.Weather).Mode()
    if mode="replay" {
        if ..ReplayDone quit $$$OK
    } else {
        if (..LastLiveCall'="")&&((..Now()-..LastLiveCall)<..LivePollSeconds) quit $$$OK
    }
    set sc=##class(BasketRisk.Humidity.Weather).Coordinates(.lat,.lon)
    if $$$ISERR(sc) {
        $$$LOGERROR("BasketRisk weather: "_$system.Status.GetErrorText(sc))
        quit $$$OK
    }
    set sc=##class(BasketRisk.Humidity.Weather).Fetch(##class(BasketRisk.Humidity.Weather).BaseUrl(),lat,lon,..SSLConfig,.hourly)
    if $$$ISERR(sc) {
        $$$LOGERROR("BasketRisk weather: "_$system.Status.GetErrorText(sc))
        quit $$$OK
    }
    if mode="replay" {
        if '##class(BasketRisk.Humidity.Weather).ReplayIndex(hourly,..Cursor,..Today,.hour,..ReplayUntil) {
            set ..ReplayDone=1
            $$$LOGINFO("BasketRisk replay complete at "_..LastHour)
            quit $$$OK
        }
        set index=..Cursor
        set asOf=..Today
    } else {
        set hour=##class(BasketRisk.Humidity.Weather).CurrentHourUtc()
        set index=##class(BasketRisk.Humidity.Weather).IndexOf(hourly,hour)
        if index<0 {
            $$$LOGERROR("BasketRisk weather: the current hour "_hour_" is not in the weather answer")
            quit $$$OK
        }
        if hour=..LastLiveHour {
            set ..LastLiveCall=..Now()
            quit $$$OK
        }
        set asOf=$piece(hour,"T",1)
    }
    set sc=##class(BasketRisk.Humidity.Weather).Sample(hourly,index,.hour,.tempOut,.dewOut)
    if $$$ISERR(sc) {
        $$$LOGERROR("BasketRisk weather: "_$system.Status.GetErrorText(sc))
        quit $$$OK
    }
    set sample=##class(BasketRisk.Humidity.Sample).%New()
    set sample.Hour=hour
    set sample.TempOut=tempOut
    set sample.DewPointOut=dewOut
    set sample.Reset=..NeedsReset
    set sample.AsOf=asOf
    set sample.Mode=mode
    kill resp
    set sc=..SendRequestSync(..TargetConfigName,sample,.resp,..#SYNCTIMEOUT)
    set sc=..Answered(sc,$get(resp),..TargetConfigName,..#SYNCTIMEOUT)
    if $$$ISERR(sc) {
        $$$LOGERROR("BasketRisk humidity send failed at "_hour_", the next cycle retries: "_$system.Status.GetErrorText(sc))
        quit $$$OK
    }
    set ..NeedsReset=0
    set ..LastHour=hour
    if mode="replay" {
        set ..Cursor=..Cursor+1
    } else {
        set ..LastLiveHour=hour
        set ..LastLiveCall=..Now()
    }
    quit $$$OK
}

/// Turns the result of a SendRequestSync with a timeout into one status. Ensemble returns an OK
/// status and no response when the timeout expires, so an OK status without a response object is
/// reported as an error naming the target and the seconds waited; an error status is returned as it
/// is. Pure: no globals, no SQL, no production calls. The Process uses it for its calls to the
/// Operation too (G-02-3, Q2).
ClassMethod Answered(sc As %Status, resp As %RegisteredObject, target As %String, timeout As %Integer) As %Status
{
    if $$$ISERR(sc) quit sc
    if '$isobject($get(resp)) quit $$$ERROR($$$GeneralError,"no answer from "_target_" within "_timeout_" s")
    quit $$$OK
}

/// Clock seconds (UTC) as one number, for the live poll interval.
ClassMethod Now() As %Integer
{
    set stamp=$ztimestamp
    quit ($piece(stamp,",",1)*86400)+$piece($piece(stamp,",",2),".",1)
}

}
