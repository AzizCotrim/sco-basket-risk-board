# Phase 3: Zones and Impact - Pattern Map

**Mapped:** 2026-12-02
**Files analyzed:** 24 (10 new ObjectScript/Python/data, 8 modified source, 6 tests)
**Analogs found:** 21 / 24 (all analogs are git-tracked; verified with `git ls-files` for `src/`, `scripts/`, `data/`)

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `src/BasketRisk/Setup/DataModel.cls` (new) | setup/config | batch, idempotent create | `src/BasketRisk/Setup/Production.cls` (`DoInstall`, `FindSetting`: read-first, add-only-if-missing) | role-match |
| `src/BasketRisk/Setup/ZoneData.cls` (new) | setup/loader | file-I/O + CRUD (bound SQL) | `Setup/Production.cls` (Out/Dash/@@ markers) + `Humidity/Exposure.cls` (bound SQL) | partial |
| `src/BasketRisk/Setup/LotZone.cls` (new) | setup/service | batch transform (SQL read, rank, write) | `Humidity/Exposure.cls` (`MostExposedLot` SQL) | role-match |
| `src/BasketRisk/Humidity/Impact.cls` (new) | service | request-response (bound SQL chain) | `Humidity/Exposure.cls` | exact (same package, same SQL style) |
| `src/BasketRisk/Humidity/Zones.cls` (modify) | service/lookup | CRUD read | itself (current `Get` signature is the seam) | exact |
| `src/BasketRisk/Humidity/Exposure.cls` (modify) | service | request-response | itself | exact |
| `src/BasketRisk/Humidity/Process.cls` (modify: preflight) | process | event-driven | itself (`OnRequest`, `Step`) | exact |
| `src/BasketRisk/Humidity/Service.cls` (modify: ReplayUntil) | service host | event-driven | itself (`Today` setting) | exact |
| `src/BasketRisk/Humidity/Weather.cls` (modify: `ReplayIndex`) | utility | transform | itself | exact |
| `src/BasketRisk/Issue/Operation.cls` (modify: Texts, CreateNew, MergedData) | operation | request-response | itself | exact |
| `src/BasketRisk/Setup/Production.cls` (modify: Defaults) | config | batch | itself | exact |
| `scripts/gen_sensor_readings.py` (new) | utility | transform/file-I/O | `scripts/record_weather.py` (argparse, `sys.exit`, Path, docstring) | role-match |
| `scripts/zone_oracle.py` (new) | utility/oracle | batch | `scripts/humidity_oracle.py` | role-match |
| `scripts/humidity_oracle.py`, `scripts/check_humidity.sh` (modify: second axis) | utility | batch | themselves | exact |
| `scripts/test_sensor_readings.py` (new) | test | host unittest | `scripts/test_weather_data.py` | exact |
| `src/BasketRisk/Test/ZoneTest.cls` (rewrite) | test | %UnitTest | itself | exact |
| `src/BasketRisk/Test/LotZoneTest.cls`, `ImpactTest.cls`, `ExposureTest.cls` (new) | test | %UnitTest | `Test/ZoneTest.cls`, `Test/IssueTest.cls` | role-match |
| `src/BasketRisk/Test/IssueTest.cls`, `PipelineTest.cls` (update) | test | %UnitTest | themselves | exact |
| `data/zones.csv`, `data/item-zones.csv` (new, versioned) | data | static | none (no CSV in repo besides JSON) | no analog |
| `data/sensor-readings.csv` (generated) + `.gitignore` entry | data | generated | `.gitignore` existing entries | partial |
| `docs/zones-and-impact.md` (new) | doc | n/a | none | no analog |
| the 3 custom objects (`BasketRiskZone`, `BasketRiskSensorReading`, `BasketRiskLotZone`) | model | create-only | no repo analog; see RESEARCH Pattern 1 and the SCO data-model skill | no analog |

## Pattern Assignments

### `src/BasketRisk/Humidity/Impact.cls` (service, bound-SQL chain)

**Analog:** `src/BasketRisk/Humidity/Exposure.cls`

**Class header + SOFTPRODUCTS reuse** (lines 10-14). Impact must reference `##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS`, never copy the list.
```objectscript
Class BasketRisk.Humidity.Exposure Extends %RegisteredObject
{
/// Soft products of brief decision 2, comma separated (five items).
Parameter SOFTPRODUCTS = "PART001,PART003,PART004,PART005,PART006";
```

**Bound SQL pattern** (lines 18-29): copy exactly (`%Prepare` -> `$$$ISERR` quit sc -> `%Execute` with `$piece(..#SOFTPRODUCTS,",",n)` -> check `rs.%SQLCODE<0` -> `%Next`). Dates are passed as `refDate_" 00:00:00"`.
```objectscript
set statement=##class(%SQL.Statement).%New()
set sc=statement.%Prepare("SELECT TOP 1 uid FROM SC_Data.ProductInventory WHERE productId IN (?,?,?,?,?) AND quantity > ? AND expirationDate >= ? ORDER BY expirationDate, uid")
if $$$ISERR(sc) quit sc
set rs=statement.%Execute($piece(..#SOFTPRODUCTS,",",1),...,0,refDate_" 00:00:00")
if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,"MostExposedLot SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
if 'rs.%Next() quit $$$ERROR($$$GeneralError,"no soft lot in stock on or after "_refDate)
set lotUid=rs.%Get("uid")
```
Extend with the RESEARCH Pattern 2 queries (join `SC_Data.BasketRiskLotZone`, BOM, `SalesOrder`/`SalesOrderLine`). Total order count is `COUNT(DISTINCT o.uid)`, never a sum of per-basket counts. Window end: `$zdate($zdateh(today,3)+7,3)_" 00:00:00"`, no lower bound. For a variable-size IN list, build the `?` placeholders from the count and bind the values (never concatenate values).

---

### `src/BasketRisk/Humidity/Exposure.cls` (modify: per-zone)

**Analog:** itself. Keep the signature `MostExposedLot(zoneId, refDate, .lotUid)` (the Phase 3 seam named in its header). Add `JOIN SC_Data.BasketRiskLotZone z ON z.uid = l.uid ... AND z.zoneId = ?` to the query above. Keep the error-status contract: `Operation.CreateNew` already turns an error status into `Fail(resp,"no impacted lot: ...")`; D-20 changes that branch to the zone-row fallback.

---

### `src/BasketRisk/Humidity/Zones.cls` (modify: back with `BasketRiskZone`)

**Analog:** itself. Keep `List()` and `Get(zoneId, .tempC, .tdBase, .factor) As %Boolean` (lines 15-33); `Process.OnRequest` calls both (Process.cls lines 62-65). Remove the `$case` table (D-17), return 0 plus empty outputs for unknown zone (ZoneTest.TestUnknown). Add `TempAt(zoneId, hour, .tempC) As %Boolean` next to `Get` using RESEARCH "Reading the zone temperature" (bound `?` params). `List()` must order by `exposureRank` and return `%List` as today.
```objectscript
ClassMethod Get(zoneId As %String, Output tempC As %Double, Output tdBase As %Double, Output factor As %Double) As %Boolean
{
    set (tempC,tdBase,factor)=""
    ...
    quit 0 / quit 1
}
```

---

### `src/BasketRisk/Humidity/Process.cls` (modify: preflight, fail loud, hourly temp)

**Analog:** itself, `OnRequest` (lines 46-84) and `Step` (lines 88-127).

**Change point** (lines 62-66): the loop gets `tZone` from `Zones.Get`; Phase 3 adds a preflight loop BEFORE the reset and before any `Step` and uses `TempAt` for replay and the constant `tZone` for live (`pRequest.Mode="live"`, D-10).
```objectscript
set zones=##class(BasketRisk.Humidity.Zones).List()
for i=1:1:$listlength(zones) {
    set zone=$list(zones,i)
    if '##class(BasketRisk.Humidity.Zones).Get(zone,.tZone,.tdBase,.factor) continue
    set sc=..Step(zone,tZone,tdBase,factor,pRequest.Hour,pRequest.DewPointOut,...)
```
**Fail-loud pattern:** today a per-zone error is logged and the loop `continue`s, then `quit $$$OK` (hour advances). For D-17 the preflight must `quit $$$ERROR($$$GeneralError,"...")` (same style as line 57 `quit $$$ERROR($$$GeneralError,"Issue reset failed: ...")`). `Step` already ignores a retried hour (line 93), so retry is safe. Logging style: `$$$LOGERROR("Zone "_zone_" at "_pRequest.Hour_": "_...)`.

---

### `src/BasketRisk/Humidity/Service.cls` + `Weather.cls` + `Setup/Production.cls` ("replay until")

**Analogs:** the existing `Today` setting.
- `Service.cls` line 22: `Parameter SETTINGS = "Today:Basic,LivePollSeconds:Basic,SSLConfig:Basic,TargetConfigName:Basic";` add `ReplayUntil:Basic`; line 30 `Property Today As %String [ InitialExpression = "2026-12-11" ];` add `Property ReplayUntil As %String [ InitialExpression = "" ];`; call site line 89 `ReplayIndex(hourly,..Cursor,..Today,.hour)`.
- `Weather.cls` lines 172-184, the stop rule to generalize (same `]` string compare, same hour text, empty ReplayUntil means `today_"T23:00"` so `WeatherTest` stays valid):
```objectscript
if candidate](today_"T23:00") quit 0
```
- `Production.cls` `Defaults` (lines 32-41) is a `$listbuild($listbuild("Host","Today","2026-12-11"),...)`; add the new item only after the D-26 checkpoint. `Install` adds only missing settings (lines 72-78, `FindSetting` guard); `SetSetting`/`SetSettings` (lines 149-169) are what the checkpoint step uses to change it. Setting names must match `?1A.AN` (PutSettings line 189); `ReplayUntil` fits.

---

### `src/BasketRisk/Issue/Operation.cls` (modify: Texts, CreateNew, MergedData)

**Analog:** itself.

**Texts** (lines 132-146): today builds the description and a `%DynamicObject` then `%ToJSON()` and checks `$length(data)>512`. Phase 3: `Texts(req, summary, .description, .data)` takes an injected summary (so tests pass a fixed one, RESEARCH Pitfall 6); description becomes the D-23 headline, still `$extract(...,1,128)`. Keep `do json.%Set("rh",rh,"number")` and the `PeakFields` call (lines 150-160) so the Phase 2 keys survive.
```objectscript
set json={}
set json.zone=req.ZoneId
do json.%Set("rh",rh,"number")
do ..PeakFields(req,json)
set data=json.%ToJSON()
if $length(data)>512 set data=""
```
Add the shedding loop (stores last-first, then baskets with fewest orders, never header counts, `more:N`) before this length check, counting the whole object.

**MergedData** (lines 165-187): returns `""` when over 512, and `DoClose` then `Fail`s (lines 297-301), so a close can never succeed with a full issueData (Pitfall 5). Add the same shedding of impact detail before `quit ""`.

**CreateNew** (lines 245-275): replace the `MostExposedLot` error branch (lines 252-256) with D-20: no lot -> `impactedObjectType="BasketRiskZone"`, `impactedObjectId=zone`. Body assembly and `Create(body,.code)` with `code'=201` check stay unchanged. Failure style: `do ..Fail(resp,"...")` then `quit`.

**D-21 impact on every level transition:** `Upsert` (lines 190-242) already calls `Texts` on open/raise/lower and writes `description` + `issueData` in both the create and update bodies. Call `Impact` once there and pass the summary to `Texts`.

---

### `src/BasketRisk/Setup/DataModel.cls` (setup, idempotent scmodel create)

**Analog:** `Setup/Production.cls` `DoInstall` (lines 53-85): read first, create only what is missing, return `$$$OK`/`$$$ERROR`; `Install` wrapper (lines 45-51) prints a marker line and returns the status.
```objectscript
ClassMethod Install() As %Status
{
    set sc=..DoInstall()
    if $$$ISERR(sc) write !,"INSTALL-FAILED ",$system.Status.GetErrorText(sc),!
    if $$$ISOK(sc) write !,"INSTALL-OK",!
    quit sc
}
```
Output convention: `Out(text)` is `write !,text,!` (lines 243-246) with `@@NAME` markers so `scripts/iris.sh` output is greppable. Use the same `@@DATAMODEL-OK` / `@@DATAMODEL-ERROR` style.

**scmodel call shape:** no repo analog. Use RESEARCH Pattern 1 (stubs `%CSP.Request`/`%CSP.Response`, `GetObjectDefinitionByName` 200/404, then `CreateCustomObject(body)` and `AddAttribute(objectName, body)`). Pre-check descriptions against the SC-2647 charset before any call. Stop at the D-13 `checkpoint:decision` first.

---

### `src/BasketRisk/Setup/ZoneData.cls` and `Setup/LotZone.cls` (loader and link builder)

**Analog for SQL structure and failure style:** `Exposure.MostExposedLot` (above) plus `Production.DoReport` (lines 386-393: `%Prepare` -> `$$$ISERR quit sc` -> `%Execute` -> `while rs.%Next()`).

**Analog for reset:** `Process.ResetState` (lines 139-143) uses `%DeleteExtent`; RESEARCH says custom SC tables must use bound `DELETE FROM` instead. Scope the delete to the three `BasketRisk*` table names only (constants, never built from input; D-17b).

**CSV parsing:** no analog in `src/`. Use `$piece(line,",",n)` with a field-count check that fails loud (RESEARCH Pitfall 10). Read from `/tmp/basketrisk-data/` (the path `scripts/run_tests.sh` already populates, lines 76-80). Rank per soft item by `ORDER BY expirationDate, uid`; K and overflow zone come from `BasketRiskZone` (`softLotSlots`, `overflowZone`).

---

### `scripts/gen_sensor_readings.py` (utility, deterministic generator)

**Analog:** `scripts/record_weather.py`

**Header, imports, error style** (lines 1-55): module docstring with Usage line, `argparse`, `pathlib.Path`, errors by `sys.exit(f"error: ...")`, constants `HOURS = 528`, `FIRST_TIME`, `LAST_TIME` already match the D-09 window (use them as shape, with 2026 dates).
```python
import argparse
import csv
import sys
from pathlib import Path
HOURS = 528  # 22 days * 24 hours
...
sys.exit(f"error: expected exactly one active Warehouse in {csv_path}, found {len(rows)}")
```
Core: RESEARCH "Deterministic generator core" (`round(base + factor*2.5*cos(2*pi*(hour-warmest)/24), 2)`). Read zones from `data/zones.csv` via `csv.DictReader`; never a private copy of D-01 (this replaces the `ZONES` list in `humidity_oracle.py` lines 42-47). Warmest hour is the F1 author decision. Run with `python3 -I`.

---

### `scripts/test_sensor_readings.py` (host unittest)

**Analog:** `scripts/test_weather_data.py` (lines 1-37): docstring with `python3 -I -m unittest discover -s scripts -p '...' -v`, `ROOT = Path(__file__).resolve().parents[1]`, and the `load_module(name)` helper that loads sibling scripts by file path (works under `-I`).
```python
def load_module(name: str):
    path = Path(__file__).with_name(name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module
```

---

### `scripts/humidity_oracle.py` and `scripts/check_humidity.sh` (second axis)

**Analog:** themselves. Oracle: `ZONES` (lines 42-47) becomes a read of `data/zones.csv` plus `data/sensor-readings.csv`; `zone_rh(td_out, t_zone, td_base, factor)` (line 60) receives the hourly temperature; `build(weather_path, settings, todays)` (line 144) and `--today` `action="append"` (line 229) gain an `until`. `check_humidity.sh`: usage/flag loop (lines 31-40) gets `--until`; the validation against `runs[].today` becomes `(today, until)`. `zone_oracle.py` copies the oracle's CLI shape (`--out` / `--check` group, line 237-238) for the independent K-rule answer key (counts per zone 15/30/45/30, zero-quantity lot stays in STORAGE, 29 orders).

---

### `src/BasketRisk/Test/*` (%UnitTest)

**Analog:** `Test/ZoneTest.cls` (lines 1-48) for structure (`Extends %UnitTest.TestCase`, `Method TestX()`, `$$$AssertEquals`, `$$$AssertTrue`) and `Test/IssueTest.cls` (lines 1-45) for Parameters, `OnBeforeAllTests`/`OnAfterAllTests`/`OnBeforeOneTest` cleanup hooks, and test-prefixed issue uids (`BasketRisk-test-humidity-`).
```objectscript
do $$$AssertEquals(##class(BasketRisk.Humidity.Zones).Get(zone,.t,.b,.f),1,zone_" is known")
```
Run: `bash scripts/compile.sh && bash scripts/run_tests.sh LotZoneTest ImpactTest` (run_tests copies `data/` to `/tmp/basketrisk-data/`). Known breakages to fix deliberately (RESEARCH Pitfall 6): `IssueTest` exact description text and `LOTTODAY`/`LOTEARLY` constants plus `MostExposedLot("DOCK",...)`; `PipelineTest` line ~264 key set; `ZoneTest.TestValues` now reads the table. `TESTZONE` has no zone or lot rows, so give tests a seam (a test-owned `BasketRiskZone` row created and removed in `OnBeforeAllTests`/`OnAfterAllTests`).

## Shared Patterns

### Bound SQL, never concatenation
**Source:** `src/BasketRisk/Humidity/Exposure.cls` lines 21-25. **Apply to:** Impact, Exposure, Zones.TempAt, ZoneData, LotZone, all tests. Table names are constants; values are `?`.

### Status return / fail loud
**Source:** `Exposure.MostExposedLot` (`$$$ERROR($$$GeneralError,...)`), `Process.OnRequest` line 57, `Operation.Fail`:
```objectscript
ClassMethod Fail(resp As BasketRisk.Issue.Response, message As %String)
{
    set resp.Ok=0
    set resp.Message=$extract(message,1,512)
}
```
**Apply to:** Operation changes (always `Fail` + `quit`, Apply returns `$$$OK` and the outcome lives in `resp`), Process preflight (return an error status), setup classes (print `@@...-ERROR` and return the status).

### Scripts print `@@MARKER` lines, one command per line
**Source:** `scripts/iris.sh` lines 8-9, 28; `Production.Out`. **Apply to:** all setup classes. Real logic is in class methods, `scripts/iris.sh 'do ##class(BasketRisk.Setup.X).Y()'`. Direct SCO API class calls need `%request`/`%response` stubs.

### Deploy and verify loop
**Source:** `scripts/compile.sh` (copies `src/` to the container, ends with `@@COMPILE-ERRORS=<n>`), `scripts/run_tests.sh` (requires "All PASSED", names every class). Compile after every class change and read the output (CLAUDE.md).

### Host Python scripts
**Source:** `scripts/record_weather.py`, `scripts/test_weather_data.py`: stdlib only, `python3 -I`, `sys.exit("error: ...")`, `Path(__file__).resolve().parents[1]` for ROOT.

### Settings pattern for hosts
**Source:** `Service.cls` lines 22/30 and `Production.Defaults`/`PutSettings`. **Apply to:** ReplayUntil, and the 7-day order window setting if kept as a host setting (D-19 says setting).

## No Analog Found

| File | Role | Data Flow | Reason |
|---|---|---|---|
| `data/zones.csv`, `data/item-zones.csv` | data | static | Only JSON in `data/` (`weather-replay.json`, `humidity-expected.json`). Keep comma- and quote-free fields (Pitfall 10); columns per RESEARCH "Recommended Project Structure". |
| The three custom objects | model | create-only | No repo code creates SCO objects; follow RESEARCH Pattern 1 and `sco-workbench/backend/.claude/skills/data-model/SKILL.md`. Note `sco-workbench/` is gitignored, so planner reads it but must cite the skill, not copy files. |
| `docs/zones-and-impact.md` | doc | n/a | New doc, content from CONTEXT specifics. |

## Metadata

**Analog search scope:** `src/BasketRisk/**`, `scripts/`, `data/`, `.gitignore`
**Files read:** Zones, Exposure, Process, Operation, Production, ZoneState (part), Weather (part), Service (grep), ZoneTest, IssueTest (part), run_tests.sh, iris.sh, compile.sh (part), record_weather.py (part), test_weather_data.py (part), humidity_oracle.py (part), check_humidity.sh (part)
**Pattern extraction date:** 2026-12-02
**Note:** `.gitignore` has no `data/sensor-readings.csv` entry yet; add it (D-15). No `data/*.csv` exists in the repo.
