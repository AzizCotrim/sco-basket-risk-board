---
phase: 05-monday-briefing
plan: 01
subsystem: testing
tags: [python, stdlib, answer-key, oracle, briefing, power-bi]

requires:
  - phase: 04-lot-api
    provides: scripts/lot_oracle.py (lot tables, classify, packable_result, state A holds and board)
provides:
  - scripts/briefing_oracle.py (dump and key subcommands, BRIEFING-ORACLE-MATCH)
  - scripts/test_briefing_oracle.py (69 host tests)
  - data/briefing-expected.json part 1 (state, data.meta, data.board, data.cards, data.suppliers, bi)
affects: [05-04, 05-05, 05-06, 05-07, 05-12]

actuals:
  tokens: 32650
  tasks: 2
  commits: 2
plan_head_before: ea0059692e75627b4674cbf26a5820c70bd2bdcf
plan_head_after: 7ee79f2335a4e03845fa66314ea3098f3ab73c54
commits: 2

tech-stack:
  added: []
  patterns:
    - "Briefing answer key: raw SQL dump, every join and rule in Python, key committed alone before any service class"
    - "Sibling oracle reuse through load_module (lot_oracle, humidity_oracle.compare), no copied code"

key-files:
  created:
    - scripts/briefing_oracle.py
    - scripts/test_briefing_oracle.py
    - data/briefing-expected.json
  modified: []

key-decisions:
  - "D-50 is applied to every supplier row, a supplier with no shipment included: when any supplier with shipments has none delivered, cards.onTime and every row's onTime are unavailable with the KPI fix line"
  - "The ISSUE dump reads uid, status, severity and description only (tab, line feed and carriage return in the text become spaces); issueData is not needed by part 1"
  - "read_dump accepts an empty table so the rules can answer noData; only the live dump refuses an empty table (ISSUE excepted)"
  - "Humidity level in the key comes from severity (3 critical, 2 alert); the oracle stops if the open humidity issues differ from the state A holds"

requirements-completed: [BRF-02, BRF-03, BRF-04, BRF-06]

coverage:
  - id: D1
    description: "Independent oracle scripts/briefing_oracle.py with dump and key (--out, --check) and its host tests"
    requirement: "BRF-02"
    verification:
      - kind: unit
        ref: "python3 -I scripts/test_briefing_oracle.py (69 tests)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Late supply card figures at 2026-12-11: 22 POs / 12,840 units overdue, 48 POs / 20,562 units promised late, 9 in both"
    requirement: "BRF-03"
    verification:
      - kind: integration
        ref: "key --check on a fresh dump prints BRIEFING-ORACLE-MATCH; KEY1 figures one-liner"
        status: pass
    human_judgment: false
  - id: D3
    description: "On-time, expiring and open-issue card figures and the supplier table, with statuses on exact shares"
    requirement: "BRF-04"
    verification:
      - kind: integration
        ref: "KEY1-FIGURES-OK one-liner over data/briefing-expected.json"
        status: pass
    human_judgment: false
  - id: D4
    description: "bi section: expected rows of the Power BI views (context, ranking, late PO lines, supplier baskets)"
    requirement: "BRF-06"
    verification:
      - kind: unit
        ref: "scripts/test_briefing_oracle.py#BiRows"
        status: pass
    human_judgment: false

duration: 6min
completed: 2026-12-06
status: complete
---

# Phase 5 Plan 01: Briefing answer key part 1 Summary

**Stdlib oracle that turns a raw SQL dump into the briefing answer key (late supply, on-time with the 8 hour tolerance, expiring stock, open issues, supplier table and the Power BI view rows), committed alone before any briefing service class exists.**

## Performance

- **Duration:** about 6 min
- **Started:** 2026-12-06T11:10:21Z
- **Completed:** 2026-12-06T11:16Z
- **Tasks:** 2 (a tracer and an auto task, both TDD)
- **Files modified:** 3 created

## Accomplishments

- `scripts/briefing_oracle.py` dumps 12 tables with constant SELECTs (the five lot tables of `lot_oracle.py` plus shipments, lines, suppliers, orders, order lines, customers, issues), then does every join, classification and count in Python. It loads `lot_oracle.py` for `classify`, `packable_result`, `state_a_holds`, `state_board`, `check_links` and `humidity_oracle.compare`; no code is copied.
- The key `data/briefing-expected.json` reproduces every CONTEXT figure. `key --check` on a second fresh dump prints `BRIEFING-ORACLE-MATCH`.
- Untrustworthy rows stop the oracle with a message that names them (missing time, line or PO id, unknown supplier, bad timestamp, a PO and item pair with two dates or suppliers, a humidity issue that differs from state A, an unlinked soft lot). They are never counted as zero.
- 69 host tests pin the boundaries (committed day equal to today or to the requested day, 28800 vs 28801 seconds, 35.0 / 40.0 / 40.1 on the late share, 21 days at midnight), the rounding (12.5, 6.25 to 6.3, 1/3000 to `<0.1`, 0 to 0.0), the ties and orders of every list, and the command line.

### Printed figures of the key (today 2026-12-11, window 21, order window 7)

| Block | Figures |
|---|---|
| late | overdue 22 POs / 12,840 units; promised late 48 POs / 20,562 units; both 9 POs |
| onTime | 994 of 1,667 on time, 59.6% on time, 40.4% late; worst SUP-0001 North Pole Confections 55.6%, warning |
| suppliers | SUP-0001, SUP-0002, SUP-0005 warning; SUP-0004, SUP-0006 watching; SUP-0003 below (67.0% on time); 6 rows, SUP-0003 first with 8 overdue POs |
| expiring | 61,189 of 122,783 units (49.8%) in 51 lots; 5,091 expired (4.1%) in 8 lots; 15 items, first PART003 18,894 units |
| issues | 3 open, 3 humidity, 0 other; RECEIVING has no baskets; DOCK lists 5 baskets (PROD001 11,263 units first) |
| bi | 6 ranking rows, 107 late PO lines, 48 supplier-basket rows, every one with a next date |

Supplier table order (overdue POs, promised late POs, on-time): SUP-0003 8/10/67.0, SUP-0004 4/9/61.8, SUP-0002 3/10/56.5, SUP-0005 3/6/57.3, SUP-0001 3/5/55.6, SUP-0006 1/8/60.2.

## Task Commits

1. **Task 1 (tracer): late card and dump** - no commit of its own, as the plan states ("No commit in this task"). Tracer gate: tests green, then a live dump gave 22 / 12,840 / 48 / 20,562 / 9, so expansion went ahead.
2. **Task 2: key part 1** - `cc432f5` `test(05-01): briefing oracle and host tests` (oracle and tests only), then `7ee79f2` `test(05-01): briefing answer key part 1` (the key only).

The metadata commit for this SUMMARY, STATE.md and ROADMAP.md follows separately.

## Files Created

- `/home/aziz/projects/sco-basket-risk-board/scripts/briefing_oracle.py` - oracle (dump, key --out, key --check)
- `/home/aziz/projects/sco-basket-risk-board/scripts/test_briefing_oracle.py` - host tests
- `/home/aziz/projects/sco-basket-risk-board/data/briefing-expected.json` - answer key part 1

## Decisions Made

- D-50 reaches every row of the supplier table, a supplier with no shipment included, because the engine fails the whole expanded answer. A supplier with no shipment reads `noData` only while the engine works. This is a planner reading of the contract text, not an author rule.
- The humidity level in the key comes from the issue severity; the service reads the issueData level first. In state A both agree, and the oracle stops if the open humidity issues differ from the state A holds.
- The `bi` section recomputes on-time from the shipments (D-45): a supplier with no delivery has null `onTimePct` and `status` there, while the page shows it unavailable (D-50).
- `read_dump` tolerates an empty table so `noData` can be tested; the live `dump` still refuses an empty table, except `ISSUE`.

## Deviations from Plan

None - plan executed exactly as written. Two of my own test expectations were wrong when first written (rounding of 1/1600 and 1/2000 to 0.1, and a fixture name), and were corrected before the code was judged; they were not code changes.

## Issues Encountered

None. One regex formatting error in the dump line pattern was fixed during Task 1 before the first green run.

## Known Stubs

None.

## Threat Flags

None. The oracle adds no network surface; dumps live in `build/`, which `.gitignore` excludes (T-05-03, accepted).

## Next Phase Readiness

Ready for 05-02. 05-04, 05-06, 05-07 and 05-12 can be judged against `data/briefing-expected.json`. 05-05 extends the key with part 2 (`data.baskets`, `data.views`, `data.thisWeek`) from the same oracle. The key is not to be edited or regenerated to match IRIS output; a difference is a code finding. Its `inputs` hashes cover the dump, `lot_oracle.py`, both keys and `Exposure.cls`, so a later change to any of them shows in `--check`.

## Self-Check: PASSED

- FOUND: scripts/briefing_oracle.py, scripts/test_briefing_oracle.py, data/briefing-expected.json
- FOUND: cc432f5 and 7ee79f2 are ancestors of HEAD
- `python3 -I scripts/test_briefing_oracle.py`: 69 tests OK
- Fresh dump, `key --check data/briefing-expected.json`: BRIEFING-ORACLE-MATCH
- Latest commit touching the key holds only that file; `git ls-tree HEAD -- src/BasketRisk/Briefing` is empty
- Acceptance criteria of both tasks: all PASS
