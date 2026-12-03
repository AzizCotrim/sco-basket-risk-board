/// Pins the weather reader (02-06): the replay read from weather-mock, the warehouse coordinates from
/// SCO data, the mode switch, and the hour picked at a cursor. Reads /tmp/basketrisk-data/weather-replay.json
/// (copied by scripts/run_tests.sh) as an independent check of the fetched values.
Class BasketRisk.Test.WeatherTest Extends %UnitTest.TestCase
{

/// The mock answers over http from the compose network: 528 hours, first and last as recorded.
Method TestReplayFetchFromMock()
{
    set sc=##class(BasketRisk.Humidity.Weather).Coordinates(.lat,.lon)
    do $$$AssertStatusOK(sc,"Coordinates are readable")
    set sc=##class(BasketRisk.Humidity.Weather).Fetch(##class(BasketRisk.Humidity.Weather).#MOCKURL,lat,lon,"BasketRisk.OpenMeteo",.h)
    do $$$AssertStatusOK(sc,"Fetch from weather-mock is OK")
    quit:'$isobject(h)
    do $$$AssertEquals(h.time.%Size(),528,"528 hourly values")
    do $$$AssertEquals(h.time.%Get(0),"2026-11-20T00:00","first hour")
    do $$$AssertEquals(h.time.%Get(167),"2026-11-26T23:00","hour 167")
    do $$$AssertEquals(h.time.%Get(527),"2026-12-11T23:00","last hour")
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Weather).Sample(h,27,.hour,.t,.d),"Sample 27 is OK")
    do $$$AssertEquals(hour,"2026-11-21T03:00","Sample 27 is 2026-11-21T03:00")
    // Independent read of the recording
    set file=##class(%Stream.FileCharacter).%New()
    do $$$AssertStatusOK(file.LinkToFile("/tmp/basketrisk-data/weather-replay.json"),"recording file is readable")
    set rec={}.%FromJSON(file)
    do $$$AssertEquals(rec.hourly.time.%Get(27),hour,"same hour as the recording")
    do $$$AssertEquals(rec.hourly."temperature_2m".%Get(27),t,"same temperature as the recording")
    do $$$AssertEquals(rec.hourly."dew_point_2m".%Get(27),d,"same dew point as the recording")
}

/// The warehouse sits near Harrisburg, PA; the numbers come from SC_Data.Location, not from the code.
Method TestCoordinates()
{
    set sc=##class(BasketRisk.Humidity.Weather).Coordinates(.lat,.lon)
    do $$$AssertStatusOK(sc,"Coordinates are OK")
    do $$$AssertTrue((lat>40.2)&&(lat<40.3),"latitude "_lat_" is between 40.2 and 40.3")
    do $$$AssertTrue((lon>-76.9)&&(lon<-76.7),"longitude "_lon_" is between -76.9 and -76.7")
}

/// With the container variable empty (the default) the mode is replay and the URL is the mock.
/// When the operator has set the variable, the same methods must say live and return that value.
Method TestModeReplayWhenUnset()
{
    set env=$zstrip($system.Util.GetEnviron("BASKETRISK_WEATHER_URL"),"<>W")
    if env="" {
        do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).Mode(),"replay","Mode is replay when unset")
        do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).BaseUrl(),##class(BasketRisk.Humidity.Weather).#MOCKURL,"BaseUrl is the mock when unset")
        do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).Describe(),"mode=replay host=weather-mock","Describe names mode and host")
    } else {
        do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).Mode(),"live","Mode is live when set")
        do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).BaseUrl(),env,"BaseUrl is the variable when set")
    }
}

/// Today 2026-11-26: the last sample is 2026-11-26T23:00 (cursor 167), nothing at cursor 168.
Method TestReplayIndexToday()
{
    set h=..Recording()
    quit:'$isobject(h)
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,167,"2026-11-26",.hour),1,"cursor 167 is inside Today 2026-11-26")
    do $$$AssertEquals(hour,"2026-11-26T23:00","cursor 167 is 2026-11-26T23:00")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,168,"2026-11-26",.hour),0,"cursor 168 is after Today")
    do $$$AssertEquals(hour,"","no hour after Today")
}

/// Today before the first recorded hour gives no sample at all.
Method TestTodayBeforeStart()
{
    set h=..Recording()
    quit:'$isobject(h)
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,0,"2026-11-19",.hour),0,"Today 2026-11-19 gives no sample at cursor 0")
}

/// Today after the file end stops at the last array element.
Method TestTodayAfterEnd()
{
    set h=..Recording()
    quit:'$isobject(h)
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,527,"2026-12-31",.hour),1,"cursor 527 is a sample")
    do $$$AssertEquals(hour,"2026-12-11T23:00","cursor 527 is the last recorded hour")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,528,"2026-12-31",.hour),0,"cursor 528 is past the end")
}

Method TestValidToday()
{
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ValidToday("2026-12-11"),1,"2026-12-11 is valid")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ValidToday("2026-13-01"),0,"2026-13-01 is invalid")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ValidToday("11/12/2026"),0,"11/12/2026 is invalid")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ValidToday(""),0,"empty is invalid")
}

/// An hour text is YYYY-MM-DDTHH:00 with a real calendar date and an hour from 00 to 23 (D-25).
Method TestValidHour()
{
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ValidHour("2026-11-26T17:00"),1,"2026-11-26T17:00 is valid")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ValidHour("2026-11-26T00:00"),1,"hour 00 is valid")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ValidHour("2026-11-26T23:00"),1,"hour 23 is valid")
    for bad="2026-11-26 17:00","2026-11-26T17:30","2026-11-26T24:00","2026-11-31T01:00","","2026-11-26T7:00" {
        do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ValidHour(bad),0,"'"_bad_"' is invalid")
    }
}

/// The hour the replay stops after: the end of Today when until is empty, else until, which must be a
/// valid hour not later than 23:00 of Today (D-25). Every error leaves the stop empty.
Method TestReplayStop()
{
    set stop="x"
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Weather).ReplayStop("2026-12-11","",.stop),"empty until is OK")
    do $$$AssertEquals(stop,"2026-12-11T23:00","empty until stops at the end of Today")
    set stop="x"
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Weather).ReplayStop("2026-12-11","2026-11-26T17:00",.stop),"an earlier until is OK")
    do $$$AssertEquals(stop,"2026-11-26T17:00","an earlier until is the stop")
    set stop="x"
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Weather).ReplayStop("2026-12-11","2026-12-11T23:00",.stop),"until at the end of Today is OK")
    do $$$AssertEquals(stop,"2026-12-11T23:00","until at the end of Today is the stop")

    set stop="x"
    set sc=##class(BasketRisk.Humidity.Weather).ReplayStop("2026-12-11","2026-12-12T00:00",.stop)
    do $$$AssertTrue($$$ISERR(sc),"an until after the end of Today is an error")
    do $$$AssertEquals(stop,"","no stop for a late until")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["ReplayUntil","the late error names the setting")
    do $$$AssertTrue(text["2026-12-12T00:00","the late error names the value")
    do $$$AssertTrue(text["2026-12-11T23:00","the late error names the end hour of Today")

    set stop="x"
    set sc=##class(BasketRisk.Humidity.Weather).ReplayStop("2026-12-11","2026-11-26T17:30",.stop)
    do $$$AssertTrue($$$ISERR(sc),"an until that is not a whole hour is an error")
    do $$$AssertEquals(stop,"","no stop for a bad until")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["ReplayUntil","the shape error names the setting")
    do $$$AssertTrue(text["2026-11-26T17:30","the shape error names the value")

    set stop="x"
    set sc=##class(BasketRisk.Humidity.Weather).ReplayStop("2026-13-01","",.stop)
    do $$$AssertTrue($$$ISERR(sc),"an invalid today is an error")
    do $$$AssertEquals(stop,"","no stop for an invalid today")
}

/// The second clock on the recorded file (D-25): until stops the replay while Today stays 2026-12-11,
/// an empty until keeps the end-of-Today cut, and a refused until sends nothing.
Method TestReplayUntil()
{
    set h=..Recording()
    quit:'$isobject(h)
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,161,"2026-12-11",.hour,"2026-11-26T17:00"),1,"cursor 161 is the until hour")
    do $$$AssertEquals(hour,"2026-11-26T17:00","cursor 161 is 2026-11-26T17:00")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,162,"2026-12-11",.hour,"2026-11-26T17:00"),0,"cursor 162 is after until")
    do $$$AssertEquals(hour,"","no hour after until")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,167,"2026-11-26",.hour,""),1,"an empty until keeps cursor 167 inside Today 2026-11-26")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,168,"2026-11-26",.hour,""),0,"an empty until keeps cursor 168 after Today")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,0,"2026-12-11",.hour,"2026-11-26T17:30"),0,"an invalid until sends nothing")
    do $$$AssertEquals(hour,"","no hour for an invalid until")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).ReplayIndex(h,0,"2026-12-11",.hour,"2026-12-12T00:00"),0,"an until after the end of Today sends nothing")
    do $$$AssertEquals(hour,"","no hour for a late until")
}

/// Only http and https are accepted: no data and no exception for anything else.
Method TestRejectsBadScheme()
{
    set sc=##class(BasketRisk.Humidity.Weather).Fetch("ftp://weather-mock:8080",40,-76,"BasketRisk.OpenMeteo",.h)
    do $$$AssertTrue($$$ISERR(sc),"ftp scheme returns an error status")
    do $$$AssertEquals($isobject(h),0,"no data for a bad scheme")
}

/// Nothing listens on port 9: an error status within the timeout, never an exception.
Method TestUnreachableIsError()
{
    set sc=##class(BasketRisk.Humidity.Weather).Fetch("http://127.0.0.1:9",40,-76,"BasketRisk.OpenMeteo",.h)
    do $$$AssertTrue($$$ISERR(sc),"unreachable host returns an error status")
    do $$$AssertEquals($isobject(h),0,"no data when unreachable")
}

/// Each bad payload is an error status and no data.
Method TestValidateRejects()
{
    set good={"hourly":{"time":["2026-11-20T00:00","2026-11-20T01:00"],"temperature_2m":[10,11],"dew_point_2m":[5,6]}}
    do $$$AssertStatusOK(##class(BasketRisk.Humidity.Weather).Validate(good,.h),"a good payload validates")
    do $$$AssertEquals($isobject(h),1,"a good payload returns the hourly object")

    set bad={"hourly":{"time":["2026-11-20T00:00","2026-11-20T01:00"],"temperature_2m":[10,11],"dew_point_2m":[5,null]}}
    do $$$AssertTrue($$$ISERR(##class(BasketRisk.Humidity.Weather).Validate(bad,.h)),"a null dew point is rejected")
    do $$$AssertEquals($isobject(h),0,"no data for a null dew point")

    set bad={"hourly":{"time":["2026-11-20T00:00","2026-11-20T01:00"],"temperature_2m":[10],"dew_point_2m":[5,6]}}
    do $$$AssertTrue($$$ISERR(##class(BasketRisk.Humidity.Weather).Validate(bad,.h)),"unequal array lengths are rejected")

    set bad={"hourly":{"time":["2026-11-20T00:00","2026-11-20T01:00"],"temperature_2m":[10,75],"dew_point_2m":[5,6]}}
    do $$$AssertTrue($$$ISERR(##class(BasketRisk.Humidity.Weather).Validate(bad,.h)),"a temperature of 75 is rejected")

    set bad={"hourly":{"time":["2026-11-20 00:00","2026-11-20T01:00"],"temperature_2m":[10,11],"dew_point_2m":[5,6]}}
    do $$$AssertTrue($$$ISERR(##class(BasketRisk.Humidity.Weather).Validate(bad,.h)),"an hour with a space instead of T is rejected")

    set bad={"hourly":{"time":[],"temperature_2m":[],"dew_point_2m":[]}}
    do $$$AssertTrue($$$ISERR(##class(BasketRisk.Humidity.Weather).Validate(bad,.h)),"empty arrays are rejected")

    set bad={"hourly":{"time":["2026-11-20T00:00"],"temperature_2m":["10"],"dew_point_2m":[5]}}
    do $$$AssertTrue($$$ISERR(##class(BasketRisk.Humidity.Weather).Validate(bad,.h)),"a temperature given as text is rejected")

    set bad={"daily":{}}
    do $$$AssertTrue($$$ISERR(##class(BasketRisk.Humidity.Weather).Validate(bad,.h)),"a payload without hourly is rejected")
}

Method TestIndexOfAndCurrentHour()
{
    set h=..Recording()
    quit:'$isobject(h)
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).IndexOf(h,"2026-11-21T03:00"),27,"IndexOf finds 2026-11-21T03:00 at 27")
    do $$$AssertEquals(##class(BasketRisk.Humidity.Weather).IndexOf(h,"2027-01-01T00:00"),-1,"IndexOf gives -1 for an absent hour")
    do $$$AssertTrue(##class(BasketRisk.Humidity.Weather).CurrentHourUtc()?4N1"-"2N1"-"2N1"T"2N1":00","CurrentHourUtc matches YYYY-MM-DDTHH:00")
}

/// The client TLS config verifies the peer and Ensure() can run twice.
Method TestSslConfigVerifiesPeer()
{
    do $$$AssertStatusOK(##class(BasketRisk.Setup.SSL).Ensure(),"Ensure creates the config")
    do $$$AssertStatusOK(##class(BasketRisk.Setup.SSL).Ensure(),"Ensure is idempotent")
    set found=..SslProps()
    do $$$AssertEquals($listget(found,1),1,"the config can be read")
    do $$$AssertEquals($listget(found,2),1,"peer verification is on")
    do $$$AssertEquals($listget(found,3),0,"it is a client config")
}

/// $lb(readable, VerifyPeer, Type) of the config, read in %SYS (the assertions stay in the test namespace).
ClassMethod SslProps() As %List
{
    new $namespace
    set $namespace="%SYS"
    set sc=##class(Security.SSLConfigs).Get("BasketRisk.OpenMeteo",.props)
    quit $listbuild($$$ISOK(sc),$get(props("VerifyPeer")),$get(props("Type")))
}

/// The recorded file as a %DynamicObject "hourly" (the same shape Fetch returns).
ClassMethod Recording() As %DynamicObject
{
    set file=##class(%Stream.FileCharacter).%New()
    set sc=file.LinkToFile("/tmp/basketrisk-data/weather-replay.json")
    quit:$$$ISERR(sc) ""
    quit {}.%FromJSON(file).hourly
}

}
