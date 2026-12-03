---
phase: 04-lot-api
plan: 07
subsystem: testing
tags: [lots, answer-key, rest, independent-sql, openapi, readme, evaluation]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-04 answer key data/lot-expected.json and scripts/lot_oracle.py; 04-05 and 04-06 Lot.Next.Print, Lot.Packable.Print, Lot.Stock.PrintContext and the REST application /api/SC/basketrisk/v1; 04-03 restart choice keep-2"
provides:
  - "scripts/check_lots.sh: service classes, REST, independent SQL, state A holds and 401 against the lot key, read only"
  - "README section 'Lot API': setup, rules, four curl commands with output from a run, the check"
  - "docs/openapi.json (OpenAPI 3.0.3, basic authentication, two GET paths) and scripts/check_openapi.py"
  - "04-NOTES.md 'Lot API verification' with VERIFIED-LOT-API=1 and CALL-INTERVAL-UNCHANGED=2"
affects: [evaluation, briefing, bootstrap, demo, readme]

# Actuals (#2632)
actuals:
  tokens: 11199
  tasks: 3
  commits: 3
plan_head_before: e1af4ab64badcac8dbebfbb3205f77cd0da3fb39
plan_head_after: fa2ce7766e43495bd66fcb331586b6bdb17aa3db

tech-stack:
  added: []
  patterns:
    - "A running-board check stops with exit 2 and a PRECONDITION line before comparing when the board is not in the state of its key"
    - "SQL in a check script is written as ObjectScript %ExecDirect arguments: constant text with ?, every value bound"

key-files:
  created:
    - scripts/check_lots.sh
    - scripts/check_openapi.py
    - docs/openapi.json
  modified:
    - README.md
    - .planning/phases/04-lot-api/04-NOTES.md

key-decisions:
  - "Executor choice, not an author rule: check_openapi.py also fails on a property that is not listed as required, a null the schema does not allow and a value outside an enum, besides the property names"
  - "Executor choice, not an author rule: the README next-lot example prints the lot object and a one-line form of skipped instead of the whole body"

patterns-established: []

requirements-completed: [EVAL-02, LOT-01, LOT-02, LOT-04]

coverage:
  - id: D1
    description: "One command compares the 13 key cases with the service classes (13), REST (11) and independent bound SQL on the running board, reads the state A holds from SC_Data.Issue and checks 401"
    requirement: EVAL-02
    verification:
      - kind: e2e
        ref: "bash scripts/check_lots.sh (CHECK-LOTS-OK cases=13)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The check fails with DIFF lines naming the case on a changed key, and stops with exit 2 on a board that is not in state A or a key without cases"
    requirement: EVAL-02
    verification:
      - kind: e2e
        ref: "bash scripts/check_lots.sh --key <mutated copies>: CHECK-LOTS-FAIL with DIFF 8; CHECK-LOTS-PRECONDITION twice"
        status: pass
    human_judgment: false
  - id: D3
    description: "README 'Lot API' section for Sam and the judges, with commands and outputs from a run"
    requirement: LOT-02
    verification:
      - kind: manual_procedural
        ref: "the four curl commands and check_lots.sh extracted from README.md, run again and compared with the printed outputs (5 of 5 same)"
        status: pass
    human_judgment: true
    rationale: "04-07-PLAN.md Task 2 human-check: whether the next-lot answer and the packable summary read clearly enough for Sam to act on them is the author's judgment"
  - id: D4
    description: "OpenAPI 3.0.3 description of the two GET endpoints whose schema property names equal the 13 key bodies"
    requirement: LOT-04
    verification:
      - kind: unit
        ref: "python3 -I scripts/check_openapi.py --spec docs/openapi.json --key data/lot-expected.json (OPENAPI-KEYS-OK cases=13)"
        status: pass
    human_judgment: false

# Metrics
duration: 6min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 07: Lot API evaluation and documentation Summary

**`bash scripts/check_lots.sh` proves the 13 lot queries of the answer key through the service classes, REST and independent SQL on the running board, and the Lot API is documented in the README and in `docs/openapi.json`.**

## Performance

- **Duration:** about 6 min
- **Started:** 2026-12-03T19:01:34Z
- **Completed:** 2026-12-03T19:07Z
- **Tasks:** 3
- **Files modified:** 5 (3 new, 2 changed)

## Accomplishments

- EVAL-02 closed end to end: a fresh dump still gives the key, and service classes, REST and bound SQL agree with it.
- The check is not vacuous: changed copies of the key made the oracle, service, REST and SQL layers each report the changed figure.
- README "Lot API" says that each basket is computed on its own and the numbers do not add up (D-14), and that closing the issue in the Workbench releases the lots (D-07), until the zone next changes level.

## Evidence

```
CHECK-LOTS-OK cases=13
```

Mutation run (copy of the key with case 8 `packable=1`, exit 1):

```
CHECK-LOTS-FAIL
DIFF oracle key LOT-ORACLE-MATCH key.cases[7].body.packable: 1 in the file, 0 recomputed
DIFF 8 service.body.packable 1 0
DIFF 8 rest.body.packable 1 0
DIFF 8 sql.packable 1 0
```

A second mutated key (cases 1, 5, 6, 7, 12 and 13) gave DIFF lines for the changed uid, skipped count, error kind and status, `packableIncludingHeld`, product count and BOM row count, and refused an argument with a control character. A key with an extra PICKING hold and a key without cases both stopped with `CHECK-LOTS-PRECONDITION` (exit 2). The `DIFF holds` and `DIFF auth` lines were not provoked by a failing run: the precondition stops a changed hold first, and no safe change of the running board makes either fail.

```
OPENAPI-KEYS-OK cases=13
```

A copy of the spec with one property removed and one `nullable` removed gave `OPENAPI-DIFF` lines and exit 1.

Other checks in this session: `run_tests.sh LotRuleTest LotServiceTest LotApiTest` All PASSED (27 methods, 322 assertions); the five `scripts/test_*.py` files OK (106 tests); `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00` printed `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3`. The full IRIS suite was not run again: this plan changed no class.

**CallInterval outcome:** the author chose `CALL_INTERVAL_AFTER=keep-2` in 04-03, so nothing was changed and no host restarted; `Status()` shows `CallInterval=2` (`CALL-INTERVAL-UNCHANGED=2`).

## Task Commits

1. **Task 1: tracer, check_lots.sh** - `6ad7c60` (test)
2. **Task 2: README "Lot API" and verification notes** - `5dee1cd` (docs)
3. **Task 3: openapi.json and check_openapi.py** - `fa2ce77` (docs)

The tracer gate ran after Task 1 (end-of-phase mode, automated verify only): `check_lots.sh` printed `CHECK-LOTS-OK cases=13` again, so the expansion went on without a checkpoint.

## Files Created/Modified

- `scripts/check_lots.sh` - the lot check: precondition, oracle, service, REST, SQL, holds, authentication
- `scripts/check_openapi.py` - key bodies against the schemas of the spec
- `docs/openapi.json` - OpenAPI 3.0.3 description of the Lot API
- `README.md` - section "Lot API"
- `.planning/phases/04-lot-api/04-NOTES.md` - verification evidence and CallInterval outcome

## Decisions Made

No threshold, window, soft list, zone factor or KPI definition was added or changed. `data/lot-expected.json`, `scripts/lot_oracle.py` and `src/` are unchanged. The two executor choices are in `key-decisions`.

## Deviations from Plan

None that needed an auto-fix: every comparison with the key passed on the first run.

Small differences from the plan text are the two entries in `key-decisions`.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None. On a fresh `external/dur` the web application must be created with `do ##class(BasketRisk.Setup.WebApp).Install()`, as the README says.

## Next Phase Readiness

- All seven plans of Phase 4 have a summary. `check_lots.sh` needs the demo board in state A: restarting the replay or closing a demo issue by hand makes it stop with `CHECK-LOTS-PRECONDITION` until the replay is complete again.
- Open for the end-of-phase review: the Task 2 human-check (read README "Lot API" as Sam, run the first curl command, read the packable summary).
- Phase 6 consolidates this check with the humidity evaluation (EVAL-03) and adds the read-only demo user.

## Self-Check: PASSED

- FOUND: `scripts/check_lots.sh`, `scripts/check_openapi.py`, `docs/openapi.json`, `README.md`, `04-NOTES.md`
- FOUND: commits 6ad7c60, 5dee1cd, fa2ce77
- Verify commands and acceptance criteria of the three tasks printed the expected counts

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
