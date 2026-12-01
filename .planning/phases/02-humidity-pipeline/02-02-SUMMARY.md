---
phase: 02-humidity-pipeline
plan: 02
subsystem: humidity
tags: [embedded-python, objectscript, unittest, magnus, iris-scripts]

requires:
  - phase: 01-sco-spike
    provides: Embedded Python 3.12.3 works in the SCO container; namespace SC reachable by iris session
  - phase: 02-humidity-pipeline
    plan: 01
    provides: running healthy container (plan precondition)
provides:
  - BasketRisk.Humidity.Risk (class-level Embedded Python, Rh(tdOut,tZone,factor,tdBase), unrounded double)
  - BasketRisk.Humidity.Zones (List(), Get(zoneId,.tempC,.tdBase,.factor); the D-14 provisional rows in one place)
  - BasketRisk.Test.RiskTest and BasketRisk.Test.ZoneTest (answer-key %UnitTest classes, 8 test methods)
  - scripts/iris.sh, scripts/compile.sh, scripts/run_tests.sh (shared IRIS helpers with a host lock)
affects: [02-03, 02-04 Rule, 02-05, 02-06, 02-07 Process, 02-08]

plan_head_before: 8fe2aca18e5d8f63e277fad7830a9f8a233c9146
plan_head_after: 4a5928aa2adc6bbc99c379c9239c8fa8953852ad

actuals:
  tokens: 4050    # chars/4 over the 8 files created (16170 chars)
  tasks: 2
  commits: 2      # measured: git rev-list --count 8fe2aca..4a5928a (task commits only; the metadata commit follows)

tech-stack:
  added: []
  patterns:
    - "Class-level [ Language = python ] class compiled through $system.OBJ.LoadDir, called from ObjectScript like any ClassMethod"
    - "One ObjectScript command per line for iris session; logic lives in class methods (Pitfall 11)"
    - "Host flock on /tmp/basketrisk-iris.lock serializes compile and test runs that share the one container"
    - "Per-run container dir /tmp/basketrisk-src-<pid> and /tmp/basketrisk-ut-<pid>, removed as root on exit"
    - "Answer key computed on the host before running; tests never derive expected values from the code under test"

key-files:
  created:
    - scripts/iris.sh
    - scripts/compile.sh
    - scripts/run_tests.sh
    - src/BasketRisk/Humidity/Risk.cls
    - src/BasketRisk/Humidity/Zones.cls
    - src/BasketRisk/Test/RiskTest.cls
    - src/BasketRisk/Test/ZoneTest.cls
  modified: []

key-decisions:
  - "compile.sh with path arguments uses one error variable per argument (e1, e2, ...) and sums them, so a failure in an earlier argument cannot be overwritten by a later successful load"
  - "compile.sh and run_tests.sh reject path or class-name arguments that could leave src/ or inject ObjectScript (absolute path, .., quote, dollar, backtick, semicolon)"
  - "iris.sh and compile.sh treat an error line as an IRIS error name even with a prompt prefix such as SC> in front of it"

requirements-completed: [HUM-03]

coverage:
  - id: D1
    description: "Risk compiles as a class-level Embedded Python class through LoadDir and returns 100*es(Td_zone)/es(T_zone) (Magnus); DOCK at tdOut 6 gives 57.7433970586..."
    requirement: HUM-03
    verification:
      - kind: integration
        ref: "bash scripts/compile.sh -> @@COMPILE-ERRORS=0; bash scripts/iris.sh '...Rh(6,t,f,b)' -> @@RH DOCK=57.74339705866839267"
        status: pass
      - kind: unit
        ref: "src/BasketRisk/Test/RiskTest.cls#TestVectors"
        status: pass
    human_judgment: false
  - id: D2
    description: "Identical inputs give the identical double; Risk never rounds; factor 1 with tdOut = tZone gives exactly 100; factor 0 ignores tdOut"
    requirement: HUM-03
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/RiskTest.cls#TestDeterministic, #TestInvariants"
        status: pass
    human_judgment: false
  - id: D3
    description: "Zones holds the four D-14 rows in one place, List() order DOCK RECEIVING STORAGE PICKING, unknown zone returns 0, every id <= 32 characters"
    requirement: HUM-03
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/ZoneTest.cls#TestList, #TestValues, #TestUnknown, #TestIdLength"
        status: pass
      - kind: unit
        ref: "src/BasketRisk/Test/RiskTest.cls#TestZoneSanity (only DOCK reaches 60 at tdOut 8)"
        status: pass
    human_judgment: false
  - id: D4
    description: "compile.sh and run_tests.sh exit non-zero on any compile error or failed test and never report success without the IRIS output saying so"
    requirement: HUM-03
    verification:
      - kind: integration
        ref: "red run with B = 243.12 -> run_tests.sh rc=1, 'Some tests FAILED'; green run rc=0 with 'All PASSED'"
        status: pass
    human_judgment: false

duration: 9min
completed: 2026-12-01
status: complete
---

# Phase 2 Plan 02: Risk Index Summary

**Zone RH index computed by an Embedded Python class compiled through LoadDir (Magnus, constants 17.625 / 243.04), fed by one zone lookup with the author's four provisional D-14 rows, pinned by a hand-computed answer key, plus the shared compile and test scripts.**

## Performance

- **Duration:** about 9 min
- **Completed:** 2026-12-01T21:41Z
- **Tasks:** 2 (1 tracer, 1 auto/tdd)
- **Files:** 7 created, 0 modified (plus this SUMMARY)

## Accomplishments

- `BasketRisk.Humidity.Risk` is a class-level `[ Language = python ]` class that imports only `math`, holds no state and does not round. It compiled on the first `LoadDir`, so the D-26 fallback was **not needed**.
- `BasketRisk.Humidity.Zones` is the single seam for zone inputs (DOCK 14/5/0.8, RECEIVING 16/6/0.5, STORAGE 18/6/0.25, PICKING 20/7/0.1) as one `$case`; unknown zones return 0 with empty outputs.
- `scripts/iris.sh`, `scripts/compile.sh`, `scripts/run_tests.sh` are in place for every later plan. They share a host `flock` on `/tmp/basketrisk-iris.lock`.
- `RiskTest` (5 vectors, invariants, determinism over 100 calls, per-zone sanity) and `ZoneTest` (rows, order, unknown, id length) pass; the red run was seen.

## Tracer feedback gate

Tracer verified end-to-end before expansion (auto mode off, `human_verify_mode` end-of-phase, tracer `<verify>` automated-only, so the verify was re-run rather than raising a checkpoint). Compile and the DOCK one-liner passed, then Task 2 was built on top.

## Task Commits

1. **Task 1: Tracer - compile the Embedded Python index through LoadDir and call it for DOCK** - `e199c0f` (feat)
2. **Task 2: Answer-key unit tests for Risk and Zones, and the %UnitTest runner** - `4a5928a` (test)

**Plan metadata:** added by the final docs commit (see git log, `docs(02-02)`).

## Outputs kept for the record

`bash scripts/compile.sh` (whole tree, Task 1):

```
Imported class: BasketRisk.Humidity.Risk
Imported class: BasketRisk.Humidity.Zones
Compiling 2 classes
Load finished successfully.
@@COMPILE-ERRORS=0
```

The DOCK one-liner (`Zones.Get("DOCK",...)` then `Risk.Rh(6,t,f,b)`):

```
@@RH DOCK=57.74339705866839267
```

(The host answer is 57.74339705866839; IRIS prints the double with extra digits.)

Green run, `bash scripts/run_tests.sh RiskTest ZoneTest` (rc 0): `TestVectors`, `TestInvariants`, `TestDeterministic`, `TestZoneSanity`, `TestList`, `TestValues`, `TestUnknown`, `TestIdLength` passed, both `BasketRisk.Test.RiskTest passed` and `BasketRisk.Test.ZoneTest passed`, then `All PASSED`.

## Red run of Task 2 (D-25)

The answer key was cross-checked on the host with stdlib Python before any test ran (all seven vectors and the eight per-zone values matched the plan). Then `B = 243.04` was changed to `243.12` in `src/BasketRisk/Humidity/Risk.cls` (not committed; restored with `git checkout -- src/BasketRisk/Humidity/Risk.cls`), compiled, and `bash scripts/run_tests.sh RiskTest ZoneTest` run:

- `TestVectors` failed on all five vectors, for example `Rh(6,14,.8,5) expected 57.74339705866839 got 57.75302107036856825`.
- `TestInvariants` and `TestZoneSanity` failed as well; `TestDeterministic` and all `ZoneTest` methods stayed green (they do not depend on B).
- The runner printed `Some tests FAILED`, `'All PASSED' not in the output`, `'FAILED' in the output`, exit code 1.

After the restore, compile gave `@@COMPILE-ERRORS=0` and the suite returned `All PASSED` with exit code 0.

## Files Created/Modified

- `scripts/iris.sh` - one ObjectScript line per argument or from stdin; appends `@@IRIS-END` and `halt`; exit 1 on a `<NAME>` error line or a missing marker, 2 on docker failure
- `scripts/compile.sh` - lock, copy `src/.` to a unique container dir, `LoadDir` (whole tree or per path) or `Load` (one `.cls`), `@@COMPILE-ERRORS=<n>`, root cleanup on exit
- `scripts/run_tests.sh` - lock, unique tree with selected test files, `data/` copied when present, `^UnitTestRoot` runner, vacuous-pass guard on class names
- `src/BasketRisk/Humidity/Risk.cls`, `src/BasketRisk/Humidity/Zones.cls`
- `src/BasketRisk/Test/RiskTest.cls`, `src/BasketRisk/Test/ZoneTest.cls`

## Decisions Made

- `compile.sh` argument handling: one error variable per argument, summed, so one failing load among several arguments cannot be hidden.
- Argument validation in `compile.sh` and `run_tests.sh` (no absolute path, `..`, quote, `$`, backtick or `;` in a path; class names alphanumeric) because the values are interpolated into ObjectScript lines (T-02-06).

## Deviations from Plan

None - plan executed exactly as written. The plan's date precondition (2026-12-07) was satisfied by the author's recorded go-ahead (STATE.md, commit 000ffea), and the container reported `healthy`.

## Acceptance criteria (re-run, all PASS)

- Task 1: `Language = python` count 1; `import math` count 1; other imports 0; `round(` 0; `@@UNKNOWN=0` count 1; scoped `compile.sh BasketRisk/Humidity/Zones.cls` and directory compile each print `@@COMPILE-ERRORS=0`; the plan's automated verify printed the `@@RH DOCK=57.743397058668...` line.
- Task 2: `Method Test` count 4 in each test class; `57.74339705866839` in `RiskTest.cls` 1; both scripts contain `flock`; `run_tests.sh RiskTest` and the no-argument run each print `All PASSED` once; the plan's automated verify `compile.sh && run_tests.sh RiskTest ZoneTest` exits 0.

## Issues Encountered

- A line-mode `iris session` echoes the prompt (`SC>`) and prints runtime errors as `<UNDEFINED> *name` on their own line; the error regex allows an optional prompt prefix, and was checked against a deliberate `<UNDEFINED>` (exit 1, later lines still printed).
- One scratch redirect to an unset `$TMPDIR` failed (permission denied); repeated with a file in the session scratchpad. No repo effect.

## Known Stubs

None.

## Threat Flags

None. The only new surface is Embedded Python in the IRIS process, already T-02-05: `Risk` imports only `math`, reads no file or network and holds no state (checked by the single-import acceptance grep). T-02-06 (unique temp dirs, root cleanup, host lock) and T-02-07 (runner exit rules, red run recorded) hold; T-02-SC: no package install was run.

## Next Phase Readiness

Ready for the next plans. 02-04 (`Rule`) and 02-07 (`Process`) call `Zones.Get` plus `Risk.Rh` per zone and hour; every later plan compiles with `bash scripts/compile.sh` and tests with `bash scripts/run_tests.sh <Name>`. Note for those plans: `run_tests.sh` copies `data/` to `/tmp/basketrisk-data/` in the container, so tests can read `weather-replay.json` from there.

## Self-Check: PASSED

- FOUND: scripts/iris.sh, scripts/compile.sh, scripts/run_tests.sh, src/BasketRisk/Humidity/Risk.cls, src/BasketRisk/Humidity/Zones.cls, src/BasketRisk/Test/RiskTest.cls, src/BasketRisk/Test/ZoneTest.cls
- FOUND commits: e199c0f, 4a5928a
