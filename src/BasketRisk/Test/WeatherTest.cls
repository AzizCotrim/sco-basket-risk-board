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

}
