---
last_mapped_commit: c9333b457eb2c95c0b068a7d8b9735850e7907a9
last_mapped_at: 2026-11-30
---
# Testing

**Analysis Date:** 2026-11-30
**State:** No tests, no test framework, no CI.

## Existing verification
- Manual: `scripts/remap_dataset.py` prints per-file row counts and renamed/dropped columns.
- No `%UnitTest` classes, no pytest, no `.github/workflows`.

## Planned (from `docs/contest-brief.md`, MVP item 7)
- "Evaluation with answer key": ~10 humidity scenarios + ~10 lot queries, expected results recorded **before** running, checked by independent SQL. Results go in the README.
- Clean-clone check: `docker compose up` in ≤3 commands, no API key.

## Suggested shape (not decided, needs author's OK)
- ObjectScript `%UnitTest.TestCase` classes under `src/BasketRisk/Test/`, run via `$system.OBJ.LoadDir` + `%UnitTest.Manager` in container.
- Pure-Python unit tests for the RH index function, runnable without IRIS.
- Always compile with `$system.OBJ.LoadDir("/tmp/src","ck",.err,1)` and read the output (see `CLAUDE.md`).
