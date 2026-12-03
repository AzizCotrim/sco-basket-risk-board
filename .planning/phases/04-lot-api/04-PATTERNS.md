# Phase 4: Lot API - Pattern Map

**Mapped:** 2026-12-03
**Files analyzed:** 26 new or modified (table rows) (names of new files follow RESEARCH "Recommended Project Structure"; they are discretion)
**Analogs found:** 24 / 26

Decisions D-35 to D-37 settle research Open Questions 1 to 3: every status other than `closed` (empty included) holds; `usedLots` is empty when `packable` is 0; a known item is a BOM component with a `Product` record (no lot at all gives 200 `lot: null`).

Order (D-33): WR-03, WR-01, WR-05 first; then the oracle key committed alone; then lot code.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match |
|---|---|---|---|---|
| `src/BasketRisk/Humidity/Exposure.cls` (mod: WR-03 `CheckLinks`, WR-05) | service | CRUD (read) | itself | exact |
| `src/BasketRisk/Humidity/Impact.cls` (mod: WR-05) | service | CRUD (read) | itself | exact |
| `src/BasketRisk/Humidity/Process.cls` (mod: WR-03, WR-01) | service (BP) | event-driven | itself | exact |
| `src/BasketRisk/Humidity/Service.cls` (mod: WR-01, `ExpiryWindowDays`) | service (BS) | event-driven | itself | exact |
| `src/BasketRisk/Humidity/SampleResponse.cls` (new) | model | event-driven | `src/BasketRisk/Issue/Response.cls` | exact |
| `src/BasketRisk/Setup/Production.cls` (mod: window default) | config | CRUD | itself | exact |
| `src/BasketRisk/Lot/Context.cls` (new) | utility | request-response | `Setup/Production.cls` + `Humidity/Weather.cls` `ValidToday` | partial |
| `src/BasketRisk/Lot/Stock.cls` (new) | service | CRUD (read) | `Humidity/Exposure.cls`, `Humidity/Impact.cls` | exact |
| `src/BasketRisk/Lot/Next.cls` (new) | service | request-response | `Humidity/Impact.cls` | role-match |
| `src/BasketRisk/Lot/Packable.cls` (new) | service | transform | `Humidity/Impact.cls` | role-match |
| `src/BasketRisk/API/Lots.cls` (new) | route/controller | request-response | none (`%CSP.REST`) | none |
| `src/BasketRisk/Setup/WebApp.cls` (new) | config/setup | CRUD | `Setup/SSL.cls` | exact |
| `src/BasketRisk/TestSupport/*Probe.cls` (new, WR-01) | test double | event-driven | `TestSupport/ServiceProbe.cls` | exact |
| `src/BasketRisk/Test/LotRuleTest.cls` (new) | test | transform | `Test/ServiceTest.cls` (pure) | role-match |
| `src/BasketRisk/Test/LotServiceTest.cls` (new) | test | CRUD | `Test/ImpactTest.cls`, `Test/IssueTest.cls` | exact |
| `src/BasketRisk/Test/LotApiTest.cls` (new) | test | request-response | `Test/ServiceTest.cls`, `Test/IssueTest.cls` | partial |
| `src/BasketRisk/Test/PipelineTest.cls` (mod) | test | event-driven | itself | exact |
| `src/BasketRisk/Test/ZoneTest.cls` and/or `MissingReadingTest.cls` (mod: WR-03) | test | event-driven | themselves | exact |
| `src/BasketRisk/Test/ServiceTest.cls` (mod: WR-01, window setting) | test | event-driven | itself, `MissingReadingTest.cls` | exact |
| `scripts/lot_oracle.py` (new) | utility | batch / file-I/O | `scripts/zone_oracle.py` | exact |
| `scripts/test_lot_oracle.py` (new) | test | file-I/O | `scripts/test_zone_oracle.py` | exact |
| `scripts/check_lots.sh` (new) | utility (check) | batch | `scripts/check_humidity.sh` | exact |
| `data/lot-expected.json` (new, generated) | config (answer key) | file-I/O | `data/zone-expected.json` | exact |
| `docs/openapi.json` (new, cut first per D-34) | config | - | none | none |
| `README.md` (mod: "Lot API" section) | docs | - | its "Zones and impact" and "Check" sections | exact |
| `.planning/phases/03-zones-and-impact/03-REVIEW-DISPOSITION.md` (mod) | docs | - | itself | exact |

---

## Pattern Assignments

### `Lot/Stock.cls`, `Lot/Next.cls`, `Lot/Packable.cls` (service)

**Analog:** `src/BasketRisk/Humidity/Impact.cls`. All extend `%RegisteredObject`; no `Include` is needed.

**Class doc** (lines 1-7): states the decision ids and that the REST layer holds no business rule.

**Service contract** (lines 26-34, 51-67): clear output first, validate, bound reads, assign output only on success.
```objectscript
ClassMethod Chain(zoneId As %String, today As %String, windowDays As %Integer, Output chain As %DynamicObject) As %Status
{
    set chain=""
    if '##class(BasketRisk.Humidity.Weather).ValidToday(today) quit $$$ERROR($$$GeneralError,"today is not a real date (yyyy-mm-dd): "_today)
    if ($get(windowDays)'?1.3N)||(+$get(windowDays)=0) quit $$$ERROR($$$GeneralError,"the order window must be 1 to 999 days: "_$get(windowDays))
    set sc=..ZoneUid(zoneId,.zone)
    if $$$ISERR(sc) quit sc
    ...
    set result={}
    do result.%Set("zone",zone,"string")
    do result.%Set("windowDays",+windowDays,"number")
    ...
    set chain=result
    quit $$$OK
}
```

**Resolve the stored id, then use only that** (lines 70-82). Use for item and basket ids; add a length bound before the query (RESEARCH Pitfall 2).
```objectscript
ClassMethod ZoneUid(zoneId As %String, Output zone As %String) As %Status [ Private ]
{
    set zone=""
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT uid FROM SC_Data.BasketRiskZone WHERE uid = ?")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(zoneId)
    set found=rs.%Next()
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"zone SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if 'found quit $$$ERROR($$$GeneralError,"unknown zone: "_zoneId)
    set zone=rs.%Get("uid")
    quit $$$OK
}
```

**Deterministic ordering of lists** (lines 123-152, `BasketList`): `sorted(-count,id)` local array walked with `$order`, pushed into a `%DynamicArray`. Same technique for component and `limitingComponents` ordering.

**Lot read loop** from `src/BasketRisk/Humidity/Exposure.cls` lines 33-49:
```objectscript
    set statement=##class(%SQL.Statement).%New()
    set sc=statement.%Prepare("SELECT l.uid, ... ORDER BY l.expirationDate, l.uid")
    if $$$ISERR(sc) quit sc
    set rs=statement.%Execute(...)
    while rs.%Next() {
        set lot={}
        do lot.%Set("uid",rs.%Get("uid"),"string")
        do lot.%Set("quantity",+rs.%Get("quantity"),"number")
        do lots.%Push(lot)
    }
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"ExposedLots SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
```
Do not call `ExposedLots` for the Lot API: it filters out expired and non-soft lots, which the API must list. Use the LEFT OUTER JOIN query in RESEARCH "Code Examples".

**Soft list** (single source): `Exposure.cls` line 12, `Parameter SOFTPRODUCTS = "PART001,PART003,PART004,PART005,PART006";`. Membership test as in `Setup/LotZone.cls` `Place`:
```objectscript
    set soft=","_##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS_","
    ... if (soft[(","_item_",")) ...
```
`Place` also shows the fail-loud rule for an empty `expirationDate`.

**Holds from the SCO issue:** read `SC_Data.Issue` by bound `uid = prefix_zoneId` with the same statement pattern. Prefix comes in as an argument (real value `##class(BasketRisk.Issue.Operation).#UIDPREFIX`), like `Operation.Apply` ("no defaults on purpose: the caller says which issues it owns"). `issueData` parsing: see `Setup/Production.cls` `IssuePeakTail` (lines 364-382), which reads a stream or string and uses `{}.%FromJSON` inside `try`:
```objectscript
        if $isobject(data) set data=data.Read(32000)
        if data'="" {
            set obj={}.%FromJSON(data)
```
Per RESEARCH Pattern 4, a missing or unparsable level never removes the hold. Do not use `BasketRisk.Issue.Api.Get` (it stubs `%request`/`%response`).

**Do not name a rule class `*.Service`** (interop suffix convention).

---

### `Lot/Context.cls` (utility: today, window, uid prefix)

**Analogs:** `src/BasketRisk/Setup/Production.cls` and `Humidity/Weather.cls`.

Opening the production (`Production.cls` lines 61-62), with `Parameter PRODUCTION` at line 13:
```objectscript
    set prod=##class(Ens.Config.Production).%OpenId(..#PRODUCTION)
    if '$isobject(prod) quit $$$ERROR($$$GeneralError,"Production "_..#PRODUCTION_" not found")
```
Then `prod.FindItemByConfigName("BasketRisk.Humidity.Service")` and `item.GetModifiedSetting(name,.value)` (no repo analog for the latter; RESEARCH Pattern 7). `FindSetting` (lines 106-113) alone misses defaults.

Date validation: `##class(BasketRisk.Humidity.Weather).ValidToday(today)` (`Weather.cls` lines 163-167). Invalid or missing value is an error, never a fallback.

---

### `Humidity/Service.cls` and `Setup/Production.cls` (window setting, D-05)

**Settings declaration** (`Service.cls` line 24 and line 33):
```objectscript
Parameter SETTINGS = "Today:Basic,ReplayUntil:Basic,LivePollSeconds:Basic,SSLConfig:Basic,TargetConfigName:Basic";

/// "Today" as yyyy-mm-dd: the business date. ...
Property Today As %String [ InitialExpression = "2026-12-11" ];
```
**Default** (`Production.cls` line 36): add `$listbuild("Host","ExpiryWindowDays","21")` to the Service list, and extend the `Defaults` doc comment (lines 30-32), which says only author-decided values appear.

`Test/ServiceTest.cls` `TestReplayUntilIsASetting` (lines 56-72) is the template for pinning the new setting and its compiled `InitialExpression`.

---

### `Setup/WebApp.cls` (setup, idempotent)

**Analog:** `src/BasketRisk/Setup/SSL.cls` lines 14-36 (the whole method):
```objectscript
ClassMethod Ensure(name As %String = "BasketRisk.OpenMeteo") As %Status
{
    new $namespace
    set sc=$$$OK
    try {
        set $namespace="%SYS"
        if ##class(Security.SSLConfigs).Exists(name) {
            set sc=##class(Security.SSLConfigs).Get(name,.have)
            if $$$ISERR(sc) return sc
            if $get(have("VerifyPeer"))'=1 return $$$ERROR($$$GeneralError,"TLS config "_name_" exists but does not verify the peer")
            return $$$OK
        }
        set props("Description")="BasketRisk Open-Meteo client"
        ...
        set sc=##class(Security.SSLConfigs).Create(name,.props)
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
}
```
Replace with `Security.Applications` and the properties in RESEARCH "Web application". Mismatch on an existing app is an error, not a rewrite.

**Marker line** (`Setup/Production.cls` lines 136-145 and 261-263): print `@@WEBAPP-OK` / `@@WEBAPP-ERROR <text>` because `scripts/iris.sh` drops the returned status. `Out` is `write !,text,!`. Print after `$namespace` is restored or call it with the class loaded in `SC` (`Out` is a `SC` class, so it is not callable while in `%SYS`).

---

### `API/Lots.cls` (route, request-response)

**No repo analog.** Use RESEARCH "REST class shape" and Pitfall 3. Project habits that still apply:
- `try/catch` that turns an exception into a result, as `Issue/Operation.cls` `Apply`:
```objectscript
    try {
        do ..Run(req,resp,$get(uidPrefix),$get(source),$get(windowDays))
    } catch ex {
        do ..Fail(resp,"exception: "_ex.DisplayString())
    }
```
Unlike this, the HTTP body for a 500 must be generic (no exception text).
- No rule in this class; GET routes only.

---

### `Humidity/Exposure.cls` + `Humidity/Impact.cls` (WR-05, WR-03)

Current fixed placeholders to replace with `productId %INLIST ?` bound to `$listfromstring(...#SOFTPRODUCTS)`:

`Exposure.cls` lines 35 and 37:
```objectscript
... WHERE z.zoneId = ? AND l.productId IN (?,?,?,?,?) AND l.quantity > ? AND l.expirationDate >= ? ...
set rs=statement.%Execute(zoneId,$piece(..#SOFTPRODUCTS,",",1),...,$piece(..#SOFTPRODUCTS,",",5),0,refDate_" 00:00:00")
```
`Impact.cls` lines 88-92:
```objectscript
    set soft=##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS
    ...
    set sc=statement.%Prepare("SELECT productId, itemId FROM SC_Data.BOM WHERE itemId IN (?,?,?,?,?)")
    set rs=statement.%Execute($piece(soft,",",1),$piece(soft,",",2),$piece(soft,",",3),$piece(soft,",",4),$piece(soft,",",5))
```
Keep the `Parameter SOFTPRODUCTS` line textually unchanged: `zone_oracle.read_soft_items` parses it by regex.

`CheckLinks()` (WR-03) goes in `Exposure`, with the query in RESEARCH Pattern 10, the same statement and SQLCODE shape as above, and a message naming `scripts/setup_zones.sh`. `COUNT(*)` reading idiom: `Setup/LotZone.cls` `Summary`:
```objectscript
    if (total.%SQLCODE<0)||'total.%Next() quit $$$ERROR($$$GeneralError,"lot zone count SQLCODE "_total.%SQLCODE_" "_total.%Message)
```

---

### `Humidity/Process.cls` (WR-03, WR-01)

**Preflight, where WR-03 hooks in** (lines 97-100; call `CheckLinks` here, not in `ZoneInputsFrom`). Note `inputs` must be 0 on error, as `ZoneInputsFrom` guarantees (lines 109-110, 127-131):
```objectscript
ClassMethod ZoneInputs(hour As %String, mode As %String, Output inputs) As %Status
{
    quit ..ZoneInputsFrom(##class(BasketRisk.Humidity.Zones).List(),hour,mode,.inputs)
}
```
**Failure already stops before reset and steps** (lines 55-59): `$$$LOGERROR` then `quit sc`.

**Places that must set `Pending`** (lines 76-92): `Step` error (77-78, `continue`), Operation call failure (89-90), `MarkApplied` failure (85-86). Line 54 creates `pResponse` as `Ens.Response`.

**Early return to change in `Step`** (lines 142-143), and the request construction to reuse (lines 162-175):
```objectscript
    // an hour that is not later than the last one changes nothing (Pitfall 6)
    if (state.LastHour'="")&&('(hour]state.LastHour)) quit $$$OK
    ...
    set action=##class(BasketRisk.Humidity.Rule).Action(state.AppliedLevel,new)
    if action'="" {
        set request=##class(BasketRisk.Issue.Request).%New()
        set request.Action=action
        set request.ZoneId=zoneId
        set request.Level=new
        ... Rh, Hour, Since, AsOf, PeakRh, PeakHour, CriticalEpisodes
    }
    quit state.%Save()
```
For the equal-hour re-emit, factor the construction into one method and do not save. An earlier hour still sends nothing.

### `Humidity/SampleResponse.cls` (new)

**Analog:** `src/BasketRisk/Issue/Response.cls` (whole file):
```objectscript
/// Answer of BasketRisk.Issue.Operation. The Process reads Ok: only Ok=1 moves its applied level.
Class BasketRisk.Issue.Response Extends Ens.Response
{

/// 1 when the requested change is in place in SCO, 0 when it failed and must be retried.
Property Ok As %Boolean;

}
```

### `Humidity/Service.cls` (WR-01)

**Memory properties and reset** (lines 51-58 `Cursor`, `NeedsReset`, `ReplayDone`; `OnInit` line 70):
```objectscript
    set ..Cursor=0,..NeedsReset=1,..ReplayDone=0,..LastHour="",..LastLiveHour="",..LastLiveCall=""
```
**Completion branch to guard** (lines 101-108):
```objectscript
        if '##class(BasketRisk.Humidity.Weather).ReplayIndex(hourly,..Cursor,..Today,.hour,..ReplayUntil) {
            set ..ReplayDone=1
            $$$LOGINFO("BasketRisk replay complete at "_..LastHour)
            quit $$$OK
        }
        set index=..Cursor
```
**Send and advance** (lines 127-149): `kill resp`, `SendRequestSync(...,..#SYNCTIMEOUT)`, `..Answered(...)`, log and keep the cursor on error; only then `NeedsReset=0`, `LastHour`, `Cursor+1`. The resend of `Cursor-1` must not advance. Keep the log text "BasketRisk replay complete" (`Production.DoReport` matches it).

---

### `TestSupport/` probes (WR-01)

**Analog:** `src/BasketRisk/TestSupport/ServiceProbe.cls`. It lives outside `BasketRisk.Test` because every class there runs as a test case.
```objectscript
Parameter NOHOST = "BasketRisk.TestSupport.NoSuchHost";

Property Sent As list Of %String;

Method SendRequestSync(pTargetDispatchName As %String, pRequest As %Library.Persistent, ByRef pResponse As %Library.Persistent, pTimeout As %Numeric = -1, pDescription As %String = "", ByRef pSendSyncHandling As %String) As %Status
{
    do ..Sent.Insert(pRequest.Hour)
    ...
}
```
Service probe: answer pending then not pending, start with `Cursor` at the last index. Process probe: `Extends BasketRisk.Humidity.Process`, override `ZoneInputs` (only `TESTZONE`) and `SendRequestSync`. Instantiation (`MissingReadingTest.cls` line 60): `%New("BasketRisk.TestSupport.Probe")`, a name no production item has.

---

### `Test/PipelineTest.cls`, `ServiceTest.cls`, `ZoneTest.cls`, `MissingReadingTest.cls`

`PipelineTest.TestRepeatedHourIgnored` (lines 249-266) repeats hour 01 without `MarkApplied` and asserts nothing is sent. Add `MarkApplied` before the repeat, and a sibling test without it. Helpers `Clean`, `Step`, `Feed` are at lines 30-100; `ZoneState.ZoneIdIdxDelete("TESTZONE")` is the cleanup.

WR-03 test: follow `ZoneTest.TestMissingReadingFailsLoud` (assert status not OK, error text, `$get(inputs)=0`). For the no-state-change assertion reuse `MissingReadingTest.Snapshot()` (lines 23-39). Run only after "replay complete".

---

### `Test/LotServiceTest.cls`

**Analogs:** `Test/ImpactTest.cls` (key comparison) and `Test/IssueTest.cls` (test issues).

Key file (`ImpactTest.cls` lines 5-19): `Parameter KEYFILE = "/tmp/basketrisk-data/zone-expected.json";`, then `ReadKey`, `$$$AssertStatusOK`, `return:$$$ISERR(sc)`. Read with `##class(%DynamicAbstractObject).%FromJSONFile(..#KEYFILE)`.

Test issues (`IssueTest.cls`): `Parameter SOURCE = "BasketRisk-test"`; `OnBeforeAllTests`, `OnBeforeOneTest`, `OnAfterAllTests` all call `Clean`:
```objectscript
ClassMethod Clean()
{
    do ##class(BasketRisk.Issue.Operation).Apply(..Req("reset","","",""),.resp,..#PREFIX,..#SOURCE,..Window())
}
```
`Req(action,level,rh,hour,zone,asOf)` and `Do(req,.resp)` helpers at about lines 93-112. Use a new prefix `BasketRisk-test-lots-` so this class does not collide with the humidity test prefix.

Close and release (D-07), `IssueTest.TestCloseSilentFailureDetected`:
```objectscript
    set sc=##class(BasketRisk.Issue.Operation).CloseAndConfirm(uid,"zone normalised")
    do $$$AssertStatusOK(sc,"a short comment closes it")
```
Independent SQL inside a test: `ImpactTest.TestSoftOnly` (lines 71-91) uses `%SQL.Statement.%ExecDirect` with `?`.

Missing-link test: `tstart` / delete / `trollback`; transaction-level restore idiom in `Setup/LotZone.cls` `Build`:
```objectscript
    while $tlevel>level {
        trollback 1
    }
```

`LotRuleTest` is pure like `ServiceTest` (no SQL, no host). `LotApiTest` calls `NextReply`/`PackableReply` directly, without capturing CSP output; the setup-twice test can assert on `Ensure()` statuses.

`ProductionTest.TestAddDefaultsKeepsSettingsOnExistingItems` and `TestApplyTimeoutAboveOneCycle` read `Defaults`; run `ProductionTest` after adding the window default.

---

### `scripts/lot_oracle.py` (utility, batch)

**Analog:** `scripts/zone_oracle.py`. Reuse its structure:
- Module docstring listing the decision rules and usage; "Stdlib only."
- `TABLES = {tag: (fields, constant SELECT)}` and `DUMP_LINE` regex tolerant of a terminal prompt.
- `stop(message)`, `load_module(name)` (use it for `read_soft_items`, `read_dump` style and `humidity_oracle.compare`).
```python
def load_module(name):
    path = Path(__file__).with_name(name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module
```
- `dump_statement(tag)` builds one ObjectScript line ending in `@@DONE <tag> <SQLCODE>`; `dump()` requires SQLCODE 100 and at least one row per tag.

`read_dump` and `dump_statement` in `zone_oracle` are bound to its own `TABLES` and `DUMP_LINE`, so copy them rather than import. The ISSUE tag can legitimately return zero rows if the oracle dumps issues; the "at least one row" check must not apply to it.

- `key --out | --check` as a mutually exclusive group; `--check` compares with:
```python
    load_module("humidity_oracle").compare(on_disk, key, "key", diffs)
    ...
    print("ZONE-ORACLE-MATCH")
```
State A holds come from `data/humidity-expected.json`: run with `today` `2026-12-11` and `until` `2026-11-26T17:00`, list `final` (fields `zone`, `status`, `issue_level`). Cross-check lot links against `data/zone-expected.json` `lot_zones.lots` (`uid`, `zone`). Add input hashes (review IN-05 notes the zone key lacks them).

### `scripts/test_lot_oracle.py`

**Analog:** `scripts/test_zone_oracle.py`: synthetic rows built by tiny helpers (`lot()`, `bom()`), an `OracleCase(unittest.TestCase)` with a `TemporaryDirectory`, and the CLI run as a subprocess:
```python
    def run_oracle(self, args):
        return subprocess.run([sys.executable, "-I", str(ORACLE), *args], cwd=ROOT,
                              capture_output=True, text=True)
```

### `scripts/check_lots.sh`

**Analog:** `scripts/check_humidity.sh`.
- Header comment documenting usage, checks (a), (b)..., output markers and exit codes 0 / 1 / 2 (lines 1-38).
- `set -uo pipefail`, `cd "$(dirname "$0")/.."`, `TMP=$(mktemp -d)` with `trap` (lines 39-40, 72-73).
- Fetch marker lines through `iris.sh` (lines 76-85):
```bash
  out=$(bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).Report()' 2>&1) || { ...; return 1; }
  printf '%s\n' "$out" | sed -n 's/^\([A-Za-z0-9%]*>\)*\(@@.*\)$/\2/p' > "$1"
  grep -q '^@@REPORT-END' "$1" || { echo "... incomplete" >&2; return 1; }
```
- Comparison in `python3 -I - args <<'PY'`, ending with (lines 262-269):
```python
if diffs:
    print("CHECK-HUMIDITY-FAIL today=%s until=%s" % (today, until))
    for d in diffs:
        print("DIFF " + d)
    sys.exit(1)
print("CHECK-HUMIDITY-OK ...")
```
Output `CHECK-LOTS-OK cases=<n>` / `CHECK-LOTS-FAIL`. The state A precondition can read `@@ISSUE` lines of `Production.Report()`. The `curl` part has no repo analog.

If the script copies files into the container or must serialize on it, use the lock from `scripts/setup_zones.sh` lines 25-29:
```bash
exec 9>/tmp/basketrisk-iris.lock
if ! flock -w 600 9; then
  echo "SETUP-ZONES-FAIL could not take /tmp/basketrisk-iris.lock within 600 s"
  exit 2
fi
```

### `data/lot-expected.json`

**Analog:** `data/zone-expected.json`: top level `generated_by`, `dump` row counts, `inputs`, then the results; written with `json.dump(key, fh, indent=1, ensure_ascii=False)` plus a newline. Commit alone before any `BasketRisk.Lot` code.

### `README.md`

Add a `## Lot API` section after "Zones and impact" (line 116 onward), in the same shape: short rule paragraphs with bold leads, then fenced commands, then the expected `*-OK` line. Cover setup, 3 or 4 `curl -u` examples with real output, "numbers do not add up" (D-14), the manual-close note, live mode versus `Today`. Add `ExpiryWindowDays | 21` to the Settings table (lines 56-66). Dev-setup compose commands already include `docker-compose.basketrisk.yml`.

### `03-REVIEW-DISPOSITION.md`

Change `disposition: open` to `fixed` for WR-01, WR-03, WR-05 in both the YAML frontmatter and the table, and update the `open:` count (15 now). Existing Portuguese titles stay as they are.

---

## Shared Patterns

### Status and error handling
**Source:** `Humidity/Impact.cls`, `Humidity/Exposure.cls`. **Apply to:** all `Lot.*` services and `CheckLinks`.
`if $$$ISERR(sc) quit sc` after `%Prepare`; `if rs.%SQLCODE<0 quit $$$ERROR(...)` after every loop. A failed read is never an empty "good" result. RESEARCH asks for an extra machine-readable problem kind (`notFound`, `linkIncomplete`) so the REST layer maps to 404 / 503 / 500; no analog for that.

### Bound SQL
`?` placeholders only; lists through `%INLIST ?` with `$listfromstring`.

### Caller names the issues and dates
**Source:** `Issue/Operation.cls` `Apply` doc: "uidPrefix, source and windowDays have no defaults on purpose". **Apply to:** `today`, `windowDays`, `uidPrefix` arguments of the lot services.

### Setup output markers
`@@NAME-OK` / `@@NAME-ERROR` lines (`Setup/LotZone.cls` `Build`, `Setup/Production.cls` `Apply`), parsed by shell scripts.

### Authentication
No class-level guard in code. It is the web application's job (D-21), configured by `Setup/WebApp.cls`.

### Running things
`bash scripts/compile.sh`; `bash scripts/run_tests.sh <ShortName>...` (it copies `data/` to `/tmp/basketrisk-data/`, so the new key is available to tests; new test classes are picked up automatically). Loading the Service/Process changes needs an author checkpoint for the host restart (RESEARCH Pitfall 4).

## No Analog Found

| File | Role | Data Flow | Reason / use instead |
|---|---|---|---|
| `src/BasketRisk/API/Lots.cls` | route | request-response | No `%CSP.REST` class in the repo; RESEARCH "REST class shape", Pitfalls 3 and 8 |
| `docs/openapi.json` | config | - | No API description in the repo; mirror RESEARCH "Proposed JSON layout" and validate with `python3 -I -m json.tool` |

## Metadata

**Analog search scope:** git-tracked files under `src/BasketRisk/`, `scripts/`, `data/`, `docs/`, `README.md`, phase 3 disposition
**Pattern extraction date:** 2026-12-03
**Line numbers:** as of branch `gsd/phase-03-zones-and-impact`; the Wave 1 fixes shift lines in `Exposure`, `Process` and `Service`.
