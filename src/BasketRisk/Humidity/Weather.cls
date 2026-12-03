/// The reading half of the humidity Service: where the weather comes from, what it says, and which
/// hour is "now" for the replay.
///
/// One code path serves both sources (02-CONTEXT D-15): BASKETRISK_WEATHER_URL unset or empty means
/// replay through the weather-mock container, any other value (for example
/// https://api.open-meteo.com) means the live Open-Meteo forecast. Nothing here throws: every failure
/// is an error status and no data (D-20). No credential of any kind is sent or stored (HUM-02), and
/// no time-zone parameter is sent, so every hour stays UTC (D-13).
Class BasketRisk.Humidity.Weather Extends %RegisteredObject
{

/// Process environment variable that selects the weather source.
Parameter ENVVAR = "BASKETRISK_WEATHER_URL";

/// Replay source: the compose service name of the weather mock (docker-compose.basketrisk.yml).
Parameter MOCKURL = "http://weather-mock:8080";

/// Forecast path appended to the base URL.
Parameter PATH = "/v1/forecast";

/// HTTP timeout in seconds.
Parameter TIMEOUT = 15;

/// Base URL of the weather source. Read on every call (RESEARCH Pitfall 3): empty means replay.
ClassMethod BaseUrl() As %String
{
    set value=$zstrip($system.Util.GetEnviron(..#ENVVAR),"<>W")
    quit $select(value="":..#MOCKURL,1:value)
}

/// "live" when the environment variable is non-empty, otherwise "replay".
ClassMethod Mode() As %String
{
    quit $select($zstrip($system.Util.GetEnviron(..#ENVVAR),"<>W")="":"replay",1:"live")
}

/// One line for the Service start log: the mode and the host, never a full URL with a query.
ClassMethod Describe() As %String
{
    do ##class(%Net.URLParser).Parse(..BaseUrl(),.c)
    quit "mode="_..Mode()_" host="_$get(c("host"))
}

/// Latitude and longitude of the single Active Warehouse row of SC_Data.Location (D-16 as adjusted by
/// RESEARCH Pitfall 2: the latitude and longitude columns are empty, the coordinates column holds
/// "<lat>, <lon>"). Bound SQL, exactly one row, numeric and range checked.
ClassMethod Coordinates(Output lat As %String, Output lon As %String) As %Status
{
    set (lat,lon)=""
    try {
        set stmt=##class(%SQL.Statement).%New()
        set sc=stmt.%Prepare("SELECT coordinates FROM SC_Data.Location WHERE type = ? AND status = ?")
        if $$$ISERR(sc) return sc
        set rs=stmt.%Execute("Warehouse","Active")
        if rs.%SQLCODE<0 return $$$ERROR($$$GeneralError,"Warehouse lookup failed, SQLCODE "_rs.%SQLCODE)
        set rows=0,text=""
        while rs.%Next() {
            set rows=rows+1
            set text=rs.%GetData(1)
        }
        if rows'=1 return $$$ERROR($$$GeneralError,"Expected exactly one Active Warehouse location, found "_rows)
        if $length(text,",")'=2 return $$$ERROR($$$GeneralError,"Warehouse coordinates are not '<lat>, <lon>'")
        set la=$zstrip($piece(text,",",1),"<>W")
        set lo=$zstrip($piece(text,",",2),"<>W")
        if ('$isvalidnum(la))||('$isvalidnum(lo)) return $$$ERROR($$$GeneralError,"Warehouse coordinates are not numeric")
        set la=+la,lo=+lo
        if (la<-90)||(la>90)||(lo<-180)||(lo>180) return $$$ERROR($$$GeneralError,"Warehouse coordinates are out of range")
        set lat=la,lon=lo
    } catch ex {
        return ex.AsStatus()
    }
    quit $$$OK
}

/// Fetches the hourly arrays (temperature_2m, dew_point_2m) for the coordinates and validates them.
/// Only http and https are accepted. For https, sslConfig names the client TLS configuration (see
/// BasketRisk.Setup.SSL); it is ignored for http. On success hourly holds the validated "hourly"
/// object; on any failure it is empty and the status is an error. Never throws.
ClassMethod Fetch(baseUrl As %String, lat As %String, lon As %String, sslConfig As %String, Output hourly As %DynamicObject) As %Status
{
    set hourly=""
    try {
        if ('$isvalidnum(lat))||('$isvalidnum(lon)) return $$$ERROR($$$GeneralError,"Latitude or longitude is not numeric")
        if (lat<-90)||(lat>90)||(lon<-180)||(lon>180) return $$$ERROR($$$GeneralError,"Latitude or longitude is out of range")
        do ##class(%Net.URLParser).Parse($get(baseUrl),.c)
        set scheme=$zconvert($get(c("scheme")),"L")
        if (scheme'="http")&&(scheme'="https") return $$$ERROR($$$GeneralError,"Weather URL scheme must be http or https")
        set host=$get(c("host"))
        if host="" return $$$ERROR($$$GeneralError,"Weather URL has no host")
        set port=$get(c("port"))
        if port="" set port=$select(scheme="https":443,1:80)
        set path=$get(c("path"))
        if $extract(path,$length(path))="/" set path=$extract(path,1,$length(path)-1)
        set path=path_..#PATH

        set req=##class(%Net.HttpRequest).%New()
        set req.Server=host
        set req.Port=port
        set req.Timeout=..#TIMEOUT
        if scheme="https" {
            set req.Https=1
            set req.SSLConfiguration=$get(sslConfig)
        }
        do req.SetParam("latitude",lat)
        do req.SetParam("longitude",lon)
        do req.SetParam("hourly","temperature_2m,dew_point_2m")
        do req.SetParam("past_days",1)
        do req.SetParam("forecast_days",1)
        set sc=req.Get(path)
        if $$$ISERR(sc) return sc
        if '$isobject(req.HttpResponse) return $$$ERROR($$$GeneralError,"No HTTP response")
        if req.HttpResponse.StatusCode'=200 return $$$ERROR($$$GeneralError,"Weather source answered HTTP "_req.HttpResponse.StatusCode)
        set body=req.HttpResponse.Data
        if $isobject(body) do body.Rewind()
        set payload={}.%FromJSON(body)
        return ..Validate(payload,.hourly)
    } catch ex {
        set hourly=""
        return ex.AsStatus()
    }
    quit $$$OK
}

/// Checks the payload shape and every value (ASVS V5). The -90..60 C bound is an input sanity
/// check against garbage, not a business threshold. On success hourly is payload.hourly; on any
/// failure it is empty and the status is an error. Never throws.
ClassMethod Validate(payload As %DynamicObject, Output hourly As %DynamicObject) As %Status
{
    set hourly=""
    try {
        if '$isobject(payload) return $$$ERROR($$$GeneralError,"Weather payload is not an object")
        if 'payload.%IsA("%Library.DynamicObject") return $$$ERROR($$$GeneralError,"Weather payload is not a JSON object")
        set h=payload.hourly
        if '$isobject(h) return $$$ERROR($$$GeneralError,"Weather payload has no hourly object")
        if 'h.%IsA("%Library.DynamicObject") return $$$ERROR($$$GeneralError,"Weather hourly is not a JSON object")
        set time=h.time,temp=h."temperature_2m",dew=h."dew_point_2m"
        for item=time,temp,dew {
            if '$isobject(item) return $$$ERROR($$$GeneralError,"Weather hourly arrays are missing")
            if 'item.%IsA("%Library.DynamicArray") return $$$ERROR($$$GeneralError,"Weather hourly values are not arrays")
        }
        set n=time.%Size()
        if n=0 return $$$ERROR($$$GeneralError,"Weather hourly arrays are empty")
        if (temp.%Size()'=n)||(dew.%Size()'=n) return $$$ERROR($$$GeneralError,"Weather hourly arrays differ in length")
        for i=0:1:n-1 {
            set stamp=time.%Get(i)
            if time.%GetTypeOf(i)'="string" return $$$ERROR($$$GeneralError,"Weather hour "_i_" is not text")
            if stamp'?4N1"-"2N1"-"2N1"T"2N1":00" return $$$ERROR($$$GeneralError,"Weather hour "_i_" has a bad format")
            if '..ValidToday($piece(stamp,"T",1)) return $$$ERROR($$$GeneralError,"Weather hour "_i_" is not a real date")
            if +$extract(stamp,12,13)>23 return $$$ERROR($$$GeneralError,"Weather hour "_i_" is not a real hour")
            if (temp.%GetTypeOf(i)'="number")||(dew.%GetTypeOf(i)'="number") return $$$ERROR($$$GeneralError,"Weather value "_i_" is not a number")
            set t=temp.%Get(i),d=dew.%Get(i)
            if (t<-90)||(t>60)||(d<-90)||(d>60) return $$$ERROR($$$GeneralError,"Weather value "_i_" is outside -90..60 C")
        }
        set hourly=h
    } catch ex {
        set hourly=""
        return ex.AsStatus()
    }
    quit $$$OK
}

/// 1 when today is YYYY-MM-DD and a real calendar date.
ClassMethod ValidToday(today As %String) As %Boolean
{
    if $get(today)'?4N1"-"2N1"-"2N quit 0
    quit ($zdateh(today,3,,,,,,,-1)'=-1)
}

/// 1 when text is an hour such as 2026-11-26T17:00: a real calendar date and an hour from 00 to 23.
ClassMethod ValidHour(text As %String) As %Boolean
{
    if $get(text)'?4N1"-"2N1"-"2N1"T"2N1":00" quit 0
    if '..ValidToday($piece(text,"T",1)) quit 0
    quit (+$extract(text,12,13)<=23)
}

/// The hour the replay stops after (D-25: Today keeps the business dates, until stops the weather
/// clock). With until empty the stop is 23:00 of today. Otherwise until must pass ValidHour and must
/// not be later than 23:00 of today: the weather clock never runs past the business day. On any error
/// stop is empty and the status names the ReplayUntil setting and the value.
ClassMethod ReplayStop(today As %String, until As %String, Output stop As %String) As %Status
{
    set stop=""
    set today=$get(today),until=$get(until)
    if '..ValidToday(today) quit $$$ERROR($$$GeneralError,"ReplayUntil '"_until_"' cannot be applied: Today '"_today_"' is not a valid date (yyyy-mm-dd)")
    set last=today_"T23:00"
    if until="" {
        set stop=last
        quit $$$OK
    }
    if '..ValidHour(until) quit $$$ERROR($$$GeneralError,"ReplayUntil '"_until_"' is not a valid hour (yyyy-mm-ddThh:00, UTC)")
    if until]last quit $$$ERROR($$$GeneralError,"ReplayUntil '"_until_"' is later than the end of Today, "_last)
    set stop=until
    quit $$$OK
}

/// The replay cut (HUM-05, RESEARCH Pitfall 8). Returns 1 and the hour text when the cursor points at
/// an hour that is not later than the stop of ReplayStop: 23:00 of today when until is empty, else
/// until (D-25 replaces the fixed stop of Phase 2 D-12). Returns 0 when the replay is complete (cursor
/// past the file end, or the next hour is after the stop) or when today or until is refused.
ClassMethod ReplayIndex(hourly As %DynamicObject, cursor As %Integer, today As %String, Output hour As %String, until As %String = "") As %Boolean
{
    set hour=""
    if '$isobject($get(hourly)) quit 0
    if $$$ISERR(..ReplayStop($get(today),$get(until),.stop)) quit 0
    set cursor=$get(cursor)
    if (cursor'?1.N) quit 0
    if cursor>=hourly.time.%Size() quit 0
    set candidate=hourly.time.%Get(cursor)
    if candidate]stop quit 0
    set hour=candidate
    quit 1
}

/// Array index of an hour text such as 2026-11-21T03:00, or -1 when it is absent.
ClassMethod IndexOf(hourly As %DynamicObject, hour As %String) As %Integer
{
    if '$isobject($get(hourly)) quit -1
    set time=hourly.time
    if '$isobject(time) quit -1
    for i=0:1:time.%Size()-1 {
        if time.%Get(i)=$get(hour) return i
    }
    quit -1
}

/// The current UTC hour as YYYY-MM-DDTHH:00. Live mode uses the real clock (D-19).
ClassMethod CurrentHourUtc() As %String
{
    set stamp=$ztimestamp
    quit $zdate($piece(stamp,",",1),3)_"T"_$extract($ztime($piece(stamp,",",2),1),1,2)_":00"
}

/// Reads the hour, the temperature (C) and the dew point (C) at an array index.
ClassMethod Sample(hourly As %DynamicObject, index As %Integer, Output hour As %String, Output tempOut As %Double, Output dewOut As %Double) As %Status
{
    set (hour,tempOut,dewOut)=""
    if '$isobject($get(hourly)) quit $$$ERROR($$$GeneralError,"No hourly data")
    set index=$get(index)
    if (index'?1.N)||(index>=hourly.time.%Size()) quit $$$ERROR($$$GeneralError,"Sample index "_index_" is outside the hourly arrays")
    set hour=hourly.time.%Get(index)
    set tempOut=hourly."temperature_2m".%Get(index)
    set dewOut=hourly."dew_point_2m".%Get(index)
    quit $$$OK
}

}
