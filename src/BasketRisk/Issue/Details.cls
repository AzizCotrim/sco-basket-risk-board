/// The Details of a humidity issue (SCO field issueData): readable English sentences of at most 512
/// characters, in the wording and order the author approved on 2026-12-08
/// (.planning/phases/06-packaging-and-demo/deferred-items.md). They replace the short JSON of Phase 3
/// D-22 (Phase 2 D-07). Pure text: no SQL and no SCO call.
///
/// "<Level> humidity in <zone>: <rh>% RH, since <hour> UTC (checked <hour>)."
/// "Peak <rh>% on <hour>; <n> critical episodes."          only once the zone reached critical
/// "Exposed: <n> lots, <n> units. Orders at risk: <n>."
/// "Baskets (orders): <id> (<n>), ... ."                   only when a basket is listed
/// "Stores (orders, first due): <id> (<n>, <day>), ... ."  only when a store is listed
/// "Not listed: <n>."                                      only when a row was left out
///
/// An hour reads "Nov 25 19:00" and a day "Dec 10", UTC, without the year.
///
/// The object that holds the details while they are built is {lead, peak, counts, baskets:[row],
/// stores:[row], more}: three header texts, one text per list row and the number of rows left out.
Class BasketRisk.Issue.Details Extends %RegisteredObject
{

Parameter MAXLENGTH = 512;

Parameter MONTHS = "Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec";

/// The details of a request (open, raise, lower) and the zone's chain
/// (BasketRisk.Humidity.Impact.Chain), every basket and store row included. RH is rounded to one
/// decimal here and in the close comment only (RESEARCH Pitfall 10).
ClassMethod Build(req As BasketRisk.Issue.Request, chain As %DynamicObject) As %DynamicObject
{
    set since=$select(req.Since="":req.Hour,1:req.Since)
    set parts=..Empty(..Lead(req.Level,req.ZoneId,req.Rh,since,req.Hour))
    set parts.peak=..Peak(req.PeakRh,req.PeakHour,req.CriticalEpisodes)
    set parts.counts=..Counts(chain.lots,chain.units,chain.orderCount)
    set iterator=chain.baskets.%GetIterator()
    while iterator.%GetNext(,.basket) {
        do parts.baskets.%Push(..BasketRow(basket.id,basket.orders),"string")
    }
    set iterator=chain.stores.%GetIterator()
    while iterator.%GetNext(,.store) {
        do parts.stores.%Push(..StoreRow(store.id,store.orders,store.earliest),"string")
    }
    quit parts
}

/// Details that hold only their first sentence.
ClassMethod Empty(lead As %String) As %DynamicObject
{
    set parts={}
    do parts.%Set("lead",lead,"string")
    do parts.%Set("peak","","string")
    do parts.%Set("counts","","string")
    do parts.%Set("baskets",[])
    do parts.%Set("stores",[])
    do parts.%Set("more",0,"number")
    quit parts
}

/// What is left to say about an issue whose issueData cannot be read: the zone.
ClassMethod Unknown(zone As %String) As %DynamicObject
{
    quit ..Empty("Humidity in "_zone_".")
}

/// The first sentence. level is alert or critical; since and hour are yyyy-mm-ddThh:00.
ClassMethod Lead(level As %String, zone As %String, rh As %Double, since As %String, hour As %String) As %String
{
    quit $case(level,"alert":"Alert","critical":"Critical",:level)_" humidity in "_zone_": "_$justify(rh,0,1)_"% RH, since "_..Moment(since)_" UTC (checked "_..Moment(hour)_")."
}

/// The peak sentence, or "" when there is no peak hour: the zone never reached critical (G-02-2, A1).
ClassMethod Peak(rh As %String, hour As %String, episodes As %String) As %String
{
    if hour="" quit ""
    quit "Peak "_$justify(rh,0,1)_"% on "_..Moment(hour)_"; "_..Counted(+episodes,"critical episode")_"."
}

/// The exposed lots and units and the orders at risk. Units have a thousands separator.
ClassMethod Counts(lots As %Integer, units As %Numeric, orders As %Integer) As %String
{
    quit "Exposed: "_..Counted(lots,"lot")_", "_$fnumber(units,",")_" unit"_$select(units=1:"",1:"s")_". Orders at risk: "_orders_"."
}

ClassMethod BasketRow(id As %String, orders As %Integer) As %String
{
    quit id_" ("_orders_")"
}

ClassMethod StoreRow(id As %String, orders As %Integer, earliest As %String) As %String
{
    quit id_" ("_orders_", "_..Day(earliest)_")"
}

/// "1 lot", "2 lots", "0 lots".
ClassMethod Counted(count As %Integer, word As %String) As %String
{
    quit count_" "_word_$select(count=1:"",1:"s")
}

/// "Dec 10" of a date or hour that starts with yyyy-mm-dd.
ClassMethod Day(date As %String) As %String
{
    quit $piece(..#MONTHS,",",+$extract(date,6,7))_" "_+$extract(date,9,10)
}

/// "Nov 25 19:00" of yyyy-mm-ddThh:00, with or without a trailing Z.
ClassMethod Moment(hour As %String) As %String
{
    quit ..Day(hour)_" "_$extract(hour,12,16)
}

/// The text of the details, whatever its length.
ClassMethod Render(parts As %DynamicObject) As %String
{
    set text=parts.lead
    if parts.peak'="" set text=text_" "_parts.peak
    if parts.counts'="" set text=text_" "_parts.counts
    if parts.baskets.%Size() set text=text_" Baskets (orders): "_..Joined(parts.baskets)_"."
    if parts.stores.%Size() set text=text_" Stores (orders, first due): "_..Joined(parts.stores)_"."
    if parts.more set text=text_" Not listed: "_parts.more_"."
    quit text
}

ClassMethod Joined(rows As %DynamicArray) As %String [ Private ]
{
    set text="",iterator=rows.%GetIterator()
    while iterator.%GetNext(.i,.row) {
        set text=text_$select(i=0:"",1:", ")_row
    }
    quit text
}

/// The text of the details, at most 512 characters. While it is longer, the last store row is
/// removed, and once there is no store the last basket row; more grows by 1 for each removed row.
/// The header sentences are never removed and nothing is cut. parts is changed. Returns "" when
/// nothing is left to remove and it still does not fit.
ClassMethod Fit(parts As %DynamicObject) As %String
{
    set text=..Render(parts)
    while $length(text)>..#MAXLENGTH {
        if parts.stores.%Size() {
            do parts.stores.%Remove(parts.stores.%Size()-1)
        } elseif parts.baskets.%Size() {
            do parts.baskets.%Remove(parts.baskets.%Size()-1)
        } else {
            return ""
        }
        do parts.%Set("more",parts.more+1,"number")
        set text=..Render(parts)
    }
    quit text
}

/// The details held by an issueData text: the sentences, or the short JSON of an issue written before
/// 2026-12-08. The text is parsed as data, never executed. 0 and parts "" when it is neither.
ClassMethod Read(text As %String, Output parts As %DynamicObject) As %Boolean
{
    set parts=""
    try {
        if $extract(text,1)="{" {
            set parts=..FromJson({}.%FromJSON(text))
        } else {
            set parts=..FromSentences(text)
        }
    } catch ex {
        set parts=""
    }
    quit $isobject(parts)
}

/// The sentences read back, or "" when the text is not the sentences.
ClassMethod FromSentences(text As %String) As %DynamicObject [ Private ]
{
    set pattern="^((?:Critical|Alert) humidity in [^:]+: [0-9.]+% RH, since [^()]+ UTC \(checked [^()]+\)\.|Humidity in [^ ]+\.)"
    set pattern=pattern_"(?: (Peak [0-9.]+% on [^;]+; [0-9]+ critical episodes?\.))?"
    set pattern=pattern_"(?: (Exposed: [0-9]+ lots?, [0-9,.]+ units?\. Orders at risk: [0-9]+\.))?"
    set pattern=pattern_"(?: Baskets \(orders\): (.+?\))\.)?"
    set pattern=pattern_"(?: Stores \(orders, first due\): (.+?\))\.)?"
    set pattern=pattern_"(?: Not listed: ([0-9]+)\.)?$"
    set matcher=##class(%Regex.Matcher).%New(pattern,text)
    if 'matcher.Locate() quit ""
    set parts=..Empty(matcher.Group(1))
    set parts.peak=matcher.Group(2)
    set parts.counts=matcher.Group(3)
    do ..Split(matcher.Group(4),parts.baskets)
    do ..Split(matcher.Group(5),parts.stores)
    do parts.%Set("more",+matcher.Group(6),"number")
    quit parts
}

/// The rows of a list sentence: every row ends with ")" and rows are separated by ", ".
ClassMethod Split(text As %String, rows As %DynamicArray) [ Private ]
{
    if text="" quit
    set count=$length(text,"), ")
    for i=1:1:count {
        do rows.%Push($piece(text,"), ",i)_$select(i<count:")",1:""),"string")
    }
}

/// The details of the old short JSON {zone, level, rh, since, hour, peakRh, peakHour,
/// criticalEpisodes, lots, units, orders, baskets:[[id, orders]], stores:[[id, orders, earliest]],
/// more}, or "" when a part of its first sentence or a count is missing.
ClassMethod FromJson(json As %DynamicObject) As %DynamicObject [ Private ]
{
    for key="zone","level","rh","since","hour","lots","units","orders" {
        if json.%Get(key)="" return ""
    }
    set parts=..Empty(..Lead(json.level,json.zone,json.rh,json.since,json.hour))
    set parts.peak=..Peak(json.%Get("peakRh"),json.%Get("peakHour"),json.%Get("criticalEpisodes"))
    set parts.counts=..Counts(json.lots,json.units,json.orders)
    if json.%GetTypeOf("baskets")="array" {
        set iterator=json.baskets.%GetIterator()
        while iterator.%GetNext(,.row) {
            do parts.baskets.%Push(..BasketRow(row.%Get(0),row.%Get(1)),"string")
        }
    }
    if json.%GetTypeOf("stores")="array" {
        set iterator=json.stores.%GetIterator()
        while iterator.%GetNext(,.row) {
            do parts.stores.%Push(..StoreRow(row.%Get(0),row.%Get(1),row.%Get(2)),"string")
        }
    }
    do parts.%Set("more",+json.%Get("more"),"number")
    quit parts
}

/// The level an issueData text names, "alert" or "critical": the first words of the sentences, or the
/// level key of the old JSON. "" when it names none.
ClassMethod Level(text As %String) As %String
{
    if $extract(text,1,18)="Alert humidity in " quit "alert"
    if $extract(text,1,21)="Critical humidity in " quit "critical"
    set level=""
    try {
        if $extract(text,1)="{" set level={}.%FromJSON(text).%Get("level")
    } catch ex {
        set level=""
    }
    quit level
}

}
