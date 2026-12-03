---
phase: 04-lot-api
plan: 04
subsystem: testing
tags: [python, unittest, oracle, answer-key, lot-api, eval]

# Dependency graph
requires:
  - phase: 02-humidity-pipeline
    provides: data/humidity-expected.json (run 2026-12-11 until 2026-11-26T17:00) and humidity_oracle.compare
  - phase: 03-zones-and-impact
    provides: data/zone-expected.json (zone of the 120 lots), zone_oracle.read_soft_items, Exposure.cls SOFTPRODUCTS
  - phase: 04-lot-api
    provides: "04-02: wave order; no lot or API class exists yet"
provides:
  - "scripts/lot_oracle.py: dump (five raw tables) and key (--out or --check, LOT-ORACLE-MATCH)"
  - "data/lot-expected.json: the 13 cases of D-27 with status and full body, committed alone before any lot code"
  - "The response contract of the two endpoints as data, for 04-05, 04-06 and 04-07"
affects: [04-05, 04-06, 04-07, evaluation, briefing]

actuals:
  tokens: 24652
  tasks: 2
  commits: 3
plan_head_before: 081962a4fcf737838cb87e50e42e0d32e9fa9869
plan_head_after: 4f1677a917d624ff24c0bb9de8f90abb471d73ac

tech-stack:
  added: []
  patterns:
    - "Lot oracle: raw SQL dump through scripts/iris.sh, every join, classification and count in Python"
    - "Pure rule functions (classify, holds_from, item_lots, next_result, packable_result) tested on synthetic dumps"

key-files:
  created:
    - scripts/lot_oracle.py
    - scripts/test_lot_oracle.py
    - data/lot-expected.json
  modified: []

key-decisions:
  - "Executor choice, not an author rule: the 503 link check runs after the 400 and 404 checks, and a blank basket id is 404; no key case covers either"
  - "The key build stops, naming the lot, on a link that differs from data/zone-expected.json or on a soft lot with stock without a zone link"

patterns-established:
  - "Lot key layout: states (A with holds zone to level, B with none) and cases[] with n, state, endpoint (next or packable), arg, today, expiryWindowDays, status, body"

requirements-completed: [EVAL-02, LOT-01, LOT-02, LOT-03]

coverage:
  - id: D1
    description: "Stdlib lot oracle with the D-01 boundaries, FEFO tie, zero quantity, holds, link cross-check, packable consumption, ties, summary, id resolution and error bodies"
    requirement: EVAL-02
    verification:
      - kind: unit
        ref: "python3 -I scripts/test_lot_oracle.py (41 tests)"
        status: pass
    human_judgment: false
  - id: D2
    description: "data/lot-expected.json holds the 13 approved cases, matches a fresh dump and reproduces the CONTEXT figures"
    requirement: EVAL-02
    verification:
      - kind: integration
        ref: "python3 -I scripts/lot_oracle.py dump, then key --check (LOT-ORACLE-MATCH)"
        status: pass
      - kind: other
        ref: "04-04-PLAN.md Task 2 figures check (KEY-FIGURES-OK)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The key was committed alone, before any BasketRisk.Lot or BasketRisk.API class"
    requirement: EVAL-02
    verification:
      - kind: other
        ref: "git order checks of 04-04-PLAN.md Task 2 (KEY-FIRST, KEY-ALONE) on commit 4f1677a"
        status: pass
    human_judgment: false

# Metrics
duration: 6 min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 04: Lot answer key Summary

**A stdlib Python oracle computes the 13 approved lot queries from a raw SQL dump, and its answer key `data/lot-expected.json` is committed before any lot code, reproducing every figure of the phase context.**

## Performance

- **Duration:** about 6 min
- **Started:** 2026-12-03T18:22:24Z
- **Completed:** 2026-12-03T18:28:00Z
- **Tasks:** 2
- **Files modified:** 3 (all new)

## Accomplishments

- `scripts/lot_oracle.py dump` reads lots, products, BOM with quantity, lot links and zones raw (`LOT=120 PRODUCT=24 BOM=39 LINK=120 ZONE=4`); `key` does all the rules in Python and shares no code with IRIS.
- `data/lot-expected.json` holds the 13 cases of D-27 with HTTP status and full body, with state A holds DOCK critical, RECEIVING critical, STORAGE alert, and state B with none.
- `key --check` on a fresh dump prints `LOT-ORACLE-MATCH`; with `--window-days 20` it prints differences and exits 1.
- No CONTEXT figure differed, so there is no question for the author from this comparison. A one-off scratch run of the same oracle functions (not part of the committed tests) also reproduced the CONTEXT "Data facts": 120 lots, 8 expired, 51 expiring, 1 zero-quantity lot, packable without issues 303, 35, 126, 70, 1270, 980, 35, 95 and with the demo board 0, 0, 126, 0, 1270, 980, 0, 0 for PROD001 to PROD008.

## The 13 cases

Today is 2026-12-11 unless stated; window 21.

| n | Call | State | Status | Key figure |
|---|------|-------|--------|------------|
| 1 | next PART001 | A | 200 | lot `179458b8`, expires 2028-01-14, 10 units, STORAGE, zoneIssue alert, 0 skipped |
| 2 | next PART004 | A | 200 | lot `d205327a`, 2027-01-01, 70 units, daysToExpiry 21, STORAGE, zoneIssue alert, 4 skipped |
| 3 | next PART002 | A | 200 | lot `1c9129bd`, 2027-01-02, 1560 units, PICKING, no zoneIssue, 3 skipped |
| 4 | next PART016 | A | 200 | lot `19c886cf`, 2027-01-25, 1280 units, STORAGE, no zoneIssue, 3 skipped |
| 5 | next PART002, today 2030-01-01 | B | 200 | lot null, noGoodLot, 6 skipped |
| 6 | next `PART001' OR '1'='1` | any | 404 | item is not a basket component with a product record |
| 7 | next without item | any | 400 | query parameter item is required |
| 8 | packable PROD002 | A | 200 | `PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared` |
| 9 | packable PROD002 | B | 200 | 35, limited by PART001 |
| 10 | packable PROD003 | A | 200 | 126, limited by PART008 |
| 11 | packable PROD005 | A | 200 | 1270, limited by PART011 |
| 12 | packable PROD008 | A | 200 | 0, limited by PART003 and PART004; 95 if lots held in DOCK/STORAGE are cleared |
| 13 | packable PROD999 | any | 404 | basket has no bill of materials |

Check line on a fresh dump:

```
LOT-ORACLE-MATCH
```

## Task Commits

1. **Task 1: tracer, raw dump to key for case 2** - `c686d7a` (test)
2. **Task 2: 13 cases, packable, holds and errors** - `5ccbc29` (test, oracle and host test) and `4f1677a` (test, the answer key alone)

The tracer gate ran after `c686d7a` (end-of-phase mode, automated verify only): tests and `--check` passed again, so the expansion went on without a checkpoint.

## TDD evidence

Tests were written and run before the code in both tasks; the plan names one commit per step, so there is no separate RED commit. `workflow.tdd_mode` is off.

- **Task 1 RED:** `scripts/lot_oracle.py` did not exist yet, so the run failed on loading the module and on the missing script. This is a load failure, not an assertion on the behaviour. GREEN: 19 tests pass.
- **Task 2 RED:** 41 tests ran with 5 failures and 20 errors: the new packable, summary, id and link tests had no `packable_result` to call, and the 13-case, 128-character and 503 assertions failed. GREEN: 41 tests pass.

## Files Created/Modified

- `scripts/lot_oracle.py` - dump and key commands and the lot rules, stdlib only
- `scripts/test_lot_oracle.py` - 41 host tests on synthetic dumps, no IRIS needed
- `data/lot-expected.json` - the lot answer key

## Decisions Made

No author rule, threshold, window or soft list was added or changed: the soft list is parsed from `Exposure.cls`, and today 2026-12-11 and window 21 are required command-line inputs.

Executor choices on points the plan left open (no key case depends on them; 04-05 and 04-06 should do the same or say why not):

- The order of checks is 400, then 404, then the 503 link check.
- A blank basket id is 404 (`basket has no bill of materials`).
- The oracle produces the 400, 404 and 503 bodies of the contract. The 500 body belongs to the REST layer only: the oracle stops with a message instead.
- `read_soft_items` and `compare` are loaded from the zone and humidity oracles; the dump helpers are copied, as the plan says.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] Soft stock without a zone link is refused**
- **Found during:** Task 2
- **Issue:** the behaviour list had no case for D-10, so the oracle would have judged an unlinked soft lot as good stock.
- **Fix:** both query functions answer 503 `linkIncomplete` for a soft lot with stock without a link to a known zone, and the key build stops naming the lot; 3 host tests added.
- **Files modified:** scripts/lot_oracle.py, scripts/test_lot_oracle.py
- **Verification:** `python3 -I scripts/test_lot_oracle.py`
- **Committed in:** `5ccbc29`

---

**Total deviations:** 1 auto-fixed (1 missing critical).
**Impact on plan:** it applies a decision already taken (D-10) to the oracle; the 13 cases are not affected.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 04-05 and 04-06 compare their parsed JSON with `cases[].body`; the key must not be regenerated to match IRIS output. A disagreement is a finding for the author.
- The key records the sha256 of the dump, of `data/humidity-expected.json` and of `data/zone-expected.json`: `--check` reports a difference if any of them changes.
- 04-03 is still open and runs after this plan (it depends on 04-02 and 04-04). No class, production setting or host was touched here; IRIS was only read.

## Self-Check: PASSED

- FOUND: scripts/lot_oracle.py, scripts/test_lot_oracle.py, data/lot-expected.json
- FOUND: commits c686d7a, 5ccbc29, 4f1677a
- Acceptance criteria and plan verification re-run after the last commit: LOT-ORACLE-MATCH, KEY-FIGURES-OK, KEY-FIRST, KEY-ALONE, STDLIB-OK; all five `scripts/test_*.py` pass; `git log -- src/BasketRisk/Lot src/BasketRisk/API` is empty

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
