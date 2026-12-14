/// Builds the OpenAPI 3.0.3 document of a %CSP.REST dispatch class for BasketRisk.Docs.REST. Generic: it
/// reads the compiled UrlMap of the class it is given and names no project (D-03). It is called Builder and
/// not Spec because the %REST package treats a class named <class>.Spec specially.
///
/// Build is pure: it reads no request and writes nothing to the device, so it is tested by class name.
///
/// The skeleton comes from the routes: one path per route (":name" becomes "{name}"), one operation per
/// verb except OPTIONS, which IRIS appends to every route, with an operationId, a summary taken from the
/// description of the route method, required string path parameters and a plain 200 response. A hand-written
/// document, when given, is laid over the skeleton: an operation with the same path and method replaces the
/// skeleton operation, and info, components and the top-level security come from it. Paths that only the
/// hand-written document has are never added, and a route that forwards to another class is not expanded
/// (the limits of D-19). Last, the schemas under components that no path reaches are dropped (D-02, D-04):
/// the hand-written document may describe more than the class routes, and the page shows only what the
/// routes serve.
Class BasketRisk.Docs.Builder Extends %RegisteredObject
{

/// Builds the document. dispatchClass is the class whose routes are documented, serverUrl the only server
/// of the document (a path such as the application path), handSpec a parsed OpenAPI document or "".
ClassMethod Build(dispatchClass As %String, serverUrl As %String, handSpec As %DynamicObject = "", Output spec As %DynamicObject) As %Status
{
    set spec=""
    try {
        set hand=$isobject(handSpec)
        set sc=##class(%CSP.REST).ParseUrlMap(dispatchClass,.routes)
        if $$$ISERR(sc) return sc
        set spec={"openapi":"3.0.3"}
        if hand,$isobject(handSpec.info) {
            do spec.%Set("info",..Copy(handSpec.info))
        } else {
            do spec.%Set("info",{"title":(dispatchClass),"version":"1"})
        }
        set servers=[]
        do servers.%Push({"url":(serverUrl)})
        do spec.%Set("servers",servers)
        do spec.%Set("paths",..Skeleton(dispatchClass,.routes))
        if hand {
            if $isobject(handSpec.security) do spec.%Set("security",..Copy(handSpec.security))
            if $isobject(handSpec.components) do spec.%Set("components",..Copy(handSpec.components))
            if $isobject(handSpec.paths) do ..Overlay(spec.paths,handSpec.paths)
            do ..Prune(spec)
        }
    } catch ex {
        set spec=""
        return ex.AsStatus()
    }
    quit $$$OK
}

/// The paths object of the routes in the array ParseUrlMap filled. Disabled routes and routes of type "M"
/// (Forward) are left out.
ClassMethod Skeleton(dispatchClass As %String, ByRef routes) As %DynamicObject
{
    set paths={}
    set n=""
    for {
        set n=$order(routes(n))
        quit:n=""
        set route=routes(n)
        if (route.type'="R")||route.disabled continue
        set path=..OpenApiPath(route.url,.names)
        set item=paths.%Get(path)
        if '$isobject(item) {
            set item={}
            do paths.%Set(path,item)
        }
        for i=1:1:route.verbs.%Size() {
            set verb=route.verbs.%Get(i-1)
            if $zconvert(verb,"U")="OPTIONS" continue
            do item.%Set($zconvert(verb,"L"),..Operation(dispatchClass,route.call,names))
        }
    }
    quit paths
}

/// The OpenAPI path of a route URL, and the names of its path parameters in names ($listbuild).
ClassMethod OpenApiPath(url As %String, Output names As %List) As %String
{
    set names=""
    set path=""
    for i=1:1:$length(url,"/") {
        set piece=$piece(url,"/",i)
        if $extract(piece,1)=":" {
            set names=names_$listbuild($extract(piece,2,*))
            set piece="{"_$extract(piece,2,*)_"}"
        }
        set path=path_$select(i=1:"",1:"/")_piece
    }
    quit path
}

/// The skeleton operation of a route call. call is a method name of the dispatch class, or Class:Method.
ClassMethod Operation(dispatchClass As %String, call As %String, names As %List) As %DynamicObject
{
    set operation={}
    do operation.%Set("operationId",call,"string")
    set class=dispatchClass
    set method=call
    if call[":" {
        set class=$piece(call,":",1,$length(call,":")-1)
        set method=$piece(call,":",$length(call,":"))
    }
    set compiled=##class(%Dictionary.CompiledMethod).%OpenId(class_"||"_method)
    if $isobject(compiled) {
        set summary=$zstrip(compiled.Description,"<>W")
        if summary'="" do operation.%Set("summary",summary,"string")
    }
    if names'="" {
        set parameters=[]
        for i=1:1:$listlength(names) {
            do parameters.%Push({"name":($list(names,i)),"in":"path","required":true,"schema":{"type":"string"}})
        }
        do operation.%Set("parameters",parameters)
    }
    do operation.%Set("responses",{"200":{"description":"OK"}})
    quit operation
}

/// Replaces each skeleton operation by the operation of the hand-written paths with the same path and
/// method, without its "servers" key.
ClassMethod Overlay(paths As %DynamicObject, handPaths As %DynamicObject) [ Private ]
{
    set pathIterator=paths.%GetIterator()
    while pathIterator.%GetNext(.path,.item) {
        set handItem=handPaths.%Get(path)
        if '$isobject(handItem) continue
        set methods=""
        set methodIterator=item.%GetIterator()
        while methodIterator.%GetNext(.method) {
            set methods=methods_$listbuild(method)
        }
        for i=1:1:$listlength(methods) {
            set method=$list(methods,i)
            set handOperation=handItem.%Get(method)
            if '$isobject(handOperation) continue
            set operation=..Copy(handOperation)
            do operation.%Remove("servers")
            do item.%Set(method,operation)
        }
    }
}

/// Drops the entries of components.schemas that no path reaches. A schema is reached when a "$ref" of the
/// form #/components/schemas/<name> is found anywhere under paths, or anywhere under another kind of
/// component (those are kept as they are, so what they refer to is kept), or inside a schema that is
/// reached itself. Other component kinds, such as securitySchemes, are never removed. Values are walked
/// with the dynamic object iterators, never searched as JSON text.
ClassMethod Prune(spec As %DynamicObject) [ Private ]
{
    if '$isobject(spec.components) quit
    set schemas=spec.components.schemas
    if '$isobject(schemas) quit
    kill found,done
    do ..CollectRefs(spec.paths,.found)
    set kinds=spec.components.%GetIterator()
    while kinds.%GetNext(.kind,.value) {
        if kind'="schemas" do ..CollectRefs(value,.found)
    }
    set progress=1
    while progress {
        set progress=0
        set name=""
        for {
            set name=$order(found(name))
            quit:name=""
            if $data(done(name)) continue
            set done(name)=1,progress=1
            if schemas.%GetTypeOf(name)="object" do ..CollectRefs(schemas.%Get(name),.found)
        }
    }
    set unused=""
    set iterator=schemas.%GetIterator()
    while iterator.%GetNext(.name) {
        if '$data(found(name)) set unused=unused_$listbuild(name)
    }
    for i=1:1:$listlength(unused) do schemas.%Remove($list(unused,i))
}

/// Adds to found(name) every schema name that a "$ref" under value points to. value is a dynamic object or
/// array, or anything else, which holds no reference.
ClassMethod CollectRefs(value As %DynamicAbstractObject, ByRef found) [ Private ]
{
    if '$isobject(value) quit
    set prefix="#/components/schemas/"
    set isObject=value.%IsA("%Library.DynamicObject")
    set iterator=value.%GetIterator()
    while iterator.%GetNext(.key,.item) {
        if value.%GetTypeOf(key)="object"||(value.%GetTypeOf(key)="array") {
            do ..CollectRefs(item,.found)
        } elseif isObject&&(key="$ref")&&($extract(item,1,$length(prefix))=prefix) {
            set found($extract(item,$length(prefix)+1,*))=""
        }
    }
}

/// A deep copy of a dynamic object or array.
ClassMethod Copy(value As %DynamicAbstractObject) As %DynamicAbstractObject [ Private ]
{
    quit ##class(%DynamicAbstractObject).%FromJSON(value.%ToJSON())
}

}
