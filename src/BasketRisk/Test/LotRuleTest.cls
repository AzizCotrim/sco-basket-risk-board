/// The pure lot rules: the expiry classes of D-01 at their boundaries and the soft list of
/// BasketRisk.Lot.Stock, and the summary sentence of BasketRisk.Lot.Packable (D-16, D-40). No SQL, no
/// host, no issue. The inputs are the tests' own; today 2026-12-11 and the window of 21 days are the
/// author's (D-01, D-05).
Class BasketRisk.Test.LotRuleTest Extends %UnitTest.TestCase
{

Parameter TODAY = "2026-12-11";

/// Expired before Today 00:00; expiring soon before Today plus the window at 00:00; a lot expiring on
/// day 21 or later is good (D-01). days is the difference of the date parts.
Method TestDayBoundaries()
{
    do ..Check("2026-12-10 23:59:59",21,"expired",-1)
    do ..Check("2026-12-11 00:00:00",21,"expiringSoon",0)
    do ..Check("2026-12-31 08:00:00",21,"expiringSoon",20)
    do ..Check("2027-01-01 00:00:00",21,"",21)
    do ..Check("2026-12-11 08:00:00",1,"expiringSoon",0)
    do ..Check("2026-12-12 00:00:00",1,"",1)
}

/// The soft list is Exposure.SOFTPRODUCTS and an id is compared as stored: callers resolve the stored
/// id first.
Method TestSoftList()
{
    do $$$AssertEquals(##class(BasketRisk.Lot.Stock).Soft("PART001"),1,"PART001 is soft")
    do $$$AssertEquals(##class(BasketRisk.Lot.Stock).Soft("PART002"),0,"PART002 is not soft")
    do $$$AssertEquals(##class(BasketRisk.Lot.Stock).Soft("part001"),0,"only the stored id counts")
}

/// The summary sentence of packable (D-16): the held part appears only when releasing the held lots
/// would add baskets; limiting components are joined by ", " and held zones by "/" in the order given.
Method TestSummary()
{
    do $$$AssertEquals(##class(BasketRisk.Lot.Packable).Summary("PROD002",0,["PART001"],35,["STORAGE","DOCK"],1),"PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared","with held lots")
    do $$$AssertEquals(##class(BasketRisk.Lot.Packable).Summary("PROD002",35,["PART001"],35,[],1),"PROD002: 35 packable today, limited by PART001","without held lots")
    do $$$AssertEquals(##class(BasketRisk.Lot.Packable).Summary("PROD008",0,["PART003","PART004"],95,["DOCK"],1),"PROD008: 0 packable today, limited by PART003, PART004; 95 if lots held in DOCK are cleared","two limiting components")
}

/// With an incomplete board the sentence ends, after one space, with the author's warning, with and
/// without the held part (D-40, D-41 (5)).
Method TestSummaryWarning()
{
    do $$$AssertEquals(##class(BasketRisk.Lot.Packable).Summary("PROD002",0,["PART001"],35,["STORAGE","DOCK"],0),"PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared (humidity board incomplete: check again before shipping)","with held lots")
    do $$$AssertEquals(##class(BasketRisk.Lot.Packable).Summary("PROD002",35,["PART001"],35,[],0),"PROD002: 35 packable today, limited by PART001 (humidity board incomplete: check again before shipping)","without held lots")
}

Method Check(expires As %String, window As %Integer, reason As %String, days As %Integer)
{
    set got=##class(BasketRisk.Lot.Stock).Reason(expires,..#TODAY,window,.gotDays)
    set what=expires_" with window "_window
    do $$$AssertEquals(got,reason,what_": reason")
    do $$$AssertEquals($get(gotDays),days,what_": days to expiry")
}

}
