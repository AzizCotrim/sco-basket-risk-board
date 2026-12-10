/// The next-lot and packable services against the answer key data/lot-expected.json, which
/// scripts/lot_oracle.py wrote from raw rows before this code existed (D-25, D-27). Run
/// scripts/setup_zones.sh first. run_tests.sh copies data/ into the container.
///
/// The humidity issues of the demo board are never touched: state B (no open issue) reads a prefix
/// that has no issue, and state A is reproduced with test issues under BasketRisk-test-lots-, removed
/// before and after the class. Tests that change a live table do it inside a transaction that is rolled
/// back. OnBeforeAllTests refuses to run the class while the humidity Service is enabled in the running
/// SCO production and its board is not complete (review WR-05), with a failure that says why and how to
/// proceed. The guard only reads the production and the board. Run the class while no check script runs.
///
/// The humidity board of a call is the key's board of the state its prefix reproduces, never the board
/// of the running production; the board tests pass their own boards.
Class BasketRisk.Test.LotServiceTest Extends %UnitTest.TestCase
{

Parameter KEYFILE = "/tmp/basketrisk-data/lot-expected.json";

Parameter ZONEKEYFILE = "/tmp/basketrisk-data/zone-expected.json";

/// Prefix of the test issues that reproduce state A.
Parameter PREFIX = "BasketRisk-test-lots-";

/// A prefix without any issue: state B.
Parameter NONE = "BasketRisk-test-lots-none-";

Parameter SOURCE = "BasketRisk-test";

/// Today and the window of the key's cases.
Parameter TODAY = "2026-12-11";

Parameter WINDOW = 21;

/// An hour of the replay before its end, for the boards of the tests that are not complete.
Parameter EARLIERHOUR = "2026-11-20T05:00";

/// The author's warning at the end of the summary of an incomplete board (D-40), after one space.
Parameter WARNING = " (humidity board incomplete: check again before shipping)";

/// Config name of the board row of the second board read tests. No production item has it, and the row
/// is written only inside transactions that are rolled back.
Parameter BOARDHOST = "BasketRisk.TestSupport.LotBoard";

/// Transaction level before the running test, for the guard in OnAfterOneTest.
Property Level As %Integer;

Method OnBeforeAllTests() As %Status
{
    set sc=..ReplayState(.serviceOn,.complete)
    if $$$ISERR(sc) quit sc
    set sc=..ReplayGuard(serviceOn,complete)
    if $$$ISERR(sc) quit sc
    do ..Clean()
    quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    do ..Clean()
    quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    set ..Level=$tlevel
    quit $$$OK
}

/// Rolls back any transaction a failed test left open, so a changed live row never stays.
Method OnAfterOneTest(testname As %String) As %Status
{
    while $tlevel>..Level {
        trollback 1
    }
    quit $$$OK
}

/// The decision of the refuse-to-run guard (review WR-05, fallback): the class is refused when the
/// humidity Service is enabled and its board is not complete, because the replay is still advancing and
/// the humidity Process could read the live rows these tests change inside their transactions. Pure: no
/// reads, no writes. Fail closed: a blank or unknown input counts as "Service on" or "board not
/// complete", so only a Service known to be off (0) or a board known to be complete (1) lets the class run.
ClassMethod ReplayGuard(serviceOn As %Boolean, complete As %Boolean) As %Status
{
    if serviceOn'=0&&(complete'=1) {
        quit $$$ERROR($$$GeneralError,"LotServiceTest refused to run (review WR-05): the humidity Service "_##class(BasketRisk.Lot.Stock).#SERVICE_" is enabled in the running SCO production and its humidity board is not complete, so the replay is still advancing and the humidity Process could read the live SC_Data.BasketRiskLotZone, SC_Data.ProductInventory and SC_Data.BOM rows that these tests change inside their transactions. Wait until the humidity board is complete (Event Log line 'BasketRisk replay complete', BasketRisk_Humidity.BoardState Complete=1) or disable the Service, then run the class again. Nothing was changed: the guard only reads the production and the board.")
    }
    quit $$$OK
}

/// The state the guard decides on (review WR-05). Read only: IsRunning, the saved Enabled flag of the
/// Service item in the production configuration, and BoardState.Read of the board the Lot API reads.
/// serviceOn is 1 only when SCO's production is running and the item is enabled; a missing item is 0.
/// A failed read is an error, never OK (fail closed).
ClassMethod ReplayState(Output serviceOn As %Boolean, Output complete As %Boolean) As %Status
{
    set (serviceOn,complete)=""
    set name=##class(BasketRisk.Lot.Stock).#SERVICE
    set serviceOn=0
    if ##class(BasketRisk.Setup.Production).IsRunning() {
        set prodName=##class(BasketRisk.Setup.Production).#PRODUCTION
        set prod=##class(Ens.Config.Production).%OpenId(prodName,,.sc)
        if '$isobject(prod) {
            set (serviceOn,complete)=""
            quit $$$ERROR($$$GeneralError,"LotServiceTest cannot check the humidity Service (review WR-05): production "_prodName_" cannot be opened: "_$select($$$ISERR($get(sc,$$$OK)):$system.Status.GetErrorText(sc),1:"not found"))
        }
        set item=prod.FindItemByConfigName(name)
        if $isobject(item) set serviceOn=$select(+item.Enabled:1,1:0)
    }
    set sc=##class(BasketRisk.Humidity.BoardState).Read(name,.complete,.lastHour)
    if $$$ISERR(sc) {
        set (serviceOn,complete)=""
        quit $$$ERROR($$$GeneralError,"LotServiceTest cannot check the humidity board (review WR-05): "_$system.Status.GetErrorText(sc))
    }
    quit $$$OK
}

/// Key cases 1 to 4: state A, reproduced with test issues of the key's holds.
Method TestKeyCasesStateA()
{
    set sc=..StateA()
    do $$$AssertStatusOK(sc,"the test issues of state A are open")
    return:$$$ISERR(sc)
    for n=1:1:4 {
        do ..AssertCase(n,..#PREFIX)
    }
}

/// Key case 5: today far ahead and no issue, every lot expired: lot null with reason noGoodLot (D-18).
Method TestKeyCaseNoGoodLot()
{
    do ..AssertCase(5,..#NONE)
}

/// Unknown, over-long and SQL-character texts are notFound, blank texts are badRequest (D-19), and
/// case 7 answers the key's status and body.
Method TestErrors()
{
    set injection=..Case(6).arg
    do ..AssertKind(injection,"notFound")
    do ..AssertKind(" PART001","notFound")
    do ..AssertKind("PROD001","notFound")
    do ..AssertKind($translate($justify("",129)," ","A"),"notFound")
    do ..AssertKind($translate($justify("",5000)," ","A"),"notFound")
    do ..AssertKind("","badRequest")
    do ..AssertKind("   ","badRequest")

    set case=..Case(7)
    do ..Board(..StateOf(..#NONE),.complete,.hour)
    do ##class(BasketRisk.API.Lots).NextReply(case.arg,case.today,case.expiryWindowDays,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(+status,case.status,"case 7 status")
    do $$$AssertEquals(body.%ToJSON(),case.body.%ToJSON(),"case 7 body")
}

/// Ids match as SQL equality does and the stored id is used from there on, so a lower-case or padded
/// text of a held soft item is flagged like the stored id.
Method TestResolution()
{
    set sc=..StateA()
    do $$$AssertStatusOK(sc,"the test issues of state A are open")
    return:$$$ISERR(sc)
    set base=..Ask("PART001",..#PREFIX)
    return:'$isobject(base)
    do $$$AssertEquals(base.item,"PART001","the stored id")
    do $$$AssertEquals(..IssueType(base),"object","PART001 is flagged")
    for text="part001","PART001  " {
        set got=..Ask(text,..#PREFIX)
        continue:'$isobject(got)
        do $$$AssertEquals(got.%ToJSON(),base.%ToJSON(),"the answer of '"_text_"' is the answer of PART001")
    }
}

/// A soft lot in a zone with an open issue is returned and flagged, never skipped; a lot that is not
/// soft is never flagged; closing the issue releases the flag (D-06 to D-09).
Method TestReleaseOnClose()
{
    set sc=..StateA()
    do $$$AssertStatusOK(sc,"the test issues of state A are open")
    return:$$$ISERR(sc)
    set cookies=..Ask("PART004",..#PREFIX),canes=..Ask("PART001",..#PREFIX)
    return:('$isobject(cookies))||('$isobject(canes))
    do $$$AssertEquals(..IssueType(cookies),"object","PART004 is flagged while STORAGE is open")
    do $$$AssertEquals(..IssueType(canes),"object","PART001 is flagged while STORAGE is open")
    do ..AssertNotFlagged("PART002","PICKING")
    do ..AssertNotFlagged("PART016","STORAGE")

    set sc=##class(BasketRisk.Issue.Operation).CloseAndConfirm(..#PREFIX_"STORAGE","zone normalised")
    do $$$AssertStatusOK(sc,"the test issue of STORAGE is closed")
    return:$$$ISERR(sc)
    set after=..Ask("PART004",..#PREFIX)
    return:'$isobject(after)
    do $$$AssertEquals(..IssueType(after),"null","PART004 is released")
    do $$$AssertEquals(after.lot.uid,cookies.lot.uid,"the same lot, flagged or not")
    do ..AssertNotFlagged("PART001","STORAGE")
    do ..AssertNotFlagged("PART002","PICKING")
    do ..AssertNotFlagged("PART016","STORAGE")
}

/// Every status but closed holds, also an empty or a workflow one (D-35), and a missing level never
/// removes a hold. The test issue's row is changed inside a transaction that is rolled back.
Method TestOtherStatusStillHolds()
{
    set sc=..StateA()
    do $$$AssertStatusOK(sc,"the test issues of state A are open")
    return:$$$ISERR(sc)
    set uid=..#PREFIX_"STORAGE",level=$tlevel,failure=""
    set (empty,workflow,marked,zoneOnly,sentence,noWord,bySeverity,noLevel,closed)="not read"
    try {
        tstart
        do ..Change("UPDATE SC_Data.Issue SET status = NULL WHERE uid = ?",uid)
        set empty=..HoldOf("STORAGE")
        do ..Change("UPDATE SC_Data.Issue SET status = ? WHERE uid = ?","workflow",uid)
        set workflow=..HoldOf("STORAGE")
        do ..Change("UPDATE SC_Data.Issue SET issueData = ? WHERE uid = ?",$char(9656)_" STATUS: critical, 61.0% RH since Nov 26 17:00 UTC (checked Nov 26 17:00)",uid)
        set marked=..HoldOf("STORAGE")
        do ..Change("UPDATE SC_Data.Issue SET issueData = ? WHERE uid = ?",$char(9656)_" ZONE: STORAGE",uid)
        set zoneOnly=..HoldOf("STORAGE")
        do ..Change("UPDATE SC_Data.Issue SET issueData = ? WHERE uid = ?","Critical humidity in STORAGE: 61.0% RH, since Nov 26 17:00 UTC (checked Nov 26 17:00).",uid)
        set sentence=..HoldOf("STORAGE")
        do ..Change("UPDATE SC_Data.Issue SET issueData = ? WHERE uid = ?","Humidity in STORAGE.",uid)
        set noWord=..HoldOf("STORAGE")
        do ..Change("UPDATE SC_Data.Issue SET issueData = ? WHERE uid = ?","{}",uid)
        set bySeverity=..HoldOf("STORAGE")
        do ..Change("UPDATE SC_Data.Issue SET issueData = ?, severity = NULL WHERE uid = ?","not json",uid)
        set noLevel=..HoldOf("STORAGE")
        do ..Change("UPDATE SC_Data.Issue SET status = ? WHERE uid = ?","closed",uid)
        set closed=..HoldOf("STORAGE")
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals(empty,"held alert","an empty status holds")
    do $$$AssertEquals(workflow,"held alert","a workflow status holds")
    do $$$AssertEquals(marked,"held critical","the level the details name comes before the severity")
    do $$$AssertEquals(zoneOnly,"held alert","details without a level leave it to the severity")
    do $$$AssertEquals(sentence,"held critical","the level of an issue that still holds sentences")
    do $$$AssertEquals(noWord,"held alert","sentences without a level leave it to the severity")
    do $$$AssertEquals(bySeverity,"held alert","without a level in issueData the severity gives it")
    do $$$AssertEquals(noLevel,"held ","without any level the zone still holds")
    do $$$AssertEquals(closed,"free","a closed issue does not hold")
}

/// A soft lot with stock and no zone link makes next answer 503, also for an item that is not soft
/// (D-10). The link is deleted inside a transaction that is rolled back.
Method TestLinkIncomplete()
{
    set lot=..FirstSoftLot()
    do $$$AssertTrue(lot'="","a soft lot with stock exists")
    return:lot=""
    do ..Board(..StateOf(..#NONE),.complete,.hour)
    set level=$tlevel,deleted=0,failure="",kind="not read",result="not read",status="",text="",linked=$$$OK
    try {
        tstart
        set deleted=..Change("DELETE FROM SC_Data.BasketRiskLotZone WHERE lotId = ?",lot)
        set linked=##class(BasketRisk.Lot.Next).Next("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind)
        do ##class(BasketRisk.API.Lots).NextReply("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
        set text=body.%ToJSON()
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals(deleted,1,"one link was deleted")
    do $$$AssertStatusNotOK(linked,"next fails without the link")
    do $$$AssertEquals(kind,"linkIncomplete","the kind")
    do $$$AssertEquals(result,"","no answer is handed out")
    do $$$AssertEquals(status,"503 Service Unavailable","the HTTP status")
    do $$$AssertEquals(text,"{""error"":""linkIncomplete"",""message"":""a soft lot with stock has no zone link: run scripts/setup_zones.sh""}","the body")
    do ##class(BasketRisk.API.Lots).NextReply("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"200 OK","after the rollback it answers again")
}

/// A second zone link row of a lot, naming the same zone, makes next of its item and packable of a
/// basket that uses it fail with an internal error instead of counting its stock twice (review WR-02,
/// D-45, D-46 (5)). PART016 is not soft and PROD002 uses it. The row is inserted inside a transaction
/// that is rolled back.
Method TestDuplicateZoneLink()
{
    set lot=..FirstLotOf("PART016")
    do $$$AssertTrue(lot'="","a lot of PART016 with stock exists")
    return:lot=""
    do ..Board(..StateOf(..#NONE),.complete,.hour)
    set level=$tlevel,inserted=0,failure="",kind="not read",result="not read",status="",text="",asked=$$$OK
    set packKind="not read",packResult="not read",packStatus="",packText="",packed=$$$OK
    try {
        tstart
        set inserted=..Change("INSERT INTO SC_Data.BasketRiskLotZone (uid, lotId, zoneId, lotRank, placement) SELECT ?, lotId, zoneId, lotRank, placement FROM SC_Data.BasketRiskLotZone WHERE lotId = ?","BasketRisk-test-duplicate-link",lot)
        set asked=##class(BasketRisk.Lot.Next).Next("PART016",..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind)
        do ##class(BasketRisk.API.Lots).NextReply("PART016",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
        set text=body.%ToJSON()
        set packed=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.packResult,.packKind)
        do ##class(BasketRisk.API.Lots).PackableReply("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.packStatus,.packBody)
        set packText=packBody.%ToJSON()
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    set internal="{""error"":""internal"",""message"":""internal error""}"
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals(inserted,1,"one second link row was inserted")
    do $$$AssertStatusNotOK(asked,"next fails with a second link row")
    do $$$AssertTrue($system.Status.GetErrorText(asked)[("lot "_lot_" has more than one zone link"),"the next error names the lot")
    do $$$AssertEquals(kind,"","next: an internal failure")
    do $$$AssertEquals(result,"","next: no answer is handed out")
    do $$$AssertEquals(status,"500 Internal Server Error","next: the HTTP status")
    do $$$AssertEquals(text,internal,"next: the body")
    do $$$AssertStatusNotOK(packed,"packable fails with a second link row")
    do $$$AssertTrue($system.Status.GetErrorText(packed)[("lot "_lot_" has more than one zone link"),"the packable error names the lot")
    do $$$AssertEquals(packKind,"","packable: an internal failure")
    do $$$AssertEquals(packResult,"","packable: no count is handed out")
    do $$$AssertEquals(packStatus,"500 Internal Server Error","packable: the HTTP status")
    do $$$AssertEquals(packText,internal,"packable: the body")
    do $$$AssertEquals(..LinkRows(lot),1,"after the rollback the lot has one link row")
    do ##class(BasketRisk.API.Lots).NextReply("PART016",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"200 OK","after the rollback next answers again")
    do ##class(BasketRisk.API.Lots).PackableReply("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.packStatus,.packBody)
    do $$$AssertEquals(packStatus,"200 OK","after the rollback packable answers again")
}

/// A soft lot linked to two different zones is refused by next of its item and by packable of a basket
/// that uses it, so the same units never count as good in one zone and held in the other (review WR-02,
/// D-45, D-46 (5), the two-zone case). The second row is inserted inside a transaction that is rolled
/// back.
Method TestSecondZoneLink()
{
    set lot=..FirstLotOf("PART001")
    do $$$AssertTrue(lot'="","a lot of PART001 with stock exists")
    return:lot=""
    set own="",other=""
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 zoneId FROM SC_Data.BasketRiskLotZone WHERE lotId = ?",lot)
    if rs.%Next() set own=rs.%Get("zoneId")
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 uid FROM SC_Data.BasketRiskZone WHERE uid <> ? ORDER BY uid",own)
    if rs.%Next() set other=rs.%Get("uid")
    do $$$AssertTrue((own'="")&&(other'="")&&(other'=own),"the lot has a zone and another zone exists")
    return:(own="")||(other="")
    do ..Board(..StateOf(..#NONE),.complete,.hour)
    set level=$tlevel,inserted=0,failure="",kind="not read",result="not read",status="",text="",asked=$$$OK
    set packKind="not read",packResult="not read",packStatus="",packText="",packed=$$$OK
    try {
        tstart
        set inserted=..Change("INSERT INTO SC_Data.BasketRiskLotZone (uid, lotId, zoneId, lotRank, placement) SELECT ?, lotId, ?, lotRank, placement FROM SC_Data.BasketRiskLotZone WHERE lotId = ?","BasketRisk-test-second-zone",other,lot)
        set asked=##class(BasketRisk.Lot.Next).Next("PART001",..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind)
        do ##class(BasketRisk.API.Lots).NextReply("PART001",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
        set text=body.%ToJSON()
        set packed=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.packResult,.packKind)
        do ##class(BasketRisk.API.Lots).PackableReply("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.packStatus,.packBody)
        set packText=packBody.%ToJSON()
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    set internal="{""error"":""internal"",""message"":""internal error""}"
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals(inserted,1,"one link row to a second zone was inserted")
    do $$$AssertStatusNotOK(asked,"next fails with a link to a second zone")
    do $$$AssertTrue($system.Status.GetErrorText(asked)[("lot "_lot_" has more than one zone link"),"the next error names the lot")
    do $$$AssertEquals(kind,"","next: an internal failure")
    do $$$AssertEquals(result,"","next: no answer is handed out")
    do $$$AssertEquals(status,"500 Internal Server Error","next: the HTTP status")
    do $$$AssertEquals(text,internal,"next: the body")
    do $$$AssertStatusNotOK(packed,"packable fails with a link to a second zone")
    do $$$AssertTrue($system.Status.GetErrorText(packed)[("lot "_lot_" has more than one zone link"),"the packable error names the lot")
    do $$$AssertEquals(packKind,"","packable: an internal failure")
    do $$$AssertEquals(packResult,"","packable: no count is handed out")
    do $$$AssertEquals(packStatus,"500 Internal Server Error","packable: the HTTP status")
    do $$$AssertEquals(packText,internal,"packable: the body")
    do $$$AssertEquals(..LinkRows(lot),1,"after the rollback the lot has one link row")
    do ##class(BasketRisk.API.Lots).NextReply("PART001",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"200 OK","after the rollback next answers again")
    do ##class(BasketRisk.API.Lots).PackableReply("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.packStatus,.packBody)
    do $$$AssertEquals(packStatus,"200 OK","after the rollback packable answers again")
}

/// Skipped lots with the same expirationDate are ordered by uid (D-03), and an item without a lot with
/// stock answers noStock (D-18, D-37). The data has neither, so the lots of PART002 are changed inside
/// a transaction that is rolled back.
Method TestTieAndNoStock()
{
    set level=$tlevel,failure="",changed=0,emptied=0,tie="",noStock=""
    try {
        tstart
        set changed=..Change("UPDATE SC_Data.ProductInventory SET expirationDate = ? WHERE productId = ?","2026-12-01 00:00:00","PART002")
        set tie=..Ask("PART002",..#NONE)
        set emptied=..Change("UPDATE SC_Data.ProductInventory SET quantity = ? WHERE productId = ?",0,"PART002")
        set noStock=..Ask("PART002",..#NONE)
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertTrue(changed>1,"more than one lot shares the date: "_changed)
    do $$$AssertEquals(emptied,changed,"every lot was emptied")
    return:('$isobject(tie))||('$isobject(noStock))
    do $$$AssertEquals(tie.skipped.%Size(),changed,"every lot is skipped")
    set previous="",unordered=0
    set iterator=tie.skipped.%GetIterator()
    while iterator.%GetNext(.i,.lot) {
        if (previous'="")&&'(lot.uid]previous) set unordered=unordered+1
        set previous=lot.uid
    }
    do $$$AssertEquals(unordered,0,"lots of one date are ordered by uid")
    do $$$AssertEquals(tie.reason,"noGoodLot","with stock but no good lot")
    do $$$AssertEquals(noStock.%GetTypeOf("lot"),"null","no lot")
    do $$$AssertEquals(noStock.reason,"noStock","the reason without any stock")
    do $$$AssertEquals(noStock.skipped.%Size(),0,"empty lots are listed nowhere (D-02)")
    do ..AssertCase(3,..#NONE)
}

/// An invalid today, window or uid prefix is an error without a kind and answers the fixed 500 body,
/// never a lot.
Method TestBadContext()
{
    do ..AssertInternal("2026-02-30",..#WINDOW,..#NONE,"a date that does not exist")
    do ..AssertInternal(..#TODAY,0,..#NONE,"a window of 0 days")
    do ..AssertInternal(..#TODAY,..#WINDOW,"x","a prefix that is not ours")
}

/// The context of the running production: a real date, a window of 1 to 999 days, the prefix of the
/// real humidity issues and a valid humidity board (D-04, D-05, D-07, D-38). Read only.
Method TestContext()
{
    set sc=##class(BasketRisk.Lot.Stock).Context(.today,.windowDays,.uidPrefix,.boardComplete,.boardHour)
    do $$$AssertStatusOK(sc,"the production gives the context")
    return:$$$ISERR(sc)
    do $$$AssertTrue(##class(BasketRisk.Humidity.Weather).ValidToday(today),"today is a real date: "_today)
    do $$$AssertTrue(##class(BasketRisk.Lot.Stock).ValidWindow(windowDays),"the window is 1 to 999 days: "_windowDays)
    do $$$AssertEquals(uidPrefix,##class(BasketRisk.Issue.Operation).#UIDPREFIX,"the prefix of the real issues")
    do $$$AssertTrue(##class(BasketRisk.Lot.Stock).ValidBoard(boardComplete,boardHour),"the board is valid: complete="_boardComplete_" lastHour="_boardHour)
}

/// Key cases 8, 10, 11 and 12: packable in state A, reproduced with test issues of the key's holds.
Method TestPackableStateA()
{
    set sc=..StateA()
    do $$$AssertStatusOK(sc,"the test issues of state A are open")
    return:$$$ISERR(sc)
    for n=8,10,11,12 {
        do ..AssertPackableCase(n,..#PREFIX)
    }
}

/// Key case 9: without any issue PROD002 packs 35, limited by PART001.
Method TestPackableNoIssues()
{
    do ..AssertPackableCase(9,..#NONE)
    set got=..AskBasket("PROD002",..#NONE)
    return:'$isobject(got)
    do $$$AssertEquals(got.packable,35,"packable")
    do $$$AssertEquals(got.limitingComponents.%ToJSON(),"[""PART001""]","the limiting component")
}

/// usedLots adds up to packable times quantityPerBasket per component, in FEFO order, and is empty
/// everywhere when nothing can be packed (D-11, D-36).
Method TestPackableUsedLots()
{
    set open=..AskBasket("PROD002",..#NONE)
    return:'$isobject(open)
    do $$$AssertTrue(open.packable>0,"baskets can be packed without issues")
    set components=open.components.%GetIterator()
    while components.%GetNext(.i,.component) {
        set total=0,previous="",unordered=0,overdrawn=0
        set used=component.usedLots.%GetIterator()
        while used.%GetNext(.j,.lot) {
            set total=total+lot.quantityTaken
            if lot.quantityTaken'>0 set overdrawn=overdrawn+1
            set position=$listbuild(lot.expirationDate,lot.uid)
            if previous'="" {
                set before=$listget(previous,1),beforeUid=$listget(previous,2)
                if '((lot.expirationDate]before)||((lot.expirationDate=before)&&(lot.uid]beforeUid))) set unordered=unordered+1
            }
            set previous=position
        }
        do $$$AssertEquals(total,open.packable*component.quantityPerBasket,component.item_": the quantities taken")
        do $$$AssertEquals(unordered,0,component.item_": used lots are in FEFO order")
        do $$$AssertEquals(overdrawn,0,component.item_": every used lot gives something")
    }

    set sc=..StateA()
    do $$$AssertStatusOK(sc,"the test issues of state A are open")
    return:$$$ISERR(sc)
    set held=..AskBasket("PROD002",..#PREFIX)
    return:'$isobject(held)
    do $$$AssertEquals(held.packable,0,"nothing can be packed in state A")
    set components=held.components.%GetIterator()
    while components.%GetNext(.i,.component) {
        do $$$AssertEquals(component.usedLots.%Size(),0,component.item_": no lot is used for 0 baskets")
    }
}

/// Each basket counts all good stock on its own: PART016 shows the same good stock in two baskets
/// (D-14).
Method TestPackableIndependent()
{
    set first=..AskBasket("PROD002",..#NONE),second=..AskBasket("PROD003",..#NONE)
    return:('$isobject(first))||('$isobject(second))
    set one=..Component(first,"PART016"),two=..Component(second,"PART016")
    do $$$AssertTrue($isobject(one)&&$isobject(two),"both baskets use PART016")
    return:('$isobject(one))||('$isobject(two))
    do $$$AssertTrue(one.goodStock>0,"PART016 has good stock")
    do $$$AssertEquals(one.goodStock,two.goodStock,"the same good stock in PROD002 and PROD003")
}

/// Closing the issues releases the held lots: state A then answers as state B, case 9 (D-07, D-35).
Method TestPackableReleaseOnClose()
{
    set sc=..StateA()
    do $$$AssertStatusOK(sc,"the test issues of state A are open")
    return:$$$ISERR(sc)
    set before=..AskBasket("PROD002",..#PREFIX)
    return:'$isobject(before)
    do $$$AssertEquals(before.packable,0,"held while the issues are open")
    set holds=..Key().states.A.holds.%GetIterator()
    while holds.%GetNext(.zone,.level) {
        set sc=##class(BasketRisk.Issue.Operation).CloseAndConfirm(..#PREFIX_zone,"zone normalised")
        do $$$AssertStatusOK(sc,"the test issue of "_zone_" is closed")
        return:$$$ISERR(sc)
    }
    do ..AssertPackableCase(9,..#PREFIX)
}

/// A text without a bill of materials is notFound: unknown, a component id, a leading blank, blank,
/// over-long and SQL characters (D-19). Case and trailing blanks give the stored id.
Method TestPackableErrors()
{
    for text="PROD999","PART001"," PROD002","","   " {
        do ..AssertBasketKind(text,"notFound")
    }
    do ..AssertBasketKind($translate($justify("",129)," ","A"),"notFound")
    do ..AssertBasketKind($translate($justify("",5000)," ","A"),"notFound")
    do ..AssertBasketKind("PROD002' OR '1'='1","notFound")
    do ..AssertPackableCase(13,..#NONE,"notFound")
    set base=..AskBasket("PROD002",..#NONE)
    return:'$isobject(base)
    for text="prod002","PROD002  " {
        set got=..AskBasket(text,..#NONE)
        continue:'$isobject(got)
        do $$$AssertEquals(got.basket,"PROD002","the stored id for '"_text_"'")
        do $$$AssertEquals(got.%ToJSON(),base.%ToJSON(),"the answer of '"_text_"' is the answer of PROD002")
    }
}

/// A soft lot with stock and no zone link makes packable answer 503, never a count (D-10). The link is
/// deleted inside a transaction that is rolled back.
Method TestPackableLinkIncomplete()
{
    set lot=..FirstSoftLot()
    do $$$AssertTrue(lot'="","a soft lot with stock exists")
    return:lot=""
    do ..Board(..StateOf(..#NONE),.complete,.hour)
    set level=$tlevel,deleted=0,failure="",kind="not read",result="not read",status="",text="",linked=$$$OK
    try {
        tstart
        set deleted=..Change("DELETE FROM SC_Data.BasketRiskLotZone WHERE lotId = ?",lot)
        set linked=##class(BasketRisk.Lot.Packable).Packable("PROD005",..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind)
        do ##class(BasketRisk.API.Lots).PackableReply("PROD005",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
        set text=body.%ToJSON()
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals(deleted,1,"one link was deleted")
    do $$$AssertStatusNotOK(linked,"packable fails without the link")
    do $$$AssertEquals(kind,"linkIncomplete","the kind")
    do $$$AssertEquals(result,"","no count is handed out")
    do $$$AssertEquals(status,"503 Service Unavailable","the HTTP status")
    do $$$AssertEquals(text,"{""error"":""linkIncomplete"",""message"":""a soft lot with stock has no zone link: run scripts/setup_zones.sh""}","the body")
    do ##class(BasketRisk.API.Lots).PackableReply("PROD005",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"200 OK","after the rollback it answers again")
}

/// A component without any lot with stock has good stock 0, packs nothing and is the limiting one. The
/// data has none, so the lots of PART009 are emptied inside a transaction that is rolled back.
Method TestPackableNoStock()
{
    set level=$tlevel,failure="",emptied=0,got=""
    try {
        tstart
        set emptied=..Change("UPDATE SC_Data.ProductInventory SET quantity = ? WHERE productId = ?",0,"PART009")
        set got=..AskBasket("PROD002",..#NONE)
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertTrue(emptied>0,"the lots of PART009 were emptied: "_emptied)
    return:'$isobject(got)
    set component=..Component(got,"PART009")
    return:'$isobject(component)
    do $$$AssertEquals(component.goodStock,0,"no good stock")
    do $$$AssertEquals(component.maxBaskets,0,"no basket")
    do $$$AssertEquals(component.usedLots.%Size(),0,"nothing used")
    do $$$AssertEquals(component.excludedLots.%Size(),0,"empty lots are listed nowhere (D-02)")
    do $$$AssertEquals(got.packable,0,"packable")
    do $$$AssertEquals(got.limitingComponents.%ToJSON(),"[""PART009""]","it is the limiting component")
    do $$$AssertEquals(got.summary,"PROD002: 0 packable today, limited by PART009","the summary")
    do ..AssertPackableCase(9,..#NONE)
}

/// A bill of materials row that cannot be counted, a quantity of 0 or a component listed twice, is an
/// internal error and never a count. The rows are changed inside transactions that are rolled back.
Method TestPackableBadBom()
{
    do ..AssertBadBom("UPDATE SC_Data.BOM SET quantity = ? WHERE productId = ? AND itemId = ?",0,"a quantity of 0")
    do ..AssertBadBom("UPDATE SC_Data.BOM SET itemId = ? WHERE productId = ? AND itemId = ?","PART002","a component listed twice")
    do ..AssertPackableCase(9,..#NONE)
}

/// An incomplete board is shown in both answers and ends the packable summary with the warning; it
/// changes no lot and no count (D-38 to D-40).
Method TestIncompleteBoard()
{
    set expected="{""complete"":false,""lastHour"":"""_..#EARLIERHOUR_"""}"

    set base=..Ask("PART002",..#NONE)
    return:'$isobject(base)
    set sc=##class(BasketRisk.Lot.Next).Next("PART002",..#TODAY,..#WINDOW,..#NONE,0,..#EARLIERHOUR,.next,.kind)
    do $$$AssertStatusOK(sc,"next answers with an incomplete board")
    return:$$$ISERR(sc)
    do $$$AssertEquals(next.humidityBoard.%ToJSON(),expected,"next shows the board")
    do next.%Set("humidityBoard",base.humidityBoard)
    do $$$AssertEquals(next.%ToJSON(),base.%ToJSON(),"next is otherwise the answer of the state B board")

    set full=..AskBasket("PROD002",..#NONE)
    return:'$isobject(full)
    set sc=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#NONE,0,..#EARLIERHOUR,.got,.kind)
    do $$$AssertStatusOK(sc,"packable answers with an incomplete board")
    return:$$$ISERR(sc)
    do $$$AssertEquals(got.humidityBoard.%ToJSON(),expected,"packable shows the board")
    do $$$AssertEquals(got.packable,35,"packable")
    do $$$AssertEquals(got.summary,"PROD002: 35 packable today, limited by PART001"_..#WARNING,"the summary warns")
    do got.%Set("humidityBoard",full.humidityBoard)
    do got.%Set("summary",full.summary,"string")
    do $$$AssertEquals(got.%ToJSON(),full.%ToJSON(),"packable is otherwise the answer of the state B board")

    set sc=..StateA()
    do $$$AssertStatusOK(sc,"the test issues of state A are open")
    return:$$$ISERR(sc)
    set sc=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#PREFIX,0,..#EARLIERHOUR,.held,.kind)
    do $$$AssertStatusOK(sc,"packable answers in state A with an incomplete board")
    return:$$$ISERR(sc)
    do $$$AssertEquals(held.summary,..Case(8).body.summary_..#WARNING,"the held sentence of case 8 ends with the warning")
}

/// A board that was never evaluated is not complete and has a null lastHour, in both answers (D-39).
Method TestNeverEvaluatedBoard()
{
    set expected="{""complete"":false,""lastHour"":null}"
    set sc=##class(BasketRisk.Lot.Next).Next("PART002",..#TODAY,..#WINDOW,..#NONE,0,"",.next,.kind)
    do $$$AssertStatusOK(sc,"next answers without an evaluated hour")
    if $$$ISOK(sc) do $$$AssertEquals(next.humidityBoard.%ToJSON(),expected,"next shows the board")
    set sc=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#NONE,0,"",.got,.kind)
    do $$$AssertStatusOK(sc,"packable answers without an evaluated hour")
    if $$$ISOK(sc) do $$$AssertEquals(got.humidityBoard.%ToJSON(),expected,"packable shows the board")
}

/// A board value that is not valid is an internal error in both services and replies, never an answer
/// (D-41 (8)).
Method TestBadBoard()
{
    do ..AssertBadBoard(2,"2026-11-26T17:00","a complete flag of 2")
    do ..AssertBadBoard(1,"","a complete board without an hour")
    do ..AssertBadBoard(0,"2026-11-26T17:30","a time that is not a whole hour")
    do ..AssertBadBoard(0,"x","a text that is no hour")
}

/// With a board source the board is read again after the holds, and an answer is complete only when
/// both reads are complete with the same lastHour (review WR-03, D-43 (7)): agreement, a restart after
/// the first read, a newer sample after it and a missing row. Only humidityBoard may differ. The board
/// row of BOARDHOST is written inside a transaction that is rolled back.
Method TestBoardReadTwiceNext()
{
    do ..Board("A",.complete,.hour)
    do $$$AssertEquals(complete,1,"the state A board is complete")
    set sc=##class(BasketRisk.Lot.Next).Next("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.base,.kind)
    do $$$AssertStatusOK(sc,"next answers without a board source")
    return:$$$ISERR(sc)

    set level=$tlevel,failure="",saved="not saved",status="",replyBoard=""
    set (agreed,firstIncomplete,restarted,newer,missing)="not read"
    try {
        tstart
        set saved=##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#BOARDHOST,hour,1)
        set agreed=..NextFrom(complete,hour)
        set firstIncomplete=..NextFrom(0,hour)
        set saved=$$$ADDSC(saved,##class(BasketRisk.Humidity.BoardState).MarkIncomplete(..#BOARDHOST))
        set restarted=..NextFrom(complete,hour)
        do ##class(BasketRisk.API.Lots).NextReply("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body,..#BOARDHOST)
        set replyBoard=body.humidityBoard.%ToJSON()
        set saved=$$$ADDSC(saved,##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#BOARDHOST,"2026-11-26T18:00",1))
        set newer=..NextFrom(complete,hour)
        set saved=$$$ADDSC(saved,##class(BasketRisk.Humidity.BoardState).ConfigNameIdxDelete(..#BOARDHOST))
        set missing=..NextFrom(complete,hour)
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals($tlevel,level,"the transaction is rolled back")
    do $$$AssertStatusOK(saved,"the board row of the test was written")

    set same="{""complete"":true,""lastHour"":"""_hour_"""}"
    set held="{""complete"":false,""lastHour"":"""_hour_"""}"
    do ..AssertBoardOnly(agreed,base,same,"both reads agree")
    do ..AssertBoardOnly(firstIncomplete,base,held,"the first read was incomplete")
    do ..AssertBoardOnly(restarted,base,held,"a restart after the first read")
    do ..AssertBoardOnly(newer,base,"{""complete"":false,""lastHour"":""2026-11-26T18:00""}","a newer sample after the first read")
    do ..AssertBoardOnly(missing,base,"{""complete"":false,""lastHour"":null}","no saved board")
    do $$$AssertEquals(status,"200 OK","the reply after a restart")
    do $$$AssertEquals(replyBoard,held,"the reply shows the board of both reads")
}

/// Packable reads the board again too (review WR-03, D-43 (7)): with agreeing reads it answers as
/// without a source, and after a restart following the first read it shows the board incomplete and
/// the summary ends with the warning of D-40, with no lot, count or hold changed. The board row of
/// BOARDHOST is written inside a transaction that is rolled back.
Method TestBoardReadTwicePackable()
{
    do ..Board("A",.complete,.hour)
    do $$$AssertEquals(complete,1,"the state A board is complete")
    set sc=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.base,.kind)
    do $$$AssertStatusOK(sc,"packable answers without a board source")
    return:$$$ISERR(sc)

    set level=$tlevel,failure="",saved="not saved",status="",replySummary=""
    set (agreed,restarted)="not read"
    try {
        tstart
        set saved=##class(BasketRisk.Humidity.BoardState).MarkEvaluated(..#BOARDHOST,hour,1)
        set agreed=..PackableFrom(complete,hour)
        set saved=$$$ADDSC(saved,##class(BasketRisk.Humidity.BoardState).MarkIncomplete(..#BOARDHOST))
        set restarted=..PackableFrom(complete,hour)
        do ##class(BasketRisk.API.Lots).PackableReply("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body,..#BOARDHOST)
        set replySummary=body.summary
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals($tlevel,level,"the transaction is rolled back")
    do $$$AssertStatusOK(saved,"the board row of the test was written")

    set warned="PROD002: 35 packable today, limited by PART001"_..#WARNING
    do ..AssertBoardOnly(agreed,base,"{""complete"":true,""lastHour"":"""_hour_"""}","both reads agree")
    do $$$AssertEquals(status,"200 OK","the reply after a restart")
    do $$$AssertEquals(replySummary,warned,"the summary of the reply warns")
    if $extract(restarted)'="{" {
        do $$$AssertEquals(restarted,"an answer","a restart after the first read")
        return
    }
    set got={}.%FromJSON(restarted)
    do $$$AssertEquals(got.packable,35,"packable after a restart")
    do $$$AssertEquals(got.summary,warned,"the summary warns after a restart")
    do got.%Set("summary",base.summary,"string")
    do ..AssertBoardOnly(got.%ToJSON(),base,"{""complete"":false,""lastHour"":"""_hour_"""}","a restart after the first read")
}

/// A second board that is not valid is an internal error in both services and replies, never an answer
/// (review WR-03, D-41 (8), D-43 (7)). The row is saved through the object, because MarkEvaluated
/// refuses such an hour, inside a transaction that is rolled back.
Method TestBadSecondBoard()
{
    do ..Board("A",.complete,.hour)
    set level=$tlevel,failure="",saved="not saved"
    set (nextSc,packableSc)=$$$OK
    set (nextKind,nextResult,packableKind,packableResult,nextStatus,nextBody,packableStatus,packableBody)="not read"
    try {
        tstart
        set row=##class(BasketRisk.Humidity.BoardState).%New()
        set row.ConfigName=..#BOARDHOST,row.Complete=1,row.LastHour="x"
        set saved=row.%Save()
        set nextSc=##class(BasketRisk.Lot.Next).Next("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.nextResult,.nextKind,..#BOARDHOST)
        set packableSc=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.packableResult,.packableKind,..#BOARDHOST)
        do ##class(BasketRisk.API.Lots).NextReply("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.nextStatus,.body,..#BOARDHOST)
        set nextBody=body.%ToJSON()
        do ##class(BasketRisk.API.Lots).PackableReply("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.packableStatus,.body,..#BOARDHOST)
        set packableBody=body.%ToJSON()
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    do $$$AssertEquals(failure,"","no exception")
    do $$$AssertEquals($tlevel,level,"the transaction is rolled back")
    do $$$AssertStatusOK(saved,"the invalid board row of the test was written")

    set internal="{""error"":""internal"",""message"":""internal error""}"
    do $$$AssertStatusNotOK(nextSc,"next fails")
    do $$$AssertEquals(nextKind,"","next gives no kind")
    do $$$AssertEquals(nextResult,"","next gives no answer")
    do $$$AssertStatusNotOK(packableSc,"packable fails")
    do $$$AssertEquals(packableKind,"","packable gives no kind")
    do $$$AssertEquals(packableResult,"","packable gives no answer")
    do $$$AssertEquals(nextStatus,"500 Internal Server Error","next status")
    do $$$AssertEquals(nextBody,internal,"next body")
    do $$$AssertEquals(packableStatus,"500 Internal Server Error","packable status")
    do $$$AssertEquals(packableBody,internal,"packable body")
}

/// The refuse-to-run guard (review WR-05): refuses when the Service is on and the board is not complete,
/// and for unknown inputs; allows the other cases. Touches neither the production nor any table.
Method TestReplayGuard()
{
    set sc=..ReplayGuard(1,0)
    do $$$AssertStatusNotOK(sc,"Service on and board not complete refuses")
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertTrue(text["LotServiceTest refused to run","the refusal says the class refused to run")
    do $$$AssertTrue(text["WR-05","the refusal names the review finding")
    do $$$AssertTrue(text[(##class(BasketRisk.Lot.Stock).#SERVICE_" is enabled"),"the refusal names the Service")
    do $$$AssertTrue(text["board is not complete","the refusal names the board state")
    do $$$AssertTrue(text["Wait until the humidity board is complete","the refusal gives the first way forward")
    do $$$AssertTrue(text["disable the Service","the refusal gives the second way forward")
    do $$$AssertTrue(text["Nothing was changed","the refusal says nothing was changed")
    do $$$AssertStatusNotOK(..ReplayGuard(1,""),"an unknown completeness refuses")
    do $$$AssertStatusNotOK(..ReplayGuard("",0),"an unknown Service flag refuses")
    do $$$AssertStatusOK(..ReplayGuard(1,1),"Service on and board complete runs")
    do $$$AssertStatusOK(..ReplayGuard(0,0),"Service off and board not complete runs")
    do $$$AssertStatusOK(..ReplayGuard(0,1),"Service off and board complete runs")

    set sc=..ReplayState(.on,.complete)
    do $$$AssertStatusOK(sc,"the state is read")
    do $$$AssertTrue((on=0)||(on=1),"the Service flag is 0 or 1")
    do $$$AssertTrue((complete=0)||(complete=1),"the board completeness is 0 or 1")
}

/// The answer of packable for PROD002 in state B with the first board given and BOARDHOST as the board
/// source, as JSON, or the error text.
ClassMethod PackableFrom(complete As %Boolean, hour As %String) As %String
{
    set sc=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind,..#BOARDHOST)
    if $$$ISERR(sc) quit $system.Status.GetErrorText(sc)
    quit result.%ToJSON()
}

/// The answer of next for PART002 in state B with the first board given and BOARDHOST as the board
/// source, as JSON, or the error text.
ClassMethod NextFrom(complete As %Boolean, hour As %String) As %String
{
    set sc=##class(BasketRisk.Lot.Next).Next("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind,..#BOARDHOST)
    if $$$ISERR(sc) quit $system.Status.GetErrorText(sc)
    quit result.%ToJSON()
}

/// answer (a JSON text) shows the humidity board expected and is otherwise the answer base.
Method AssertBoardOnly(answer As %String, base As %DynamicObject, expected As %String, what As %String)
{
    if $extract(answer)'="{" {
        do $$$AssertEquals(answer,"an answer",what)
        return
    }
    set got={}.%FromJSON(answer)
    do $$$AssertEquals(got.humidityBoard.%ToJSON(),expected,what_": the board")
    do got.%Set("humidityBoard",base.humidityBoard)
    do $$$AssertEquals(got.%ToJSON(),base.%ToJSON(),what_": the rest of the answer")
}

ClassMethod Key() As %DynamicObject
{
    quit ##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)
}

/// The board of a state of the key, as the services take it: complete 1 or 0, hour "" for a null
/// lastHour. A case of state "any" reads the board of state A.
ClassMethod Board(state As %String, Output complete As %Boolean, Output hour As %String)
{
    set board=..Key().states.%Get($select(state="any":"A",1:state)).board
    set complete=+board.complete,hour=board.lastHour
}

/// The state of the key a prefix reproduces: A under the test issues, else B, which has no issue.
ClassMethod StateOf(prefix As %String) As %String
{
    quit $select(prefix=..#PREFIX:"A",1:"B")
}

/// Case n of the lot key, or "".
ClassMethod Case(n As %Integer) As %DynamicObject
{
    set cases=..Key().cases.%GetIterator()
    while cases.%GetNext(.i,.case) {
        if case.n=n return case
    }
    quit ""
}

/// The order window the Operation needs to open an issue, from the zone key (the author's number).
ClassMethod OrderWindow() As %Integer
{
    set runs=##class(%DynamicAbstractObject).%FromJSONFile(..#ZONEKEYFILE).runs.%GetIterator()
    while runs.%GetNext(.i,.run) {
        if run.today=..#TODAY return run."window_days"
    }
    quit ""
}

/// Opens, or reopens, one test issue per hold of the key's state A, at the key's level.
ClassMethod StateA() As %Status
{
    set holds=..Key().states.A.holds.%GetIterator()
    set count=0
    while holds.%GetNext(.zone,.level) {
        set req=..Req("open",zone,level)
        do ##class(BasketRisk.Issue.Operation).Apply(req,.resp,..#PREFIX,..#SOURCE,..OrderWindow())
        if 'resp.Ok return $$$ERROR($$$GeneralError,"open "_zone_": "_resp.Message)
        set count=count+1
    }
    if count=0 quit $$$ERROR($$$GeneralError,"the key has no hold in state A")
    quit $$$OK
}

/// Removes every test issue.
ClassMethod Clean()
{
    do ##class(BasketRisk.Issue.Operation).Apply(..Req("reset","",""),.resp,..#PREFIX,..#SOURCE,..OrderWindow())
}

/// A request for a test issue. The RH is the test's own input.
ClassMethod Req(action As %String, zone As %String, level As %String) As BasketRisk.Issue.Request
{
    set req=##class(BasketRisk.Issue.Request).%New()
    set req.Action=action
    set req.ZoneId=zone
    set req.Level=level
    if action="open" {
        set req.Rh=$select(level="critical":65,1:55)
        set (req.Hour,req.Since)=..#TODAY_"T10:00"
        set req.AsOf=..#TODAY
    }
    quit req
}

/// The answer of next for one text at the key's today and window; "" and a failed assertion on error.
Method Ask(item As %String, prefix As %String) As %DynamicObject
{
    do ..Board(..StateOf(prefix),.complete,.hour)
    set sc=##class(BasketRisk.Lot.Next).Next(item,..#TODAY,..#WINDOW,prefix,complete,hour,.result,.kind)
    do $$$AssertStatusOK(sc,"next answers for '"_item_"'")
    quit result
}

/// The service body of case n equals the key body.
Method AssertCase(n As %Integer, prefix As %String)
{
    set case=..Case(n)
    do $$$AssertTrue($isobject(case),"the key has case "_n)
    return:'$isobject(case)
    do ..Board(case.state,.complete,.hour)
    set sc=##class(BasketRisk.Lot.Next).Next(case.arg,case.today,case.expiryWindowDays,prefix,complete,hour,.result,.kind)
    do $$$AssertStatusOK(sc,"case "_n_" answers")
    return:$$$ISERR(sc)
    do $$$AssertEquals(result.%ToJSON(),case.body.%ToJSON(),"case "_n_" equals the key")
}

Method AssertKind(text As %String, expected As %String)
{
    set what="a text of "_$length(text)_" characters starting '"_$extract(text,1,30)_"'"
    do ..Board(..StateOf(..#NONE),.complete,.hour)
    set sc=##class(BasketRisk.Lot.Next).Next(text,..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind)
    do $$$AssertStatusNotOK(sc,what_" is refused")
    do $$$AssertEquals(kind,expected,what_": kind")
    do $$$AssertEquals(result,"",what_": no answer")
}

Method AssertInternal(today As %String, windowDays As %Integer, prefix As %String, what As %String)
{
    do ..Board(..StateOf(prefix),.complete,.hour)
    set sc=##class(BasketRisk.Lot.Next).Next("PART002",today,windowDays,prefix,complete,hour,.result,.kind)
    do $$$AssertStatusNotOK(sc,what_" is an error")
    do $$$AssertEquals(kind,"",what_": no kind")
    do $$$AssertEquals(result,"",what_": no answer")
    do ##class(BasketRisk.API.Lots).NextReply("PART002",today,windowDays,prefix,complete,hour,.status,.body)
    do $$$AssertEquals(status,"500 Internal Server Error",what_": status")
    do $$$AssertEquals(body.%ToJSON(),"{""error"":""internal"",""message"":""internal error""}",what_": body")
}

/// The answer of packable for one text at the key's today and window; "" and a failed assertion on
/// error.
Method AskBasket(basket As %String, prefix As %String) As %DynamicObject
{
    do ..Board(..StateOf(prefix),.complete,.hour)
    set sc=##class(BasketRisk.Lot.Packable).Packable(basket,..#TODAY,..#WINDOW,prefix,complete,hour,.result,.kind)
    do $$$AssertStatusOK(sc,"packable answers for '"_basket_"'")
    quit result
}

/// The service answer of packable case n equals the key body. With errorKind the case is an error: the
/// service gives that kind and the REST reply the key's status and body.
Method AssertPackableCase(n As %Integer, prefix As %String, errorKind As %String = "")
{
    set case=..Case(n)
    do $$$AssertTrue($isobject(case),"the key has case "_n)
    return:'$isobject(case)
    do $$$AssertEquals(case.endpoint,"packable","case "_n_" asks packable")
    do ..Board(case.state,.complete,.hour)
    set sc=##class(BasketRisk.Lot.Packable).Packable(case.arg,case.today,case.expiryWindowDays,prefix,complete,hour,.result,.kind)
    if errorKind="" {
        do $$$AssertStatusOK(sc,"case "_n_" answers")
        return:$$$ISERR(sc)
        do $$$AssertEquals(result.%ToJSON(),case.body.%ToJSON(),"case "_n_" equals the key")
        return
    }
    do $$$AssertEquals(kind,errorKind,"case "_n_" kind")
    do ##class(BasketRisk.API.Lots).PackableReply(case.arg,case.today,case.expiryWindowDays,prefix,complete,hour,.status,.body)
    do $$$AssertEquals(+status,case.status,"case "_n_" status")
    do $$$AssertEquals(body.%ToJSON(),case.body.%ToJSON(),"case "_n_" body")
}

Method AssertBasketKind(text As %String, expected As %String)
{
    set what="a basket text of "_$length(text)_" characters starting '"_$extract(text,1,30)_"'"
    do ..Board(..StateOf(..#NONE),.complete,.hour)
    set sc=##class(BasketRisk.Lot.Packable).Packable(text,..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind)
    do $$$AssertStatusNotOK(sc,what_" is refused")
    do $$$AssertEquals(kind,expected,what_": kind")
    do $$$AssertEquals(result,"",what_": no answer")
}

/// Changes the PART001 row of PROD002 with sql (value, basket, item) inside a transaction that is
/// rolled back: packable must fail without a kind and without a count.
Method AssertBadBom(sql As %String, value As %String, what As %String)
{
    do ..Board(..StateOf(..#NONE),.complete,.hour)
    set level=$tlevel,failure="",changed=0,kind="not read",result="not read",status="",text="",counted=$$$OK
    try {
        tstart
        set changed=..Change(sql,value,"PROD002","PART001")
        set counted=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind)
        do ##class(BasketRisk.API.Lots).PackableReply("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
        set text=body.%ToJSON()
    } catch ex {
        set failure=ex.DisplayString()
    }
    while $tlevel>level {
        trollback 1
    }
    do $$$AssertEquals(failure,"",what_": no exception")
    do $$$AssertEquals(changed,1,what_": one row was changed")
    do $$$AssertStatusNotOK(counted,what_" is an error")
    do $$$AssertEquals(kind,"",what_": no kind")
    do $$$AssertEquals(result,"",what_": no count")
    do $$$AssertEquals(status,"500 Internal Server Error",what_": status")
    do $$$AssertEquals(text,"{""error"":""internal"",""message"":""internal error""}",what_": body")
}

/// With this board both services fail without a kind and without an answer, and both replies are the
/// fixed 500 body.
Method AssertBadBoard(complete As %String, hour As %String, what As %String)
{
    set internal="{""error"":""internal"",""message"":""internal error""}"

    set sc=##class(BasketRisk.Lot.Next).Next("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind)
    do $$$AssertStatusNotOK(sc,what_" is an error of next")
    do $$$AssertEquals(kind,"",what_": next gives no kind")
    do $$$AssertEquals(result,"",what_": next gives no answer")
    do ##class(BasketRisk.API.Lots).NextReply("PART002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"500 Internal Server Error",what_": next status")
    do $$$AssertEquals(body.%ToJSON(),internal,what_": next body")

    set sc=##class(BasketRisk.Lot.Packable).Packable("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.result,.kind)
    do $$$AssertStatusNotOK(sc,what_" is an error of packable")
    do $$$AssertEquals(kind,"",what_": packable gives no kind")
    do $$$AssertEquals(result,"",what_": packable gives no answer")
    do ##class(BasketRisk.API.Lots).PackableReply("PROD002",..#TODAY,..#WINDOW,..#NONE,complete,hour,.status,.body)
    do $$$AssertEquals(status,"500 Internal Server Error",what_": packable status")
    do $$$AssertEquals(body.%ToJSON(),internal,what_": packable body")
}

/// The component of an answer for one item, or "".
ClassMethod Component(answer As %DynamicObject, item As %String) As %DynamicObject
{
    set components=answer.components.%GetIterator()
    while components.%GetNext(.i,.component) {
        if component.item=item return component
    }
    quit ""
}

/// The item has a lot in zone and it carries no zoneIssue.
Method AssertNotFlagged(item As %String, zone As %String)
{
    set got=..Ask(item,..#PREFIX)
    return:'$isobject(got)
    do $$$AssertEquals(got.lot.zone,zone,item_" is in "_zone)
    do $$$AssertEquals(..IssueType(got),"null",item_" is not flagged")
}

/// The JSON type of lot.zoneIssue in an answer, or "no lot".
ClassMethod IssueType(answer As %DynamicObject) As %String
{
    if answer.%GetTypeOf("lot")'="object" quit "no lot"
    quit answer.lot.%GetTypeOf("zoneIssue")
}

/// "held <level>", "free" or the error text, for one zone under the test prefix.
ClassMethod HoldOf(zone As %String) As %String
{
    set sc=##class(BasketRisk.Lot.Stock).Holds(..#PREFIX,.holds)
    if $$$ISERR(sc) quit $system.Status.GetErrorText(sc)
    quit $select($data(holds(zone))#2:"held "_holds(zone),1:"free")
}

/// Runs one bound statement that changes a live table and returns the number of rows changed. Call it
/// only inside a transaction that is rolled back.
ClassMethod Change(sql As %String, args...) As %Integer
{
    if $tlevel=0 quit 0
    set rs=##class(%SQL.Statement).%ExecDirect(,sql,args...)
    if rs.%SQLCODE<0 throw ##class(%Exception.SQL).CreateFromSQLCODE(rs.%SQLCODE,rs.%Message)
    quit rs.%ROWCOUNT
}

/// uid of the first soft lot with stock by uid, "" when there is none or the read fails.
ClassMethod FirstSoftLot() As %String
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 uid FROM SC_Data.ProductInventory WHERE productId %INLIST ? AND quantity > ? ORDER BY uid",$listfromstring(##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS),0)
    if (rs.%SQLCODE<0)||'rs.%Next() quit ""
    quit rs.%GetData(1)
}

/// uid of the first lot with stock of item by uid, "" when there is none or the read fails.
ClassMethod FirstLotOf(item As %String) As %String
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 uid FROM SC_Data.ProductInventory WHERE productId = ? AND quantity > ? ORDER BY uid",item,0)
    if (rs.%SQLCODE<0)||'rs.%Next() quit ""
    quit rs.%GetData(1)
}

/// The number of zone link rows of a lot, "" when the read fails.
ClassMethod LinkRows(lot As %String) As %String
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) FROM SC_Data.BasketRiskLotZone WHERE lotId = ?",lot)
    if (rs.%SQLCODE<0)||'rs.%Next() quit ""
    quit rs.%GetData(1)
}

}
