/// Pins the sample data loader of the install (PKG-01): load once, skip when complete, refuse a partly
/// filled table, check every identifier that goes into SQL. It works on its own scratch table and its
/// own CSV files and never reads or writes an SC_Data table.
Class BasketRisk.Test.DatasetTest Extends %UnitTest.TestCase
{

Parameter TABLE = "BasketRisk_Test.DatasetScratch";

Method OnBeforeAllTests() As %Status
{
    set ..Dir="/tmp/basketrisk-datasettest-"_$job_"/"
    if '##class(%File).CreateDirectoryChain(..Dir) quit $$$ERROR($$$GeneralError,"could not create "_..Dir)
    do ##class(%SQL.Statement).%ExecDirect(,"DROP TABLE IF EXISTS BasketRisk_Test.DatasetScratch")
    set rs=##class(%SQL.Statement).%ExecDirect(,"CREATE TABLE BasketRisk_Test.DatasetScratch (uid VARCHAR(20), name VARCHAR(50), qty INTEGER)")
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"create scratch table SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set sc=..WriteCsv("good.csv",$listbuild("ID,Name,Qty","a,one,1","b,two,2"))
    if $$$ISOK(sc) set sc=..WriteCsv("shortfall.csv",$listbuild("ID,Name,Qty","a,one,1","b,two,notanumber","c,three,3"))
    if $$$ISOK(sc) set sc=..WriteCsv("badname.csv",$listbuild("ID,Na me,Qty","a,one,1","b,two,2"))
    if $$$ISOK(sc) set sc=..WriteCsv("nocolumn.csv",$listbuild("ID,Name,Colour","a,one,red","b,two,blue"))
    quit sc
}

Property Dir As %String;

Method OnAfterAllTests() As %Status
{
    do ##class(%SQL.Statement).%ExecDirect(,"DROP TABLE IF EXISTS BasketRisk_Test.DatasetScratch")
    do ##class(%File).RemoveDirectoryTree(..Dir)
    quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"DELETE FROM BasketRisk_Test.DatasetScratch")
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"empty scratch table SQLCODE "_rs.%SQLCODE)
    quit $$$OK
}

Method TestEmptyTableIsLoadedThenSkipped()
{
    set sc=##class(BasketRisk.Setup.Dataset).LoadTable(..#TABLE,"good.csv",2,.state,..Dir)
    do $$$AssertStatusOK(sc,"the first call succeeds")
    do $$$AssertEquals($get(state),"loaded","the first call loads")
    do $$$AssertEquals(..Rows(),"a|one|1;b|two|2;","the file rows are there and header ID filled column uid")
    kill state
    set sc=##class(BasketRisk.Setup.Dataset).LoadTable(..#TABLE,"good.csv",2,.state,..Dir)
    do $$$AssertStatusOK(sc,"the second call succeeds")
    do $$$AssertEquals($get(state),"skip","the second call skips")
    do $$$AssertEquals(..Rows(),"a|one|1;b|two|2;","nothing was appended")
}

Method TestPartlyFilledTableIsRefused()
{
    do ..Insert("x")
    do ..AssertRefused(..#TABLE,"good.csv",2,"holds 1 of 2 rows","fewer rows than expected")
    set sc=##class(BasketRisk.Setup.Dataset).LoadTable(..#TABLE,"good.csv",2,.state,..Dir)
    set text=$system.Status.GetErrorText(sc)
    do $$$AssertEquals(text[..#TABLE,1,"the error names the table")
    do $$$AssertEquals(text["docker compose -p <project> down -v",1,"the error names the reset command with its project")
    do $$$AssertEquals(..Rows(),"x|kept|7;","no row was added")
    do ..Insert("y"),..Insert("z")
    do ..AssertRefused(..#TABLE,"good.csv",2,"holds 3 of 2 rows","more rows than expected")
    do $$$AssertEquals(..Rows(),"x|kept|7;y|kept|7;z|kept|7;","no row was added or removed")
}

Method TestRejectedRowsAreAnError()
{
    set sc=##class(BasketRisk.Setup.Dataset).LoadTable(..#TABLE,"shortfall.csv",3,.state,..Dir)
    do $$$AssertStatusNotOK(sc,"a load that rejects a row is an error")
    do $$$AssertEquals($system.Status.GetErrorText(sc)["2 of 3 rows",1,"the error names the shortfall")
    do $$$AssertEquals($get(state),"","no state is reported")
}

Method TestHeaderIsCheckedBeforeAnySql()
{
    do ..AssertRefused(..#TABLE,"badname.csv",2,"Na me","a header that is not an identifier")
    do ..AssertRefused(..#TABLE,"nocolumn.csv",2,"Colour","a header that names no column")
    do $$$AssertEquals(..Rows(),"","nothing was loaded")
}

Method TestBadFileOrTableNameIsRefused()
{
    for file="../good.csv","sub/good.csv","good.txt","go od.csv","good'.csv" {
        do ..AssertRefused(..#TABLE,file,2,"not a file name","file "_file)
    }
    for table="DatasetScratch","BasketRisk_Test.DatasetScratch x","BasketRisk_Test.DatasetScratch;","a.b.c" {
        do ..AssertRefused(table,"good.csv",2,"not a table name","table "_table)
    }
    set sc=##class(BasketRisk.Setup.Dataset).LoadTable(..#TABLE,"good.csv",2,.state,"/tmp/x' y/")
    do $$$AssertStatusNotOK(sc,"a directory with a quote is refused")
    do $$$AssertEquals(..Rows(),"","nothing was loaded")
}

Method TestTablesListTheProvenOrder()
{
    set tables=##class(BasketRisk.Setup.Dataset).Tables()
    set names="",rows=0
    for i=1:1:$listlength(tables) {
        set entry=$list(tables,i)
        set names=names_$piece($list(entry,1),".",2)_" "
        set rows=rows+$list(entry,3)
    }
    do $$$AssertEquals(names,"Carrier Location Customer Product BOM DemandPlan InventoryThreshold ProductInventory SalesOrder SalesOrderLine SalesShipment SalesShipmentLine Supplier PurchaseOrder PurchaseOrderLine SupplyShipment SupplyShipmentLine ","17 tables in load order")
    do $$$AssertEquals(rows,30938,"rows of the pinned dataset")
}

/// The call is an error whose text holds fragment.
Method AssertRefused(table As %String, file As %String, expected As %Integer, fragment As %String, message As %String) [ Private ]
{
    set sc=##class(BasketRisk.Setup.Dataset).LoadTable(table,file,expected,.state,..Dir)
    do $$$AssertStatusNotOK(sc,message_" is an error")
    set text=$select($$$ISERR(sc):$system.Status.GetErrorText(sc),1:"")
    do $$$AssertEquals(text[fragment,1,message_" says '"_fragment_"'")
}

/// One row put there by the test, not by the loader.
Method Insert(uid As %String) [ Private ]
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"INSERT INTO BasketRisk_Test.DatasetScratch (uid, name, qty) VALUES (?, 'kept', 7)",uid)
    do $$$AssertEquals(rs.%SQLCODE,0,"row "_uid_" inserted")
}

/// Every row as uid|name|qty; in uid order.
Method Rows() As %String [ Private ]
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, name, qty FROM BasketRisk_Test.DatasetScratch ORDER BY uid")
    set text=""
    while rs.%Next() {
        set text=text_rs.%Get("uid")_"|"_rs.%Get("name")_"|"_rs.%Get("qty")_";"
    }
    if rs.%SQLCODE<0 quit "SQLCODE "_rs.%SQLCODE
    quit text
}

/// A CSV file with CRLF line ends, as scripts/remap_dataset.py writes them.
Method WriteCsv(name As %String, lines As %List) As %Status [ Private ]
{
    set stream=##class(%Stream.FileCharacter).%New()
    set sc=stream.LinkToFile(..Dir_name)
    if $$$ISERR(sc) quit sc
    for i=1:1:$listlength(lines) {
        do stream.Write($list(lines,i)_$char(13,10))
    }
    quit stream.%Save()
}

}
