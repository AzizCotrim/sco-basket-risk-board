/// Pins the provisional zone rows approved by the author (02-CONTEXT D-14).
/// A change to a zone value must come from the author and then change this test too.
Class BasketRisk.Test.ZoneTest Extends %UnitTest.TestCase
{

/// Order is from the most exposed to the most protected zone.
Method TestList()
{
    do $$$AssertEquals(##class(BasketRisk.Humidity.Zones).List(),$listbuild("DOCK","RECEIVING","STORAGE","PICKING"),"List() is DOCK, RECEIVING, STORAGE, PICKING")
}

/// Zone temperature (C), Td_base (C), draft factor.
Method TestValues()
{
    set key=$listbuild(
        $listbuild("DOCK",14,5,0.8),
        $listbuild("RECEIVING",16,6,0.5),
        $listbuild("STORAGE",18,6,0.25),
        $listbuild("PICKING",20,7,0.1))
    for i=1:1:$listlength(key) {
        set row=$listget(key,i)
        set zone=$listget(row,1)
        do $$$AssertEquals(##class(BasketRisk.Humidity.Zones).Get(zone,.t,.b,.f),1,zone_" is known")
        do $$$AssertEquals(t,$listget(row,2),zone_" zone temperature")
        do $$$AssertEquals(b,$listget(row,3),zone_" Td_base")
        do $$$AssertEquals(f,$listget(row,4),zone_" draft factor")
    }
}

/// An unknown zone returns 0 and empty outputs.
Method TestUnknown()
{
    do $$$AssertEquals(##class(BasketRisk.Humidity.Zones).Get("NOPE",.t,.b,.f),0,"Get(NOPE) returns 0")
    do $$$AssertEquals(t_b_f,"","outputs are empty for an unknown zone")
}

/// issueRegion holds at most 32 characters.
Method TestIdLength()
{
    set list=##class(BasketRisk.Humidity.Zones).List()
    do $$$AssertTrue($listlength(list)>0,"List() is not empty")
    for i=1:1:$listlength(list) {
        set id=$listget(list,i)
        do $$$AssertTrue($length(id)<=32,"zone id "_id_" has "_$length(id)_" characters (limit 32)")
    }
}

}
