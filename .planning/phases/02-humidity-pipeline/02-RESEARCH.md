# Phase 2: Humidity Pipeline - Research

**Researched:** 2026-12-01
**Domain:** InterSystems IRIS interoperability production (Service -> Process -> Operation), Embedded Python, SCO issue API, Open-Meteo HTTP replay/live
**Confidence:** HIGH (almost every SCO/IRIS claim below was probed live in `sco-ce-setup-sco-1` this session; items that were not are tagged `[ASSUMED]`)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Issue design (brief decision 4)**
- **D-01:** Severity direction is decided by a Workbench check, not by documentation: the first task creates two throwaway issues (severity 1 and severity 5) and looks at which one the Workbench shows as High; the mapping alert/critical -> `severity` then uses two adjacent values in the direction that shows the worse state as higher priority to Sam. Record the result in the phase notes. `urgency` follows the level.
- **D-02:** Impacted object of the issue = the most exposed lot (a `SC_Data.ProductInventory` row) of the zone; the zone is carried in the text, `issueData` and `issueRegion` (<= 32 chars). Works without Phase 3's zone dataset.
- **D-03:** Zone identity = deterministic uid `BasketRisk-humidity-<zoneId>`. The Operation calls `GetIssueById(uid)` to know whether the issue exists; one uid per zone makes "one issue per zone" true by construction.
- **D-04:** A zone that normalised and becomes humid again reopens the same issue (`UpdateIssue(uid, {"status":"open"})`, same uid). On reopen, clear `resolutionNote` (and any stale close data the Operation set) so the issue does not look resolved.
- **D-05:** Close route = `SC.Core.API.KPI.IssueApiImpl.CloseIssue` with a short comment (< 200 chars), then read the issue back; if it is still `open` (silent failure above 512 chars), log an error in the production and retry on the next cycle.
- **D-06:** `SyncIssue` is never used. Only `CreateIssue` and `UpdateIssue` (partial).
- **D-07:** Fields filled: `uid`, `impactedObjectType`/`impactedObjectId`, `severity`, `urgency`, `description` (<= 128: zone, estimated RH, level), `issueData` (<= 512: short JSON with zone, RH, level, since when; Phase 3 adds the impact list), `source = BasketRisk-humidity`, `issueRegion` = zone id. `triggerType` only if the value is accepted. No untested fields.
- **D-08:** Close rule (ISS-04, author's answer 2026-12-01): the zone closes after **2 hours** below the limit, the same parameter as the event duration but its own setting ("hours to close"), adjustable.

**Risk index and event rule (brief decision 1)**
- **D-09:** Model: `Td_zone = factor * Td_out + (1 - factor) * Td_base`; `RH = 100 * es(Td_zone) / es(T_zone)`, `es()` by the Magnus formula. Factor 0 = sealed zone, 1 = fully exposed. `Td_base` is a per-zone constant. `BasketRisk.Humidity.Risk` is a pure function (same inputs, same value), stdlib `math` only.
- **D-10:** Thresholds alert >= 50% RH, critical >= 60% RH (decided in the brief, unchanged). The "N consecutive hours" rule (default 2, adjustable) applies to **each level separately**: alert = N hours in a row >= 50%; critical = N hours in a row >= 60%.
- **D-11:** The level follows the current state in both directions: critical -> alert when RH falls back between 50% and 60% (same issue, `UpdateIssue`), and alert -> closed after "hours to close" below 50% (D-08).
- **D-12:** The Process evaluates one hourly sample per cycle in UTC. Replay time is simulated: the replay starts at 2026-11-20T00:00Z and advances one hour per cycle until the last hour of "today" (2026-12-11), then stops. Restarting the replay resets the state (D-21).
- **D-13:** All times (weather, "today") are UTC; no `timezone=` parameter on the Open-Meteo call.

**Zones (provisional, brief decision 3 comes in Phase 3)**
- **D-14:** Four provisional zones, approved by the author as **provisional**, adjustable before the MVP, read through **one lookup** that Phase 3 will back with the real zone dataset:

| Zone | Zone temperature | Td_base | Draft factor |
|---|---|---|---|
| DOCK (most exposed) | 14 C | 5 C | 0.8 |
| RECEIVING | 16 C | 6 C | 0.5 |
| STORAGE | 18 C | 6 C | 0.25 |
| PICKING (most protected) | 20 C | 7 C | 0.1 |

  Sanity check done in the discussion: with an outside dew point of 5-8 C, DOCK sits near 54-62% RH and STORAGE near 47%, so only DOCK reaches alert and critical on humid days. These numbers are the author's to change; never invent others.

**Weather source (brief decision 5)**
- **D-15:** The Service always calls HTTP. Environment variable `BASKETRISK_WEATHER_URL` sets the base URL; unset = the `weather-mock` container, set = point to the real Open-Meteo (no API key). Same code path for both.
- **D-16:** Latitude/longitude are read from the active warehouse in `SC_Data.Location` (`LOC-WARE-001`, Harrisburg PA, 40.264070, -76.795410) with bound SQL, not written in code.
- **D-17:** `weather-mock` lives in our own compose file at the repo root (never in `sco-ce-setup/`), on the same Docker network as the SCO container, a minimal static server (Python stdlib) returning the recorded JSON in the Open-Meteo hourly-arrays format. It returns the whole file; the Service filters by simulated time (no `start`/`end` handling in the mock).
- **D-18:** Recording: `scripts/record_weather.py` downloads the Open-Meteo **history** once and the JSON (about 500 hours) is committed under `data/`. Because 2026-12-02 to 2026-12-11 has not happened yet (today is 2026-12-01), the recording uses **2025-11-20 to 2025-12-11 and rewrites the dates to 2026** in the same API format. The README must declare that the replay is 2025 weather replayed as 2026.
- **D-19:** Live mode uses the real clock and the live forecast; "today" governs only the replay. The README says live is opt-in and not deterministic.
- **D-20:** If the HTTP call fails (mock down, timeout, Open-Meteo unavailable), the Service logs an error, does not advance the simulated hour, retries on the next cycle and changes no issue.

**Production wiring**
- **D-21:** The Service runs every 30 s by default (adjustable `CallInterval`); each run advances one simulated hour. In live mode the interval must be 1 h (separate setting). On production start/restart the replay begins at 2026-11-20 and the reset deletes only issues whose uid starts with `BasketRisk-humidity-` (`DeleteIssue`) and clears the zone state. Never touches issues that are not ours.
- **D-22:** Zone state (consecutive hours above each limit, hours below, current level, issue uid) lives in a persistent class `BasketRisk.Humidity.ZoneState` (%Persistent, one row per zone, SQL queryable).
- **D-23:** Tunable parameters are production host settings, editable in the Portal without recompiling: "today" (default 2026-12-11), alert/critical thresholds, consecutive hours (2), hours to close (2), call interval.
- **D-24:** Service -> Process carries one hourly sample (hour, outside temperature, outside dew point). The Process loops the zones, calls `Risk`, and sends the Operation only state changes (open, raise, lower, close).

**Testing**
- **D-25:** Fixed cases with an answer key written before running: a test class calls `Risk` with fixed inputs and hand-computed expected values (determinism, criterion 3), and a SQL check confirms exactly one issue per zone and the expected status after the replay (criterion 4). Feeds Phase 6's evaluation.
- **D-26:** First task of the phase: compile `BasketRisk.Humidity.Risk` as a `[Language = python]` class through `LoadDir`. If it fails, fall back to an ObjectScript class with `[Language = python]` only on the method (still Embedded Python, same scope), and report the failure and the fix.

### Claude's Discretion
Exact message and class names beyond the ones in the brief, the Magnus constants (standard values), the layout of `data/` and the compose file name, the JSON shape of `issueData`, how the severity check (D-01) is scripted, and the order of tasks.

### Deferred Ideas (OUT OF SCOPE)
- Lots -> baskets -> orders in `issueData` (ISS-03): Phase 3, bound by the 512-character limit; not decided here.
- Real zone dataset and lot -> zone link, overflow rule for the dock: Phase 3 (brief decision 3).
- "Lots in a zone with an open issue leave the good stock" (`packable`): Phase 4.
- Exercising the load into an empty `SC_Data` and the Workbench compose override question (handoff 5, 6): Phase 6.
- `ImageUrl`/`Type` drops (handoff 2) and the remaining Phase 1 questions 3, 4, 8, 12, 13: not Phase 2 scope.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| HUM-01 | `BasketRisk.Humidity.Service` reads hourly weather from a recorded replay by default (Open-Meteo history, 2026-11-20 to 2026-12-11) | Recorded file is 528 hourly rows, no nulls, same format as the live API (verified, "Weather source" section); mock reachable from the SCO container by network alias (verified); merged compose override pattern (verified with `docker compose config`) |
| HUM-02 | The service can read the live Open-Meteo forecast instead, selected by an environment variable, with no API key | Live forecast answers 200 from inside the container; HTTPS needs an SSL configuration (verified failure of `DefaultSSL`, verified working client config); env var inheritance verified |
| HUM-03 | `BasketRisk.Humidity.Risk` (Embedded Python) returns the estimated in-zone RH | Class-level `[ Language = python ]` class compiles through `LoadDir` and returns deterministic doubles (verified); test vectors computed independently on the host |
| HUM-04 | `BasketRisk.Humidity.Process` flags alert at >= 50% and critical at >= 60% after N consecutive hours | State machine spelled out below; simulated against the recorded data (event timeline = answer-key seed) |
| HUM-05 | "Today" is configurable and defaults to 2026-12-11 | Host setting on the Service; replay stops at the last hour of "today" |
| ISS-01 | `BasketRisk.Issue.Operation` opens one SCO issue per zone when that zone is at risk | Create/exists/update recipes with exact return shapes and error codes (verified); `impactedObjectType = "ProductInventory"` accepted (verified) |
| ISS-02 | Severity rises in the same issue (alert -> critical), never a second issue | Deterministic uid; `CreateIssue` on an existing uid is refused with 400 (verified); partial `UpdateIssue` |
| ISS-04 | The issue closes when the zone normalises (time below limit = 2 h, D-08) | `CloseIssue` recipe + read-back; reopen payload that clears close data (verified) |
</phase_requirements>

## Summary

Every technical unknown listed in CONTEXT can now be closed with evidence, and one decision-affecting surprise was found. The Embedded Python risk (D-26) is resolved: a class-level `[ Language = python ]` class compiles through `LoadDir` in the SCO container and returns identical values for identical inputs, so no ObjectScript fallback is needed. The SCO issue calls needed for D-03 to D-07 all behave as the Phase 1 notes predicted, plus four facts that were not known: the impacted-object type for a lot is the string `ProductInventory`; `CloseIssue` and `GetIssueById` return their real HTTP-style code in the `.code` output argument (not in `%response.Status`); a reopen payload of `{"status":"open","resolutionNote":"","resolutionType":""}` really clears the close data; and `CreateIssue` on an existing uid is refused with 400.

The surprise: **`SC_Data.Location.latitude` and `.longitude` are empty** for `LOC-WARE-001`; only the `coordinates` column holds `40.264070, -76.795410`. D-16 ("read lat/long from `SC_Data.Location`") must parse `coordinates`. A second finding affects the demo, not the build: the recorded weather has all its alert/critical events between 2026-11-21 and 2026-11-27 (after the 2025 -> 2026 date rewrite); by the default "today" (2026-12-11) every humidity issue is closed. The pipeline is correct, but Phases 3 to 5 will see zero open humidity issues at the default "today" unless the author chooses otherwise (Open Question 3).

**Primary recommendation:** Build a pure, unit-testable rule class (`BasketRisk.Humidity.Rule`, ObjectScript) separate from the Ens hosts; keep the Service thin (HTTP + cursor + `SendRequestSync`), the Process stateless apart from `ZoneState`, and put every SCO issue call behind one wrapper used only by the Operation. Pass the env var through a merged compose override (`-f sco-ce-setup/docker-compose.yml -f docker-compose.basketrisk.yml`) that also defines `weather-mock`. Use severity 2 (alert) / 3 (critical) as the expected outcome of the D-01 check (Workbench bands 2 = Medium, 3 = High).

## Project Constraints (from CLAUDE.md)

- Package `BasketRisk`, sources in `src/` (one `.cls` per class, path mirrors package); interop naming `.Service` / `.Process` / `.Operation`.
- Code, comments, README, commit messages in English; Conventional Commits, one logical change per commit.
- Parameterized SQL only, no string concatenation with input. Business rules in Process/service classes, not the REST layer.
- Never change SCO image; never edit `sco-ce-setup/`, `sco-workbench/`, `dataset/`.
- `src/` is not mounted in the container: `docker cp src/. sco-ce-setup-sco-1:/tmp/src`, then `$system.OBJ.LoadDir("/tmp/src","ck",.err,1)`. Always compile and read the output; never report success without it.
- Decisions belong to the author: never invent or change thresholds, durations, zone factors, soft-product lists, KPI definitions. Ask if the brief/CONTEXT does not answer.
- Embedded Python only in the index calculation; everything else ObjectScript (brief section 6).
- SCO skills to follow: `manage-production` (add hosts **disabled**, ask the user before enabling; never use `PoolSize 0` for a host that should stay disabled; hot-apply with `UpdateProduction`, never recompile the production class), `compile-class` (do not claim success unless the compile reports ok).
- GSD workflow enforcement: file edits go through a GSD command.
- Nothing may depend on an API key.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Hourly weather source (replay) | External container (`weather-mock`) | - | InterSystems confirmed the source must be external to IRIS (brief section 7) |
| Weather source (live) | External service (Open-Meteo) | - | Same code path, base URL swapped by env var (D-15) |
| HTTP read, replay cursor, "today" cut-off | Interop edge (Business Service) | Persistent state | Service owns time simulation; Process never sees "today" (D-12, D-24) |
| In-zone RH index | Embedded Python (`Risk`) | - | Brief decision 1 / D-09: the only Python in the project |
| Zone inputs (T_zone, Td_base, factor) | One lookup class (`Zones`) | Phase 3 zone dataset | D-14: single seam so Phase 3 swaps the backing store |
| Event rule (streaks, level, close) | Business Process via a pure `Rule` class | `ZoneState` (persistent) | Business rules live in Process/service classes (CLAUDE.md) |
| SCO issue open/raise/lower/close/reopen/reset | Business Operation via one API wrapper | `SC.Core.API.*IssueApiImpl` | One writer of issues makes "one issue per zone" auditable |
| Tunables (today, thresholds, N, hours to close, interval) | Production host settings | - | D-23: editable in Portal, no recompile |
| Env var plumbing | Docker compose override at repo root | - | Env must exist in the container environment before IRIS starts (verified, see Pitfall 3) |

## Standard Stack

### Core
| Component | Version | Purpose | Why Standard |
|-----------|---------|---------|--------------|
| InterSystems IRIS (SCO CE image) | 2026.1 (Build 234U) [VERIFIED: `$zv` in container, 2026-12-01] | Interop production, persistence, SQL | Mandatory image |
| Ens production `SC.Core.BP.SCDefaultProduction` | running, autostart [VERIFIED: `GetProductionStatus` = 1; `^Ens.AutoStart` = `SC.Core.BP.SCDefaultProduction`] | Host our three items in the active production (not a new one) | `manage-production` skill: add to the active production |
| `Ens.BusinessService` + `Ens.InboundAdapter` | built in; `CallInterval` is `%Numeric`, default 5 [VERIFIED: compiled property probe] | Timer-driven Service; `CallInterval` is the D-21 interval | Standard idiom for a polling service |
| `%Net.HttpRequest` | built in | HTTP GET inside the Service | Works for http (mock) and https (Open-Meteo) [VERIFIED: 200 from container] |
| Embedded Python | 3.12.3 [VERIFIED: `sys.version` via class method] | `Risk` index | Mandatory (D-09/D-26) |
| `%UnitTest` | built in [VERIFIED: ran a passing probe test] | Answer-key tests (D-25) | Native, runs in-container |
| `python:3.12-alpine` (Docker Hub official image) | tag 3.12-alpine [VERIFIED: `docker manifest inspect` OK; pulled and served JSON this session] | `weather-mock` base image running a stdlib script | No third-party Python packages needed |
| Open-Meteo archive + forecast APIs | `/v1/archive`, `/v1/forecast` [CITED: open-meteo.com/en/docs/historical-weather-api] | Recording and live mode | No API key; free tier 600/min, 5000/h, 10000/day, non-commercial [CITED: open-meteo.com/en/pricing] |

### Supporting
| Component | Purpose | When to Use |
|-----------|---------|-------------|
| `scripts/record_weather.py` (stdlib `urllib`, `json`) | One-off recording + 2025 -> 2026 date rewrite (D-18) | Run once, commit `data/weather-replay.json` |
| `scripts/weather_mock.py` (stdlib `http.server`) | Serves the recorded JSON for **any** GET path | Mounted into `weather-mock` |
| `%Net.URLParser` | Split `BASKETRISK_WEATHER_URL` into scheme/host/port [VERIFIED: `host=weather-mock port=8080 scheme=http path=/x`; https URL gives empty port] | Service request building |
| `Security.SSLConfigs` | Client TLS config for https | Live mode only |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `%Net.HttpRequest` in the Service | `EnsLib.HTTP.OutboundAdapter` in an Operation | Idiomatic Ensemble, but D-15/D-24 define the Service as the HTTP reader; adapter class exists [VERIFIED] if the author later wants it |
| Code-based `Ens.BusinessProcess` | BPL | BPL is harder to unit test and to diff; code-based is plain `.cls` in `src/` |
| External Docker network | Merged compose override | The override is simpler and verified (below) |
| `nginx:alpine` for the mock | Python stdlib handler | nginx needs path mapping for `/v1/forecast`; plain `python -m http.server` returns 404 for that path [VERIFIED] so a 20-line handler is required |

**Installation:** no package manager installs. Only a Docker image pull: `docker pull python:3.12-alpine` (already pulled on this machine during research).

**Version verification:** no npm/PyPI/crates packages are recommended; nothing for `npm view`/`pip index`/`cargo search`.

## Package Legitimacy Audit

No external packages are installed by this phase (stdlib Python only, built-in IRIS classes). The one external artifact is the Docker Hub official image `python:3.12-alpine`, confirmed with `docker manifest inspect` and run successfully on 2026-12-01.

| Package | Registry | Age | Downloads | Source Repo | Verdict | Disposition |
|---------|----------|-----|-----------|-------------|---------|-------------|
| `python:3.12-alpine` | Docker Hub (official image) | years | n/a | github.com/docker-library/python | not run through the seam (not an npm/PyPI/crates package) | Approved (official library image) |

**Packages removed due to [SLOP] verdict:** none
**Packages flagged as suspicious [SUS]:** none

## Architecture Patterns

### System Architecture Diagram

```
 host: scripts/record_weather.py ──(once)──> data/weather-replay.json (2025 weather, dates rewritten to 2026)
                                                      │ bind mount (read-only)
                                                      v
 ┌──────────────────────────── docker network sco-ce-setup_default ─────────────────────────────┐
 │  weather-mock (python:3.12-alpine, scripts/weather_mock.py)   any GET -> whole JSON            │
 │        ^  http://weather-mock:8080            ^  https://api.open-meteo.com  (live, opt-in)   │
 │        │ BASKETRISK_WEATHER_URL unset         │ BASKETRISK_WEATHER_URL set (container env)    │
 │  ┌─────┴──────────────── SCO container (IRIS, namespace SC, production SCDefaultProduction) ─┐ │
 │  │ Humidity.Service  (Ens.InboundAdapter, CallInterval=30s)                                   │ │
 │  │   1 read env, build URL, lat/lon from SC_Data.Location.coordinates (bound SQL)             │ │
 │  │   2 GET -> parse hourly arrays; pick index (replay: cursor; live: current UTC hour)        │ │
 │  │   3 stop if hour > end of "today" (replay) ; on HTTP error: log, keep cursor, return       │ │
 │  │   4 SendRequestSync  Sample{hour, tempOut, dewPointOut, reset?}                            │ │
 │  │              v                                                                             │ │
 │  │ Humidity.Process (Ens.BusinessProcess, PoolSize 1)                                         │ │
 │  │   for zone in Zones.List():  RH = Risk.Rh(...) [Embedded Python]                           │ │
 │  │      ZoneState (persistent) --> Rule.Evaluate(state, RH, settings) --> action or none      │ │
 │  │   action = open | raise | lower | close | reset     (only on change vs APPLIED level)       │ │
 │  │              v  SendRequestSync  IssueRequest{action, zoneId, level, rh, hour, since}      │ │
 │  │ Issue.Operation (Ens.BusinessOperation)                                                    │ │
 │  │   GetIssueById(uid) -> exists?  -> CreateIssue | UpdateIssue | CloseIssue + read-back      │ │
 │  │              v                                                                             │ │
 │  │   SC_Data.Issue  (one row per zone: uid BasketRisk-humidity-<zoneId>)  -> Workbench/REST    │ │
 │  └────────────────────────────────────────────────────────────────────────────────────────────┘ │
 └────────────────────────────────────────────────────────────────────────────────────────────────┘
```

### Recommended Project Structure
```
src/BasketRisk/
├── Humidity/
│   ├── Risk.cls          # [Language=python] class, pure Rh()  (D-09, D-26)
│   ├── Zones.cls         # the ONE lookup: List(), Get(zoneId) -> tempC, tdBase, factor (D-14)
│   ├── ZoneState.cls     # %Persistent, unique index on ZoneId (D-22)
│   ├── Rule.cls          # PURE state machine: Evaluate(...) -> new counters + desired level (no Ens, no SQL)
│   ├── Sample.cls        # Ens.Request: Hour, TempOut, DewPointOut, Reset
│   ├── Service.cls       # HTTP read + cursor + "today"
│   └── Process.cls       # loop zones, call Risk + Rule, send actions
├── Issue/
│   ├── Request.cls       # Ens.Request: Action, ZoneId, Level, Rh, Hour, Since
│   ├── Response.cls      # Ens.Response: Ok, Message
│   ├── Api.cls           # thin wrapper over the SC issue APIs (stubs, return-shape handling)
│   └── Operation.cls     # maps Action -> wrapper calls, read-back checks
├── Setup/
│   └── Production.cls    # idempotent Install(): add the 3 items DISABLED, set settings
└── Test/
    ├── RiskTest.cls, RuleTest.cls, ZoneTest.cls (+ SQL/issue check driven from a script)
scripts/  record_weather.py  weather_mock.py  run_tests.sh (Wave 0)
data/     weather-replay.json
docker-compose.basketrisk.yml       # override: weather-mock + env var for the sco service
```

### Pattern 1: Embedded Python index class (verified to compile and run)
**What:** class-level `Language = python`, pure function, doubles in, double out.
**Example:**
```objectscript
/// Source: probed in sco-ce-setup-sco-1 on 2026-12-01 (compiled via LoadDir, returned 57.74339705866839978 twice)
Class BasketRisk.Humidity.Risk Extends %RegisteredObject [ Language = python ]
{
/// Estimated in-zone RH (percent). Pure: same inputs, same output.
ClassMethod Rh(tdOut As %Double, tZone As %Double, factor As %Double, tdBase As %Double) As %Double
{
    import math
    A = 17.625
    B = 243.04
    def es(t):
        return math.exp(A * t / (B + t))   # the 6.1094 pre-factor cancels in the ratio
    td = factor * tdOut + (1.0 - factor) * tdBase
    return 100.0 * es(td) / es(tZone)
}
}
```
Verified vectors (host Python and IRIS agree to the digits shown): `Rh(6,14,0.8,5)` = `57.74339705866839`; `Rh(8,18,0.25,6)` = `46.942992338203`; `Rh(5,14,0.8,5)` = `54.62481701439554`; `Rh(8,14,0.8,5)` = `64.45622343263052`; `Rh(5,18,0.25,6)` = `44.5755614621734`; `Rh(14,14,1,5)` = `100.0` (invariant: factor 1 and Td_out = T_zone gives exactly 100); `Rh(0,20,0,7)` = `42.883660259810405` (factor 0 ignores Td_out). The constants `17.625 / 243.04` are the Alduchov-Eskridge Magnus set `[ASSUMED]` (training knowledge); CONTEXT leaves "standard values" to discretion. Sensitivity was measured: over the recorded data, the alternative sets (Bolton 17.67/243.5, 17.27/237.7, WMO 17.62/243.12) change hours >= 50 / >= 60 by at most 3 hours in DOCK (Bolton only) and never change which zones have events [VERIFIED: simulation run this session]. Do not round inside `Risk`: STORAGE touches 50.02 on 2026-11-26T16:00 and 50.62 at 17:00, so rounding before the threshold compare could flip a boundary. Round only for text (`description`, `issueData`).

### Pattern 2: Event rule as a pure state machine (recommended reading of D-10/D-11/D-08)
Per zone, per sample (RH computed once, no rounding):
```
ha = RH >= alertTh ? ha+1 : 0          # hours in a row >= 50
hc = RH >= critTh  ? hc+1 : 0          # hours in a row >= 60
hb = RH >= alertTh ? 0 : hb+1          # hours in a row below 50
desired =  hc >= N        -> critical
           ha >= N        -> alert
           level != none and hb >= hoursToClose -> none (close)
           otherwise      -> keep current level (no change)
```
Consequences that match D-10/D-11: opening needs N hours at >= 50 (a zone that jumps to >= 60 opens directly at critical); critical -> alert as soon as the 60% streak breaks while RH stays in [50, 60) (no hysteresis); alert/critical -> closed after `hoursToClose` hours below 50; while below 50 for fewer than `hoursToClose` hours the level is **kept** (Open Question 1). Put this in `BasketRisk.Humidity.Rule` as a ClassMethod with plain inputs/outputs so `%UnitTest` can feed it the 528-hour series without a production.

Send an action only when `desired != applied` where `applied` is the level the issue is known to reflect (a field in `ZoneState` updated only after the Operation answers OK). Then a failed `CreateIssue`/`CloseIssue` is retried on the next cycle automatically, which is what D-05 and D-20 ask for.

Expected transitions at default settings (N = 2, hoursToClose = 2) over the recorded series, after the 2025 -> 2026 rewrite (hours are UTC, level changes shown at the sample that triggers them) [VERIFIED: simulation run this session on the file recorded from the live archive API]:

| Zone | Transitions |
|---|---|
| DOCK | 2026-11-21T03:00 open alert; 11-21T20:00 raise to critical; 11-22T17:00 lower to alert; 11-22T21:00 close; 11-23T17:00 reopen alert; 11-23T19:00 close; 11-25T19:00 reopen alert; 11-25T20:00 raise to critical; 11-26T23:00 lower to alert; 11-27T01:00 close |
| RECEIVING | 11-21T16:00 open alert; 11-22T19:00 close; 11-25T20:00 reopen alert; 11-26T17:00 raise to critical; 11-26T20:00 lower to alert; 11-27T00:00 close |
| STORAGE | 11-26T17:00 open alert; 11-26T20:00 close |
| PICKING | none (max 44.5% RH) |

This table is a seed for the D-25 answer key only. It must be recomputed independently (a host-side script reading the same JSON) and written down before the replay runs; it assumes the "keep level in grace" reading above.

### Pattern 3: SCO issue wrapper (every shape below was observed this session)
```objectscript
/// SKETCH: the call signatures and return shapes were each observed in sco-ce-setup-sco-1 on 2026-12-01
/// (see the "Issue API facts" table); this exact wrapper body was not compiled as written, so test it first.
ClassMethod Call(op As %String, uid As %String, body As %DynamicObject = "", Output code As %Integer) As %DynamicObject
{
    new %request, %response               // stubs are percent variables: NEW them so they do not leak
    set %request = ##class(%CSP.Request).%New()
    set %response = ##class(%CSP.Response).%New()
    set code = ""
    if op = "create"      { set r = ##class(SC.Core.API.Data.IssueApiImpl).CreateIssue(body) }
    elseif op = "update"  { set r = ##class(SC.Core.API.Data.IssueApiImpl).UpdateIssue(uid, body) }
    elseif op = "get"     { set r = ##class(SC.Core.API.Data.IssueApiImpl).GetIssueById(uid, .code) }
    elseif op = "close"   { set r = ##class(SC.Core.API.KPI.IssueApiImpl).CloseIssue(uid, body, .code) }
    elseif op = "delete"  { set r = ##class(SC.Core.API.Data.IssueApiImpl).DeleteIssue(uid) }
    // success of create/update returns a JSON *string*; failures and get/close/delete return an object
    if '$isobject(r) { set r = {}.%FromJSON(r) , code = $select(op="create":201, 1:200) }
    elseif (op '= "get") && (op '= "close") { set code = +%response.Status }
    quit r
}
```
Rules for callers: success of create = the call returned a string (HTTP 201); success of update = string; for `get` and `close` read **`code`** (the output argument), because `%response.Status` stays at `200 OK` even when `code` is 404 or 400 [VERIFIED]. `delete`: object with `Status = "Success"`.

### Pattern 4: Operation actions (D-03, D-04, D-05)
- **open**: `get(uid)` -> code 404 => `create` with the D-07 body. code 200 and `status = closed` => reopen (below). code 200 and `status = open` => treat as `update` (idempotent). Never rely on a deleted/cleaned closed issue still existing: if a reopen `update` returns 404, fall back to `create` (the retention of `SC.Core.Tasks.CleanUpIssues` is hidden in deployed code, see Pitfall 9).
- **reopen** body (clears close data; verified): `{"status":"open","resolutionNote":"","resolutionType":"","severity":..,"urgency":..,"description":..,"issueData":..}`.
- **raise / lower**: `update` with `severity`, `urgency`, `description`, `issueData` (partial).
- **close**: `close(uid, {"comment": "<< 200 chars>"})`, then `get(uid)`; if `status` is still `open`, return an error status so the Process keeps `applied` unchanged and the next cycle retries (D-05). `CloseIssue` on an already closed issue answers `code=400 "already closed. No further update allowed."`: treat as success only after confirming `status = closed` with `get`.
- **reset** (D-21): bound SQL `SELECT uid FROM SC_Data.Issue WHERE uid %STARTSWITH ?` with `BasketRisk-humidity-`, then `delete` each. Never a bare `DELETE` and never any other prefix.

Issue body (D-07), values verified accepted: `impactedObjectType = "ProductInventory"` with `impactedObjectId = <lot uid>`; `triggerType = "API"`; `source = "BasketRisk-humidity"`; `issueRegion` = zone id (32 chars exactly accepted, 33 refused); `description` exactly 128 characters accepted.

Severity/urgency mapping, D-01: see "Severity direction" below.

### Pattern 5: Service skeleton (cursor, today, errors)
```objectscript
// Skeleton, signatures verified via %Dictionary: OnProcessInput(pInput:%RegisteredObject,*pOutput:%RegisteredObject,&pHint:%String) As %Status ; OnInit() As %Status
Class BasketRisk.Humidity.Service Extends Ens.BusinessService
{
Parameter ADAPTER = "Ens.InboundAdapter";
Parameter SETTINGS = "Today,TargetConfigName,LivePollSeconds,WeatherSSLConfig";
Property Today As %String [ InitialExpression = "2026-12-11" ];          // HUM-05
Property TargetConfigName As Ens.DataType.ConfigName [ InitialExpression = "BasketRisk.Humidity.Process" ];
Property Cursor As %Integer [ InitialExpression = 0 ];                    // array index in replay; in-memory on purpose (D-21: restart = reset)
Property NeedsReset As %Boolean [ InitialExpression = 1 ];               // first sample after OnInit carries Reset=1
Method OnInit() As %Status { set ..Cursor = 0, ..NeedsReset = 1  quit $$$OK }
Method OnProcessInput(pInput As %RegisteredObject, Output pOutput As %RegisteredObject, ByRef pHint As %String) As %Status
{
    set base = $system.Util.GetEnviron("BASKETRISK_WEATHER_URL")          // "" when unset OR empty string -> replay
    // 1 build request (Parse base), 2 GET /v1/forecast?...  3 on error: $$$LOGERROR, quit $$$OK  (no cursor advance, D-20)
    // 4 live: pick current UTC hour, skip if hour <= last processed; replay: arrays "time"[Cursor], stop when > Today_T23:00
    // 5 SendRequestSync(..TargetConfigName, sample, .resp) ; only on $$$ISOK advance Cursor
    quit $$$OK
}
}
```
Time arrays look like `2026-11-20T00:00` (no zone suffix); the response has `utc_offset_seconds: 0`, `timezone: "GMT"` when no `timezone` parameter is sent [VERIFIED: live and archive responses]. Derive the replay start from `time[0]` of the file instead of hard-coding 2026-11-20 (the recorded file starts there anyway). Compare hours as strings (`T00:00` ISO text sorts correctly) or with `$zdatetimeh`.

### Anti-Patterns to Avoid
- **One issue per state change** (never `CreateIssue` without `get(uid)` first): `CreateIssue` on an existing uid is refused (400 "Failed to save object Issue as given UID already exists") [VERIFIED], but a fallback `create` after a 404 is the only legitimate second create.
- **Trusting `%response.Status` after `get`/`close`** (Pitfall 1).
- **Deleting by `LIKE` string concatenation** (parameterize the prefix; use `%STARTSWITH ?`).
- **Putting the rule in the Service/Operation** (untestable without a production).
- **`PoolSize 0`** on any of our hosts (shares the `Ens.Actor` pool and runs even when disabled, per `manage-production`).
- **Recompiling `SC.Core.BP.SCDefaultProduction`** or stop/start for host changes (use `Ens.Director.UpdateProduction`).
- **Piping multi-line `{ }` blocks into `iris session`** (see Pitfall 11): use one-line commands or compile helper class methods.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Polling timer | `HANG` loop or a task | `Ens.InboundAdapter` `CallInterval` | Built-in, adjustable in Portal (D-21/D-23) |
| HTTP client + JSON | sockets, string splitting | `%Net.HttpRequest`, `{}.%FromJSON()` | Verified end to end against Open-Meteo |
| URL splitting | `$piece` parsing | `##class(%Net.URLParser).Parse(url,.c)` (use `do`; it returns no value) | Verified; handles scheme/host/port/path |
| Magnus / dew-point maths | tables or approximations | Python `math.exp` in `Risk` | Pure, deterministic |
| Test runner | ad hoc `write` checks | `%UnitTest.Manager.RunTest` | Verified in this container (see Validation) |
| Issue storage and lifecycle | raw `SC.Data.Issue` writes | `SC.Core.API.Data.IssueApiImpl` / `SC.Core.API.KPI.IssueApiImpl` | Phase 1 rung 1 covers everything; no raw write was ever needed |
| TLS trust | disabling verification | A client `Security.SSLConfigs` entry with `VerifyPeer=1` and the system CA bundle | Verified working (below) |
| Production wiring | clicking in the Portal | An idempotent `BasketRisk.Setup.Production.Install()` using `Ens.Config.Production/Item/Setting` | Portal edits do not survive a clean clone (PKG-01) |
| Static mock server | nginx config | 20-line `http.server.BaseHTTPRequestHandler` answering every GET path | `python -m http.server` returns 404 for `/v1/forecast` [VERIFIED] |

**Key insight:** the risky parts of this phase are not algorithmic; they are seams (return shapes, env propagation, stale status codes, silent failures). Wrap each seam once and test it.

## Runtime State Inventory

> Not a rename/refactor/migration phase. Omitted, except for state the phase itself creates:

| Category | Items Found | Action Required |
|----------|-------------|------------------|
| Stored data | `SC_Data.Issue` is at 0 rows now [VERIFIED after probe cleanup]; `BasketRisk_Humidity.ZoneState` will be new | Reset must delete only `BasketRisk-humidity-*` issues (D-21) |
| Live service config | Production items live in the config store, not in git | `Setup.Production.Install()` recreates them (idempotent) |
| OS-registered / Secrets | None; no API key anywhere | None |
| Build artifacts | `/tmp/src` copies in the container (root-owned after `docker cp`) | Remove with `docker exec -u root` |

## Common Pitfalls

### Pitfall 1: Stale `%response.Status` after `GetIssueById` and `CloseIssue`
**What goes wrong:** `%response.Status` reads `200 OK` while the call really failed. **Why:** these two methods return their code through the `.code` output argument. **Evidence:** `get` of an absent uid printed `http=200 OK code=404`; second `close` printed `http=200 OK code=400 ... already closed. No further update allowed.` [VERIFIED]. **Avoid:** use `.code` for `get`/`close`; use `$isobject(r)` and `%response.Status` for `create`/`update`/`delete`. (Phase 1 notes say "HTTP-style code is in `%response.Status`"; that is true for create/update/delete only.)

### Pitfall 2: `SC_Data.Location.latitude/longitude` are empty
**What goes wrong:** D-16 as written returns two empty strings. **Evidence:** row `LOC-WARE-001` columns `latitude=` and `longitude=` empty; `coordinates=40.264070, -76.795410`, `type=Warehouse`, `status=Active`; exactly one warehouse row [VERIFIED: bound-free probe 2026-12-01]. **Avoid:** `SELECT coordinates FROM SC_Data.Location WHERE type = ? AND status = ?` (bind `Warehouse`, `Active`), split on `,`, `$zstrip` spaces, validate both are numeric in range before building the URL; if the warehouse is missing, log an error and do not call.

### Pitfall 3: The env var must exist in the container environment (and empty means unset)
**What goes wrong:** `export BASKETRISK_WEATHER_URL=...` on the host does nothing. **Evidence:** a JOBbed process inherits the parent session's environment (probe printed `bar` for both `$system.Util.GetEnviron` and Python `os.environ`); the production's jobs therefore see whatever the container (or the process that started them) had. The `sco` service has no `environment:` for it today. A compose override that interpolates `${BASKETRISK_WEATHER_URL:-}` renders `BASKETRISK_WEATHER_URL: ""` when unset [VERIFIED with `docker compose config`], so the Service must treat an empty string as replay. Changing the variable recreates the `sco` container (data is durable in `sco-ce-setup/external/dur`; the production autostarts per `^Ens.AutoStart` [VERIFIED]).
**Avoid:** read it with `$system.Util.GetEnviron` on every cycle; document the two commands in the README; do not try `SetEnviron` from the Service (it does not propagate to other jobs).

### Pitfall 4: Editing a host setting restarts that host (and resets the replay)
**What goes wrong:** changing "today" in the Portal and applying it restarts the Service job, whose `OnInit` resets the replay and (via the reset action) deletes the humidity issues. **Why:** D-21 defines restart = reset. This is the intended way to change "today", but surprising for a demo. **Avoid:** keep the cursor in memory on the Service (so a Process/Operation restart does not reset the replay), do the reset by sending a flagged first sample after `OnInit`, and say so in the README.

### Pitfall 5: HTTPS needs an SSL configuration
**What goes wrong:** `req.SSLConfiguration = "DefaultSSL"` fails: `SSL/TLS configuration 'DefaultSSL' is not activated` [VERIFIED]. **Evidence of what works:** existing client config `ISC.FeatureTracker.SSL.Config` (Type 0, VerifyPeer 0) returned 200 [VERIFIED], and a freshly created `Security.SSLConfigs` entry (Type 0, VerifyPeer 1, `CAFile = /etc/ssl/certs/ca-certificates.crt`, created in `%SYS`, deleted afterwards) returned 200 [VERIFIED]. **Avoid:** create a dedicated config (for example `BasketRisk.OpenMeteo`) in `Setup.Production.Install()` with `VerifyPeer=1`; do not borrow the FeatureTracker config (it does not verify the peer). Only needed in live mode; the mock is plain http.

### Pitfall 6: Live mode double-counts an hour
**What goes wrong:** with a 30 s `CallInterval` the live Service sees the same UTC hour many times; the streak counters would advance every call. **Avoid:** (a) `LivePollSeconds` setting (default 3600, D-21 "separate setting") so the Service skips live calls until it elapses, and (b) make the Process idempotent per hour: ignore a sample whose hour is `<=` `ZoneState.LastHour`. Also free-tier limits are 600/min, 5000/h, 10000/day [CITED: open-meteo.com/en/pricing], far above hourly polling.

### Pitfall 7: `CloseIssue` over 512 characters reports success and does nothing
Known from Phase 1 [CITED: SPK-01-issue-payload.md]. Keep the comment < 200 chars (D-05) and always `get` after `close`.

### Pitfall 8: Passing "today" semantics through the replay boundary
"Today" = 2026-12-11 means the last simulated sample is `2026-12-11T23:00`. Today earlier than the file start yields zero samples (log once, do nothing); today later than the file end stops at the last array element (528th hour). The Service keeps being invoked after the replay is done; log "replay complete" once, not every 30 s.

### Pitfall 9: Closed issues might be cleaned up by SCO
Task `SC_MasterTask` runs every minute and `SC.Core.Tasks.CleanUpIssues` exists, but its body is deployed and unreadable and its retention is unknown; Phase 1 only watched ~150 s [CITED: SPK-01-issue-lifecycle.md]. **Avoid:** the Operation's `open` action already handles "uid not found" by creating it again; a unit/integration check should cover reopen-after-404.

### Pitfall 10: Float noise at the threshold
Compare the unrounded double with `>=`. The answer key must record the exact RH at boundary hours (STORAGE 50.02 and 50.62; DOCK 49.9 and 50.2 appear as the first/last hours of events), so the test never depends on a rounding rule that was not decided.

### Pitfall 11: `iris session` line mode breaks multi-line blocks
A `for { ... }` spread over several lines piped to `iris session` produced `<SYNTAX>` in this session; one-line commands (as in Phase 1's `run-cos.sh` files) and class methods compiled through `LoadDir` work. Put helper logic in classes.

### Pitfall 12: Compose override paths resolve against the first file
With `-f sco-ce-setup/docker-compose.yml -f docker-compose.basketrisk.yml`, a relative `./data` in the override resolves against `sco-ce-setup/`; use `../data` (renders to `<repo>/data` [VERIFIED with `docker compose config`]) or an absolute path (Phase 1 used an absolute path for the Workbench override).

### Pitfall 13: Unit test runner needs a directory tree
`%UnitTest.Manager.RunTest("BasketRiskProbe/Test","/noload/nodelete")` failed with `ERROR #5007: Directory name '/tmp/BasketRiskProbe/Test/' is invalid`; with `^UnitTestRoot` pointing at a copied tree and no `/noload`, the same suite loaded, ran and printed `All PASSED` [VERIFIED].

## Code Examples

### Weather response format (live and archive), as read this session
```json
{"latitude":40.246044,"longitude":-76.85394,"utc_offset_seconds":0,"timezone":"GMT",
 "hourly_units":{"time":"iso8601","temperature_2m":"°C","dew_point_2m":"°C"},
 "hourly":{"time":["2025-11-20T00:00","2025-11-20T01:00"],"temperature_2m":[...],"dew_point_2m":[...]}}
```
Recorded call: `https://archive-api.open-meteo.com/v1/archive?latitude=40.264070&longitude=-76.795410&start_date=2025-11-20&end_date=2025-12-11&hourly=temperature_2m,dew_point_2m` -> 528 hours (`2025-11-20T00:00` .. `2025-12-11T23:00`), 0 nulls, dew point range -19.3 .. 12.4 C [VERIFIED]. Live call used by the Service in both modes: `GET /v1/forecast?latitude=..&longitude=..&hourly=temperature_2m,dew_point_2m&past_days=1&forecast_days=1` -> 48 hourly values from yesterday 00:00 GMT [VERIFIED against the live API]. The mock ignores path and query (D-17), so it needs no `past_days` handling. Rewrite for D-18: replace the leading `2025-` with `2026-` in every `time` value (the window 11-20 to 12-11 contains no leap day, so a string replace is safe) `[ASSUMED]` for the leap-day claim only because the window is fixed.

### Weather mock (stdlib)
```python
# scripts/weather_mock.py  -- serve the recorded JSON for ANY GET path
import http.server, pathlib
DATA = pathlib.Path("/data/weather-replay.json").read_bytes()
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(DATA))); self.end_headers(); self.wfile.write(DATA)
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(("0.0.0.0", 8080), H).serve_forever()
```

### Compose override (renders correctly with the base file)
```yaml
# docker-compose.basketrisk.yml  (repo root).  Use:
#   docker compose -f sco-ce-setup/docker-compose.yml -f docker-compose.basketrisk.yml up -d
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
No `ports:` entry: the mock is reachable only from inside the compose network (the SCO container reached a sibling container by its network alias `weather-mock` [VERIFIED]). Because the override joins the project `sco-ce-setup`, the mock lands on `sco-ce-setup_default` automatically.

### Severity direction (D-01), what the check will show
The Workbench bands, read from source this session:
```
73	/** Band an SCO severity/urgency integer. Absent or non-numeric → null. */
74	export function bandOf(value: unknown): IssueBand | null {
...
77	  if (n >= 3) return 'High';
78	  if (n === 2) return 'Medium';
79	  return 'Low';
```
[VERIFIED: sco-workbench/backend/src/issues/issue-list.ts:73-80; matches Phase 1's observations: severity 1 Low, 2 Medium, 3 to 5 High]. So severity 5 shows `High` and 1 shows `Low`; higher number = more severe in the UI, in `SC.Core.Data.Internal.Issue` ("the higher the value, the more severe") and in the Workbench's "By Severity" nav. Only the KPI skill text ("1 = most critical") says otherwise. **Expected outcome of the D-01 check: alert = severity 2 (Medium), critical = severity 3 (High); urgency 2 / 3.** Urgency band 3 was not observed directly (1 Low, 2 Medium, 5 High were), but `bandOf` is the function used for both; confirm with the same check. The check itself (two throwaway issues, severity 1 and 5, `source = BasketRisk-humidity-check`, deleted afterwards through `DeleteIssue`) plus a human look at Issue Management stays as the first-task gate (human_verify_mode is end-of-phase; the visual part is a `checkpoint:human-verify`).

### Issue API facts observed this session (probe uids `BasketRisk-research-probe-*`, all deleted; `SC_Data.Issue` back to 0 rows)
| Call | Observed result |
|---|---|
| `CreateIssue` with `impactedObjectType="ProductInventory"`, `impactedObjectId=<lot uid d9abe5f0-...>`, `issueRegion="DOCK"`, `source="BasketRisk-humidity"`, `triggerType="API"`, `issueData="{}"` | 201, returns JSON string, `status` `open` |
| Same with `impactedObjectType="SC_Data.ProductInventory"` | 404 `Unable to find SC_Data.ProductInventory with uid [...]` |
| `description` of exactly 128 chars; `issueRegion` of exactly 32 chars | accepted (201) |
| `issueRegion` of 33 chars | 400 `ERROR #9406 ... field, issueRegion` |
| `UpdateIssue(uid, {"severity":3,"urgency":3,"description":"raised"})` | 200, string, partial |
| `CloseIssue(uid, {"comment":"zone normalised after 2h below limit"})` | `code=200`, `status` `closed`, `resolutionType` `manual`, note stored |
| `CloseIssue` again on the closed issue | `code=400` "already closed. No further update allowed." |
| `UpdateIssue(uid, {"status":"open","resolutionNote":"","resolutionType":""})` | 200; GET shows no `resolutionType`/`resolutionNote`; SQL shows empty; status `open` |
| `GetIssueById`/`UpdateIssue`/`CloseIssue` on an absent uid | `code=404` / `http=404` / `code=404`, "No Issue with uid [...] was found." |
| `CreateIssue` on an existing uid | 400 "Failed to save object Issue as given UID already exists" |
| `DeleteIssue` | 200 object `Status: "Success"` |

### Production install (properties verified, procedure is the standard idiom)
`Ens.Config.Item` has `Name`, `ClassName`, `Enabled` (default 1), `PoolSize`, `Settings` (list of `Ens.Config.Setting` with `Name`, `Value`, `Target` default `"Adapter"`) [VERIFIED: compiled property probe]. Pattern: `Ens.Config.Production.%OpenId("SC.Core.BP.SCDefaultProduction")`, find-or-create the item by `Name`, set `Enabled = 0`, `PoolSize = 1`, add settings (`Target = "Host"` for host properties such as `Today`, `Target = "Adapter"` for `CallInterval`), `%Save`, then `Ens.Director.UpdateProduction()` `[ASSUMED]` for the exact call sequence (taken from the `manage-production` skill's description, not exercised here). Existing production items are 7 SCO hosts (Bulk Upload..., Run Issue Analysis, ...) that must be preserved. Keep our three hosts **disabled** until a human checkpoint approves enabling (manage-production rule): the Service's first cycle performs the reset that deletes `BasketRisk-humidity-*` issues.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Embedded Python only through `##class(%SYS.Python).Import` (Phase 1 probe) | Python methods/classes compiled in `.cls` via `[ Language = python ]` | verified here on 2026.1 | D-26 fallback not needed |
| `version:` key in compose files | omitted (Compose v5.7.1 warns it is obsolete) | n/a | Do not add `version:` to our override |

**Deprecated/outdated:** `DefaultSSL` as an HTTPS client config in this image (not activated).

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Magnus constants 17.625 / 243.04 are a standard set (Alduchov-Eskridge) | Pattern 1 | Low: sensitivity run shows alternatives change at most 3 DOCK-critical hours; author may want to name the set in the README |
| A2 | `Ens.Config.Item` insert + `UpdateProduction()` sequence works exactly as in the `manage-production` description | Production install | Medium: first task of the install plan should run it against a throwaway item and confirm |
| A3 | Rewriting `2025-` to `2026-` is safe because the fixed window has no leap day | Code Examples | Low |
| A4 | `CleanUpIssues` might remove old closed issues (body unreadable) | Pitfall 9 | Medium: handled by the create-on-404 fallback either way |
| A5 | Production hosts started at container boot inherit the container environment (inheritance was verified for a JOBbed child of a session, not for the autostart path) | Pitfall 3 | Medium: verify once with a debug log line printing the env var from inside the running Service |
| A6 | Level is kept (not lowered) while below 50% for fewer than `hoursToClose` hours | Pattern 2 | Medium: author's call (Open Question 1) |
| A7 | `SendRequestSync` Service -> Process -> Operation inside `OnProcessInput`/`OnRequest` with PoolSize 1 gives in-order, serialized processing | Architecture | Low: standard Ensemble semantics, not exercised |
| A8 | `%Net.HttpRequest.Timeout` and `Ens.Util` log macros (`$$$LOGERROR`) behave as in standard IRIS | Pattern 5 | Low |

## Open Questions

1. **What level does an issue show while RH is below 50% but the 2-hour close timer has not elapsed?**
   - What we know: D-10/D-11 define raising, critical -> alert in the 50-60 band, and closing after `hoursToClose` below 50%.
   - What's unclear: the level during the grace hours, for example critical, then 49% for one hour. 
   - Recommendation: keep the current level (fewest writes, matches the simulation above). The author confirms or asks for "drop to alert". Never invent; default is documented in Rule and the answer key.
2. **Which lot is "the most exposed lot of the zone" in Phase 2?**
   - What we know: no lot -> zone link exists until Phase 3; `ProductInventory` has 38 soft-item lots with `quantity > 0` and `expirationDate >= 2026-12-11` (soft list = PART001, PART003, PART004, PART005, PART006 from brief decision 2); the earliest is `d9abe5f0-6cc5-4c2d-afac-3991f6893ea7` (PART003, qty 1690, expires 2026-12-14).
   - What's unclear: the selection rule before Phase 3.
   - Recommendation: a single bound-SQL rule shared by all zones: earliest-expiring soft-list lot with `quantity > 0` and `expirationDate >= today`; the same lot may back several zones (issue uids differ by zone). Flag as provisional in notes; Phase 3 replaces it with the real link.
3. **At the default "today" every humidity issue is closed.**
   - What we know: all events fall between 2026-11-21 and 2026-11-27 (after the date rewrite); by 12-11 nothing is open [VERIFIED: simulation]. The first alert comes at index 27 of 528 (about 14 minutes at 30 s), the last event ends at index 169 (about 85 minutes), the whole replay is about 4.4 hours at 30 s.
   - What's unclear: whether the author wants a different default replay window or "today" for the Monday-morning story (Phase 3 impact list, Phase 4 "lots in a zone with an open issue", Phase 5 KPI "open issues" all depend on at least one open issue). D-18 fixes the window; the recording script could take a different 2025 span without code change.
   - Recommendation: do not change anything now; raise it at the Phase 3 discuss. Meanwhile the `Today` setting lets a demo stop the replay at, for example, 2026-11-26 where DOCK and RECEIVING are open.
4. **Replay pace for the demo.** 30 s per hour is the CONTEXT default; the interesting events sit in the first ~85 minutes. A faster `CallInterval` (setting) is within D-23; no new parameter is needed. Just document it.
5. **`BASKETRISK_WEATHER_URL` flip needs a container recreate.** That is a Docker constraint, not a design choice; the README must give the exact two commands and say the SCO data persists.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Docker + Compose | mock, env var | yes | Docker 29.9.3, Compose v5.7.1 | none needed |
| SCO container `sco-ce-setup-sco-1` | everything | yes (healthy) | IRIS 2026.1 (Build 234U) | none |
| Production `SC.Core.BP.SCDefaultProduction` | hosts | yes, running, autostart | - | none |
| Embedded Python in the image | `Risk` | yes | 3.12.3 | not needed (D-26 passes) |
| Outbound HTTPS from the container | live mode | yes | Open-Meteo forecast answered 200 | live mode off |
| Outbound HTTPS from the host | recording | yes | archive API answered 200 | none (recording is one-off; the JSON gets committed) |
| `python:3.12-alpine` image | `weather-mock` | yes (pulled during research) | 3.12-alpine | none; pull needs Docker Hub access |
| Host `python3` | scripts, answer-key oracle | yes (used this session with `-I`) | 3.x | none |
| `curl` in the SCO container | smoke checks | yes | - | `%Net.HttpRequest` |

**Missing dependencies with no fallback:** none.
**Missing dependencies with fallback:** none.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | `%UnitTest` (IRIS built in) [VERIFIED passing probe]; stdlib `unittest` for the host scripts |
| Config file | none; needs `^UnitTestRoot` set to a copied source tree |
| Quick run command | see below (class-level suites, no production needed) |
| Full suite command | quick run + the SQL/production check script after a replay |

Verified runner pattern (copy `src/` so the directory mirrors the package; do not use `/noload`):
```bash
docker exec -u root sco-ce-setup-sco-1 rm -rf /tmp/ut && docker cp src/. sco-ce-setup-sco-1:/tmp/ut
docker exec -i sco-ce-setup-sco-1 iris session iris -U SC <<'EOF'
set ^UnitTestRoot="/tmp/ut"
do ##class(%UnitTest.Manager).RunTest("BasketRisk/Test","/nodelete")
kill ^UnitTestRoot
halt
EOF
# pass = "All PASSED" in the output; failure prints "Some tests FAILED"
```

### Phase Requirements -> Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| HUM-03 | `Rh` returns the verified vectors; two calls with equal inputs give identical doubles; factor 0 ignores `tdOut`; factor 1 and Td=Tzone gives 100 | unit (`%UnitTest`) | runner above, `BasketRisk/Test/RiskTest` | Wave 0 |
| HUM-04 | `Rule.Evaluate` over the 528-hour recorded series per zone reproduces the transition table (N=2, close=2); thresholds and N as parameters | unit | runner, `RuleTest` (series read from `data/weather-replay.json` or a fixture) | Wave 0 |
| HUM-01 | mock serves 528 hours, no nulls, first `2026-11-20T00:00`, last `2026-12-11T23:00`; Service picks index by cursor and stops after "today" | host `unittest` for the file + integration check | `python3 -I -m unittest scripts/test_weather_data.py`; after replay: SQL on `ZoneState.LastHour` | Wave 0 |
| HUM-02 | with a base URL set to Open-Meteo, one cycle parses a live response and does not touch the cursor logic of replay; unset returns to mock | integration, manual-assisted (needs container recreate) | `BASKETRISK_WEATHER_URL=https://api.open-meteo.com docker compose -f ... up -d` then read the Event Log line | manual-only: container recreate and live network |
| HUM-05 | `Today` setting cuts the replay: with `2026-11-22` the last processed hour is `2026-11-22T23:00` | integration | set the setting, restart host, query `ZoneState` | Wave 0 |
| ISS-01/ISS-02 | after replay, `SELECT issueRegion, COUNT(*) FROM SC_Data.Issue WHERE uid %STARTSWITH 'BasketRisk-humidity-' GROUP BY issueRegion HAVING COUNT(*) > 1` returns 0 rows; each of the zones with events has exactly one issue; no non-ours issue touched | SQL check script | `scripts/check_humidity.sh` | Wave 0 |
| ISS-04 | closed issue after the second hour below 50%; reopen clears `resolutionNote`/`resolutionType`; reopen after 404 falls back to create | integration through `Issue.Api` wrapper | class-level test using throwaway uid prefix `BasketRisk-test-` + cleanup via `DeleteIssue` | Wave 0 |
| D-01 | severity 1 and 5 throwaway issues band as Low and High | scripted read + human-verify | read model call as in Phase 1 (`@@WB` pattern) plus Issue Management look | Wave 0 |

### Sampling Rate
- **Per task commit:** `RiskTest` + `RuleTest` (seconds, no production).
- **Per wave merge:** all `BasketRisk/Test` suites + host `unittest`.
- **Phase gate:** full replay with the production enabled (after human checkpoint), SQL check green, `SC_Data.Issue` cleaned of `BasketRisk-humidity-*` rows only if the author asks (replay reset does it on restart).

### Wave 0 Gaps
- [ ] `src/BasketRisk/Test/RiskTest.cls`, `RuleTest.cls`, `ZoneTest.cls`
- [ ] `scripts/run_tests.sh` (wraps the verified runner) and `scripts/check_humidity.sh`
- [ ] An independent answer-key oracle: a host script (stdlib Python) that reads `data/weather-replay.json` and prints the transitions, run before the first replay (D-25)
- [ ] `scripts/test_weather_data.py` (host `unittest` on the recorded file and the 2025 -> 2026 rewrite)
- Framework install: none.

## Security Domain

`security_enforcement` is enabled (ASVS level 1, block on high).

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no (no new auth surface; no REST endpoint in this phase) | - |
| V3 Session Management | no | - |
| V4 Access Control | partly: direct `IssueApiImpl` calls skip the `SC_Data_API:WRITE` checks [CITED: SPK-01-issue-lifecycle.md], so the Operation is the only writer and deletes only `BasketRisk-humidity-` uids | single wrapper, fixed uid prefix |
| V5 Input Validation | yes: HTTP JSON from outside, env var URL, lat/lon text | validate arrays are the same length and numeric, reject null/NaN samples, validate lat/lon range, bound SQL parameters, fixed uid built from a zone id taken from the lookup (never from the payload) |
| V6 Cryptography | no keys; TLS only | verified client `SSLConfigs` (`VerifyPeer=1`, system CA bundle) for live mode |
| V7 Error handling and logging | yes | log HTTP failures with `$$$LOGERROR`, no secret exists to leak; no stack traces to issues |
| V9 Communication | yes (live mode over https; mock over plain http on an internal network) | no host port published for the mock |
| V14 Configuration | yes | no API key anywhere; env var holds only a base URL |

### Known Threat Patterns for this stack

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| SQL injection through uid prefix or zone id | Tampering | `%SQL.Statement` with `?` binds, zone ids from the lookup only |
| Over-broad delete in the reset | Tampering/DoS | prefix `BasketRisk-humidity-` bound parameter; assert each uid starts with the prefix before `DeleteIssue` |
| Operator-supplied base URL redirects the Service (SSRF-like) | Spoofing/Info disclosure | Only the container operator sets it; accept only `http`/`https`, do not follow into arbitrary schemes; log the host being called |
| Tampered weather JSON (malicious mock) producing absurd RH | Tampering | range-check temperatures (for example reject outside -90 .. 60 C) `[ASSUMED]` bounds, treat as error, change no issue |
| TLS verification disabled | Spoofing | dedicated config with `VerifyPeer=1`; do not reuse `ISC.FeatureTracker.SSL.Config` |
| Over-limit text refused or silently dropped by SCO | DoS (silent failure) | cut text before the call (128 / 512 / < 200), read back after close |

## Sources

### Primary (HIGH confidence)
- Live probes in `sco-ce-setup-sco-1` on 2026-12-01 (Embedded Python class compile, env inheritance, HTTPS/SSL configs, issue API shapes and limits, `Ens.*` signatures and properties, production status, `SC_Data.Location` columns, soft-lot counts, `%UnitTest` runner); all probe classes, uids and temp files were removed afterwards (`SC_Data.Issue` = 0 rows)
- `docker compose config` render of the merged override and `docker run` mock reachability test (this session)
- `/home/aziz/projects/sco-basket-risk-board/sco-workbench/backend/src/issues/issue-list.ts:73-80` (read in full this session)
- `.planning/phases/01-sco-spike/` SPK notes (SPK-handoff, issue-lifecycle, issue-fields, issue-payload, spike-notes, lots-bom)
- `sco-workbench/backend/.claude/skills/manage-production/SKILL.md`
- Open-Meteo: https://open-meteo.com/en/docs/historical-weather-api (endpoint, parameters, GMT default, hourly variables); https://open-meteo.com/en/pricing (free limits, non-commercial, no key)

### Secondary (MEDIUM confidence)
- Live Open-Meteo responses fetched with `curl` and `%Net.HttpRequest` (format, 48 hourly values with `past_days=1&forecast_days=1`)

### Tertiary (LOW confidence)
- Training knowledge: Magnus constant sets, Ens.Config production-edit idiom, `SendRequestSync` semantics (tagged `[ASSUMED]` above)

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - every component was exercised in the target container.
- Architecture: HIGH for seams (HTTP, Python, issue API, compose), MEDIUM for Ens host wiring and production-edit calls (not exercised end to end, A2/A5/A7).
- Pitfalls: HIGH - nearly all were observed failing or surprising this session.

**Research date:** 2026-12-01
**Valid until:** 2026-12-14 (feature freeze; SCO image is pinned, so findings are stable)
