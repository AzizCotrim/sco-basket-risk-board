/// Loads the contest sample data into the SC_Data tables with LOAD DATA and checks every count
/// (PKG-01). scripts/bootstrap.sh copies the remapped CSV files of build/sco-data into DATADIR and
/// calls Load. An empty table is loaded, a table that already holds its expected count is skipped and a
/// partly filled table stops the load: this class never removes or changes a row, so nothing is
/// appended twice. One Load runs at a time. Names that go into a statement (table, column, file, directory) are checked first,
/// columns against INFORMATION_SCHEMA with bound parameters.
/// It uses no other BasketRisk class, because it runs on a new instance before they are compiled.
Class BasketRisk.Setup.Dataset Extends %RegisteredObject
{

Parameter DATADIR = "/tmp/basketrisk-dataset/";

/// The sample data in load order, as a list of $listbuild(SQL table, file, expected rows). The counts
/// are the data rows of the dataset pinned in scripts/fetch_dataset.sh.
ClassMethod Tables() As %List
{
    quit $listbuild(
        $listbuild("SC_Data.Carrier","carriers.csv",3),
        $listbuild("SC_Data.Location","locations.csv",17),
        $listbuild("SC_Data.Customer","customers.csv",10),
        $listbuild("SC_Data.Product","products.csv",24),
        $listbuild("SC_Data.BOM","BOM.csv",39),
        $listbuild("SC_Data.DemandPlan","demandPlan.csv",38),
        $listbuild("SC_Data.InventoryThreshold","inventoryThresholds.csv",24),
        $listbuild("SC_Data.ProductInventory","productInventory.csv",120),
        $listbuild("SC_Data.SalesOrder","salesOrders.csv",3620),
        $listbuild("SC_Data.SalesOrderLine","salesOrderLines.csv",7161),
        $listbuild("SC_Data.SalesShipment","salesShipments.csv",4204),
        $listbuild("SC_Data.SalesShipmentLine","salesShipmentLines.csv",6625),
        $listbuild("SC_Data.Supplier","suppliers.csv",6),
        $listbuild("SC_Data.PurchaseOrder","purchaseOrders.csv",1510),
        $listbuild("SC_Data.PurchaseOrderLine","purchaseOrderLines.csv",2974),
        $listbuild("SC_Data.SupplyShipment","supplyShipments.csv",1777),
        $listbuild("SC_Data.SupplyShipmentLine","supplyShipmentLines.csv",2786))
}

/// Loads every table of Tables() from the files in dir and stops at the first error. Prints one line:
/// "@@DATASET-OK tables=<n> loaded=<n> skipped=<n> rows=<n>" or "@@DATASET-ERROR <table> <text>".
/// The load of an interrupted bootstrap run goes on in its own process after the client is gone, so a
/// lock makes the next call wait for it instead of loading beside it.
ClassMethod Load(dir As %String = {..#DATADIR}) As %Status
{
    lock +^BasketRisk.DatasetLoad:600
    if '$test {
        write !,"@@DATASET-ERROR lock another load is still running after 600 s",!
        quit ..Fail("another load is still running")
    }
    set tables=..Tables(),loaded=0,skipped=0,rows=0,sc=$$$OK
    for i=1:1:$listlength(tables) {
        set entry=$list(tables,i),table=$list(entry,1)
        set sc=..LoadTable(table,$list(entry,2),$list(entry,3),.state,dir)
        quit:$$$ISERR(sc)
        if state="skip" {
            set skipped=skipped+1
        } else {
            set loaded=loaded+1
        }
        set rows=rows+$list(entry,3)
    }
    lock -^BasketRisk.DatasetLoad
    if $$$ISERR(sc) {
        write !,"@@DATASET-ERROR ",table," ",$translate($system.Status.GetErrorText(sc),$char(13,10),"  "),!
        quit sc
    }
    write !,"@@DATASET-OK tables=",$listlength(tables)," loaded=",loaded," skipped=",skipped," rows=",rows,!
    quit sc
}

/// Brings one table to its expected count. state is "loaded" or "skip", and "" with an error.
/// file is a name inside dir.
ClassMethod LoadTable(table As %String, file As %String, expected As %Integer, Output state As %String, dir As %String = {..#DATADIR}) As %Status
{
    set state=""
    if '$match(table,"[A-Za-z][A-Za-z0-9_]*\.[A-Za-z][A-Za-z0-9_]*") quit ..Fail("not a table name: "_table)
    if '$match(file,"[A-Za-z]+\.csv") quit ..Fail("not a file name: "_file)
    if '$match(dir,"/[A-Za-z0-9_./-]*/") quit ..Fail("not a directory name: "_dir)
    if '(expected?1.N)||(expected<1) quit ..Fail("not a row count: "_expected)
    set sc=..Rows(table,.n)
    if $$$ISERR(sc) quit sc
    if n=expected {
        set state="skip"
        quit $$$OK
    }
    if n'=0 quit ..Fail(table_" holds "_n_" of "_expected_" rows; reset the instance by removing its own Compose project with the volumes (docker compose -p <project> down -v; docker compose ls -a lists the projects), then install it again")
    set path=dir_file
    set sc=..Columns(table,path,.columns,.headers)
    if $$$ISERR(sc) quit sc
    set sql="LOAD DATA FROM FILE '"_path_"' INTO "_table_" ("_columns_") VALUES ("_headers_") USING {""from"":{""file"":{""header"":""1""}}}"
    set rs=##class(%SQL.Statement).%ExecDirect(,sql)
    if rs.%SQLCODE<0 quit ..Fail("LOAD DATA into "_table_" SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    // LOAD DATA can finish with rejected rows, so only the count says that the load worked
    set sc=..Rows(table,.n)
    if $$$ISERR(sc) quit sc
    if n'=expected quit ..Fail(table_" holds "_n_" of "_expected_" rows after LOAD DATA from "_file_"; the rejected rows are listed in %SQL_Diag.Message")
    set state="loaded"
    quit $$$OK
}

/// The rows of a table. table is a name LoadTable already checked.
ClassMethod Rows(table As %String, Output n As %Integer) As %Status [ Private ]
{
    set n=""
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM "_table)
    if rs.%SQLCODE<0 quit ..Fail("count of "_table_" SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if 'rs.%Next() quit ..Fail("count of "_table_" returned no row")
    set n=rs.%Get("n")
    quit $$$OK
}

/// Reads the header line of the file and gives the two column lists of LOAD DATA: the table's own
/// column names and the file's header names, both quoted. The header ID is the column uid.
ClassMethod Columns(table As %String, path As %String, Output columns As %String, Output headers As %String) As %Status [ Private ]
{
    set columns="",headers=""
    if '##class(%File).Exists(path) quit ..Fail("missing file "_path)
    set stream=##class(%Stream.FileCharacter).%New()
    set sc=stream.LinkToFile(path)
    if $$$ISERR(sc) quit sc
    set line=$translate(stream.ReadLine(,.readStatus),$char(13))
    if $$$ISERR(readStatus) quit readStatus
    set find=##class(%SQL.Statement).%New()
    set sc=find.%Prepare("SELECT COLUMN_NAME AS name FROM INFORMATION_SCHEMA.COLUMNS WHERE UPPER(TABLE_SCHEMA) = UPPER(?) AND UPPER(TABLE_NAME) = UPPER(?) AND UPPER(COLUMN_NAME) = UPPER(?)")
    if $$$ISERR(sc) quit sc
    for i=1:1:$length(line,",") {
        set header=$piece(line,",",i)
        if '$match(header,"[A-Za-z][A-Za-z0-9]*") quit
        set wanted=$select(header="ID":"uid",1:header)
        set rs=find.%Execute($piece(table,".",1),$piece(table,".",2),wanted)
        quit:'rs.%Next()
        set columns=columns_$select(columns="":"",1:",")_""""_rs.%Get("name")_""""
        set headers=headers_$select(headers="":"",1:",")_""""_header_""""
    }
    // every header was taken only when both lists are as long as the header line
    set taken=$select(columns="":0,1:$length(columns,","))
    if taken'=$length(line,",") quit ..Fail(path_": the header '"_$piece(line,",",taken+1)_"' is not a column of "_table)
    quit $$$OK
}

ClassMethod Fail(text As %String) As %Status [ Private ]
{
    quit $$$ERROR($$$GeneralError,text)
}

}
