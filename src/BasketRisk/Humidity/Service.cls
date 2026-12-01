Include Ensemble

/// The humidity business service: reads the weather and sends one hourly sample per successful cycle
/// to BasketRisk.Humidity.Process (D-24).
///
/// Replay (default, no BASKETRISK_WEATHER_URL): the service starts at the first recorded hour and
/// advances one simulated hour per successful cycle, up to the last hour of Today (HUM-05), then logs
/// "replay complete" once and sends nothing more. Live (the variable names a real Open-Meteo): it uses
/// the real UTC hour, polls at most once per LivePollSeconds and never sends the same hour twice
/// (D-19, D-21).
///
/// A failed fetch or a failed send is logged and changes nothing: the cursor stays and the next cycle
/// retries (D-20). The cursor and the reset flag live in memory on purpose: a restart of this host
/// restarts the replay, and the first sample after the start carries Reset (D-21).
Class BasketRisk.Humidity.Service Extends Ens.BusinessService
{

Parameter ADAPTER = "Ens.InboundAdapter";

Parameter SETTINGS = "Today:Basic,LivePollSeconds:Basic,SSLConfig:Basic,TargetConfigName:Basic";

/// "Today" as yyyy-mm-dd: the replay stops after 23:00 of this day (HUM-05).
Property Today As %String [ InitialExpression = "2026-12-11" ];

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

/// 1 once the replay reached the end of Today.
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
    $$$LOGINFO("BasketRisk weather source: "_##class(BasketRisk.Humidity.Weather).Describe()_" today="_..Today)
    if '##class(BasketRisk.Humidity.Weather).ValidToday(..Today) {
        $$$LOGERROR("BasketRisk setting Today is not a valid date (yyyy-mm-dd): "_..Today)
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
        if '##class(BasketRisk.Humidity.Weather).ReplayIndex(hourly,..Cursor,..Today,.hour) {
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
    set sc=..SendRequestSync(..TargetConfigName,sample,.resp)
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

/// Clock seconds (UTC) as one number, for the live poll interval.
ClassMethod Now() As %Integer
{
    set stamp=$ztimestamp
    quit ($piece(stamp,",",1)*86400)+$piece($piece(stamp,",",2),".",1)
}

}
