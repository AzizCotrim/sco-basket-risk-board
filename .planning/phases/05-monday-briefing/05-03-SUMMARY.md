---
phase: 05-monday-briefing
plan: 03
subsystem: docs
tags: [power-bi, odbc, readme]

requires:
  - phase: 05-monday-briefing
    provides: none (wave 1, independent of the HTML plans)
provides:
  - README section "Power BI" with "Connect" steps (BRF-06 connection part)
  - Windows to localhost:1972 probe result
affects: [05-09, 05-12, 05-13]

actuals:
  tokens: 1500
  tasks: 1
  commits: 1
plan_head_before: b5e74ef81a4bca7a9f2ec3ed94a4ba9b4cebfdd2
plan_head_after: 1b05d014efbb1a5fe3c2593391b8e12bc1f94fbb
commits: 1

tech-stack:
  added: []
  patterns: []

key-files:
  created: []
  modified:
    - README.md

key-decisions:
  - "No checkpoint: the author's install and connection test run in parallel and are recorded at the D-37 decision point (05-09 Task 3) or by the 05-12 Task 1 precondition"

requirements-completed: []

duration: about 5min
completed: 2026-12-06
status: complete
---

# Phase 5 Plan 03: Power BI connection steps Summary

**README now has a "Power BI" section with numbered Connect steps (Power BI Desktop, IRIS ODBC35 x64 driver, Get Data, More, InterSystems Health Insight, localhost:1972, namespace SC, Basic, Import, SC_Data.Supplier with 6 rows), the two fallbacks and the license note; port 1972 answers from Windows.**

## Accomplishments

- README.md section `## Power BI` / `### Connect` after Lot API: seven numbered steps, WRC driver named first and the intersystems-community GitHub copy labelled as a courtesy copy without commitment (T-05-14), a note to keep the test report unsaved or outside the repo folder (T-05-13), and one sentence that the report is added later in the section and that no `.pbix` is stored (D-34).
- Fallbacks documented: generic ODBC source with the same driver; a 2026.1 driver from the WRC on a version error; disable parallel table loading on a license error; a Windows port check line for timeouts.

## Windows port probe

Windows to localhost:1972: True

(`powershell.exe -NoProfile -Command "(Test-NetConnection -ComputerName localhost -Port 1972 -WarningAction SilentlyContinue).TcpTestSucceeded"`, run from WSL.) So there is no network blocker for Power BI.

## Task Commits

1. **Task 1 (tracer): Power BI connection steps** - `1b05d01` `docs(05-03): Power BI connection steps`

The tracer's verify is a grep over the README; it printed 1 for `InterSystems Health Insight` (was 0), 1 for `^## Power BI`, 4 for `1972`, and 0 tracked `.pbix` files.

## Note to the author

The Power BI connection test can run now, in parallel with the HTML plans: install Power BI Desktop and the IRIS ODBC35 x64 driver on Windows, then follow README "Power BI" / "Connect" and import `SC_Data.Supplier` (6 rows). The result (connected with 6 rows, or the error text, plus the `Get-OdbcDriver` listing) is asked at the D-37 decision point after 05-09 and checked by the 05-12 Task 1 precondition. Nothing in the HTML plans waits on it; if it fails, Power BI is the first item cut under D-37.

README text about the briefing page (05-07) must not promise a browser password dialog (05-02 option-3); this plan's section does not mention one.

## Deviations from Plan

None - plan executed exactly as written.

BRF-06 is not marked complete in REQUIREMENTS.md: this plan delivers only the connection steps, the report is 05-12 and 05-13.

## Known Stubs

None.

## Threat Flags

None.

## Self-Check: PASSED

- README.md has `## Power BI`: FOUND
- commit 1b05d01 is an ancestor of HEAD: FOUND
- no tracked `.pbix`: confirmed (0)
