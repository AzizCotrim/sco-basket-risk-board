---
phase: 03-zones-and-impact
plan: 08
subsystem: interoperability
tags: [objectscript, interoperability, production-setup, replay-until, answer-key, check-script, sco-issue, D-22, D-23, D-25, D-26, D-27]

requires:
  - phase: 03-zones-and-impact (plan 03-02)
    provides: Service setting ReplayUntil and the replay-until cut
  - phase: 03-zones-and-impact (plan 03-04)
    provides: data/zone-expected.json, humidity oracle runs by (today, until), check_humidity.sh --until
  - phase: 03-zones-and-impact (plan 03-05)
    provides: BasketRisk.Humidity.Impact.Chain and the lot links
  - phase: 03-zones-and-impact (plan 03-07)
    provides: Impact headline and issueData on the issue, setting OrderWindowDays
provides:
  - Production.Report impact tokens on every @@ISSUE line and check_humidity.sh check (j) against the zone key and the SCO field limits
  - ReplayUntil default 2026-11-26T17:00 (author) in the Service, in Setup.Production.Defaults, on the installed production and in the README, with its run in data/humidity-expected.json
  - Setup.Production.AddDefaults, so an upgrade install saves settings added to hosts that already exist
  - Phase 3 verified on the running production for the replay to the end of Today and until the approved hour (03-NOTES.md, VERIFIED-PHASE-3=1)
  - README for judges with setup_zones.sh, ReplayUntil, OrderWindowDays, the --until check and data provenance
affects: [Phase 4 Lot API, Phase 5 briefing, Phase 6 clean-clone bootstrap and demo]

actuals:
  tokens: 12705        # chars/4 over the added and removed lines of base..HEAD (50823 chars, answer key and notes included)
  tasks: 3
  commits: 12          # measured: git rev-list --count plan_head_before..plan_head_after
plan_head_before: 218e85f52fbd7c68156d518acfca541d41e25d25
plan_head_after: 559a5c6381fb1657fe8d43e85be7752c75a8854a

tech-stack:
  added: []
  patterns:
    - "Objects of a persisted relationship that are changed before one save are all kept referenced until that save"
    - "A setup rule is tested on the saved production in memory, with the test class as the double of Defaults, and never saved"

key-files:
  created: []
  modified:
    - src/BasketRisk/Setup/Production.cls
    - src/BasketRisk/Humidity/Service.cls
    - src/BasketRisk/Test/ProductionTest.cls
    - scripts/check_humidity.sh
    - scripts/test_check_humidity.py
    - data/humidity-expected.json
    - README.md
    - .planning/phases/03-zones-and-impact/03-NOTES.md

key-decisions:
  - "Author (D-26): ReplayUntil default 2026-11-26T17:00, reply 'pode seguir a sua sugestao', read as REPLAY_UNTIL=2026-11-26T17:00, PICO=A, approved and told to the author before work went on"
  - "Author (PICO=A): the product stays as it is; a still-open issue shows the peak and critical episode count of its last level change, and check (i) expects exactly that for open issues"
  - "Author ('A, approved'): fix DoInstall with an IRIS test first, run Install() once more, then Enable(0)/Enable(1) and the two replay checks"
  - "Executor choice, not an author rule: DoInstall's loop moved to AddDefaults(prod, held, source), which returns a reference to every item until the save"

patterns-established:
  - "A production step that can fail runs as its own scripts/iris.sh call, so its @@APPLY line is read before the next step"

requirements-completed: [ISS-03, ZONE-01, ZONE-02, ZONE-03, ZONE-04]  # copied from the plan

coverage:
  - id: D1
    description: "Every @@ISSUE line carries lots, units, orders, more, dlen and jlen, and check_humidity.sh compares them with the zone key and the 128 and 512 limits"
    requirement: ISS-03
    verification:
      - kind: unit
        ref: "python3 -I scripts/test_check_humidity.py (26 tests)"
        status: pass
      - kind: e2e
        ref: "scripts/check_humidity.sh on the running production, impact=3 in both runs"
        status: pass
    human_judgment: false
  - id: D2
    description: "The author's hour is the ReplayUntil default in code and on the installed production, and its run is in the humidity key"
    verification:
      - kind: other
        ref: "KEY-RUN-OK for (2026-12-11, 2026-11-26T17:00); Status shows Host ReplayUntil=2026-11-26T17:00"
        status: pass
    human_judgment: false
  - id: D3
    description: "A default added to a host that already exists is saved by Install"
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh ProductionTest#TestAddDefaultsKeepsSettingsOnExistingItems"
        status: pass
      - kind: e2e
        ref: "Install() on the running production added exactly BasketRisk.Issue.Operation Host OrderWindowDays=7"
        status: pass
    human_judgment: false
  - id: D4
    description: "Both replays on the running production match the answer keys, with other issues untouched"
    requirement: ISS-03
    verification:
      - kind: e2e
        ref: "check_humidity.sh --today 2026-12-11 --wait 1500 --other 0"
        status: pass
      - kind: e2e
        ref: "check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900 --other 0"
        status: pass
    human_judgment: false
  - id: D5
    description: "README tells a judge how to set up and check the phase and what is synthetic and what is real"
    verification:
      - kind: other
        ref: "grep of README.md for setup_zones.sh, ReplayUntil and OrderWindowDays"
        status: pass
    human_judgment: true
    rationale: "Whether the text reads well for a judge cannot be asserted by a command"
  - id: D6
    description: "The Workbench view reads as which baskets and store orders are at risk (issues and data model)"
    requirement: ISS-03
    verification: []
    human_judgment: true
    rationale: "The plan's human-check; only the author can judge it, and it was not run"

duration: 45min
completed: 2026-12-03
status: complete
---

# Phase 3 Plan 08: Zones and Impact on the Running Production Summary

**Both humidity replays on the running production match the answer keys, including lots, units, orders and the SCO field limits on every issue; the demo board stops at the author's hour 2026-11-26T17:00; and an install defect that dropped `OrderWindowDays` on upgrade is fixed.**

## Performance

- **Duration:** about 45 min from the recorded start, waits for two author checkpoints included
- **Started:** 2026-12-03T11:13:15Z
- **Completed:** 2026-12-03T11:58Z
- **Tasks:** 3 (Task 2 is the author's decision)
- **Files modified:** 8, plus this summary

## Accomplishments

- `Production.Report` ends every `@@ISSUE` line with `lots= units= orders= more= dlen= jlen=`; `check_humidity.sh` compares them with `data/zone-expected.json` and enforces 128 and 512 characters.
- The author's hour is the compiled and installed `ReplayUntil` default. Its key run was committed alone (`965ec5f`) before the production ran.
- `Install()` now saves `OrderWindowDays=7` on a production that already had the hosts.
- The three BasketRisk hosts were restarted on the Phase 3 code and both replays passed. The 7 SCO hosts, thresholds, keys and containers were not touched.

## Author replies, verbatim

- Task 2 (replay hour and open issue peak): `pode seguir a sua sugestao`, to the suggestion `11-26T17:00 com A`; read as `REPLAY_UNTIL=2026-11-26T17:00, PICO=A, approved`.
- After the stopped run (install fix): `A, approved`.

The author was told that the 2 issues existing before the first production change were closed; both were open. The correction is in `03-NOTES.md` and was given to the author with the second question.

## Verification on the running production

```text
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-12-11T23:00 transitions=24 issues=3 impact=3
CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3
```

DOCK issue in the demo state:

```text
@@ISSUE BasketRisk-humidity-DOCK region=DOCK status=open severity=3 urgency=3 source=BasketRisk-humidity lot=7c6c1fec-05e8-4c04-864c-c1be8d6d942e peak=72.3 peakh=2026-11-22T10:00Z ce=3 lots=15 units=11563 orders=29 more=2 dlen=50 jlen=495
```

The open DOCK issue shows peak 72.3 while the zone's peak at that hour is 81.7: this is PICO=A. RECEIVING (critical, no exposed soft lots) and STORAGE (alert, 23 lots, 29 orders) are open too. `@@OTHER` stayed 0.

Production as left (11:56:25Z): container healthy, three hosts enabled with a job each, CallInterval 30, Today 2026-12-11, ReplayUntil 2026-11-26T17:00, OrderWindowDays 7. Restoring the pace restarted the Service, so the replay is rebuilding from 2026-11-20 (162 hours at 30 s, about 81 min). **The Workbench view is meaningful in full from about 13:18 UTC on 2026-12-03**, when `Report()` shows `@@COMPLETE 1`. Any later Service restart starts that rebuild again.

Other checks: full IRIS suite `All PASSED` (11 classes, 108 methods) and host tests OK (26, 9, 13, 17) after the fix; `@@COMPILE-ERRORS=0`. The Event Log of the BasketRisk hosts from 11:30 to 11:56 has no error or alert and one expected "recompiled" warning from the compile before the restarts.

## Task Commits

1. **Task 1 (tracer, TDD): impact check, candidate hours, README** - `d4b9c47` (test, RED), `8cc59aa` (feat)
2. **Task 2: author decision** - `07302f3` (docs)
3. **Task 3: approved default and production verification**
   - `965ec5f` test: key run for the approved hour
   - `cc14e2b` test (RED) and `e113154` feat: check (i) for PICO=A, README sentence
   - `389d08d` feat: approved default
   - `16f66f0` docs: the run stopped after Install
   - `a9c0865` docs: the author's approval of the install fix
   - `92f4a96` test (RED) and `94a2161` fix: DoInstall
   - `559a5c6` test: verification evidence

**Plan metadata:** the `docs(03-08)` commit that adds this file.

## TDD record

IRIS `%UnitTest` output has no adapter in `tdd-red-evidence`, so IRIS RED runs are judged by reading the output.

- **DoInstall RED** (`92f4a96`): run with the loop moved to `AddDefaults` but without the held references (that change uncommitted). `TestAddDefaultsKeepsSettingsOnExistingItems` failed on "keeps the added default until the save" for Operation, Process and Service. The saved production was read afterwards and was unchanged.
- **DoInstall GREEN** (`94a2161`): the test passed in the full suite.
- **Check (i) RED** (`cc14e2b`) and GREEN (`e113154`): host tests.
- **Impact check RED** (`d4b9c47`) and GREEN (`8cc59aa`): host tests.

## Files Created/Modified

- `src/BasketRisk/Setup/Production.cls` - `IssueImpactTail`, `ReplayUntil` in `Defaults`, `AddDefaults` used by `DoInstall`
- `src/BasketRisk/Humidity/Service.cls` - `ReplayUntil` InitialExpression
- `src/BasketRisk/Test/ProductionTest.cls` - the upgrade install test and its `Defaults` double (not in the plan's file list)
- `scripts/check_humidity.sh` - check (j), and check (i) for open issues
- `scripts/test_check_humidity.py` - impact and open-issue peak tests
- `data/humidity-expected.json` - run (2026-12-11, 2026-11-26T17:00); the earlier runs are unchanged
- `README.md` - setup step, settings, checks, data provenance
- `.planning/phases/03-zones-and-impact/03-NOTES.md` - candidates, decisions, the stopped run, Phase 3 verification

## Decisions Made

No threshold, window, zone value, soft item or KPI definition was chosen or changed by the executor. See `key-decisions`.

## Deviations from Plan

### Author-approved

**1. [PICO=A] Check (i) differs from the plan's check**
- **Found during:** Task 1, while listing the candidate hours
- **Issue:** an issue is rewritten only on a level change, so at 2026-11-26T17:00 the open DOCK and RECEIVING issues carry an older peak than the zone, and check (i) as planned would fail on four lines
- **Fix:** for still-open issues only, check (i) expects the peak and critical episode count of the zone's last transition in the key; closed issues, requests, zone state and the key are compared as before
- **Files modified:** scripts/check_humidity.sh, scripts/test_check_humidity.py, README.md
- **Commits:** `cc14e2b`, `e113154`

### Auto-found, fixed after approval

**2. [Rule 1 - Bug] DoInstall lost a setting added to an existing host**
- **Found during:** Task 3 step 6, first run: `OrderWindowDays` was missing after `INSTALL-OK`; the run stopped there
- **Issue:** one variable `item` was reused for the three hosts and the production was saved after the loop
- **Fix:** option A of the checkpoint. `AddDefaults` keeps every item referenced until `%Save`
- **Files modified:** src/BasketRisk/Setup/Production.cls, src/BasketRisk/Test/ProductionTest.cls
- **Verification:** RED then GREEN in IRIS; the second `Install()` added exactly the missing setting
- **Commits:** `92f4a96`, `94a2161`

### Other differences

- `Install()` ran twice, so there was one Apply more than planned (approved). The second one did not restart the Service.
- Step 6 ran as separate calls (`Install`, `Enable(0)`, `Enable(1)`, `Status`) so an error line would stop the next one.
- Task 3 has several commits instead of one; the planned `test(03-08)` verification commit holds only the notes because code and README were committed earlier.
- TDD tasks have separate `test` RED commits.

Step 7's fallback was not needed: the empty `ReplayUntil` was accepted (`until=-`), so the README step that clears it is proven and unchanged.

**Total deviations:** 1 author-approved check change, 1 bug fixed after approval. **Impact:** no change to thresholds, rules or product behaviour beyond the install fix.

## Issues Encountered

- The first production run stopped after `Install()` (deviation 2). It is recorded under its own heading in `03-NOTES.md`.

## User Setup Required

None - no external service configuration required.

## Known Stubs

None.

## Next Phase Readiness

- Open: the plan's human-check. After about 13:18 UTC on 2026-12-03, open http://localhost:3000, Issue Management, source `BasketRisk-humidity`, look at DOCK and one other zone, and at the three BasketRisk objects in the Data Model. Expected DOCK title: `DOCK 62.4% critical: 15 lots, 5 baskets, 29 orders`. Recorded in `.planning/WINDOWS.md` as an unrun verify.
- A real DOCK issue with a peak leaves out 2 store rows (`more=2`); a Phase 5 view that needs every store must read the chain, not `issueData`.

---
*Phase: 03-zones-and-impact*
*Completed: 2026-12-03*

## Self-Check: PASSED

The eight modified files and this summary exist; commits `d4b9c47`, `8cc59aa`, `07302f3`, `965ec5f`, `cc14e2b`, `e113154`, `389d08d`, `16f66f0`, `a9c0865`, `92f4a96`, `94a2161` and `559a5c6` are ancestors of HEAD.
