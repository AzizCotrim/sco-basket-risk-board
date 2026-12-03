/// Creates the three BasketRisk custom objects in the SCO data model, by script and not by UI clicks
/// (D-12, D-13, D-14). The definitions are the ones the author approved in 03-NOTES.md
/// ("Approved data model").
///
/// The SCO scmodel API is create-only: an object or attribute cannot be renamed, changed or deleted
/// through it. So Install reads every definition first and only adds what is missing, stops at the
/// first answer that is not a success, and a change to Definitions needs the author's approval.
///
/// The calls go straight to scmodelAPI.impl, which reads %request and %response; every call gets
/// fresh stubs, as in BasketRisk.Issue.Api. SCO adds the uid primary key to each object itself.
Class BasketRisk.Setup.DataModel Extends %RegisteredObject
{

/// One create body per approved object, attributes in the approved order.
ClassMethod Definitions() As %DynamicArray
{
    quit [
        {
            "objectName": "BasketRiskZone",
            "description": "Warehouse zone of the Basket Risk Board humidity model. Synthetic values from data/zones.csv",
            "attributes": [
                { "name": "zoneName", "dataType": "String", "required": 1, "description": "Display name of the zone" },
                { "name": "zoneTempC", "dataType": "Numeric", "required": 1, "description": "Constant zone temperature in degrees C. Daily mean of the sensor readings and the value used in live mode" },
                { "name": "tdBaseC", "dataType": "Numeric", "required": 1, "description": "Base dew point of the zone in degrees C" },
                { "name": "draftFactor", "dataType": "Numeric", "required": 1, "description": "Share of outside air that reaches the zone, from 0 to 1. Higher is more exposed" },
                { "name": "exposureRank", "dataType": "Integer", "required": 1, "description": "Exposure rank, 1 is the most exposed zone" },
                { "name": "softLotSlots", "dataType": "Integer", "required": 0, "description": "Lots per soft item that fit in this zone in the December peak; later lots go to the overflow zone" },
                { "name": "overflowZone", "dataType": "String", "required": 0, "description": "Zone id that takes the soft lots beyond the slots of this zone" }
            ]
        },
        {
            "objectName": "BasketRiskSensorReading",
            "description": "Synthetic hourly temperature reading of a warehouse zone, made by the project sensor generator",
            "attributes": [
                { "name": "zoneId", "dataType": "String", "required": 1, "description": "Zone of the reading. Foreign key to BasketRiskZone" },
                { "name": "hourUtc", "dataType": "String", "required": 1, "description": "Hour of the reading in UTC, written like the weather replay hour" },
                { "name": "tempC", "dataType": "Numeric", "required": 1, "description": "Zone air temperature in degrees C at that hour" }
            ]
        },
        {
            "objectName": "BasketRiskLotZone",
            "description": "Link from an inventory lot to the warehouse zone that holds it, computed by the setup from the loaded lots",
            "attributes": [
                { "name": "lotId", "dataType": "String", "required": 1, "description": "Lot in the zone. Foreign key to ProductInventory" },
                { "name": "zoneId", "dataType": "String", "required": 1, "description": "Zone that holds the lot. Foreign key to BasketRiskZone" },
                { "name": "lotRank", "dataType": "Integer", "required": 1, "description": "Rank of the lot among the lots of its item, by expiration date then uid" },
                { "name": "placement", "dataType": "String", "required": 1, "description": "normal, or overflow when the home zone of a soft item has no slot left" }
            ]
        }
    ]
}

/// 1 only when every character is inside the set SCO accepts in a description (bug SC-2647):
/// letters, digits, spaces and , . " ? ! ( ) / ; # ' &
ClassMethod ValidDescription(text As %String) As %Boolean
{
    set allowed="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 ,.""?!()/;#'&"
    quit $translate(text,allowed)=""
}

/// Creates what is missing and reads every object back. Prints one line,
/// "@@DATAMODEL-OK objects=<n> created=<n> added=<n>" or "@@DATAMODEL-ERROR <text>".
ClassMethod Install() As %Status
{
    set created=0,added=0
    try {
        set defs=..Definitions()
        set sc=..CheckDescriptions(defs)
        if $$$ISOK(sc) {
            for i=0:1:defs.%Size()-1 {
                set sc=..Ensure(defs.%Get(i),.created,.added)
                quit:$$$ISERR(sc)
            }
        }
        if $$$ISOK(sc) {
            for i=0:1:defs.%Size()-1 {
                set sc=..Verify(defs.%Get(i))
                quit:$$$ISERR(sc)
            }
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    if $$$ISERR(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@DATAMODEL-ERROR "_..OneLine($system.Status.GetErrorText(sc)))
        quit sc
    }
    do ##class(BasketRisk.Setup.Production).Out("@@DATAMODEL-OK objects="_defs.%Size()_" created="_created_" added="_added)
    quit $$$OK
}

/// All descriptions are checked before the first call, so a bad one cannot leave half a model.
ClassMethod CheckDescriptions(defs As %DynamicArray) As %Status
{
    set sc=$$$OK
    for i=0:1:defs.%Size()-1 {
        set def=defs.%Get(i)
        if '..ValidDescription(def.description) return $$$ERROR($$$GeneralError,"description of "_def.objectName_" has a character SCO rejects")
        for j=0:1:def.attributes.%Size()-1 {
            set attr=def.attributes.%Get(j)
            if '..ValidDescription(attr.description) return $$$ERROR($$$GeneralError,"description of "_def.objectName_"."_attr.name_" has a character SCO rejects")
        }
    }
    quit sc
}

/// Creates an absent object, or adds the attributes an existing object lacks. Any other answer
/// is an error that names the object and carries the SCO message.
ClassMethod Ensure(def As %DynamicObject, ByRef created As %Integer, ByRef added As %Integer) As %Status
{
    set name=def.objectName
    set live=..Read(name,.status)
    if $extract(status,1,3)="404" {
        set answer=..Create(def,.status)
        if '..Succeeded(status,answer) return $$$ERROR($$$GeneralError,"create of "_name_" answered "_status_" "_..Text(answer))
        set created=created+1
        quit $$$OK
    }
    if $extract(status,1,3)'="200" return $$$ERROR($$$GeneralError,"read of "_name_" answered "_status_" "_..Text(live))
    set sc=$$$OK
    for i=0:1:def.attributes.%Size()-1 {
        set attr=def.attributes.%Get(i)
        continue:$isobject(..Attribute(live,attr.name))
        set answer=..Add(name,attr,.status)
        if '..Succeeded(status,answer) {
            set sc=$$$ERROR($$$GeneralError,"add of "_name_"."_attr.name_" answered "_status_" "_..Text(answer))
            quit
        }
        set added=added+1
    }
    quit sc
}

/// Reads the object back and compares names, data types and required flags with the definition.
ClassMethod Verify(def As %DynamicObject) As %Status
{
    set name=def.objectName
    set live=..Read(name,.status)
    if $extract(status,1,3)'="200" return $$$ERROR($$$GeneralError,"read back of "_name_" answered "_status_" "_..Text(live))
    set sc=$$$OK
    for i=0:1:def.attributes.%Size()-1 {
        set attr=def.attributes.%Get(i)
        set found=..Attribute(live,attr.name)
        if '$isobject(found) {
            set sc=$$$ERROR($$$GeneralError,name_"."_attr.name_" is missing after the setup")
            quit
        }
        if (found.dataType'=attr.dataType)||(+found.required'=+attr.required) {
            set sc=$$$ERROR($$$GeneralError,name_"."_attr.name_" is "_found.dataType_" required="_(+found.required)_", approved is "_attr.dataType_" required="_attr.required)
            quit
        }
    }
    quit sc
}

/// The definition of an object; status is the SCO %response.Status (200 found, 404 absent).
ClassMethod Read(name As %String, Output status As %String) As %DynamicObject
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set result=##class(scmodelAPI.impl).GetObjectDefinitionByName(name)
    set status=%response.Status
    quit result
}

ClassMethod Create(body As %DynamicObject, Output status As %String) As %DynamicObject
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set result=##class(scmodelAPI.impl).CreateCustomObject(body)
    set status=%response.Status
    quit result
}

ClassMethod Add(name As %String, body As %DynamicObject, Output status As %String) As %DynamicObject
{
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set result=##class(scmodelAPI.impl).AddAttribute(name,body)
    set status=%response.Status
    quit result
}

/// A 2xx status and an answer that does not say Error. Verify reads the object back afterwards.
ClassMethod Succeeded(status As %String, answer As %DynamicObject) As %Boolean
{
    if $extract(status,1)'="2" quit 0
    if $isobject(answer),answer.%IsA("%Library.DynamicObject"),answer.%Get("Status")="Error" quit 0
    quit 1
}

/// The attribute of that name in a definition read from SCO, or "".
ClassMethod Attribute(def As %DynamicObject, name As %String) As %DynamicObject
{
    set iterator=def.attributes.%GetIterator()
    while iterator.%GetNext(.key,.attr) {
        if attr.name=name return attr
    }
    quit ""
}

/// An SCO answer as text for an error line.
ClassMethod Text(answer) As %String
{
    if '$isobject(answer) quit $extract(answer,1,500)
    quit $extract(answer.%ToJSON(),1,500)
}

ClassMethod OneLine(text As %String) As %String
{
    quit $translate(text,$char(13,10),"  ")
}

}
