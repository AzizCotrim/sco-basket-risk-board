/// The This week block of the Monday briefing (D-23, D-24): four fixed sentences, one per theme, in the
/// order packable, supplier, expiring, issues. Each is written from the blocks the answer already holds, so a
/// sentence never says another figure than the page below it: no table, setting or clock is read here, no new
/// rule is applied and no action is proposed. The page only prints them.
///
/// An entry is {theme, state "ok", fix null, text}. A theme whose data failed is {theme, state, fix} with the
/// fix line of its source and no text (D-29, D-39), and a source with no data is state "noData". A missing
/// figure is a failure, never zero or a reassuring sentence. Ties name every tied one (D-43).
Class BasketRisk.Briefing.Week Extends %RegisteredObject
{

/// Added after one space to the packable and issues sentences of an incomplete humidity board (D-14).
Parameter BOARDNOTE = "(humidity board incomplete: check again before shipping)";

/// The four entries for a body of Data.Build that holds meta, board, cards, views, baskets and suppliers.
/// Each theme is built in its own try, so one that fails leaves the other three.
ClassMethod Build(body As %DynamicObject, Output week As %DynamicArray) As %Status
{
    set week=""
    set sc=$$$OK
    try {
        set found=[]
        do found.%Push(..Packable(body))
        do found.%Push(..Supplier(body))
        do found.%Push(..Expiring(body))
        do found.%Push(..Issues(body))
        set week=found
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}

/// The baskets at 0 in the default board order, each with the count that clearing the holds would give and
/// the zones to clear when that is above 0 (D-20, D-46 (c)); else that all can be packed today. Reads
/// board, baskets and views.default. A board that cannot be read makes it unavailable (D-39).
ClassMethod Packable(body As %DynamicObject) As %DynamicObject
{
    set entry=""
    try {
        set board=body.board
        if board.state'="ok" {
            set entry=..NotOk("packable",board)
        } else {
            set entry=..PackableEntry(board,body.baskets,body.views.%Get("default"))
        }
    } catch ex {
        set entry=..Broken("packable",ex)
    }
    quit entry
}

/// The packable entry of a readable board.
ClassMethod PackableEntry(board As %DynamicObject, baskets As %DynamicArray, view As %DynamicObject) As %DynamicObject [ Private ]
{
    set total=baskets.%Size()
    // without a basket the view says why: no bill of materials, or a list that could not be read
    if total=0 quit ..NotOk("packable",view)
    set it=baskets.%GetIterator()
    while it.%GetNext(.i,.row) {
        if row.packable.state'="ok" return ..NotOk("packable",row.packable)
        if row.packable.%GetTypeOf("packable")'="number" $$$ThrowStatus($$$ERROR($$$GeneralError,"basket "_row.basket_" has no packable figure"))
        set byId(row.basket_" ")=row
    }
    // a board order that leaves a basket out would drop it from the sentence
    if (view.state'="ok")||(view.order.%Size()'=total) $$$ThrowStatus($$$ERROR($$$GeneralError,"the default board order does not list every basket"))
    set parts=[]
    set it=view.order.%GetIterator()
    while it.%GetNext(.i,.id) {
        if '$data(byId(id_" "),row) $$$ThrowStatus($$$ERROR($$$GeneralError,"the default board order names an unknown or repeated basket: "_id))
        kill byId(id_" ")
        continue:row.packable.packable'=0
        set name=row.%Get("name")
        if name="" set name=row.basket
        set held=row.packable.packableIncludingHeld
        if held>0 {
            set name=name_" ("_##class(BasketRisk.Briefing.Format).Count(held)_" if lots held in "_##class(BasketRisk.Briefing.Format).Join(row.packable.zones,"/")_" are cleared)"
        }
        do parts.%Push(name,"string")
    }
    if parts.%Size()>0 {
        set text="Cannot be packed today: "_##class(BasketRisk.Briefing.Format).Join(parts,", ")_"."
    } else {
        set text="All "_..Plural(total,"basket")_" can be packed today."
    }
    if board.complete'=1 set text=text_" "_..#BOARDNOTE
    quit ..Said("packable",text)
}

/// Built by the next step.
ClassMethod Supplier(body As %DynamicObject) As %DynamicObject
{
    quit ..NotOk("supplier","")
}

/// Built by the next step.
ClassMethod Expiring(body As %DynamicObject) As %DynamicObject
{
    quit ..NotOk("expiring","")
}

/// The open issues: the total, the humidity zones with their level words in the order of the card ("level
/// unknown" without one) and the count of the others (D-13). Reads board and cards.issues. With an
/// incomplete board zero is not a clean bill (D-14); a board that cannot be read makes it unavailable
/// (D-39).
ClassMethod Issues(body As %DynamicObject) As %DynamicObject
{
    set entry=""
    try {
        set board=body.board,card=body.cards.issues
        if board.state'="ok" {
            set entry=..NotOk("issues",board)
        } elseif card.state'="ok" {
            set entry=..NotOk("issues",card)
        } else {
            set entry=..IssuesEntry(board,card)
        }
    } catch ex {
        set entry=..Broken("issues",ex)
    }
    quit entry
}

/// The issues entry of a readable board and card.
ClassMethod IssuesEntry(board As %DynamicObject, card As %DynamicObject) As %DynamicObject [ Private ]
{
    if (card.%GetTypeOf("total")'="number")||(card.%GetTypeOf("other")'="number") $$$ThrowStatus($$$ERROR($$$GeneralError,"the open issues card has no counts"))
    set complete=(board.complete=1)
    if card.total=0 {
        quit ..Said("issues",$select(complete:"No open issues.",1:"No open issues recorded "_..#BOARDNOTE_"."))
    }
    set zones=[]
    set it=card.rows.%GetIterator()
    while it.%GetNext(.i,.row) {
        continue:row.type'="humidity"
        set level=row.%Get("level")
        do zones.%Push(row.label_" "_$select(level="":"level unknown",1:level),"string")
    }
    set humidity=$select(zones.%Size()=0:"none",1:##class(BasketRisk.Briefing.Format).Join(zones,", "))
    set text="Open issues: "_##class(BasketRisk.Briefing.Format).Count(card.total)_". Humidity: "_humidity_". Other: "_##class(BasketRisk.Briefing.Format).Count(card.other)_"."
    if 'complete set text=text_" "_..#BOARDNOTE
    quit ..Said("issues",text)
}

/// "1 basket", "2 baskets", "1,200 units".
ClassMethod Plural(n As %Integer, word As %String) As %String [ Private ]
{
    quit ##class(BasketRisk.Briefing.Format).Count(n)_" "_word_$select(n=1:"",1:"s")
}

/// One readable entry.
ClassMethod Said(theme As %String, text As %String) As %DynamicObject [ Private ]
{
    set entry={}
    do entry.%Set("theme",theme,"string")
    do entry.%Set("state","ok","string")
    do entry.%Set("fix","","null")
    do entry.%Set("text",text,"string")
    quit entry
}

/// The entry of a theme whose source block is not ok: noData stays noData; anything else, a missing block
/// included, is unavailable with the fix line of the source, or the generic one when it has none.
ClassMethod NotOk(theme As %String, source As %DynamicObject) As %DynamicObject [ Private ]
{
    set (state,fix)=""
    if $isobject($get(source)) set state=source.%Get("state"),fix=source.%Get("fix")
    set entry={}
    do entry.%Set("theme",theme,"string")
    if state="noData" {
        do entry.%Set("state","noData","string")
        do entry.%Set("fix","","null")
    } else {
        if fix="" set fix=##class(BasketRisk.Briefing.Data).Fix("OTHER")
        do entry.%Set("state","unavailable","string")
        do entry.%Set("fix",fix,"string")
    }
    quit entry
}

/// The entry of a theme that raised: the error goes to the log only.
ClassMethod Broken(theme As %String, ex As %Exception.AbstractException) As %DynamicObject [ Private ]
{
    do ##class(BasketRisk.Briefing.Data).Record(ex.AsStatus())
    quit ..NotOk(theme,"")
}

}
