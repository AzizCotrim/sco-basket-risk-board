---
phase: 02-humidity-pipeline
plan: 01
subsystem: infra
tags: [open-meteo, docker-compose, weather-replay, python-stdlib, unittest]

requires:
  - phase: 01-sco-spike
    provides: running SCO container sco-ce-setup-sco-1 (healthy), dataset/locations.csv warehouse row
provides:
  - data/weather-replay.json (528 UTC hours, Open-Meteo 2025 archive replayed as 2026-11-20..2026-12-11)
  - scripts/record_weather.py (one-off recorder with validation, year rewrite, no-overwrite guard)
  - scripts/weather_mock.py (stdlib server answering any GET path with the recorded JSON)
  - docker-compose.basketrisk.yml (weather-mock service + BASKETRISK_WEATHER_URL in the sco container)
  - scripts/weather_up.sh (bring up, wait healthy, read the source from inside the SCO container)
  - scripts/test_weather_data.py (13 host unittests)
affects: [02-06 Humidity.Weather, 02-07 Humidity.Service, 02-08 README and live-mode docs]

plan_head_before: 000ffea819051592d1203f4bbb9a0df8880a1bb8
plan_head_after: 11d9b3b7dd12ec64275c06ecb3fe99397c6cf241

actuals:
  tokens: 9700    # chars/4 over the 7 files changed (22010 chars of code/config + 16807 chars of JSON)
  tasks: 2
  commits: 2      # measured: git rev-list --count 000ffea..11d9b3b (task commits only; the metadata commit follows)

tech-stack:
  added: [python:3.12-alpine (official Docker Hub image, weather-mock only)]
  patterns:
    - "Compose override at repo root layered on sco-ce-setup/docker-compose.yml; relative paths resolve against sco-ce-setup/ (../data, ../scripts)"
    - "Stdlib-only Python scripts with module docstring usage, pathlib, type hints, short ok lines"
    - "Assertion helpers shared by the real-file tests and in-memory broken copies"

key-files:
  created:
    - scripts/record_weather.py
    - data/weather-replay.json
    - scripts/weather_mock.py
    - docker-compose.basketrisk.yml
    - scripts/weather_up.sh
    - scripts/test_weather_data.py
  modified: []

key-decisions:
  - "weather_up.sh exports BASKETRISK_WEATHER_URL (possibly empty) before compose up, so the container always carries the variable and an unset caller shell still means replay"
  - "Added in-memory broken-copy tests (TestCheckersDiscriminate) so each check proves it can fail, instead of a one-off manual mutation that leaves no trace"

requirements-completed: [HUM-01, HUM-02]

coverage:
  - id: D1
    description: "Recorded replay data/weather-replay.json: 528 UTC hours 2026-11-20T00:00..2026-12-11T23:00, no 2025 time left, no nulls"
    requirement: HUM-01
    verification:
      - kind: unit
        ref: "scripts/test_weather_data.py#TestRecordedReplay (test_shape, test_window, test_values, test_utc)"
        status: pass
    human_judgment: false
  - id: D2
    description: "weather-mock serves the recording for any GET path on the SCO network with no host port; SCO container reads 528 hours over HTTP"
    requirement: HUM-01
    verification:
      - kind: unit
        ref: "scripts/test_weather_data.py#TestMock.test_mock_any_path"
        status: pass
      - kind: integration
        ref: "bash scripts/weather_up.sh -> WEATHER-UP-OK mode=replay hours=528"
        status: pass
    human_judgment: false
  - id: D3
    description: "BASKETRISK_WEATHER_URL reaches the SCO container (empty = replay) and selects the live Open-Meteo API with no key when set"
    requirement: HUM-02
    verification:
      - kind: integration
        ref: "docker inspect env grep count = 1; BASKETRISK_WEATHER_URL=https://api.open-meteo.com bash scripts/weather_up.sh -> WEATHER-UP-OK mode=live hours=48"
        status: pass
    human_judgment: false
  - id: D4
    description: "Recorder reads the warehouse coordinates from dataset/locations.csv and refuses to overwrite the committed recording without --force"
    requirement: HUM-01
    verification:
      - kind: unit
        ref: "scripts/test_weather_data.py#TestRecorder (test_warehouse_coordinates, test_rewrite_years)"
        status: pass
      - kind: other
        ref: "python3 -I scripts/record_weather.py ... (second run) -> rc=1, git diff clean"
        status: pass
    human_judgment: false

duration: 6min
completed: 2026-12-01
status: complete
---

# Phase 2 Plan 01: Weather Source Summary

**Open-Meteo 2025 archive recorded once and replayed as 2026 (528 UTC hours), served by a stdlib weather-mock on the SCO Docker network, with BASKETRISK_WEATHER_URL plumbed into the SCO container to switch to the live API with no key.**

## Performance

- **Duration:** about 6 min
- **Started:** 2026-12-01T21:31Z (approx.)
- **Completed:** 2026-12-01T21:38Z
- **Tasks:** 2 (1 tracer, 1 auto/tdd)
- **Files modified:** 6 created, 0 modified (plus this SUMMARY)

## Accomplishments

- The recording `data/weather-replay.json` is committed: Open-Meteo archive weather of 2025-11-20..2025-12-11 for the warehouse coordinates read from `dataset/locations.csv` (40.264070, -76.795410), every hourly time moved from 2025 to 2026, nothing else changed, `utc_offset_seconds` 0, no time-zone parameter sent.
- `weather-mock` runs from `docker-compose.basketrisk.yml` on the `sco-ce-setup` network, publishes no host port, and `sco-ce-setup-sco-1` reads it at `http://weather-mock:8080/v1/forecast` (528 hours).
- `BASKETRISK_WEATHER_URL` is in the SCO container environment, empty by default. With `https://api.open-meteo.com` the container reads the live forecast (48 hours) with no key. The container was put back in replay mode afterwards.
- 13 host unittests pass under `python3 -I`; each check was seen failing on broken input.

## Tracer feedback gate

Tracer verified end-to-end before expansion (auto mode off, `human_verify_mode` end-of-phase, tracer `<verify>` automated-only, so the verify was re-run rather than raising a checkpoint): `weather_up.sh` printed `WEATHER-UP-OK mode=replay hours=528`, env grep count 1. Expanded to Task 2.

## Task Commits

1. **Task 1: Tracer - record the replay once, serve it from weather-mock, read it from inside the SCO container** - `ad08396` (feat)
2. **Task 2: Host unittest for the recording and the mock** - `11d9b3b` (test)

**Plan metadata:** added by the final docs commit (see git log, `docs(02-01)`).

## Outputs kept for the record

Recorder (run once, then re-run without `--force`):

```
ok weather-replay: 528 hours 2026-11-20T00:00..2026-12-11T23:00 -> data/weather-replay.json
error: data/weather-replay.json already exists; pass --force to overwrite     (rc=1, file unchanged)
```

`bash scripts/weather_up.sh` (replay, unset variable):

```
 Container sco-ce-setup-sco-1 Recreate ... Recreated ... Started
 Container sco-ce-setup-weather-mock-1 Created ... Started
WEATHER-UP-OK mode=replay hours=528
```

Live check, `BASKETRISK_WEATHER_URL=https://api.open-meteo.com bash scripts/weather_up.sh`:

```
WEATHER-UP-OK mode=live hours=48
```

Unit tests: `Ran 13 tests ... OK`.

## Mutation notes (Task 2: each test must be able to fail)

Broken copies were built in the session scratchpad (never in the repo) and run through the same test file:

| Break | Test that failed |
|---|---|
| first recorded time shifted to 2026-11-19T23:00 | `test_window` |
| `weather_mock` answers 404 | `test_mock_any_path` |
| `rewrite_years` made a no-op (2025 stays) | `test_rewrite_years` |
| `warehouse_coordinates` returns (lon, lat) | `test_warehouse_coordinates` |
| short series, null, bool, dew point above temperature, 2025 time, UTC offset 3600 | `TestCheckersDiscriminate` (in-memory broken copies, kept in the suite) for `test_shape`, `test_values`, `test_window`, `test_utc` |

## Files Created/Modified

- `scripts/record_weather.py` - one-off recorder: warehouse coordinates from `locations.csv`, archive fetch, `validate()`, `rewrite_years()`, no-overwrite guard checked before any download
- `data/weather-replay.json` - the committed recording (16.8 KB)
- `scripts/weather_mock.py` - `make_handler(data)` plus `main()`; any path, any query, 200 `application/json`
- `docker-compose.basketrisk.yml` - `sco` env entry and `weather-mock` service (python:3.12-alpine, read-only mounts, no `ports:`)
- `scripts/weather_up.sh` - compose up, wait healthy up to 300 s, curl from inside the container, print `WEATHER-UP-OK`
- `scripts/test_weather_data.py` - 13 tests, modules loaded with `spec_from_file_location`

## Decisions Made

- `weather_up.sh` exports `BASKETRISK_WEATHER_URL` (empty when unset) before `docker compose up`, so the value in the container always follows the invoking shell.
- Negative tests live in the suite (in-memory broken copies) rather than as a one-off manual run, so discrimination stays proven.

## Deviations from Plan

None - plan executed exactly as written.

The plan's date precondition (2026-12-07) was satisfied through the author's recorded go-ahead (STATE.md, decision of 2026-12-01; commit 000ffea). Container health (`healthy`) and host reach to `archive-api.open-meteo.com` (HTTP 200) were verified before starting.

## Acceptance criteria and verification (re-run, all PASS)

- Task 1: replay file present; `REPLAY-OK` count 1; `"2025-` count 0; `apikey` count 0; `ports:` count 0; `locations.csv` referenced 4 times; re-run without `--force` rc=1 and `data/weather-replay.json` untouched; `dataset` diff clean, `sco-ce-setup` and `sco-workbench` tracked-file diffs rc 0.
- Task 2: `Ran 13 tests`, 13 `def test_`, `spec_from_file_location` present, final `OK`.
- Plan `<verification>`: `weather_up.sh` printed `WEATHER-UP-OK mode=replay hours=528`; the unittest ends with `OK`; the recording is committed.

## Issues Encountered

- `git -C sco-ce-setup status` prints `Permission denied` for `external/dur/` (IRIS-owned data directory). It does not affect exit codes of `git diff --quiet`; no file under `sco-ce-setup/` was touched.
- First run of `weather_up.sh` and every variable change recreate `sco-ce-setup-sco-1` (documented in the script header). It came back healthy each time; the production autostarts. Three recreations happened in this plan (initial, live check, return to replay).

## Known Stubs

None.

## Threat Flags

None - the only new surface is the internal, unpublished weather-mock already covered by T-02-02. All five threat-register mitigations hold: `validate()` before write and range tests (T-02-01), no `ports:` (T-02-02), HTTPS with default verification for the one-off download (T-02-03), no key parameter anywhere (T-02-04), no package installs and only the official image (T-02-SC).

## Next Phase Readiness

Ready for 02-02. The Service (02-07) can call `http://weather-mock:8080/v1/forecast` by default and read `BASKETRISK_WEATHER_URL` with `$system.Util.GetEnviron`; live mode needs the `BasketRisk.OpenMeteo` TLS config from 02-06.

## Self-Check: PASSED

- FOUND: scripts/record_weather.py, data/weather-replay.json, scripts/weather_mock.py, docker-compose.basketrisk.yml, scripts/weather_up.sh, scripts/test_weather_data.py
- FOUND commits: ad08396, 11d9b3b
