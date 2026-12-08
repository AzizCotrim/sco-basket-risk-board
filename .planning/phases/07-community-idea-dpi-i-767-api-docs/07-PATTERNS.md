# Phase 7: Community Idea DPI-I-767 API docs - Pattern Map

**Mapped:** 2026-12-08
**Files analyzed:** 21 new/modified entries
**Analogs found:** 19 / 21 (all analog paths are git-tracked)

All paths are relative to the repository root. D-15 to D-19 in `07-CONTEXT.md` answer research Open Questions 1 to 4 and 6.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `src/BasketRisk/Docs/REST.cls` (new) | controller | request-response, file-I/O | `src/BasketRisk/API/Briefing.cls` | role-match (no `OnPreDispatch` analog) |
| `src/BasketRisk/Docs/Builder.cls` (new) | utility | transform | `NextReply`/`Send` split in `src/BasketRisk/API/Lots.cls` | partial |
| `src/BasketRiskFront/Lots.cls` (new) | route | request-response | `src/BasketRiskFront/Briefing.cls` | exact |
| `src/BasketRisk/API/Lots.cls` (mod) | controller | request-response | `src/BasketRisk/API/Briefing.cls` (its shape after the same fix) | exact |
| `src/BasketRisk/Setup/WebApp.cls` (mod) | config | CRUD | itself; `EnsureWebApp` in `Setup/Briefing.cls` | exact |
| Docs/front/asset install methods (`src/BasketRisk/Setup/`) | config | file-I/O | `EnsureFrontMapping`, `InstallFront`, `InstallPage` in `Setup/Briefing.cls` | exact |
| `src/BasketRisk/Setup/Install.cls` (mod) | config | batch | its `Step` method | exact |
| `src/BasketRisk/Test/DocsTest.cls` (new) | test | request-response | `Test/BriefingApiTest.cls`, `Test/LotApiTest.cls` | exact |
| `src/BasketRisk/Test/LotApiTest.cls` (mod) | test | CRUD | `Test/BriefingApiTest.cls` | exact |
| `scripts/check_docs.sh` (new) | test | request-response | `scripts/check_ipm.sh`, `check_auth`/`check_page` of `scripts/check_briefing.sh` | exact |
| Headless render check (`--render`) | test | request-response | `scripts/briefing_layout_check.py` | role-match |
| Lot API setup script, or extension of `scripts/setup_briefing.sh` | config | file-I/O | `scripts/setup_briefing.sh` | exact |
| `scripts/compile.sh` (mod, only if the spike needs the mapping) | config | batch | its `BasketRiskFront` exclusion | exact |
| `scripts/install_app.sh` (mod) | config | file-I/O | its `docker cp` block | exact |
| `module.xml` (mod) | config | file-I/O | its `FileCopy` lines | exact |
| `scripts/check_ipm.sh` (mod) | test | request-response | itself | exact |
| `scripts/check_demo.sh` (mod) | test | request-response | its `check_logins`/`check_methods` | exact |
| `docs/guide.md` (mod) | docs | - | its "Lot API / Setup" and "What the sign-in changes" text | exact |
| `README.md` (mod, wording needs author approval, D-14) | docs | - | its Bonus Table | exact |
| `web/swagger-ui/` (5 vendored files) | static asset | file-I/O | none | none |
| Page HTML and `init.js` served by the component | component | request-response | none | none |

`docs/openapi.json` stays the single hand-written source; no change is required by the research.

## Pattern Assignments

### `src/BasketRiskFront/Lots.cls` (route, request-response)

**Analog:** `src/BasketRiskFront/Briefing.cls` (whole file, 40 lines). Copy the class comment's reasoning, the parameters and the one-line delegation.

```objectscript
Class BasketRiskFront.Briefing Extends %CSP.REST
{

Parameter CHARSET = "utf-8";

Parameter CONTENTTYPE = "application/json";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/index.html" Method="GET" Call="Index"/>
  <Route Url="/data" Method="GET" Call="Data"/>
</Routes>
}

/// GET /data.
ClassMethod Data() As %Status
{
    quit ##class(BasketRisk.API.Briefing).Data()
}
```

For Lots: `Extends BasketRisk.Docs.REST`; routes copied from `API/Lots.cls` lines 15-21 (`/lots/next` -> `Next`, `/baskets/:id/packable` -> `Packable(id)`). `Call` must name methods of this class, never `Class:Method` (lines 7-9 of the analog's comment). Add only the method that names the spec file. No property, no data, no rule.

### `src/BasketRisk/API/Lots.cls` (controller)

**Analog:** `src/BasketRisk/API/Briefing.cls` line 10 (`Extends %RegisteredObject`) and its comment lines 1-9, which say where the routes live.

Keep `Next` (24-41), `NextReply` (45-60), `Packable` (63-79), `PackableReply` (83-98), `Problem` (102-121), `Record` and `Send` (125-139) unchanged, so answers do not change. Remove the `UrlMap` (15-21). `CONTENTTYPE`/`CHARSET` (11-13) move to the front class. Update the class comment (lines 1-7).

### `src/BasketRisk/Docs/REST.cls` (controller, file-I/O)

**Analog for serving a fixed file:** `src/BasketRisk/API/Briefing.cls` lines 14-36.

```objectscript
ClassMethod Index() As %Status
{
    try {
        do %response.SetHeader("Cache-Control","no-store")
        set file=##class(BasketRisk.Setup.Briefing).PageFile()
        if '##class(%File).Exists(file) {
            set %response.Status="503 Service Unavailable"
            set %response.ContentType="text/plain"
            write "The briefing page is not installed. Run scripts/setup_briefing.sh."
            quit
        }
        set stream=##class(%Stream.FileBinary).%New()
        $$$ThrowOnError(stream.LinkToFile(file))
        set %response.ContentType="text/html"
        $$$ThrowOnError(stream.OutputToDevice())
    } catch ex {
        do ..Record(ex.AsStatus())
        set %response.Status="500 Internal Server Error"
        set %response.ContentType="application/json"
        write "{""error"":""internal"",""message"":""internal error""}"
    }
    quit $$$OK
}
```

**Error logging** (lines 71-77, same as `API/Lots.cls` 125-131):

```objectscript
ClassMethod Record(sc As %Status) [ Private ]
{
    try {
        do ##class(%Exception.StatusException).CreateFromStatus(sc).Log()
    } catch ex {
    }
}
```

Differences from the analog:
- The package is generic (D-03): it must not call `BasketRisk.Setup.*` or name CrunchCo. The asset directory is its own constant method, in the style of `PageFile()`.
- The hook itself has no analog; use the sketch in RESEARCH "Code Examples".
- The bundle has non-ASCII bytes: add `NoCharSetConvert=1` and verify the sha256 (the briefing page is pure ASCII and proves nothing here).
- Set `ContentType` on every docs response (the class parameter sends JSON).

### `src/BasketRisk/Docs/Builder.cls` (utility, transform)

**Analog:** the pure reply method plus thin send in `src/BasketRisk/API/Lots.cls`: `NextReply` ("Writes nothing to the device", lines 43-60) and `Send` (134-139).

```objectscript
ClassMethod Send(status As %String, body As %DynamicObject) As %Status
{
    set %response.Status=status
    do body.%ToJSON()
    quit $$$OK
}
```

Shape it as `Build(...)` returning `%Status` with an `Output spec`, using no `%request`/`%response`. Route reading uses `%CSP.REST.ParseUrlMap` (no repository analog; output shape quoted in RESEARCH Q2).

### Install methods for docs, front class, assets and spec (config, file-I/O)

**Analog:** `src/BasketRisk/Setup/Briefing.cls`.

- Parameters (lines 31-38): `FRONTCLASS`, `FRONTPACKAGE`, `FRONTDATABASE = "IRISLOCALDATA"`.
- `EnsureFrontMapping` (lines 74-95): the pattern for a docs package mapping (D-16). Note it is bound to `..#FRONTPACKAGE`; a second package needs a parameter or its own method.

```objectscript
        set $namespace="%SYS"
        if '##class(Config.MapPackages).Exists("SC",package) {
            set props("Database")=database
            set sc=##class(Config.MapPackages).Create("SC",package,.props)
        } else {
            set sc=##class(Config.MapPackages).Get("SC",package,.have)
            if $$$ISERR(sc) return sc
            if $zconvert($get(have("Database")),"U")'=database {
                set sc=$$$ERROR($$$GeneralError,"package mapping "_package_" exists with a different Database: "_$get(have("Database"))_" instead of "_database)
            }
        }
```

- `InstallFront` (lines 116-128): file exists, mapping, check where the package is stored, then compile.

```objectscript
    set sc=..EnsureFrontMapping()
    if $$$ISERR(sc) quit sc
    set want=..FrontDatabaseDirectory(),have=..FrontDirectory()
    if (want="")||(have'=want) quit $$$ERROR($$$GeneralError,"package "_..#FRONTPACKAGE_" is stored in "_have_" instead of "_want)
    set sc=$system.OBJ.Load(source,"ck",.errors)
    if $$$ISERR(sc) quit sc
    if +$get(errors) quit $$$ERROR($$$GeneralError,"the front class did not compile")
```

It loads one file and checks `FRONTCLASS` only (the briefing). `Lots.cls` needs its own load and check, after the docs classes are compiled.

- `PageFile` / `InstallPage` (lines 193-213): destination under `$system.Util.DataDirectory()`, `CreateDirectoryChain`, `CopyFile`, size comparison. Apply to each asset and the spec file.
- Marker lines: `Install` (359-379) and `Fail` (383-387) print `@@X-OK` / `@@X-ERROR <text>` through `##class(BasketRisk.Setup.Production).Out(...)`.

### `src/BasketRisk/Setup/WebApp.cls` (config, CRUD)

**Analog:** itself, lines 14-46. Line 18 `set props("DispatchClass")="BasketRisk.API.Lots"` becomes `"BasketRiskFront.Lots"`.

```objectscript
            set sc=##class(Security.Applications).Get(name,.have)
            if $$$ISERR(sc) return sc
            for i=1:1:$listlength(compare) {
                set property=$list(compare,i)
                if $get(have(property))'=props(property) {
                    set sc=$$$ERROR($$$GeneralError,"web application "_name_" exists with a different "_property_": "_$get(have(property))_" instead of "_props(property))
                    quit
                }
            }
```

D-15 is an exception inside this branch: call `Security.Applications.Modify` only when the stored `DispatchClass` is exactly `BasketRisk.API.Lots` **and** every other compared property matches, and print one line saying so. All other differences remain errors. Check everything before modifying (the loop above stops at the first difference, and `DispatchClass` is second in `compare`). Everything the code needs from namespace `SC` must be gathered before `set $namespace="%SYS"` (comment at line 16). The `Modify` call form is in `Test/LotApiTest.cls` lines 163-169. Update the comments at lines 11-13.

### `src/BasketRisk/Setup/Install.cls` (config, batch)

**Analog:** `Step` (line 75 onward) and the step list at line 22 (`"datamodel,role,front,briefingapp,page,kpi,apiapp,production"`).

```objectscript
    if step="front" {
        set had=##class(%Dictionary.CompiledClass).%ExistsId($parameter(briefing,"FRONTCLASS"))
        set state=$select(had:"recompiled",1:"created")
        quit ##class(BasketRisk.Setup.Briefing).InstallFront(root_"front/Briefing.cls")
    }
    if step="page" {
        set state="copied"
        quit ##class(BasketRisk.Setup.Briefing).InstallPage(root_"web/index.html")
    }
```

New steps (docs classes, Lot front class, assets and spec) go before `apiapp`, so the web application never points at an uncompiled class.

### `src/BasketRisk/Test/DocsTest.cls` and `Test/LotApiTest.cls` (test)

**GET only** (`LotApiTest.cls` 84-104): change line 86 to `"BasketRiskFront.Lots||UrlMap"`. Add the "no route names another class" assertion from `BriefingApiTest.cls` line 48:

```objectscript
        if reader.MoveToAttributeName("Call"),reader.Value[":" set elsewhere=elsewhere+1
```

**Front package** (`BriefingApiTest.cls` 58-73), add the matching test for `Lots`:

```objectscript
    set definition=##class(%Dictionary.ClassDefinition).%OpenId("BasketRiskFront.Briefing")
    do $$$AssertTrue($isobject(definition),"the front class is installed")
    return:'$isobject(definition)
    set methods=""
    for i=1:1:definition.Methods.Count() set methods=methods_$listbuild(definition.Methods.GetAt(i).Name)
    do $$$AssertEquals($listtostring(methods),"Data,Index","only the two route methods")
    do $$$AssertEquals(definition.Properties.Count(),0,"no property")
```

**Web application** (`LotApiTest.cls` 108-135): line 117 asserts the new dispatch class. The existing `NoSuchClass` case must still fail. Add two cases on `TESTAPP` only: old value is rewritten (D-15); old value plus another difference is an error and not rewritten. `ModifyApp`/`DeleteApp` (163-180) refuse any name other than the test application.

**Class header and lifecycle:** `LotApiTest.cls` lines 1-30 (`Extends %UnitTest.TestCase`, `OnBeforeAllTests`/`OnAfterAllTests` cleanup).

No class under `src/BasketRisk/` may extend a docs class if `compile.sh` excludes the package; test the builder by class name.

### `scripts/check_docs.sh` (test)

**Analog:** `scripts/check_ipm.sh` lines 26-68 for the skeleton (`set -uo pipefail`, `--base` validation, `result`/`check`, final `CHECK-X-OK ... checks=<n>` or `CHECK-X-FAIL <names>`, exit 0/1/2) and lines 93-99 for the login on stdin:

```bash
status() { curl -s --max-time 30 -o "$TMP/body" -w '%{http_code}' "$@" || true; }
signed_in() {
  local login="$USER_NAME:$PASSWORD"
  login=${login//\\/\\\\}
  printf 'user = "%s"\n' "${login//\"/\\\"}" | status -K - "$1"
}
```

**Challenge check:** `scripts/check_briefing.sh` lines 491-503 (anonymous and a random unknown user only, never a wrong password for an existing account):

```python
            status, headers, body = get(base + path, login)
            if status != 401:
                diff("auth", where + ".status", 401, status)
            if body:
                diff("auth", where + ".body", "empty", "%d bytes" % len(body))
            challenge = headers.get("WWW-Authenticate") or ""
            if challenge.split()[:1] != ["Basic"]:
                diff("auth", where + ".WWW-Authenticate", "Basic", challenge or "none")
```

**Bytes and no external URL:** `check_page`, lines 532-555 (compare served bytes with the repository file; search for `https?://`). Apply the URL search to the page and `init.js` only, not the vendored bundle. The no-proxy, no-redirect opener is at lines 211-220.

### Headless render check

**Analog:** `scripts/briefing_layout_check.py`: `find_browser` (line 80), `make_front` local pass-through server (121-149), `run_browser` with `--headless=new --dump-dom` and the WSL retry (152-171). With no browser it prints a SKIP line and exits 2. The new pass-through must add the Authorization header and pass the content type on.

### Lot API setup script (config)

**Analog:** `scripts/setup_briefing.sh` lines 25-45 (lock, `docker cp`) and 47-67 (run through `scripts/iris.sh`, require every marker, one `SETUP-...-OK` or `-FAIL` line).

```bash
exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "SETUP-BRIEFING-FAIL could not take /tmp/basketrisk-iris.lock within 600 s"
  exit 2
fi
docker exec -u root "$CONTAINER" rm -rf "$FRONTDIR" || fail "could not remove $FRONTDIR in $CONTAINER"
docker cp src/BasketRiskFront/. "$CONTAINER:$FRONTDIR" || fail "docker cp of src/BasketRiskFront/ failed"
```

### `scripts/compile.sh`

Lines 36-41 refuse a `BasketRiskFront*` argument and lines 62-65 remove it from the copy. Repeat both for `BasketRisk/Docs` if the mapping is needed, and update the header comment (lines 10-11). Note that a `BasketRisk` or `BasketRisk/Docs` directory argument must also not load the excluded classes.

```bash
if ! docker exec -u root "$CONTAINER" rm -rf "$DIR/BasketRiskFront"; then
  echo "compile.sh: could not leave BasketRiskFront out of the copy" >&2
  exit 2
fi
```

### `module.xml` and `scripts/install_app.sh`

`module.xml` lines 24-31. `web/swagger-ui/` and `BasketRiskFront/Lots.cls` already travel with these:

```xml
<FileCopy Name="web/" InstallDirectory="${dataDir}basketrisk-module/web/" />
<FileCopy Name="src/BasketRiskFront/" InstallDirectory="${dataDir}basketrisk-module/front/" />
```

Add a `FileCopy` (not a `Resource`) for the docs sources if mapped, and one for the spec. Extend the header comment (lines 2-8). In `install_app.sh`, lines 37-39 stage only `module.xml`, `src`, `web`; add the spec the same way:

```bash
docker cp web "$SCO_CONTAINER:$STAGE/web" || fail "docker cp of web/ failed"
```

`setup_briefing.sh` also copies all of `web/` to `/tmp/basketrisk-web/`, so the vendored files will be carried there too.

### `scripts/check_ipm.sh`

Line 86 expects `class=BasketRisk.API.Lots`; change to `BasketRiskFront.Lots`. Add front class and mapping checks as at lines 72, 76, 83-84, and update the header list (lines 13-22).

### `scripts/check_demo.sh`

Helpers: `request` (154), `verdict` (165), `expect` (178), `challenged` (187). Add a `check_docs` function and call it with the others (lines 415-420). Update the header's check list.

- 200 cases: as in `check_logins`, `expect lots 200 "$lots" "${LOGIN[@]}"`.
- Anonymous: `challenged lots-anonymous "$lots"`.
- Wrong password only under the existing `caddy` guard (lines 244-256):

```bash
    if [ -n "$caddy" ]; then
      challenged "${pair%% *}-wrong-password" "${pair#* }" -H "@$TMP/wrong"
    else
      echo "check_demo: wrong password not sent, the origin did not answer as Caddy" >&2
      verdict "${pair%% *}-wrong-password" 1 000
    fi
```

- Methods: `check_methods` (275-284), `[[ "$CODE" =~ ^4[0-9][0-9]$ ]]`.

`deploy/Caddyfile` already forwards `/api/SC/basketrisk/v1/*` for GET and HEAD; no change expected.

### `docs/guide.md` and `README.md`

- Guide, "Lot API / Setup" (around lines 143-151): the single `Setup.WebApp.Install()` command must be replaced by the setup script.
- Guide line 278 ("What the sign-in changes in IRIS") is the model for the new paragraph. State the D-19 limits.
- README Bonus Table line 221: `| Community Idea | 4 | Not claimed | |`. It changes only when `/docs` is tested (D-13), with wording the author approves (D-14). `scripts/test_readme.py` covers the README.

## Shared Patterns

| Pattern | Source | Apply to |
|---|---|---|
| Thin REST layer, logic in other classes, fixed error text, status only in the error log | `API/Lots.cls` 1-7, 123-131 | docs component, front class |
| Nothing from the request reaches a file path | `API/Briefing.cls` 13-14; `Setup/Briefing.cls` 191-196 | asset serving |
| Idempotent setup that never rewrites (only exception: D-15) | `Setup/Briefing.cls` 74-95, 134-174 | every setup method |
| `%SYS` switch with `new $namespace` inside `try`, gather values first | `Setup/WebApp.cls` 16-45 | mapping and application code |
| Authentication is the web application's job (password only, `AutheEnabled=32`) | `Setup/WebApp.cls` 19 | no auth code in the docs classes (D-08) |
| `///` class comment that states why the class is where it is and which script compiles it | `src/BasketRiskFront/Briefing.cls` 1-12 | all new classes |
| One marker line per step, scripts require the marker and exit 0/1/2 | `Setup/Briefing.cls` 359-387; `setup_briefing.sh` 52-67 | setup and check scripts |

## No Analog Found

| File | Role | Data Flow | Reason / source to use |
|---|---|---|---|
| `web/swagger-ui/` | vendored asset | file-I/O | No third-party browser code in the repository. Follow RESEARCH section 3 (version, sha512, sha256, LICENSE, NOTICE). `deploy/webgateway/LICENSE` is only a precedent for keeping a licence file beside copied material (it is MIT, not Apache). The research flags the package for a human check before vendoring. |
| Docs page and initializer | component | request-response | No served-from-class HTML or Swagger configuration exists. Follow RESEARCH "Code Examples". |

Also without analog inside otherwise mapped files: the `OnPreDispatch` override and `ParseUrlMap`.

## Metadata

**Analog search scope:** `src/`, `scripts/`, `deploy/`, `docs/`, `module.xml`, `README.md`
**Pattern extraction date:** 2026-12-08
