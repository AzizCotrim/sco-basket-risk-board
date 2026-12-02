---
phase: 02-humidity-pipeline
plan: 10
subsystem: humidity-pipeline
tags: [objectscript, verification, answer-key, gap-closure, G-02-2]

requires:
  - phase: 02-humidity-pipeline
    provides: peak RH, peak hour and critical episode count in the zone issue (02-09); SetSettings, single Apply, Enable batching, @@JOB lines (02-11)
provides:
  - Report() with peak=, peakh=, ce= on every @@ZONE, @@ISSUE and @@REQ line
  - check_humidity.sh checks (g), (h), (i) against the key and --report FILE
  - scripts/test_check_humidity.py (10 host tests, each wrong value proven to fail)
  - Live proof on the running production for Today 2026-11-26 and 2026-12-11 (02-NOTES.md "Gap G-02-2 verification")
affects: [Phase 2 verification, Phase 3 operations]

actuals:
  tokens: 5500        # chars/4 over the realized diff (21878 added and removed chars, tests included)
  tasks: 3
  commits: 4          # measured; includes 9171e4a, the orchestrator's approval record (3 are this plan's own)
plan_head_before: 6e7ed2814b1f35cc83d71f488fee4b71baefadcc
plan_head_after: 9cc2a7c8e0344205a5d2a7de35883961a14408a3

tech-stack:
  added: []
  patterns:
    - "Production check proven able to fail: a host test builds a key-derived report and corrupts one value at a time"
    - "issueData parsed as data inside try/catch in Report; a parse failure prints dashes and never stops the report"

key-files:
  created:
    - scripts/test_check_humidity.py
  modified:
    - src/BasketRisk/Setup/Production.cls
    - scripts/check_humidity.sh
    - README.md
    - .planning/phases/02-humidity-pipeline/02-NOTES.md

key-decisions:
  - "No new decision: peak over critical-level hours only, no peak for a zone that never reached critical, episodes on the rule level are the author's answers (02-NOTES.md G-02-2); the check compares exactly those"
  - "Tolerances are the plan's: 0.001 for zone and request peaks (three decimals printed), 0.05 for the issue peak (one decimal in issueData)"

requirements-completed: []   # ISS-02 and HUM-04 are ready (requirements.ready-ids) but already checked from earlier plans; mark-complete changed nothing

duration: about 75 min (health gates 60 s each, replay waits about 12 min)
completed: 2026-12-02
status: complete
---

# Phase 2 Plan 10: Peak RH and critical episodes verified on the running production (gap G-02-2) Summary

**Report() prints the zone's critical-level peak, its hour and the critical episode count on zone, issue and request lines; check_humidity.sh compares them with the answer key (a host test proves every comparison can fail); after the author's approval both fast replays match the key on the running production.**

## What was done

- **Task 1** (commits 4f03050 red, 42e6f22 green): `scripts/test_check_humidity.py` first failed on the missing `--report` option (8 of 10 tests), then passed. `DoReport` got `PeakTail` and `IssuePeakTail` helpers and the three fields; `check_humidity.sh` got checks (g) requests, (h) zones, (i) issues and `--report FILE` (usage error with `--wait` or a missing file). README tells where `peakRh`, `peakHour` and `criticalEpisodes` live. Compile `@@COMPILE-ERRORS=0`; live Report showed the fields on 4 `@@ZONE` lines.
- **Task 2**: blocking-human checkpoint, returned to the orchestrator with the health gate readings. The author approved ("Approved"); the record `APPROVED_RESTART_HOSTS=yes` was verified in git (9171e4a) before Task 3 started.
- **Task 3** (commit 9cc2a7c): N0 = 0. `Enable(0)` and `Enable(1)` gave one `@@APPLY-OK` each, three hosts `enabled=1 pool=1`, `@@JOBS-MISSING 0`, `@@NEEDSUPDATE 0`. One `SetSettings` call (CallInterval 1, Today 2026-11-26) gave one `@@APPLY-OK`. Then:
  - `CHECK-HUMIDITY-OK today=2026-11-26 transitions=16 issues=3`: DOCK open at alert with peak 81.7 at 2026-11-26T17:00Z and `ce=2`; RECEIVING open at alert, peak 64.0, `ce=1`; STORAGE closed, `peak=- peakh=- ce=0`.
  - `CHECK-HUMIDITY-OK today=2026-12-11 transitions=18 issues=3`: all three closed with the same values.
  - CallInterval restored to 30 with Today 2026-12-11 (one `@@APPLY-OK` per settings call); final Status 6 of 6 expected lines; `@@OTHER 0` throughout.

## Deviations from Plan

None - plan executed exactly as written. No `@@APPLY-ERROR`, `@@ENABLE-ERROR` or `@@SETTINGS-ERROR` occurred, nothing was retried, the container and the 7 SCO hosts were not touched, and the key and oracle were not edited.

Notes for the reader, not deviations:
- `commits: 4` is the measured count of `plan_head_before..HEAD` at SUMMARY time; one of them (9171e4a) is the orchestrator's approval record, the plan's own commits are 3.
- Before the restart the live replay (started on pre-02-09 host code) printed `ce=-` on its issues; this is why the restart was needed and it is gone after it.
- The final CallInterval 30 change restarted the Service, so the replay is running again from 2026-11-20 at 30 s per hour (about 4.4 hours to reach Today 2026-12-11). This is the decided end state (D-21, D-23), not a failure.

## Not done

- The human check in the Workbench (DETAILS pane of the DOCK issue at Today 2026-11-26) is for the author at the end of the phase; the checks compared the read model and the `Report()` SQL only.

## Requirements

ISS-02 and HUM-04 are listed in the plan frontmatter; `requirements.ready-ids` reports both ready and `requirements.mark-complete` found both already complete (checked by earlier plans), so nothing changed. The Workbench look and the phase verification are still outstanding.

## Known Stubs

None.

## Threat Flags

None. `--report` reads a local file given by the caller and parses it as text.

## Self-Check: PASSED

- FOUND: scripts/test_check_humidity.py, scripts/check_humidity.sh, src/BasketRisk/Setup/Production.cls, README.md, 02-NOTES.md section "Gap G-02-2 verification"
- FOUND commits: 4f03050, 42e6f22, 9cc2a7c (and 9171e4a, the approval record)
- `python3 -I scripts/test_check_humidity.py`: 10 tests OK; both `CHECK-HUMIDITY-OK` lines and `VERIFIED-G-02-2=1` present once
