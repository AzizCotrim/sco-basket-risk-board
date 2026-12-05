Include Ensemble

/// The humidity business service: reads the weather and sends one hourly sample per successful cycle
/// to BasketRisk.Humidity.Process (D-24).
///
/// Replay (default, no BASKETRISK_WEATHER_URL): the service starts at the first recorded hour and
/// advances one simulated hour per successful cycle, up to ReplayUntil when it is set, else to the last
/// hour of Today (HUM-05, D-25), then logs "replay complete" once and sends nothing more. Today stays
/// the business date of every sample either way. A ReplayUntil that Weather.ReplayStop refuses is
/// logged at start and the replay sends nothing. Live (the variable names a real Open-Meteo): it uses
/// the real UTC hour and polls at the first cycle whose clock hour is later than the last live hour
/// answered; LivePollSeconds only spaces repeated polls of that hour, and an answered hour is not sent
/// again. A clock hour earlier than the last live hour sent, answered or not (the clock was set back),
/// is not fetched, sent or counted: each such cycle writes a warning to the Event Log that names the
/// last sent hour and saves the board not complete, which stays so at least until a sample at that
/// hour or later is answered, or the host restarts (review WR-08 and WR-10, D-47, D-48). A failed
/// fetch or send leaves the last live hour as it is, so the next cycle polls again (Phase 2 D-19,
/// D-20, D-21; D-45, D-46 (1) to (3)).
///
/// Failures are logged and the next cycle tries again (D-20). A failed fetch changes nothing, so while
/// fetches keep failing the board keeps its last saved value (D-43 (4), D-44). A failed send, and an
/// answer saying a zone was not evaluated, move no cursor and count nothing; the next cycle sends
/// again, the same hour in replay and the current hour in live mode (D-41 (3), D-43 (4), D-43 (5)). A
/// send without an answer within SYNCTIMEOUT seconds counts as a failed send; the Process does not
/// count the late duplicate hour again (RESEARCH Pitfall 6) and Ensemble discards the late reply. When
/// the replay reaches its stop while the last answer still had an action pending, the last hour is
/// resent once per cycle until it is applied, and only then is the replay complete (D-31).
///
/// In live mode the count of answered samples restarts from zero when a later hour is sent after an
/// hour whose send failed or whose zone was not evaluated (D-43 (9)), and when the next sample sent
/// skips one or more hours after the previous sample sent (D-44). Each restart writes one warning to
/// the Event Log that names the hour about to be sent and the hour passed over (D-45, D-46 (4)).
///
/// The cursor, the reset flag, Pending, the count of answered samples (SamplesSinceReset), the live
/// hour that was not evaluated, the last live hour sent and the owed board value live in memory on
/// purpose: a restart of this host restarts the replay and the count, and the first sample after the
/// start carries Reset (D-21).
///
/// What the board shows is persisted for the Lot API in BasketRisk.Humidity.BoardState (D-38). It is
/// saved incomplete at every start, after a failed send or a not-evaluated answer, and before a sample
/// carrying Reset, which is sent only after that save succeeded, because it deletes the humidity issues
/// (D-41 (4)). Every answered new sample saves its hour, complete only in live mode once at least
/// ConsecutiveHours samples, as the Process answers that number, were answered since the start or since
/// the last count restart and nothing is pending (D-42). The cycle that declares the replay complete
/// saves the board complete when the last evaluated hour is the stop hour (D-41 (1)). A value that
/// could not be saved is saved again at the start of every cycle, and while saves keep failing the row
/// keeps its last saved value (D-43 (6)). A newer value that is not complete keeps an owed answered
/// hour, so a failed send after a failed save does not lose the last evaluated hour (WR-06, D-45).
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

/// Seconds between two polls of the live hour already answered. A new clock hour is polled at the first
/// cycle whatever this value is (D-45, which changes the live interval of Phase 2 D-21). The default
/// stays 3600.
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

/// 1 when the last answered sample left an action unapplied (D-31).
Property Pending As %Boolean [ InitialExpression = 0 ];

/// Last live hour handed to the Process.
Property LastLiveHour As %String;

/// Clock seconds of the last live poll that finished its work, "" before the first one.
Property LastLiveCall As %Integer;

/// Answered samples since the last reset, the sample carrying Reset included. In memory on purpose,
/// like the cursor: a start of this host starts the count again (D-43 (1)). In live mode it also
/// restarts from zero when an hour is passed over (D-43 (9), D-44).
Property SamplesSinceReset As %Integer [ InitialExpression = 0 ];

/// The hour of the last live sample sent, answered or not, "" before the first one. In memory like the
/// count and cleared at every start. A later sample that skips one or more hours after it restarts the
/// count of answered samples from zero (D-44). A live clock hour earlier than it is not fetched, sent
/// or counted, because the clock was set back (WR-10, D-48).
Property LastSentLiveHour As %String;

/// The latest live hour whose send failed or whose answer said a zone was not evaluated, "" when there
/// is none. Kept in memory like the count and cleared at every start. When a later hour is sent, that
/// hour is abandoned and the count of answered samples restarts from zero (D-43 (9)).
Property UnevaluatedLiveHour As %String;

/// 1 while the latest board value that could not be saved is still owed. It is kept in memory and
/// saved again at the start of every cycle until a save succeeds (D-43 (6)).
Property BoardOwed As %Boolean [ InitialExpression = 0 ];

/// The hour of the owed board value; "" is the not-complete save that keeps the stored hour.
Property OwedHour As %String;

/// The complete flag of the owed board value.
Property OwedComplete As %Boolean [ InitialExpression = 0 ];

Method OnInit() As %Status
{
    set ..Cursor=0,..NeedsReset=1,..ReplayDone=0,..Pending=0,..LastHour="",..LastLiveHour="",..LastLiveCall=""
    set ..SamplesSinceReset=0,..UnevaluatedLiveHour="",..LastSentLiveHour=""
    set ..BoardOwed=0,..OwedHour="",..OwedComplete=0
    do ..LogBoardError(..SaveBoard("",0))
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
    do ..PayBoard()
    set mode=..WeatherMode()
    if mode="replay" {
        if ..ReplayDone quit $$$OK
    } else {
        // the clock hour is read once: it gates the poll and is the hour of the sample (D-46 (3))
        set clockHour=..LiveHour()
        // the clock was set back: an hour before the last one sent, answered or not, is not a new sample (WR-08, WR-10, D-47, D-48)
        if (..LastSentLiveHour'="")&&(..LastSentLiveHour]clockHour) {
            $$$LOGWARNING("BasketRisk humidity live clock hour "_clockHour_" is before the last sent hour "_..LastSentLiveHour)
            do ..LogBoardError(..SaveBoard("",0))
            quit $$$OK
        }
        // a new clock hour is polled at once; LivePollSeconds only spaces repeated polls of the hour
        // already answered (D-45, D-46 (1) and (2))
        if (clockHour=..LastLiveHour)&&((..Now()-..LastLiveCall)<..LivePollSeconds) quit $$$OK
    }
    set sc=..FetchWeather(.hourly)
    if $$$ISERR(sc) {
        $$$LOGERROR("BasketRisk weather: "_$system.Status.GetErrorText(sc))
        quit $$$OK
    }
    if mode="replay" {
        if '##class(BasketRisk.Humidity.Weather).ReplayIndex(hourly,..Cursor,..Today,.hour,..ReplayUntil) {
            // an action of the last hour is not applied yet: send that hour again; the cursor and
            // the last hour stay (D-31)
            if ..Pending&&(..Cursor>0) {
                // a resend is not a new sample: SamplesSinceReset stays (D-43 (1))
                set sc=..SendSample(hourly,..Cursor-1,..Today,mode,0,.hour,.pending,.needed)
                if $$$ISERR(sc) {
                    $$$LOGERROR("BasketRisk humidity resend failed at "_..LastHour_", the next cycle retries: "_$system.Status.GetErrorText(sc))
                    do ..LogBoardError(..SaveBoard("",0))
                    quit $$$OK
                }
                set ..Pending=pending
                quit $$$OK
            }
            set ..ReplayDone=1
            // the board is complete only when the last evaluated hour is the stop hour: a run that
            // sent nothing or ran out of recorded hours stays incomplete (D-38, D-41)
            set sc=##class(BasketRisk.Humidity.Weather).ReplayStop(..Today,..ReplayUntil,.stop)
            if $$$ISOK(sc)&&(..LastHour'="")&&(..LastHour=stop) {
                do ..LogBoardError(..SaveBoard(..LastHour,1))
            }
            $$$LOGINFO("BasketRisk replay complete at "_..LastHour)
            quit $$$OK
        }
        set index=..Cursor
        set asOf=..Today
    } else {
        set hour=clockHour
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
    // the Reset sample deletes the humidity issues: it waits until the board is saved incomplete (D-41)
    if ..NeedsReset {
        set sc=..SaveBoard("",0)
        if $$$ISERR(sc) {
            $$$LOGERROR("BasketRisk humidity board state could not be saved, the reset waits: "_$system.Status.GetErrorText(sc))
            quit $$$OK
        }
    }
    // live: an hour that is passed over restarts the count of answered samples, and the sample about
    // to be sent is the first new one
    if mode="live" {
        set reason=""
        // a later hour abandons the one that was not evaluated (D-43 (9))
        if (..UnevaluatedLiveHour'="")&&(hour]..UnevaluatedLiveHour) {
            set reason=..UnevaluatedLiveHour_" was not evaluated"
            set ..SamplesSinceReset=0,..UnevaluatedLiveHour=""
        }
        // one or more hours were skipped since the last sample sent (D-44)
        if (..LastSentLiveHour'="")&&(hour]..HourAfter(..LastSentLiveHour)) {
            set reason=reason_$select(reason="":"",1:"; ")_"no sample was sent between "_..LastSentLiveHour_" and "_hour
            set ..SamplesSinceReset=0
        }
        // set before the send: a sample whose send fails is still the previous sample sent
        set ..LastSentLiveHour=hour
        // one warning per restart, also when both rules act; written before the send, so a retry of
        // the same hour writes none (D-45, D-46 (4))
        if reason'="" {
            $$$LOGWARNING("BasketRisk humidity live sample count restarts at "_hour_": "_reason)
        }
    }
    set sc=..SendSample(hourly,index,asOf,mode,..NeedsReset,.hour,.pending,.needed)
    if $$$ISERR(sc) {
        // an empty hour: the weather answer has no sample at index, nothing was sent
        if hour="" {
            $$$LOGERROR("BasketRisk weather: "_$system.Status.GetErrorText(sc))
        } else {
            $$$LOGERROR("BasketRisk humidity send failed at "_hour_", the next cycle retries: "_$system.Status.GetErrorText(sc))
            // the replay holds at its hour (D-43 (5)); a live hour may be passed over (D-43 (9))
            if mode="live" set ..UnevaluatedLiveHour=hour
            // the latest sample was not evaluated (D-41)
            do ..LogBoardError(..SaveBoard("",0))
        }
        quit $$$OK
    }
    // an answered retry of the same hour keeps the count it had (D-43 (1))
    set ..UnevaluatedLiveHour=""
    // the sample carrying Reset is the first one counted (D-43 (1))
    set ..SamplesSinceReset=$select(..NeedsReset:1,1:..SamplesSinceReset+1)
    set ..NeedsReset=0
    set ..Pending=pending
    set ..LastHour=hour
    if mode="replay" {
        set ..Cursor=..Cursor+1
    } else {
        set ..LastLiveHour=hour
        set ..LastLiveCall=..Now()
    }
    do ..LogBoardError(..SaveBoard(hour,..CompleteAfter(mode,pending,..SamplesSinceReset,needed)))
    quit $$$OK
}

/// The weather mode of this cycle, "replay" or "live". A seam for the live cycle tests (G-04-10).
Method WeatherMode() As %String
{
    quit ##class(BasketRisk.Humidity.Weather).Mode()
}

/// The hour a live cycle samples, the current UTC hour. A seam for the live cycle tests (G-04-10).
Method LiveHour() As %String
{
    quit ##class(BasketRisk.Humidity.Weather).CurrentHourUtc()
}

/// The hourly weather of the warehouse: its coordinates, then the fetch from the weather source.
/// Returns the first error status and logs nothing. A seam for the live cycle tests (G-04-10).
Method FetchWeather(Output hourly As %DynamicObject) As %Status
{
    set sc=##class(BasketRisk.Humidity.Weather).Coordinates(.lat,.lon)
    if $$$ISERR(sc) quit sc
    quit ##class(BasketRisk.Humidity.Weather).Fetch(##class(BasketRisk.Humidity.Weather).BaseUrl(),lat,lon,..SSLConfig,.hourly)
}

/// Saves the board of this host as not complete; the last evaluated hour is kept (D-38).
Method BoardIncomplete() As %Status
{
    quit ##class(BasketRisk.Humidity.BoardState).MarkIncomplete(..%ConfigName)
}

/// Saves the last evaluated hour of this host's board and whether the board is complete (D-38).
Method BoardEvaluated(hour As %String, complete As %Boolean) As %Status
{
    quit ##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..%ConfigName,hour,complete)
}

/// Saves a board value of this host: hour "" saves it as not complete (BoardIncomplete), any other
/// hour saves that hour and complete (BoardEvaluated). On an error the value is kept as owed, so that
/// PayBoard saves it again, and a newer value replaces an older owed one; a success leaves nothing
/// owed (D-43 (6)). A not-complete value (hour "") made while an evaluated hour is owed saves that
/// owed hour with complete 0 instead, so a failed send does not discard the last answered hour
/// (review WR-06, D-45, D-46 (6), D-41 (2), D-43 (6)). Logs nothing and returns the status of the
/// save.
Method SaveBoard(hour As %String, complete As %Boolean) As %Status
{
    // an owed evaluated hour is not lost to a newer "not complete, keep the stored hour"
    if (hour="")&&..BoardOwed&&(..OwedHour'="") set hour=..OwedHour,complete=0
    if hour="" {
        set sc=..BoardIncomplete()
    } else {
        set sc=..BoardEvaluated(hour,complete)
    }
    if $$$ISERR(sc) {
        set ..BoardOwed=1,..OwedHour=hour,..OwedComplete=complete
    } else {
        set ..BoardOwed=0
    }
    quit sc
}

/// Saves the owed board value again, when there is one; each failed attempt logs one error. Runs at
/// the start of every cycle, before any early return (D-43 (6)).
Method PayBoard()
{
    if ..BoardOwed {
        do ..LogBoardError(..SaveBoard(..OwedHour,..OwedComplete))
    }
}

/// 1 when the board is complete right after an answered sample: only in live mode, with nothing
/// pending, and with at least needed samples answered since the last reset or count restart
/// (evaluated). needed is the
/// ConsecutiveHours of the Process answer; anything but a whole number above 0 never completes the
/// board (D-42, D-43 (1) and (2)). A replay never turns complete after a sample (D-43 (3)): it does
/// when it is declared complete (D-41 (1)). Pure.
ClassMethod CompleteAfter(mode As %String, pending As %Boolean, evaluated As %Integer, needed As %Integer) As %Boolean
{
    if ($get(mode)'="live")||($get(pending)'=0) quit 0
    set hours=$get(needed)
    if (hours'?1.N)||(hours'>0) quit 0
    quit (+$get(evaluated))'<hours
}

/// The hour one hour after hour, as YYYY-MM-DDTHH:00; "" when hour is not a valid hour
/// (Weather.ValidHour). Plain calendar arithmetic, used to see that a live sample skips an hour
/// (D-44). Pure.
ClassMethod HourAfter(hour As %String) As %String
{
    if '##class(BasketRisk.Humidity.Weather).ValidHour($get(hour)) quit ""
    set day=$piece(hour,"T",1),clock=+$extract(hour,12,13)
    if clock<23 quit day_"T"_$translate($justify(clock+1,2)," ",0)_":00"
    quit $zdate($zdateh(day,3)+1,3)_"T00:00"
}

/// Logs a board state that could not be saved; an OK status logs nothing.
Method LogBoardError(sc As %Status) [ Private ]
{
    if $$$ISERR(sc) {
        $$$LOGERROR("BasketRisk humidity board state could not be saved: "_$system.Status.GetErrorText(sc))
    }
}

/// Builds the sample of the weather hour at index, sends it to the Process and waits at most
/// SYNCTIMEOUT seconds. hour is the hour of the sample; it is "" when the weather answer has no sample
/// at index, and then nothing is sent. An error status means there is no answer to use. pending is 0
/// after an answer that says nothing is left to apply, and 1 otherwise: on any error, or when the
/// Process answered Pending. An answer of another class than BasketRisk.Humidity.SampleResponse counts
/// as nothing pending (D-31). needed is the HoursNeeded of a BasketRisk.Humidity.SampleResponse
/// answer, and "" without an answer to use or after an answer of another class (D-43 (2)). An answer
/// that says NotEvaluated is not an answer to use: the sample counts as a failed send, with an error
/// status, pending 1, needed "" and hour set, so the caller sends the hour again (D-43 (5)).
Method SendSample(hourly As %DynamicObject, index As %Integer, asOf As %String, mode As %String, reset As %Boolean, Output hour As %String, Output pending As %Boolean, Output needed As %Integer) As %Status
{
    set pending=1
    set needed=""
    set sc=##class(BasketRisk.Humidity.Weather).Sample(hourly,index,.hour,.tempOut,.dewOut)
    if $$$ISERR(sc) quit sc
    set sample=##class(BasketRisk.Humidity.Sample).%New()
    set sample.Hour=hour
    set sample.TempOut=tempOut
    set sample.DewPointOut=dewOut
    set sample.Reset=reset
    set sample.AsOf=asOf
    set sample.Mode=mode
    kill resp
    set sc=..SendRequestSync(..TargetConfigName,sample,.resp,..#SYNCTIMEOUT)
    set sc=..Answered(sc,$get(resp),..TargetConfigName,..#SYNCTIMEOUT)
    if $$$ISERR(sc) quit sc
    set pending=0
    if 'resp.%IsA("BasketRisk.Humidity.SampleResponse") quit $$$OK
    // a zone was not evaluated: the sample counts as not sent (D-43 (5))
    if resp.NotEvaluated {
        set pending=1
        quit $$$ERROR($$$GeneralError,"the Process could not evaluate every zone at "_hour)
    }
    set pending=+resp.Pending,needed=resp.HoursNeeded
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
