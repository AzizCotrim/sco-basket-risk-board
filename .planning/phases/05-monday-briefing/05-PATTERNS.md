# Phase 5: Monday Briefing - Pattern Map

**Mapped:** 2026-12-05
**Files analyzed:** 27 new or modified
**Analogs found:** 25 / 27 (2 files have no analog; a few parts of other files also have none, see the end)

File names are Claude's discretion (CONTEXT); they follow the RESEARCH "Recommended Project Structure". All analogs below are git-tracked files at the repo root. Line numbers refer to the current branch `gsd/phase-05-monday-briefing`.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match |
|---|---|---|---|---|
| `src/BasketRisk/Briefing/Supply.cls` | service | transform (read) | `src/BasketRisk/Humidity/Impact.cls` | role-match |
| `src/BasketRisk/Briefing/OnTime.cls` | service | request-response (in-process SCO API) | `src/BasketRisk/Issue/Api.cls` + `Lot/Stock.cls` | partial |
| `src/BasketRisk/Briefing/Expiry.cls` | service | transform (read) | `src/BasketRisk/Lot/Stock.cls` | exact |
| `src/BasketRisk/Briefing/Issues.cls` | service | transform (read) | `src/BasketRisk/Lot/Stock.cls` (`Holds`) | exact |
| `src/BasketRisk/Briefing/Board.cls` | service | transform | `Lot/Packable.cls`, `Humidity/Impact.cls` (`BasketList`) | role-match |
| `src/BasketRisk/Briefing/Data.cls` | service (assembler) | request-response | `Lot/Packable.cls` (`Packable`, `Summary`) | role-match |
| `src/BasketRisk/Briefing/Format.cls` | utility | transform | `Lot/Packable.cls` (`Join`, `Summary`) | partial |
| `src/BasketRisk/API/Briefing.cls` | controller | request-response | `src/BasketRisk/API/Lots.cls` | exact (`/data`); none for file streaming |
| `src/BasketRisk/Setup/Briefing.cls` | config/setup | batch (idempotent) | `Setup/WebApp.cls`, `Setup/DataModel.cls` | exact (web app); partial (KPI, cube, file copy) |
| `src/BasketRisk/Setup/BIViews.cls` | migration | batch (DDL) | `Setup/DataModel.cls` | partial |
| `src/BasketRisk/Lot/Stock.cls` (modify) | service | read | itself | n/a |
| `src/BasketRisk/Humidity/Impact.cls` (modify) | service | read | itself | n/a |
| `src/BasketRisk/Test/BriefingOnTimeTest.cls` | test | unit + integration | `Test/LotRuleTest.cls`, `Test/LotServiceTest.cls` | exact |
| `src/BasketRisk/Test/BriefingSupplyTest.cls` | test | unit + integration | same | exact |
| `src/BasketRisk/Test/BriefingStockIssueTest.cls` | test | unit + integration | `Test/LotServiceTest.cls` | exact |
| `src/BasketRisk/Test/BriefingBoardTest.cls` | test | unit + integration | `Test/LotServiceTest.cls`, `Test/ImpactTest.cls` | exact |
| `src/BasketRisk/Test/BriefingApiTest.cls` (implied by BRF-01) | test | unit | `Test/LotApiTest.cls` | exact |
| `scripts/briefing_oracle.py` | utility (oracle) | batch, file-I/O | `scripts/lot_oracle.py` | exact |
| `scripts/test_briefing_oracle.py` | test | unit | `scripts/test_lot_oracle.py` | exact |
| `data/briefing-expected.json` | test fixture | file-I/O | `data/lot-expected.json` | exact |
| `scripts/setup_briefing.sh` | config script | batch | `scripts/setup_zones.sh` | exact |
| `scripts/check_briefing.sh` | test script | batch, request-response | `scripts/check_lots.sh` | exact |
| `docs/openapi.json` (modify) | config/doc | n/a | itself | exact |
| `scripts/check_openapi.py` (modify if briefing bodies are checked) | utility | file-I/O | itself | exact |
| `README.md` (modify) | doc | n/a | its "Lot API" section (lines 148-260) | exact |
| `web/index.html` | component (page) | request-response | none | none |
| `powerbi/*.pbit`, screenshots | report artifact | batch | none | none (manual, author) |

## Pattern Assignments

### Service classes: `Briefing/Supply.cls`, `Expiry.cls`, `Issues.cls`, `Board.cls`, `Data.cls`

**Analogs:** `src/BasketRisk/Lot/Stock.cls`, `src/BasketRisk/Lot/Packable.cls`, `src/BasketRisk/Humidity/Impact.cls`

**Class header convention** (`Lot/Stock.cls` lines 1-8): `Extends %RegisteredObject`, a `///` block naming the decisions (D-xx) implemented, and the statement "Every query is bound, never concatenated. Every method only reads. A failed read is always an error". There are no imports; classes are called with `##class(BasketRisk...)`.

**Signature convention:** `ClassMethod X(<inputs, no defaults>, Output result, Output kind) As %Status`. The caller passes today, window, prefix and board explicitly, so tests can inject them. Outputs are `""` on error (`Packable.cls` lines 39-77):

```objectscript
    set (result,kind)=""
    if '##class(BasketRisk.Humidity.Weather).ValidToday($get(today)) quit $$$ERROR($$$GeneralError,"today is not a real date (yyyy-mm-dd): "_$get(today))
    if '##class(BasketRisk.Lot.Stock).ValidWindow($get(windowDays)) quit $$$ERROR($$$GeneralError,"the expiry window must be 1 to 999 days: "_$get(windowDays))
```

**Core bound SQL read loop** (`Lot/Stock.cls` `ItemLots`, lines 210-243). Prepare, check `sc`, loop, check `%SQLCODE<0`, refuse untrustworthy rows with `return`, and assign the output only at the end:

```objectscript
    set lots=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT ... FROM SC_Data.ProductInventory p LEFT OUTER JOIN ... WHERE p.productId = ? AND p.quantity > ? ORDER BY p.expirationDate, p.uid")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(item,0)
    set soft=..Soft(item),found=[]
    while rs.%Next() {
        set uid=rs.%Get("uid"),expires=rs.%Get("expirationDate"),zone=rs.%Get("zoneId")
        if '##class(BasketRisk.Humidity.Weather).ValidToday($extract(expires,1,10)) return $$$ERROR($$$GeneralError,"lot "_uid_" has no readable expirationDate: "_expires)
        ...
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"lot SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    set lots=found
```

Inside a `while` or `for` block use `return`, not `quit`, to leave the method with an error.

**Typed JSON building** (`Packable.cls` lines 113-125). Always give the type; `""` becomes null explicitly:

```objectscript
    set body={}
    do body.%Set("basket",basket,"string")
    do body.%Set("name",name,$select(name="":"null",1:"string"))
    do body.%Set("packable",packable,"number")
    do body.%Set("components",components)
```

**Server-written sentence** (`Packable.cls` lines 134-140, `Summary`): a pure public class method with its own unit test. Copy this shape for the "This week" sentences.

```objectscript
    set text=basket_": "_packable_" packable today, limited by "_..Join(limiting,", ")
    if including>packable set text=text_"; "_including_" if lots held in "_..Join(zones,"/")_" are cleared"
    if 'complete set text=text_" (humidity board incomplete: check again before shipping)"
```

`Join` is `[ Private ]` (lines 264-272); `Briefing/Format.cls` needs its own or a public one.

**Deterministic ordering** (`Impact.cls` `BasketList`, lines 123-151): sort by a local array with negated count as first subscript and the code as last key, then `$order`. Use it for the D-22, D-26, D-41 and D-43 orders. For the on-time view compare exact fractions (RESEARCH Pattern 3), not rounded values.

```objectscript
        set sorted(-count,basket)=count
```

**Reuse, do not copy:**

| Need | Call |
|---|---|
| Packable, held, used lots | `##class(BasketRisk.Lot.Packable).Packable(basket,today,windowDays,uidPrefix,boardComplete,boardHour,.result,.kind,boardSource)` (line 70) |
| Expiry class | `##class(BasketRisk.Lot.Stock).Reason(expires,today,windowDays,.days)` (lines 85-89) |
| Missing zone link | `##class(BasketRisk.Humidity.Exposure).CheckLinks(.unlinked)`; `unlinked>0` selects the zone-link fix line (`Packable.cls` lines 78-83) |
| Holds and second board read | `Stock.Holds` (line 134), `Stock.HoldsAndBoard` (line 170) |
| Board read | `##class(BasketRisk.Humidity.BoardState).Read(##class(BasketRisk.Lot.Stock).#SERVICE,.complete,.hour)`, then `Stock.ValidBoard` |
| Board JSON | `Stock.BoardObject(complete,hour)` (lines 73-79) |
| Issue prefix | `##class(BasketRisk.Issue.Operation).#UIDPREFIX` |

**Open issues rule** (`Stock.cls` line 149): compare in ObjectScript, never `status <> 'closed'` in SQL.

```objectscript
            if rows.%Get("status")'="closed" set found(zone)=..Level(rows.%Get("issueData"),rows.%Get("severity"))
```

`Level` is `[ Private ]` (line 188); take humidity levels from `holds(zone)`.

---

### Modify `src/BasketRisk/Lot/Stock.cls` (public settings reader)

Current `Context` (lines 26-42) reads settings and board in one all-or-nothing call; `Setting` (lines 45-53) is `[ Private ]`.

```objectscript
    set prod=##class(Ens.Config.Production).%OpenId(##class(BasketRisk.Setup.Production).#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"Production "_##class(BasketRisk.Setup.Production).#PRODUCTION_" not found")
    set sc=..Setting(prod,..#SERVICE,"Today",.day)
    ...
    set sc=..Setting(prod,"BasketRisk.Issue.Operation","ExpiryWindowDays",.window)
    ...
    set sc=##class(BasketRisk.Humidity.BoardState).Read(..#SERVICE,.complete,.hour)
```

Extract a public reader for today, window, `OrderWindowDays` and prefix; `Context` calls it and keeps its signature and behaviour (`API.Lots`, `check_lots.sh` and tests depend on it).

### Modify `src/BasketRisk/Humidity/Impact.cls` (public order rule, D-21)

`Orders` (lines 101-120) is `[ Private ]`; `Chain` computes the window end at line 33 and calls it at line 48.

```objectscript
    set windowEnd=$zdate($zdateh(today,3)+windowDays,3)_" 00:00:00"
    ...
    set sc=statement.%Prepare("SELECT o.uid, o.customerId, o.requestedDeliveryDate, l.productId FROM SC_Data.SalesOrder o JOIN SC_Data.SalesOrderLine l ON l.salesOrderId = o.uid WHERE o.orderStatus = ? AND o.requestedDeliveryDate < ?")
    set rs=statement.%Execute("OPEN",windowEnd)
```

Expose one public method (window end plus basket set) used by both `Chain` and the briefing. `OrderList` / `StoreList` (lines 156-201, private) already produce stores with order count and earliest date for D-25. `Test/ImpactTest.cls` must stay green.

---

### `src/BasketRisk/Briefing/OnTime.cls` (service, in-process SCO API)

**Analog for calling SCO `*Impl` classes:** `src/BasketRisk/Issue/Api.cls` lines 25-37. Fresh `%request` and `%response` stubs per call:

```objectscript
    new %request,%response
    set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
    set code=""
    set result=##class(SC.Core.API.Data.IssueApiImpl).CreateIssue(body)
    if '$isobject(result) {
        set code=201
        quit {}.%FromJSON(result)
    }
    set code=+%response.Status
```

Note that SCO may answer with a string or an object; handle both. The KPI call is `SC.Core.API.KPI.KpiApiImpl.GetKpiValue` (RESEARCH Pattern 3, which also lists the six guards). Wrap it in `try` (`<DIVIDE>`). The envelope for a saved KPI is unproven: spike first. Make the KPI name and the parsed answer injectable, like `uidPrefix` and `boardSource` in the lot services, so fake answers can be unit tested.

---

### `src/BasketRisk/API/Briefing.cls` (controller, request-response)

**Analog:** `src/BasketRisk/API/Lots.cls`

**Header, parameters, routes** (lines 1-21):

```objectscript
Class BasketRisk.API.Lots Extends %CSP.REST
{

Parameter CONTENTTYPE = "application/json";

Parameter CHARSET = "utf-8";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/lots/next" Method="GET" Call="Next"/>
  <Route Url="/baskets/:id/packable" Method="GET" Call="Packable"/>
</Routes>
}
```

Routes here: `GET /index.html`, `GET /data`. The `/index.html` route must not be forced to the JSON content type.

**Thin handler with error handling** (`Next`, lines 24-42):

```objectscript
    set (status,body)=""
    try {
        ...
        if $$$ISOK(sc) {
            ...
        } else {
            do ..Record(sc)
            do ..Problem("","item",.status,.body)
        }
    } catch ex {
        do ..Record(ex.AsStatus())
        do ..Problem("","item",.status,.body)
    }
    quit ..Send(status,body)
```

**Fixed error body, log, send** (lines 102-140): the internal error is `{"error":"internal","message":"internal error"}` with `500 Internal Server Error`; status text goes only to the application error log.

```objectscript
ClassMethod Record(sc As %Status) [ Private ]
{
    try {
        do ##class(%Exception.StatusException).CreateFromStatus(sc).Log()
    } catch ex {
    }
}

ClassMethod Send(status As %String, body As %DynamicObject) As %Status
{
    set %response.Status=status
    do body.%ToJSON()
    quit $$$OK
}
```

**Testable reply split** (`NextReply`, lines 45-60): a public method that returns status and body and writes nothing to the device.

No analog for streaming the HTML file: use RESEARCH "Serving the file". For reading a file with `%Stream.FileCharacter`, see `Setup/ZoneData.cls` lines 158-170.

---

### `src/BasketRisk/Setup/Briefing.cls` (setup, idempotent)

**Analog 1, web application:** `src/BasketRisk/Setup/WebApp.cls` lines 14-46.

```objectscript
    set props("NameSpace")="SC"
    set props("DispatchClass")="BasketRisk.API.Lots"
    set props("AutheEnabled")=32
    set props("Enabled")=1
    set props("MatchRoles")="SC_SC_API_RO:SC_SC_Dictionary_Select"
    set compare=$listbuild("NameSpace","DispatchClass","AutheEnabled","Enabled","MatchRoles")
    new $namespace
    set sc=$$$OK
    try {
        set $namespace="%SYS"
        if '##class(Security.Applications).Exists(name) {
            set props("Type")=2
            set props("CookiePath")=name_"/"
            set props("Description")="BasketRisk Lot API (read only)"
            set sc=##class(Security.Applications).Create(name,.props)
        } else {
            set sc=##class(Security.Applications).Get(name,.have)
            if $$$ISERR(sc) return sc
            for i=1:1:$listlength(compare) {
                set property=$list(compare,i)
                if $get(have(property))'=props(property) {
                    set sc=$$$ERROR($$$GeneralError,"web application "_name_" exists with a different "_property_": "_$get(have(property))_" instead of "_props(property))
                    quit
                }
            }
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
```

Differences for Phase 5: new application, `ServeFiles=0` (set and compared), `MatchRoles` includes the new `%DB_SC:R` role (D-47). Verify the multi-entry text form returned by `Get`. The role creation has no analog (Phase 4 created none); apply the same exists / compare / never rewrite shape. D-47: the first task proves it; if it is not enough, ask the author. Leave `Setup/WebApp.cls` untouched.

**Analog 2, marker line** (`WebApp.cls` lines 50-59):

```objectscript
    if $$$ISOK(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@WEBAPP-OK "_..#NAME)
    } else {
        do ##class(BasketRisk.Setup.Production).Out("@@WEBAPP-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
    }
```

**Analog 3, create-if-absent then verify** (KPI definition): `Setup/DataModel.cls` `Install` lines 63-90 (check, `Ensure`, `Verify`, one `@@DATAMODEL-OK created=<n>` line); `Ensure` from line 109, `Verify` from line 135. The KPI definition values are exactly RESEARCH Pattern 1; do not change them.

### `src/BasketRisk/Setup/BIViews.cls` (DDL)

Partial analog only (`Setup/DataModel.cls` for the idempotent `Install` and marker line). No view or `SqlProc` exists in the repo. Use RESEARCH Pattern 8. The today `SqlProc` must read the same settings reader as the page and raise on failure.

---

### Tests: `src/BasketRisk/Test/Briefing*Test.cls`

**Pure unit analog:** `Test/LotRuleTest.cls` lines 1-40.

```objectscript
Class BasketRisk.Test.LotRuleTest Extends %UnitTest.TestCase
{

Parameter TODAY = "2026-12-11";

Method TestDayBoundaries()
{
    do ..Check("2026-12-10 23:59:59",21,"expired",-1)
```

**Integration analog:** `Test/LotServiceTest.cls`
- lines 13-60: `KEYFILE = "/tmp/basketrisk-data/lot-expected.json"`, test prefix `BasketRisk-test-lots-`, `OnBeforeAllTests` / `OnAfterAllTests` clean up, and a transaction guard:

```objectscript
Method OnAfterOneTest(testname As %String) As %Status
{
    while $tlevel>..Level {
        trollback 1
    }
    quit $$$OK
}
```

- helpers at lines 793-870 (`Key`, `Board`, `Case`, `StateA`, `Clean`) and 1040 (`Change`, to alter a live row inside a transaction that is rolled back; use for missing date / line / PO and zero stock cases).
- Never touch the real humidity issues or delete the real KPI.

**API and web app analog:** `Test/LotApiTest.cls`: `TestUrlMapGetOnly` (reads the compiled UrlMap, asserts all GET), `TestWebAppIdempotent` (Ensure twice, then a test application altered and reported), helpers `ReadApp` / `ModifyApp` / `DeleteApp` (lines 154-190). The only application a test changes or deletes is a `-test` one.

---

### `scripts/briefing_oracle.py` (oracle)

**Analog:** `scripts/lot_oracle.py`. Stdlib only, shares no code with IRIS, `dump` and `key` subcommands, `--out` or `--check`.

```python
TABLES = {
    "LOT": (4, "SELECT uid, productId, quantity, expirationDate FROM SC_Data.ProductInventory ORDER BY uid"),
    ...
}
DUMP_LINE = re.compile(r"^(?:[A-Za-z0-9%]+>)*(@@(?:LOT|PRODUCT|BOM|LINK|ZONE|DONE)\t.*)$")

def dump_statement(tag):
    fields, select = TABLES[tag]
    row = ",$char(9),".join("r.%%GetData(%d)" % n for n in range(1, fields + 1))
    return ('set s=##class(%%SQL.Statement).%%New(1),sc=s.%%Prepare("%s"),r=s.%%Execute() '
            'while r.%%Next() { write !,"@@%s",$char(9),%s } '
            'write !,"@@DONE",$char(9),"%s",$char(9),r.%%SQLCODE,!' % (select, tag, row, tag))
```

Also copy: `dump` (requires SQLCODE 100 and at least one row per table; note that `SC_Data.Issue` or other tables may need an explicit decision on emptiness), `read_dump`, `load_module` (reuse `lot_oracle` functions such as `classify`, `holds_from`, `state_a_holds`, `packable_result` by loading the sibling oracle), `sha256` inputs block, and the `--check` path through `humidity_oracle.compare` ending in `LOT-ORACLE-MATCH` (use a BRIEFING marker). The docstring lists each rule by D-number. Use `decimal` `ROUND_HALF_UP` for percentages. Commit the key alone, before service code (see commit `4f1677a`).

### `scripts/test_briefing_oracle.py`

**Analog:** `scripts/test_lot_oracle.py` lines 1-90: `load_oracle()` through `importlib`, synthetic row builders (`lot`, `product`, `bom`), `PureCase.setUpClass`, boundary test classes, command line run in a temporary directory. Run with `python3 -I`.

### `scripts/setup_briefing.sh`

**Analog:** `scripts/setup_zones.sh` (whole file).

```bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
fail() { echo "SETUP-ZONES-FAIL $*"; exit 1; }
exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then ... exit 2; fi
docker exec -u root "$CONTAINER" mkdir -p "$DATADIR" || fail "..."
docker cp data/. "$CONTAINER:$DATADIR" || fail "docker cp of data/ failed"
out=$(bash scripts/iris.sh 'do ##class(...).Install()' ...) || rc=$?
printf '%s\n' "$out"
links=$(sed -n '/^@@LOTZONE-OK /p' <<<"$out")
```

It never compiles, is safe to rerun, ends with `SETUP-BRIEFING-OK ...` or `SETUP-BRIEFING-FAIL <reason>`. The web file copy is `docker cp web/. <container>:/tmp/basketrisk-web/` followed by a setup method that copies into `/external/dur/`. `iris.sh` takes one ObjectScript command per line.

### `scripts/check_briefing.sh`

**Analog:** `scripts/check_lots.sh` (bash wrapper with an embedded `python3 -I` heredoc).

- header comment documents options, checks, output and exit codes (lines 1-35); `set -uo pipefail`, `--key` / `--base`, credentials from `BASKETRISK_API_USER` / `BASKETRISK_API_PASSWORD`, never printed;
- reusable Python helpers: `diff`, `differences` (line 90), `quoted` (126), `run` (133), `iris` (140), `http` (149);
- state A precondition through `##class(BasketRisk.Lot.Stock).PrintContext()` and `Stop` giving exit 2;
- `Print*` class methods emitting `@@...` marker lines for the service layer (analog `Packable.Print`, lines 144-153);
- final lines:

```python
    if diffs:
        print("CHECK-LOTS-FAIL")
        for line in diffs:
            print(line)
        return 1
    print("CHECK-LOTS-OK cases=%d" % len(cases))
```

- auth block: anonymous and an unknown user only, never a wrong password for an existing user:

```python
        for who, credentials in (("anonymous", None), ("unknownUser", (NO_SUCH_USER, "x"))):
            status, _ = http(path, params, credentials)
            if status != 401:
                diff("auth", "%s.%s" % (name, who), 401, status)
```

New for Phase 5: `http` returns only status and body, so add header capture to assert `WWW-Authenticate: Basic` and an empty body on anonymous requests.

### `docs/openapi.json` and `scripts/check_openapi.py`

Same structure as the existing paths (`operationId`, `summary`, `responses` with `$ref` schemas, 401 "No valid credentials. The body is empty.", `basicAuth`). The briefing base path differs, so give its paths their own `servers` entry. `check_openapi.py` hardcodes `PATHS = {"next": ..., "packable": ...}` and reads `cases` from the key; extend it only if the briefing key is checked against schemas. Every property must be listed as required.

### `README.md`

Copy the "Lot API" section shape (lines 148-260): purpose, Setup (command and marker output), Rules, Try it (real outputs), Check. Add Power BI connection steps (D-34).

## Shared Patterns

### Read-only and bound SQL
**Source:** `Lot/Stock.cls` lines 1-8 and 210-243. **Apply to:** all `Briefing/*` classes. Constant SQL with `?`; check `%Prepare` status and `%SQLCODE<0`.

### Failure is never zero (D-29, D-38)
**Source:** `Lot/Stock.cls` `Context` (outputs `""` on error) and `API/Lots.cls` lines 24-42. **Apply to:** `Briefing/Data.cls`: one `try` per block, log with the `Record` shape, send `state: "unavailable"` plus a fixed fix line (UI-SPEC "Fix lines", lines 350-363 of `05-UI-SPEC.md`).

### Injectable context for tests
**Source:** `Packable.Packable` signature (line 70). **Apply to:** every briefing service: today, windows, prefix, board, board source and KPI name are parameters.

### Marker lines and script exit codes
**Source:** `Setup/WebApp.cls` lines 50-59, `scripts/iris.sh`, `scripts/setup_zones.sh`. `@@<NAME>-OK` / `@@<NAME>-ERROR`; output through `##class(BasketRisk.Setup.Production).Out` (`Setup/Production.cls` line 262).

### Compile and test
`bash scripts/compile.sh` then `bash scripts/run_tests.sh Briefing<Name>Test`. `run_tests.sh` copies `data/` to `/tmp/basketrisk-data/`. It does not copy `web/`.

### Authentication
**Source:** `Setup/WebApp.cls` (`AutheEnabled=32`). No auth code in classes; the web application does it (`API/Lots.cls` lines 1-2).

## No Analog Found

| File / part | Role | Data Flow | Reason and source to use |
|---|---|---|---|
| `web/index.html` | component | request-response | No HTML, CSS or JavaScript in the repo. Use `05-UI-SPEC.md` (the contract) and D-27: one file, no external request, `textContent` only, ASCII with escapes |
| `powerbi/*.pbit`, screenshots | report | batch | No BI artifact. Human task; RESEARCH Pattern 8, UI-SPEC "Power BI Report" |
| SQL views and `SqlProc` (inside `Setup/BIViews.cls`) | migration | batch | None in `src/`. RESEARCH Pattern 8 (A6 unproven) |
| KPI definition create, `%BuildCube`, role creation, HTML file serving | setup / controller parts | batch / file-I/O | No cube, KPI or role code exists. RESEARCH Patterns 1, 2, 6 and Code Examples; read the Workbench `kpi` and `cube` skills first |

## Metadata

**Analog search scope:** `src/BasketRisk/`, `scripts/`, `docs/`, `README.md`
**Strong analogs read:** `Setup/WebApp.cls`, `API/Lots.cls`, `Lot/Stock.cls`, `Lot/Packable.cls`, `Humidity/Impact.cls`, `scripts/lot_oracle.py` (first part), `scripts/check_lots.sh`, `scripts/setup_zones.sh`; targeted parts of tests, `Issue/Api.cls`, `Setup/DataModel.cls`
**Pattern extraction date:** 2026-12-05
