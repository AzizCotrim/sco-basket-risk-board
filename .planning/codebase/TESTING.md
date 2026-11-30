---
last_mapped_commit: a0272bcd269124ef10195c72333246ee118aa53f
last_mapped_at: 2026-11-30
---
# Testing Patterns

**Analysis Date:** 2026-11-30

**State:** No test framework, no test files, no CI workflows, no coverage tooling exist in the repo today. Everything below is either the current manual check or planned, marked accordingly.

## Test Framework

**Runner:**
- Not configured. No `pytest` config, no `%UnitTest` classes, no `.github/workflows/`.

**Assertion Library:**
- Not applicable yet.

**Run Commands (current manual verification):**
```bash
# Remap dataset headers; prints row counts and renamed/dropped columns per file (existing check)
python3 scripts/remap_dataset.py dataset "sco-workbench/SampleData/CrunchCo Holiday Rush"

# Verify SC_Data row counts after loading (planned check, see CLAUDE.md commands)
docker exec -i sco-ce-setup-sco-1 iris session iris -U SC <<'EOF'
do ##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) FROM SC_Data.ProductInventory").%Display()
halt
EOF
```

## Existing Verification

- `scripts/remap_dataset.py` prints one line per CSV: `ok` with row count, renamed columns and dropped columns, or `skip` for files with no mapping. Read this output; a `skip` or unexpected `dropped` entry is the signal to investigate.
- Compile check for ObjectScript (once `src/` exists): `$system.OBJ.LoadDir("/tmp/src","ck",.err,1)` in the SCO container. Its output must be read before reporting success.

## Planned Testing (from `docs/contest-brief.md` and `CLAUDE.md`)

**Evaluation with an answer key (MVP item 7):**
- About 10 humidity scenarios and about 10 lot queries.
- Expected results are written down **before** running the code.
- Results are checked by independent SQL against `SC_Data.*`, not by the code under test.
- Results are recorded in the README.

**Clean-clone check:**
- `docker compose up` must bring the stack up in 3 commands or fewer, with no API key.

**Scope of the answer key (decision needed):** the exact scenario list, expected values and pass criteria are the author's to define. Do not invent them.

## Suggested Shape (not decided; needs author approval)

**ObjectScript unit tests:**
- Classes extending `%UnitTest.TestCase` under `src/BasketRisk/Test/`, e.g. `src/BasketRisk/Test/HumidityTest.cls`.
- Method names prefixed `Test`, e.g. `TestAlertAt50Percent`, `TestCriticalAt60Percent`.
- Run via `$system.OBJ.LoadDir` followed by `##class(%UnitTest.Manager).RunTest("BasketRisk.Test", "/noload/run")` inside the container.

**Pure Python tests for the RH index:**
- The zone RH index function (`BasketRisk.Humidity.Risk` Embedded Python) should be factored so its core logic is testable without IRIS.
- Use `pytest` if adopted; keep it in `tests/` at repo root with files named `test_*.py`.

## Test File Organization

**Location (planned):**
- ObjectScript: `src/BasketRisk/Test/` (mirrors package, per the path-mirrors-package rule).
- Python: `tests/` at repo root (not created yet).

**Naming:**
- ObjectScript: `<Subject>Test.cls`.
- Python: `test_<module>.py`.

**Structure (planned):**
```
src/BasketRisk/Test/
  HumidityTest.cls     # Service/Process/Operation behavior, alert and critical thresholds
  LotsTest.cls         # /lots/next and /baskets/{id}/packable query results
tests/
  test_risk.py         # RH index function, no IRIS required
```

## Test Structure

**Suite Organization (planned, ObjectScript):**
```objectscript
Class BasketRisk.Test.HumidityTest Extends %UnitTest.TestCase
{

Method TestAlertAt50Percent()
{
    // Arrange: fixed inputs with known expected output (from the answer key)
    // Act: call the code under test
    // Assert: compare with the value written before the run
    Do $$$AssertEquals(tActual, tExpected, "Alert threshold at 50% RH")
}

}
```

**Patterns to follow:**
- Arrange, Act, Assert in that order, with a short comment per block when the inputs come from the answer key.
- One behavior per test method.
- Expected values are literals taken from the answer key, never recomputed from the code under test.

## Mocking

**Framework:** None. Not needed yet.

**Guidance (planned):**
- ObjectScript: prefer real `SC_Data.*` fixtures loaded from the remapped dataset over mocks. The data is small and the answer key is checked against it.
- Python: for the RH index, pass values as plain arguments. No mocking of IRIS is needed if the logic is kept pure.

**What to Mock:** External calls only, if any are added. The project requires no API keys, so none are expected.

**What NOT to Mock:** `SC_Data.*` tables and the SQL layer. Test against the real SCO container.

## Fixtures and Factories

**Test Data:**
- Source: the contest CSVs in `dataset/`, remapped to SC_Data headers by `scripts/remap_dataset.py` into a separate output directory. `dataset/` itself is never edited.
- Load via Workbench → Load sample data (see `CLAUDE.md`).
- Synthetic test data (e.g. humidity scenarios) must be declared in the README.

**Location:**
- Remapped data: an output directory passed to `scripts/remap_dataset.py` (not committed; `sco-workbench/` is gitignored and may hold the output).
- Humidity scenarios: not yet created.

## Coverage

**Requirements:** None enforced. No coverage tool configured.

**View Coverage:** Not applicable yet.

## Test Types

**Unit Tests:**
- Not present. Planned for the RH index and threshold logic.

**Integration Tests:**
- Not present. Planned: Production run with replay mode ON, verifying one SCO issue per zone when RH crosses 50% (alert) or 60% (critical). Thresholds are the author's decisions and must come from the brief.

**Evaluation / Answer Key:**
- Planned as described above. This is the primary acceptance test for the contest.

**E2E Tests:**
- Not used. The Monday briefing (`web/index.html`) is checked by loading it against the running API.

## Common Patterns

**Async Testing:** Not applicable. The production is driven by Interop and replay mode; no async test pattern is defined.

**Error Testing (planned):**
- ObjectScript: assert that methods return an error `%Status` on invalid input (e.g. unknown item for `GET /lots/next?item=`), using `$$$AssertStatusNotOK`.
- Python: `pytest.raises` for invalid RH input once the function exists.

**Script-level verification (existing):** Check that `scripts/remap_dataset.py` exits non-zero and prints usage when called with the wrong argument count.

---

*Testing analysis: 2026-11-30*
