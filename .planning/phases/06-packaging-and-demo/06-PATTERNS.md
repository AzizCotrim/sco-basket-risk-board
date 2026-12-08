# Phase 6: Packaging and Demo - Pattern Map

**Mapped:** 2026-12-07
**Files analyzed:** 28 new/modified entries
**Analogs found:** 22 / 28

D-22 to D-29 override 06-RESEARCH.md where they differ. All analog paths below are git-tracked.
`sco-ce-setup/` and `sco-workbench/` are gitignored clones and are not used as analogs.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match |
|---|---|---|---|---|
| `src/BasketRisk/Setup/Dataset.cls` | utility (installer) | batch, file-I/O | `src/BasketRisk/Setup/ZoneData.cls` | exact |
| `src/BasketRisk/Setup/Install.cls` (`App`, `AfterData`) | utility (installer) | batch | `Setup/Briefing.cls` `Install()` | exact |
| `src/BasketRisk/Setup/DemoUser.cls` | utility (security) | CRUD in `%SYS` | `Setup/Briefing.cls` `EnsureRole`, `Setup/SSL.cls` | role-match |
| `scripts/bootstrap.sh` | script | batch | `scripts/setup_briefing.sh`, `weather_up.sh` | role-match |
| `scripts/fetch_dataset.sh` | script | file-I/O | `scripts/weather_up.sh` | partial |
| `scripts/workbench_up.sh` | script | batch | `setup.sh` (`get_repo`) | role-match |
| `scripts/check_ipm.sh` | test | request-response | `scripts/setup_briefing.sh` | role-match |
| `scripts/check_demo.sh` | test | request-response | `scripts/check_lots.sh` | exact |
| `scripts/run_eval.sh` | test | event-driven | `scripts/check_humidity.sh`, `check_lots.sh` | role-match |
| `scripts/deploy_demo.sh` | script | batch (SSH) | none | none |
| `scripts/test_readme.py` | test | transform | `scripts/test_preview_briefing.py` | role-match |
| `src/BasketRisk/TestSupport/Eval{Process,Operation,Service}*.cls` | test double | event-driven | `TestSupport/RetryProcessProbe.cls` | exact (Process), partial (driver) |
| `data/humidity-scenarios.json` | test (answer key) | - | `data/humidity-expected.json` | role-match |
| `data/dataset.sha256` | config | - | none | none |
| `compose.yaml` | config | - | `docker-compose.basketrisk.yml` | partial |
| `compose.demo.yaml` (and optional `compose.local.yaml`) | config | - | `docker-compose.basketrisk.yml` | partial |
| `deploy/Caddyfile` | config (proxy) | request-response | none | none |
| `deploy/CSP.conf`, `deploy/CSP.ini.template` | config | - | none tracked | none |
| `module.xml` | config (package) | batch | none | none |
| `scripts/weather_up.sh` (modify) | script | batch | `scripts/iris.sh` line 17 | exact |
| `scripts/test_weather_data.py` (modify) | test | file-I/O | itself, line 22 | self |
| `src/BasketRisk/Setup/Production.cls` (possible: `Report` filtered by target) | utility | CRUD | itself | self |
| `docker-compose.basketrisk.yml` (keep or fold in) | config | - | itself | self |
| `web/index.html` (D-18) | component | request-response | itself + `06-UI-SPEC.md` | self |
| `README.md` | doc | - | itself | self |
| `docs/*.md` (rules moved out of README) | doc | - | README sections | self |
| `dataset/*.csv` (remove from git), `.gitignore` | config | - | `.gitignore` | self |
| Open Exchange / submission checklist, screenshots | doc | - | none | none |

## Pattern Assignments

### `src/BasketRisk/Setup/Dataset.cls`

**Analog:** `src/BasketRisk/Setup/ZoneData.cls`

**Header** (lines 7-10): `Class ... Extends %RegisteredObject`, `Parameter DATADIR = "/tmp/basketrisk-data/";`, with `///` doc comments.

**Core pattern, status chain, one marker line** (lines 20-45):
```objectscript
ClassMethod Install() As %Status
{
    set level=$tlevel
    try {
        tstart
        set sc=..Clear()
        if $$$ISOK(sc) set sc=..LoadZones()
        ...
    } catch ex {
        set sc=ex.AsStatus()
    }
    while $tlevel>level {
        trollback 1
    }
    if $$$ISOK(sc) set sc=..Counts(.zones,.readings,.lotzones)
    if $$$ISERR(sc) {
        do ##class(BasketRisk.Setup.Production).Out("@@ZONEDATA-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
        quit sc
    }
    do ##class(BasketRisk.Setup.Production).Out("@@ZONEDATA-OK zones="_zones_" ...")
    quit $$$OK
}
```
**Count helper** (lines 199-207):
```objectscript
    set rs=##class(%SQL.Statement).%ExecDirect(,sql)
    if rs.%SQLCODE<0 quit $$$ERROR($$$GeneralError,sql_" SQLCODE "_rs.%SQLCODE_" "_rs.%Message)
    if 'rs.%Next() quit $$$ERROR($$$GeneralError,sql_" returned no row")
    set n=rs.%Get("n")
```
**File and header check** (lines 158-169): `Open(file, header, .stream)` returns an error for a missing file or wrong header.

**Differences from the analog:** it never clears `SC_Data` tables. Skip a table at the expected count, fail on a partial one. Table names and paths are constants. `LOAD DATA` itself has no analog (statement form in RESEARCH Pattern 2); whether it rolls back with `tstart` is untested, so do not rely on the transaction. The remapped first header `ID` maps to column `uid`. Row counts must be CSV records, not physical lines.

### `src/BasketRisk/Setup/Install.cls`

**Analog:** `src/BasketRisk/Setup/Briefing.cls` lines 359-387
```objectscript
    set sc=..EnsureRole()
    if $$$ISERR(sc) quit ..Fail("ROLE",sc)
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-ROLE-OK")
```
```objectscript
ClassMethod Fail(step As %String, sc As %Status) As %Status [ Private ]
{
    do ##class(BasketRisk.Setup.Production).Out("@@BRIEFING-"_step_"-ERROR "_$translate($system.Status.GetErrorText(sc),$char(13,10),"  "))
    quit sc
}
```
**Steps to chain (call, do not reimplement):**
- `App(dir)`: `Setup.DataModel.Install`, `Briefing.EnsureRole`, `Briefing.InstallFront(dir_"Briefing.cls")`, `Briefing.EnsureWebApp`, `Briefing.InstallPage(source)`, `Briefing.EnsureKpi`, `Setup.WebApp.Install`, `Setup.Production.Install` (hosts disabled, D-27).
- `AfterData()`: `Setup.ZoneData.Install` (builds lot links), `Briefing.BuildCube(.facts)`, `Setup.BIViews.Install`.
- Enabling stays separate: `Production.SetSettings(...CallInterval 2)` then `Production.Enable(1)` (D-23, D-27).

**Cautions:** `Briefing.Install()` bundles the cube build, so call its steps one by one. `Production.Install` prints `INSTALL-OK` / `INSTALL-FAILED`, not `@@` markers (Production.cls lines 50-56). `Apply()` returns OK and does nothing when the production is not running (lines 137-146). `ZoneData.DATADIR` is a parameter, so either stage files to `/tmp/basketrisk-data/` or change it.

### `src/BasketRisk/Setup/DemoUser.cls`

**Analog:** `Setup/Briefing.cls` `EnsureRole` (lines 46-69); same shape in `SSL.cls` and `WebApp.cls`.
```objectscript
    new $namespace
    set sc=$$$OK
    try {
        set $namespace="%SYS"
        if '##class(Security.Roles).Exists(name) {
            set sc=##class(Security.Roles).Create(name,description,resource,"")
        } else {
            set sc=##class(Security.Roles).Get(name,.have)
            if $$$ISERR(sc) return sc
            if '..SameSet($get(have("Resources")),resource) {
                set sc=$$$ERROR($$$GeneralError,"role "_name_" exists with different Resources: ...")
            }
        }
    } catch ex {
        set sc=ex.AsStatus()
    }
    quit sc
```
Rules carried over: gather class parameters before switching to `%SYS`; an existing item that differs is reported, never rewritten. The internal password (D-26) is passed in at run time, never a parameter or default, never printed. Rerun must not regenerate it. `Security.Users` creation has no analog. Existing roles: `MATCHROLES` at Briefing.cls line 29, WebApp.cls line 21.

### `scripts/bootstrap.sh` (also `check_ipm.sh`, `fetch_dataset.sh`)

**Analog:** `scripts/setup_briefing.sh` lines 24-67
```bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
fail() { echo "SETUP-BRIEFING-FAIL $*"; exit 1; }
...
rc=0
out=$(bash scripts/iris.sh \
  'do ##class(BasketRisk.Setup.Briefing).Install()' \
  'do ##class(BasketRisk.Setup.BIViews).Install()') || rc=$?
printf '%s\n' "$out"
# here-strings, not pipes: under pipefail an early exit of the reader would fail the pipeline
cube=$(sed -n 's/^@@BRIEFING-CUBE-OK facts=\([0-9][0-9]*\)$/\1/p' <<<"$out")
...
error=$(grep -E -m 1 '^@@BRIEFING-[A-Z]*-ERROR |^([A-Za-z0-9%]+>)*<[A-Z][A-Z ]*>' <<<"$out" || true)
fail "${error:-no result line from IRIS (iris.sh exit $rc)}"
```
**Wait for healthy** (`weather_up.sh` lines 25-32):
```bash
for _ in $(seq 1 60); do
  status=$(docker inspect -f '{{.State.Health.Status}}' "$CONTAINER" 2>/dev/null || true)
  [ "$status" = "healthy" ] && break
  sleep 5
done
[ "$status" = "healthy" ] || fail "$CONTAINER is not healthy after 300 s (status: ${status:-unknown})"
```
**Staging files:** `docker exec -u root ... mkdir -p` then `docker cp dir/. "$CONTAINER:$DEST"` (setup_zones.sh lines 33-34).

**Traps:**
- `compile.sh`, `setup_zones.sh`, `setup_briefing.sh`, `run_tests.sh` each take `flock` on `/tmp/basketrisk-iris.lock`. If bootstrap holds that lock and calls one of them, the child blocks for 600 s and fails. `iris.sh` takes no lock.
- `iris.sh` drops returned statuses: success must be proven by a marker.
- One ObjectScript command per line (iris.sh lines 8-9). Password unexpire runs with `IRIS_NS=%SYS`.
- Export `SCO_CONTAINER` for the new project and print it; every script defaults to the author's `sco-ce-setup-sco-1`.
- `check_lots.sh` and `check_briefing.sh` default to port 52773; pass `--base` when ports differ.
- Final gate: `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait S`, then the other two checks, then `BOOTSTRAP-OK`.

**Dataset fetch:** pinned download and `sha256sum -c` snippet is in RESEARCH "Code Examples"; then `python3 -I scripts/remap_dataset.py <src> build/sco-data` (the script is reused unchanged; `build/` is already ignored).

### `scripts/weather_up.sh` (modify)

Line 13 hardcodes `CONTAINER=sco-ce-setup-sco-1`; use `CONTAINER="${SCO_CONTAINER:-...}"` as in `iris.sh` line 17. Lines 19 and 22 hardcode `sco-ce-setup/docker-compose.yml`. Keep lines 34-63 (read the source from inside the SCO container, `WEATHER-UP-OK` marker). The author's current environment must stay usable.

### `compose.yaml`, `compose.demo.yaml`

**Analog:** `docker-compose.basketrisk.yml`
```yaml
services:
  sco:
    environment:
      - BASKETRISK_WEATHER_URL=${BASKETRISK_WEATHER_URL:-}
  weather-mock:
    image: python:3.12-alpine
    volumes:
      - ../data:/data:ro
      - ../scripts/weather_mock.py:/app/weather_mock.py:ro
    command: ["python", "/app/weather_mock.py"]
```
Copy the header comment style and `${VAR:-}` defaults. The `../` paths resolve against `sco-ce-setup/`; in a root compose file they become `./`. weather-mock publishes no port. The `sco` and `webgateway` services have no tracked analog: source is the upstream `sco-community-setup-example` repository (MIT, attribution required): `ISC_DATA_DIRECTORY` for sco; `ISC_CSP_CONF_FILE`, `ISC_CSP_INI_FILE` for webgateway. Use project name `basket-risk-board`, no `container_name`, the mandatory image.

### `scripts/workbench_up.sh`

**Analog:** `setup.sh` (not edited, D-29)
```bash
get_repo() {
  if [ -d "$2/.git" ]; then git -C "$2" pull --ff-only; else git clone "$1" "$2"; fi
}
...
[ -f .env ] || cp .env.example .env
docker compose up -d --build
```
Difference: check out the pinned commit `552b3cc1b62d53aa243974c37907c635479b2d9f`, start only the Workbench.

### `scripts/check_demo.sh`, `scripts/run_eval.sh`

**Analog:** `scripts/check_lots.sh`

- Header comment lists usage, every check, output markers and exit codes (lines 1-36): `-OK` 0, `-FAIL` plus `DIFF` lines 1, usage or `-PRECONDITION` 2.
- Argument loop and URL validation (lines 41-53); shell wrapper around `python3 -I - ... <<'PY'`.
- Credentials from environment, never printed (lines 58-59).
- HTTP helper:
```python
def http(path, params, login):
    """(status, body text) of one GET. login is (user, password) or None."""
    args = ["curl", "-s", "--max-time", "60", "-w", "\n%{http_code}"]
    if login:
        args += ["-u", "%s:%s" % login]
    ...
    p = run(args, "curl")
    if p.returncode != 0:
        raise Stop("curl could not reach %s (exit %d)" % (base, p.returncode))
    body, _, status = p.stdout.rpartition("\n")
    return int(status), body
```
- Auth rule (line 27): "No wrong password is ever sent for an existing user: repeated failures disable the account". For `check_demo.sh`, wrong-password probes are safe only where the proxy rejects them (D-26). A "default password fails" check sent straight to IRIS counts toward `InvalidLoginLimit`.
- Independent SQL: `iris()` helper and `@@SQL` lines with bound values (check_lots.sh around lines 140-148 and 330-350).
- For traversal probes, curl normalizes `..` unless `--path-as-is` is given.

**`run_eval.sh` extras:** key-loading and replay-comparison style from `check_humidity.sh` lines 76-110. Finish by proving the board unchanged with `check_humidity.sh` and `check_briefing.sh` (D-14, D-24). Take the lock as `compile.sh` does, without calling another lock holder while holding it.

### `src/BasketRisk/TestSupport/Eval*.cls`

**Analog:** `src/BasketRisk/TestSupport/RetryProcessProbe.cls` (lines 24-41)
```objectscript
ClassMethod ZoneInputs(hour As %String, mode As %String, Output inputs) As %Status
{
    kill inputs
    set inputs=0
    if '##class(BasketRisk.Humidity.Zones).Get("DOCK",.t,.tdBase,.factor) {
        quit $$$ERROR($$$GeneralError,"zone DOCK is not in BasketRiskZone")
    }
    set inputs(1)=$listbuild(..#ZONE,t,tdBase,factor)
    set inputs=1
    quit $$$OK
}

ClassMethod ResetState() As %Status
{
    if '##class(BasketRisk.Humidity.ZoneState).ZoneIdIdxExists(..#ZONE) quit $$$OK
    quit ##class(BasketRisk.Humidity.ZoneState).ZoneIdIdxDelete(..#ZONE)
}
```
Unlike the probe, do **not** override `SendRequestSync`: D-14 needs the real Operation and SCO issue.

- The real `ResetState` is `%DeleteExtent` of all zone state (Process.cls lines 239-242): the override is mandatory.
- Eval Operation: override `Parameter UIDPREFIX` and `SOURCE` (Issue/Operation.cls lines 38-41); `OnMessage` passes `..#UIDPREFIX,..#SOURCE`, and `DoReset` deletes only that prefix.
- Point the eval Process `TargetConfigName` at the eval Operation item; the default is the real one.
- Message properties (`Humidity/Sample.cls`): `Hour`, `TempOut`, `DewPointOut`, `Reset`, `AsOf`, `Mode`.
- Temporary items: copy the `Ens.Config.Item` creation of `Production.AddDefaults` (lines 83-92), `%Save`, then `Apply()`. Removing items and the adapterless driver service have no analog (RESEARCH assumption A6: spike).
- Location: `TestSupport` keeps them out of the test run and out of the IPM resource list. `compile.sh` loads them with the rest of `src/`.

### `data/humidity-scenarios.json`

**Analog:** `data/humidity-expected.json`: top-level `generated_by`, input file hashes, `settings` (`alert_threshold` 50.0, `critical_threshold` 60.0, `consecutive_hours` 2, `hours_to_close` 2, `grace` "keep"), then zones and runs. Commit it alone, before the runner first runs; author approves the input values (D-24). The oracle docstring states the rule: never regenerated from or edited to match IRIS output.

### `scripts/test_readme.py`

**Analog:** `scripts/test_preview_briefing.py` (lines 1-35) and `test_weather_data.py`: stdlib `unittest`, docstring with usage, `ROOT = Path(__file__).resolve().parents[1]`, read repo files with `encoding="utf-8"` and extract with `re`. In `test_weather_data.py`, `TestCheckersDiscriminate` also applies checkers to broken copies; copy that so a README check cannot pass vacuously.

### `scripts/test_weather_data.py` (modify)

Line 22 `LOCATIONS = ROOT / "dataset" / "locations.csv"` breaks once the CSVs leave the repo. The quick test command must still work on a clean clone: use a small committed expectation, or skip explicitly when the download is absent (planner choice).

### `web/index.html` (D-18)

Edit in place; `06-UI-SPEC.md` is the contract (AC list and "Below 640px"). Touch points:
- line 68 `button:disabled { cursor: default; opacity: 0.7; }`
- lines 105-131 `.cards` / `.card` rules and breakpoints (1023px, 639px)
- lines 178-195 table rules (`th { font-weight: 600; }`, `tbody th { font-weight: 400; }`, sticky first column)
- lines 208-212 `.detail-box`; lines 246-261 card buttons

Verify with `scripts/test_preview_briefing.py`, `preview_briefing.py`, `setup_briefing.sh`, `check_briefing.sh`. Do it before screenshots and the 12-14 freeze.

### `README.md`, `docs/`

Current sections to condense or move to `docs/`: Dev setup (line 9), Humidity pipeline (33), Zones and impact (123), Lot API (148), Monday briefing (259), Power BI (342). New order is in D-15 and RESEARCH Pattern 7. Include known limitations (D-20); point judges to `bootstrap.sh`, `setup.sh` only for the optional Workbench (D-29).

## Shared Patterns

### Marker output
**Source:** `Setup/Production.cls` `Out` (`write !,text,!`). **Apply to:** all new setup classmethods. `@@<AREA>-OK key=value` or `@@<AREA>-ERROR <one line>`; shell scripts turn them into `<NAME>-OK` / `<NAME>-FAIL`.

### Idempotent setup, never silent rewrite
**Source:** `WebApp.cls` lines 27-42, `Briefing.cls` lines 54-63, `SSL.cls` lines 22-26. **Apply to:** `Install`, `Dataset`, `DemoUser`, bootstrap and deploy reruns.

### Production edits
**Source:** `Setup/Production.cls`: `Ens.Config` object API, `%Save`, one `Apply()`, never recompile the production class. `SetSettings` (lines 177-188) saves once; `Enable` (lines 235-243).

### Shell safety
**Source:** `compile.sh` lines 31-44: reject arguments with `..`, quotes, `$`, backticks or `;` before they reach ObjectScript. `python3 -I` everywhere.

### SQL
Parameterized (`%Prepare` / `%Execute` with `?`) as in ZoneData.cls lines 71-83.

### Tests
New IRIS tests go in `src/BasketRisk/Test/` (a `DatasetTest` is expected by RESEARCH); `run_tests.sh <Name>` runs them. Doubles go in `TestSupport/`.

## No Analog Found

| File | Role | Reason and source to use |
|---|---|---|
| `module.xml` | config | No IPM manifest in repo; RESEARCH Pattern 4 sketch (not run). `BasketRiskFront` is a `FileCopy`, never a `Resource`; list sub-packages without `Test`/`TestSupport` |
| `deploy/Caddyfile` | proxy config | RESEARCH Pattern 5 sketch is **incomplete under D-26**: the proxy must also verify the published demo password and replace the `Authorization` header with the internal one (secret from the server environment). Untested; verify locally first |
| `deploy/CSP.conf`, `CSP.ini.template` | config | Only in the upstream template repo; render into `build/`, never commit passwords |
| `scripts/deploy_demo.sh` | script | No SSH tooling exists; RESEARCH Pattern 5. Apply the shell conventions above; every run needs author approval (D-11) |
| `data/dataset.sha256` | config | Standard `sha256sum` format |
| Publication checklist | doc | D-17; PKG-05; D-28 secret and personal-data scan |

## Metadata

**Search scope:** `scripts/`, `src/BasketRisk/{Setup,TestSupport,Humidity,Issue}`, `src/BasketRiskFront/`, `data/`, `web/`, root config files.
**Not read:** `check_briefing.sh` body, `06-UI-SPEC.md` body (headings only), `06-VALIDATION.md`.
**Pattern extraction date:** 2026-12-07
