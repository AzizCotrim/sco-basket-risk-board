---
phase: 01-sco-spike
plan: 02
subsystem: sco-issue-api
tags: [objectscript, sco, issues, spike, iris, payload-limits]

requires:
  - phase: 01-sco-spike
    provides: "01-01 issue lifecycle findings and the gitignored harness (run-cos.sh, issue-readback.sh)"
provides:
  - "SPK-01-issue-fields.md: 21-column SC_Data.Issue table, field acceptance on create, observed Workbench bands for severity and urgency, cleanup state"
  - "SPK-01-issue-payload.md: size cases for description, issueData and resolutionNote, JSON round trip, evidence for ISS-03"
affects: [01-03, phase-02-humidity-production, phase-03-impact]

actuals:
  tokens: 14000
  tasks: 3
  commits: 3
plan_head_before: cf7452edde329f869bc777b3480fb4d00d559551
plan_head_after: 166b2d15ef10e9452dd2eb3c4932814bef6ee3fe

tech-stack:
  added: []
  patterns:
    - "xecute-string helpers inside static .cos files to repeat a create-and-observe step without a routine in namespace SC"
    - "Cleanup through DeleteIssue only, gated by SQL total, Workbench count and a cube count after a 75-second wait"

key-files:
  created:
    - .planning/phases/01-sco-spike/SPK-01-issue-fields.md
    - .planning/phases/01-sco-spike/SPK-01-issue-payload.md
  modified: []

key-decisions:
  - "Facts only: no alert/critical mapping to severity or urgency, no choice of where the impact list lives (Phase 2 and 3 discuss)"
  - "Kept the run-cos log name separate from the wrapper log name (issue-fields-run vs issue-fields) because both would otherwise write the same file"

requirements-completed: [SPK-01]

coverage:
  - id: D1
    description: "Field acceptance on create for the 12 field cases, severity and urgency bands as the Workbench shows them, and the SC_Data.Issue table back at 0 rows"
    requirement: SPK-01
    verification:
      - kind: integration
        ref: "bash build/spike/issue-fields.sh (FIELDS-OK) and bash build/spike/issue-final-gate.sh (ISSUE-GATE-OK)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Payload size limits and JSON round trip for description, issueData and resolutionNote with a realistic lots, baskets and orders payload"
    requirement: SPK-01
    verification:
      - kind: integration
        ref: "bash build/spike/issue-payload.sh (PAYLOAD-OK)"
        status: pass
    human_judgment: false
  - id: D3
    description: "21-row column table filled from observed output"
    requirement: SPK-01
    verification:
      - kind: other
        ref: "python table check printed 21 []"
        status: pass
    human_judgment: true
    rationale: "Content quality of each cell and of the open questions needs a human read"
  - id: D4
    description: "How the Workbench Issue Management page displays a long issueData (wrapping, scrolling, cut)"
    verification: []
    human_judgment: true
    rationale: "Visual check from the plan's human-check block; the executor had no browser, so it is still open for the author"

duration: 30min
completed: 2026-12-01
status: complete
---

# Phase 1 Plan 02: Issue Fields, Bands and Payload Limits Summary

**SCO accepts every issue column on create, the Workbench shows severity 1 as Low and 3 to 5 as High, over-limit text is refused with a 400 (never truncated), and `CloseIssue` with a comment over 512 characters reports success without closing the issue.**

## Performance

- **Duration:** about 30 min, including the 75-second cube waits
- **Tasks:** 3 (all auto)
- **Files:** 2 committed notes files; 7 gitignored scripts in `build/spike/`

## Accomplishments

- Field acceptance (`FIELDS-OK`): 12 create cases. `source`, `urgency`, `issueData`, `issueCategory`, `issueRegion`, `resolutionType`, `resolutionUser`, `resolutionNote` and `closeTime` are all accepted and stored on create, beyond the nine documented fields. An out-of-list `triggerType` (`Weather`) and an unknown property (`zoneId`) are refused with 400 and create no row.
- Bands as the Workbench shows them: severity 1 `Low`, 2 `Medium`, 3 and 5 `High` (4 `High` from 01-01); urgency 1 `Low`, 2 `Medium`, 5 `High`. This agrees with the class doc ("the higher the value, the more severe") and not with the KPI skill and D-04 wording. The mapping is not decided here.
- Payload (`PAYLOAD-OK`): the lots, baskets and orders payload for PART001, 003, 004, 005, 006 is 8861 characters (40 lots, 12 item-to-basket pairs over 5 distinct baskets, 50 order lines). `description` 120 accepted and 135 refused; `issueData` 500 accepted and 520 and 8861 refused (create), 520 refused on update with the issue unchanged; all refusals are `ERROR #9406`, no truncation. A 110-character JSON string in `issueData` round-trips exactly through SQL, SCO REST and the Workbench.
- 21-row column table written from observed output, and the cleanup gate (`ISSUE-GATE-OK`): SQL total 0, Workbench count 0, cube facts 0 after a 75-second wait.

## Task Commits

1. **Task 1 (fields, bands):** `a3b7f62` - `docs(01-02): issue field acceptance and severity/urgency bands (SPK-01)`
2. **Task 2 (payload):** `46929d5` - `docs(01-02): issue payload size and format findings (SPK-01, D-03)`
3. **Task 3 (21-column table, cleanup):** `166b2d1` - `docs(01-02): 21-column SC_Data.Issue table and cleanup state (SPK-01, D-04)`

All scripts live in gitignored `build/` (D-09); only `.planning/` files were committed. `git ls-files build src` is empty.

## Decisions Made

- No alert/critical mapping, no zone field and no storage choice for the impact list were made; they are recorded as evidence and options for Phase 2 and Phase 3.
- The run-cos log for each script is named `*-run` so it does not collide with the wrapper's own `tee` log.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] ObjectScript syntax slips in the first payload run**
- **Found during:** Task 2
- **Issue:** `quit:k=""` followed by a single space and a command is a syntax error, and `%Push` was called on a `%DynamicObject` instead of its array. `run-cos.sh` correctly returned 1 and left 5 test issues behind.
- **Fix:** rewrote the loop with `while`, pushed onto `js.baskets`, ran `issue-cleanup.cos` to delete the leftovers, and re-ran the whole script from a 0-row state.
- **Files modified:** `build/spike/issue-payload.cos` (gitignored)
- **Commit:** n/a (gitignored); findings in `46929d5`

**2. [Rule 2 - Extra probe] `resolutionNote` boundary cases**
- The plan listed one close case (600 characters). The 600-character close returned 200 `Successfully closed` while the issue stayed open, so 500, 512 and 513-character cases were added to find where it changes. Result: 512 closes, 513 does not.

**3. [Rule 3 - Blocking] Log file name collision**
- The wrapper's log and the `run-cos.sh` log would both have been `issue-fields.log` and `issue-payload.log`. The inner logs are named `issue-fields-run` and `issue-payload-run`; the wrapper logs keep the plan's names.

### Plan wording adjusted

- The demo issue uses a 120-character description and a 500-character `issueData` (the longest accepted sizes observed), because 128 was not itself tried.

**Total deviations:** 3 (1 bug, 1 extra probe, 1 blocking naming fix). **Impact:** none on scope.

## Issues Encountered

- The plan's human check (open the Workbench, view `BasketRisk-spike-payload-demo` and read how `issueData` is laid out) could not be done visually by the executor. The API-level part passed (`dlen=120 ilen=500`, severity `High`) and the issue was deleted again by the gate, so it is still open for the author; the steps are in `SPK-01-issue-payload.md`.

## Open questions for the author

- **`CloseIssue` with a long comment:** it returns `Successfully closed` but leaves the issue `open` when the comment is over 512 characters. Phase 2 should cap the `resolutionNote` and check `status` after closing; confirm this is the wanted guard.
- **Severity and urgency direction:** the Workbench bands high numbers as High, matching the class doc but not D-04's "1 is most critical". Phase 2 discuss decides the alert/critical mapping.
- **Where the impact list lives:** it does not fit in any issue text field (8861 characters against 512). Options are listed in `SPK-01-issue-payload.md`; Phase 3 chooses.
- **Unexercised values:** `triggerType` KPI, externalEvent, BPL; `resolutionType` bpl; the workflow `status` values; `processName`.

## Known Stubs

None.

## Threat Flags

None. `SC_Data.Issue` ended at 0 rows (T-01-06), the Workbench token was never printed or stored (T-01-07), all SQL used `?` binding (T-01-08).

## Next Phase Readiness

Ready for 01-03 (lots and BOM from ObjectScript, Embedded Python). `SC_Data.Issue` starts it empty.

## Self-Check: PASSED

- `.planning/phases/01-sco-spike/SPK-01-issue-fields.md` and `SPK-01-issue-payload.md` exist and are committed.
- Commits `a3b7f62`, `46929d5` and `166b2d1` are ancestors of HEAD.
- `bash build/spike/issue-readback.sh 0` exits 0 with `total=0`; `git ls-files build src` is empty.
