---
phase: 02-humidity-pipeline
plan: 06
subsystem: weather-reader
tags: [objectscript, http, tls, open-meteo, replay, unit-test, tracer]

requires:
  - phase: 02-humidity-pipeline
    provides: weather-mock and data/weather-replay.json (02-01), compile/test/iris scripts (02-02)
provides:
  - BasketRisk.Humidity.Weather (BaseUrl, Mode, Describe, Coordinates, Fetch, Validate, ValidToday, ReplayIndex, IndexOf, CurrentHourUtc, Sample)
  - BasketRisk.Setup.SSL (Ensure: idempotent client TLS config BasketRisk.OpenMeteo, VerifyPeer 1, system CA file)
  - BasketRisk.Test.WeatherTest (12 tests)
affects: [02-07 Service/Process, 02-08 live check through the production]

plan_head_before: 8048ca1c6dc465ae0bd231bcc4864deae3d23958
plan_head_after: 378436753c64429cda8e36eb5e3ba495081e3f67

actuals:
  tokens: 5314    # chars/4 over the 3 source files written (21256 chars)
  tasks: 2
  commits: 3      # measured: git rev-list --count 8048ca1..3784367 (task commits only; the metadata commit follows)

key-files:
  created:
    - src/BasketRisk/Humidity/Weather.cls
    - src/BasketRisk/Setup/SSL.cls
    - src/BasketRisk/Test/WeatherTest.cls
  modified: []

key-decisions:
  - "Fetch and Validate return an error status and no data for every failure, and also catch anything thrown, so the Service never has to guard them"
  - "Ensure() refuses to reuse an existing config of the same name that does not verify the peer, instead of rewriting it"
  - "Validate also checks that each hour is a real date and hour (not only the text pattern), and that every value is a JSON number, not text"

requirements-completed: []

coverage:
  - id: C1
    description: "From inside IRIS, Fetch on the mock URL returns 528 validated hours for the coordinates read from SC_Data.Location, and Sample at 27 equals an independent read of the recording"
    requirement: HUM-01
    verification:
      - kind: unit
        ref: "bash scripts/run_tests.sh WeatherTest -> TestReplayFetchFromMock, TestCoordinates passed"
        status: pass
    human_judgment: false
  - id: C2
    description: "BaseUrl and Mode read BASKETRISK_WEATHER_URL on every call: empty means replay through weather-mock"
    requirement: HUM-02
    verification:
      - kind: unit
        ref: "WeatherTest TestModeReplayWhenUnset (container variable empty: replay, MOCKURL, host weather-mock)"
        status: pass
    human_judgment: false
  - id: C3
    description: "The live Open-Meteo forecast is fetched through the same Fetch over TLS with peer verification and no key"
    requirement: HUM-02
    verification:
      - kind: manual
        ref: "one-liner below printed @@LIVE ok=1 n=48; TestSslConfigVerifiesPeer passed (VerifyPeer 1, Type 0)"
        status: pass
    human_judgment: false
  - id: C4
    description: "The replay stops at the last hour of Today: Today 2026-11-26 ends at 2026-11-26T23:00; before the start gives no sample; after the end stops at element 527"
    requirement: HUM-05
    verification:
      - kind: unit
        ref: "WeatherTest TestReplayIndexToday, TestTodayBeforeStart, TestTodayAfterEnd, TestValidToday passed"
        status: pass
    human_judgment: false
  - id: C5
    description: "Bad scheme, unreachable host and invalid payloads (null, unequal lengths, 75 C, bad hour, empty, text number, no hourly) return an error status and no data, and nothing throws"
    requirement: HUM-01
    verification:
      - kind: unit
        ref: "WeatherTest TestRejectsBadScheme, TestUnreachableIsError, TestValidateRejects passed"
        status: pass
    human_judgment: false

status: complete
---

# Phase 2 Plan 06: Weather Reader Summary

**One code path reads the hourly weather from the weather-mock replay or, by setting an environment variable, from the live Open-Meteo forecast over a TLS config that verifies the peer, for the warehouse coordinates in SCO data, cut at "today", with every failure an error status and no data.**

## Accomplishments

- `BasketRisk.Humidity.Weather` is the pure reading half of the Service (02-07 only has to be a timer around it). `BaseUrl()` and `Mode()` read `BASKETRISK_WEATHER_URL` on every call; empty or unset means replay through `http://weather-mock:8080`.
- `Coordinates` reads the `coordinates` column of the single Active Warehouse row by bound SQL (`40.26407`, `-76.79541` at run time), with numeric and range checks. No coordinate literal exists in the class.
- `Fetch` accepts only `http` and `https`, sends only `latitude`, `longitude`, `hourly`, `past_days`, `forecast_days` (no time-zone parameter, no key), requires HTTP 200, parses the body and calls `Validate`.
- `ReplayIndex` is the Today cut (HUM-05): hour text compared with `<today>T23:00`. `IndexOf` and `CurrentHourUtc` serve the live mode.
- `BasketRisk.Setup.SSL.Ensure()` creates the dedicated client config `BasketRisk.OpenMeteo` (Type 0, VerifyPeer 1, CAFile `/etc/ssl/certs/ca-certificates.crt`), idempotent.

## WeatherTest output

```
TestCoordinates passed             TestTodayAfterEnd passed
TestIndexOfAndCurrentHour passed   TestTodayBeforeStart passed
TestModeReplayWhenUnset passed     TestUnreachableIsError passed
TestRejectsBadScheme passed        TestValidToday passed
TestReplayFetchFromMock passed     TestValidateRejects passed
TestReplayIndexToday passed        TestSslConfigVerifiesPeer passed
BasketRisk.Test.WeatherTest passed
All PASSED
```

The full suite `bash scripts/run_tests.sh` also printed `All PASSED` (IssueTest, RiskTest, RuleTest, WeatherTest, ZoneTest).

## Live proof

```
@@SSL 1
@@LIVE ok=1 n=48
```

(`bash scripts/iris.sh` one-liner from the plan, against `https://api.open-meteo.com`, network was up.) 02-08 Task 3 still repeats it through the production.

## TDD gates

Task 1 is the tracer (commit `e937bd5`): the replay fetch, coordinates and mode tests passed on the first run, and the end-to-end slice was proven before expansion. Task 2: RED commit `6356a35` (tests for IndexOf, CurrentHourUtc and the TLS config failed because those did not exist yet; the Today cut, ValidToday, scheme, unreachable and Validate tests already passed because Task 1 had implemented those methods), then GREEN commit `3784367`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Operator precedence in the Today cut**
- **Found during:** Task 2 GREEN run (`TestReplayIndexToday` failed at cursor 167)
- **Issue:** `candidate]today_"T23:00"` is evaluated left to right in ObjectScript, so it compared against `today` alone and then concatenated; the last hour of Today was refused. `TestTodayAfterEnd` passed by accident, which is why the test for the exact Today boundary matters.
- **Fix:** `candidate](today_"T23:00")`
- **Files modified:** `src/BasketRisk/Humidity/Weather.cls`
- **Commit:** 3784367

### Additions inside the plan's scope

- **[Rule 2]** `Validate` also rejects an hour that is not a real date or hour, a non-array `hourly` member and a temperature given as a JSON string; `Fetch` re-checks that latitude and longitude are numeric and in range. `Ensure()` refuses an existing config of the same name that does not verify the peer. All are input-safety checks for T-02-21 and T-02-19 and have tests (except the Ensure refusal, which has no test because creating a non-verifying config in the shared container would be the very thing the plan prohibits).
- One extra test, `TestSslConfigVerifiesPeer` (12 tests, the plan asked for 11 or more).

No checkpoint was hit, no auth gate.

## Requirements

`HUM-01`, `HUM-02` and `HUM-05` stay pending on purpose. This plan delivers the reader and its proof; the Service and Process (02-07) and the enabled production (02-08) complete them end to end. `requirements.ready-ids` returned an empty ready list (all three blocked).

## Known Stubs

None.

## Threat Flags

None. No new endpoint or auth path. Register mitigations are in place: T-02-19 (dedicated config, VerifyPeer 1, no `ISC.` reuse, test reads the config back), T-02-20 (only http/https, `Describe()` gives mode and host only), T-02-21 (`Validate` plus tests per case), T-02-22 (bound SQL, exactly one row, range checks), T-02-23 (no key or token anywhere), T-02-SC (no install).

## Verification output

- `bash scripts/compile.sh BasketRisk/Setup/SSL.cls BasketRisk/Humidity/Weather.cls` printed `@@COMPILE-ERRORS=0`.
- `bash scripts/run_tests.sh WeatherTest` exited 0 with `All PASSED`.
- Acceptance greps: `ClassMethod Fetch` 1; `%Execute("Warehouse","Active")` 1; coordinate literals 0; `timezone` 0; `"VerifyPeer")=1` 1; `ISC\.` 0; `apikey` 0; `Method Test` count 12.
- A second `Ensure()` call and the second `TestSslConfigVerifiesPeer` run found the config already present and returned OK. The TLS config `BasketRisk.OpenMeteo` now exists in the container's `%SYS` (intended, created by `Ensure()`).

## Self-Check: PASSED

Files found: `src/BasketRisk/Humidity/Weather.cls`, `src/BasketRisk/Setup/SSL.cls`, `src/BasketRisk/Test/WeatherTest.cls`. Commits found in HEAD: e937bd5, 6356a35, 3784367.
