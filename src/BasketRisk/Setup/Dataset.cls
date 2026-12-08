/// Loads the contest sample data into the SC_Data tables (PKG-01). Interface only: not implemented yet.
Class BasketRisk.Setup.Dataset Extends %RegisteredObject
{

Parameter DATADIR = "/tmp/basketrisk-dataset/";

ClassMethod Tables() As %List
{
    quit ""
}

ClassMethod LoadTable(table As %String, file As %String, expected As %Integer, Output state As %String, dir As %String = {..#DATADIR}) As %Status
{
    set state=""
    quit $$$OK
}

}
