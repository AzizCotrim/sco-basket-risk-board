/// The pure text formatting of the Monday briefing (UI-SPEC "Formatting"): percentages with one decimal
/// from exact counts, rounded half up, dates and counts as the page prints them. No method reads a
/// table or the clock, so every rule is tested with plain values.
Class BasketRisk.Briefing.Format Extends %RegisteredObject
{

/// num of den as a percentage with one decimal, rounded half up on integers (D-48): 994 of 1667 is
/// "59.6", 1 of 16 is "6.3". A value above 0 that would print as 0.0 is "<0.1". A denominator that is
/// not above 0 has no percentage: "" (the callers never print it).
ClassMethod Pct(num As %Integer, den As %Integer) As %String
{
    set num=+$get(num),den=+$get(den)
    if den<=0 quit ""
    set tenths=(2000*num+den)\(2*den)
    if (num>0)&&(tenths=0) quit "<0.1"
    quit (tenths\10)_"."_(tenths#10)
}

/// The business today as the header prints it, with the weekday: "Fri, Dec 11, 2026". day is yyyy-mm-dd.
ClassMethod TodayText(day As %String) As %String
{
    set horolog=$zdateh(day,3)
    quit $zdate(horolog,11)_", "_$zdate(horolog,5)
}

/// A day as the page prints it, without the weekday: "Dec 11, 2026". day is yyyy-mm-dd.
ClassMethod Day(day As %String) As %String
{
    quit $zdate($zdateh(day,3),5)
}

/// A count or a number of units with the en-US thousands separator: 12840 is "12,840".
ClassMethod Count(n As %Integer) As %String
{
    quit $fnumber(n,",")
}

/// The elements of a %DynamicArray of text joined with the separator.
ClassMethod Join(list As %DynamicArray, separator As %String) As %String
{
    set text=""
    set it=list.%GetIterator()
    while it.%GetNext(.i,.value) {
        set text=text_$select(i=0:"",1:separator)_value
    }
    quit text
}

}
