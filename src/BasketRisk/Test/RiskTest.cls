/// Answer-key tests for BasketRisk.Humidity.Risk (HUM-03, 02-CONTEXT D-25).
/// The expected numbers were computed by hand with host Python (same Magnus formula, constants
/// 17.625 / 243.04) BEFORE the class was run; they are never derived from the code under test.
Class BasketRisk.Test.RiskTest Extends %UnitTest.TestCase
{

/// The five non-trivial vectors: tdOut, tZone, factor, tdBase, expected RH.
Method TestVectors()
{
    set vectors=$listbuild(
        $listbuild(6,14,0.8,5,57.74339705866839),
        $listbuild(8,18,0.25,6,46.942992338203),
        $listbuild(5,14,0.8,5,54.62481701439554),
        $listbuild(8,14,0.8,5,64.45622343263052),
        $listbuild(5,18,0.25,6,44.5755614621734))
    for i=1:1:$listlength(vectors) {
        set v=$listget(vectors,i)
        set actual=##class(BasketRisk.Humidity.Risk).Rh($listget(v,1),$listget(v,2),$listget(v,3),$listget(v,4))
        set expected=$listget(v,5)
        do $$$AssertTrue($zabs(actual-expected)<0.000000001,"Rh("_$listget(v,1)_","_$listget(v,2)_","_$listget(v,3)_","_$listget(v,4)_") expected "_expected_" got "_actual)
    }
}

/// Factor 1 with the outside dew point equal to the zone temperature saturates to exactly 100;
/// factor 0 ignores the outside dew point.
Method TestInvariants()
{
    set sat=##class(BasketRisk.Humidity.Risk).Rh(14,14,1,5)
    do $$$AssertTrue($zabs(sat-100)<0.000000001,"Rh(14,14,1,5) expected 100 got "_sat)
    set expected=42.883660259810405
    set low=##class(BasketRisk.Humidity.Risk).Rh(0,20,0,7)
    set high=##class(BasketRisk.Humidity.Risk).Rh(25,20,0,7)
    do $$$AssertTrue($zabs(low-expected)<0.000000001,"Rh(0,20,0,7) expected "_expected_" got "_low)
    do $$$AssertTrue($zabs(high-expected)<0.000000001,"Rh(25,20,0,7) (factor 0 ignores tdOut) expected "_expected_" got "_high)
}

/// Identical inputs give the identical double (ROADMAP Phase 2 criterion 3).
Method TestDeterministic()
{
    set a=##class(BasketRisk.Humidity.Risk).Rh(6,14,0.8,5)
    set b=##class(BasketRisk.Humidity.Risk).Rh(6,14,0.8,5)
    do $$$AssertTrue(a=b,"two calls with equal inputs differ: "_a_" vs "_b)
    set same=1
    for i=1:1:100 {
        if ##class(BasketRisk.Humidity.Risk).Rh(6,14,0.8,5)'=a set same=0
    }
    do $$$AssertTrue(same,"100 repeated calls did not all equal the first value "_a)
}

/// Per-zone values at an outside dew point of 5 and 8 C, from the D-14 sanity check:
/// only DOCK reaches 60 at 8 C. Tolerance 1E-3 (the key is written to 4 decimals).
Method TestZoneSanity()
{
    set key=$listbuild(
        $listbuild("DOCK",54.6248,64.4562),
        $listbuild("RECEIVING",49.7277,55.1445),
        $listbuild("STORAGE",44.5756,46.9430),
        $listbuild("PICKING",42.2996,43.1784))
    for i=1:1:$listlength(key) {
        set row=$listget(key,i)
        set zone=$listget(row,1)
        do $$$AssertTrue(##class(BasketRisk.Humidity.Zones).Get(zone,.t,.b,.f),"zone "_zone_" is known")
        set at5=##class(BasketRisk.Humidity.Risk).Rh(5,t,f,b)
        set at8=##class(BasketRisk.Humidity.Risk).Rh(8,t,f,b)
        do $$$AssertTrue($zabs(at5-$listget(row,2))<0.001,zone_" at tdOut 5 expected "_$listget(row,2)_" got "_at5)
        do $$$AssertTrue($zabs(at8-$listget(row,3))<0.001,zone_" at tdOut 8 expected "_$listget(row,3)_" got "_at8)
        if zone="DOCK" {
            do $$$AssertTrue(at8>=60,"DOCK at tdOut 8 must reach 60, got "_at8)
        } else {
            do $$$AssertTrue(at8<60,zone_" at tdOut 8 must stay below 60, got "_at8)
        }
    }
}

}
