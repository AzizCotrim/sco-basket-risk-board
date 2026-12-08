---
phase: 06-packaging-and-demo
plan: 11
subsystem: testing
tags: [evaluation, interoperability, humidity, production-items, sql, bash]

requires:
  - phase: 06-packaging-and-demo
    provides: "06-03 answer key data/humidity-scenarios.json (41cc2f7); 06-08 instance order (demo stopped)"
provides:
  - "scripts/run_eval.sh: the ten scenarios through temporary production items, checked by SQL every hour"
  - "BasketRisk.TestSupport.EvalProcess, EvalOperation, EvalService"
  - "BasketRisk.Setup.Production.Report counts only requests to BasketRisk.Issue.Operation"
  - "docs/evaluation.md: expected and observed results of the 37 hours"
affects: [06-13]

actuals:
  tokens: 10121
  tasks: 3
  commits: 3
plan_head_before: ee30f8622331728d6df7f373288083e27c5e6aac
plan_head_after: 9100354063af2e619c188ad91c22f3d1a9a67935
commits: 3

tech-stack:
  added: []
  patterns:
    - "Evaluation through the production: subclass seams of the real Process and Operation, temporary items added and removed through the Ens.Config object API"

key-files:
  created:
    - src/BasketRisk/TestSupport/EvalProcess.cls
    - src/BasketRisk/TestSupport/EvalOperation.cls
    - src/BasketRisk/TestSupport/EvalService.cls
    - scripts/run_eval.sh
    - docs/evaluation.md
  modified:
    - src/BasketRisk/Setup/Production.cls

key-decisions:
  - "06-11 executor choice, not an author rule: the evaluation state is kept under EVAL-DOCK but the issue is written for zone DOCK under BasketRisk-test-eval-, because the Operation refuses a hyphen in a zone id and the impact chain needs a real zone (as research Pattern 6 and PipelineTest do)"
  - "06-11 executor choice, not an author rule: the runner also compares the action the Operation item received and the saved RH (1e-9) with the key, and refuses a key that differs from its commit and any sco-ce-setup container"
  - "06-11 executor choice, not an author rule: the published run is from a fresh disposable instance (basket-risk-eval) installed from commit 09caae1, not from basket-risk-dev"

requirements-completed: [EVAL-01, EVAL-03]

coverage:
  - id: D1
    description: "Ten scenarios (37 hours) through the production to SCO issues, each hour matching the committed key by SQL; S10 reopens the same row"
    requirement: "EVAL-01"
    verification:
      - kind: e2e
        ref: "SCO_CONTAINER=basket-risk-dev-sco-1 bash scripts/run_eval.sh (RUN-EVAL-OK scenarios=10 hours=37); same on basket-risk-eval-sco-1"
        status: pass
    human_judgment: false
  - id: D2
    description: "The runner leaves the board unchanged and no evaluation item, issue or state row"
    requirement: "EVAL-01"
    verification:
      - kind: integration
        ref: "issue rows and zone state equal before and after; check_humidity.sh, check_lots.sh, check_briefing.sh OK; Ens_Config.Item has no EvalTest item"
        status: pass
    human_judgment: false
  - id: D3
    description: "The runner refuses the contest template stack, a demo and an uncommitted or modified key, and reports a mismatch"
    verification:
      - kind: other
        ref: "stub docker cases; real refusals on sco-ce-setup-sco-1 and the stopped basket-risk-demo-sco-1; a scratch copy of the key expecting the wrong level ended in RUN-EVAL-FAIL S03 2"
        status: pass
    human_judgment: false
  - id: D4
    description: "docs/evaluation.md, the source document of the README evaluation section"
    requirement: "EVAL-03"
    verification:
      - kind: other
        ref: "result rows byte-identical to the runner's table; 37 rows, none failing; names key commit 41cc2f7"
        status: pass
    human_judgment: true
    rationale: "Public text for the judges; the author has not read it"

duration: about 60min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 11: Humidity Evaluation Run Summary

**The ten approved humidity scenarios run through temporary production items down to SCO issues, all 37 hours match the committed key by SQL, the board stays unchanged, and the results are published in docs/evaluation.md**

## Performance

- **Duration:** about 60 min wall clock (19:56 to 20:57 UTC), including an interruption by an API rate limit
- **Tasks:** 3
- **Files:** 6

## Accomplishments

- `run_eval.sh` drives `EvalTest.Humidity.Service` -> `.Process` -> `EvalTest.Issue.Operation`, subclasses of the real classes, and compares every hour with the key.
- `RUN-EVAL-OK scenarios=10 hours=37` on `basket-risk-dev` and again on a fresh install. No mismatch with the key.
- `Production.Report` filtered by target. Before the fix, after an evaluation run, `check_humidity.sh` reported `requests: got 1, expected 19`.
- The published run also shows the rerun command working on a fresh install, where the `TestSupport` classes are not part of `module.xml` and the runner compiles them itself.

## Task Commits

1. **Task 1: tracer, scenario S03** - `fd1cb9c` (test)
2. **Task 2: Report filtered by target, all ten scenarios** - `09caae1` (fix)
3. **Task 3: results document** - `9100354` (docs)

Tracer gate: both `<verify>` commands re-run (1 and 1) before expansion.

## Verification

| Check | Result |
|-------|--------|
| S03 only, basket-risk-dev | `RUN-EVAL-OK scenarios=1 hours=2` |
| `sco-ce-setup-sco-1` | `RUN-EVAL-REFUSED` (before any docker call) |
| All scenarios, basket-risk-dev | `RUN-EVAL-OK scenarios=10 hours=37` |
| All scenarios, basket-risk-eval (fresh) | `RUN-EVAL-OK scenarios=10 hours=37` |
| check_humidity, check_lots, check_briefing after the run | OK on both instances |
| Open issues before and after (dev) | 3 and 3; rows identical |
| `ProductionTest`, `IssueTest` | All PASSED |
| Host Python tests | 368, OK (`test_check_humidity` 26, OK) |
| `data/humidity-scenarios.json` | one commit (41cc2f7), not modified |

## Deviations from Plan

**1. [Rule 3 - Blocking] The zone id EVAL-DOCK cannot reach the Operation**
- **Found during:** Task 1
- **Issue:** the plan's single zone `EVAL-DOCK` fails the Operation's zone id check (no hyphen), and `Impact.Chain` needs a zone of `BasketRiskZone`.
- **Fix:** the state row stays `EVAL-DOCK`; `EvalProcess.SendRequestSync` names `DOCK` on the request. The uid is `BasketRisk-test-eval-DOCK`. No real class or rule changed.
- **Commit:** `fd1cb9c`

**2. [Rule 2 - Missing safety] Guard against writing through the real Operation**
- **Issue:** the inherited `TargetConfigName` default is the real Operation; a missing item setting would reset the real humidity issues (T-06-31).
- **Fix:** the subclass defaults to the evaluation item and refuses every other target.
- **Commit:** `fd1cb9c`

**3. [Rule 2 - Missing checks] Added to the runner**
- Action received and saved RH compared per hour; refusal of a modified key and of the `sco-ce-setup` project; one run at a time; cleanup verified (`RUN-EVAL-FAIL cleanup -` otherwise).
- **Commit:** `fd1cb9c`

**4. [Acceptance criterion cannot detect a leftover]**
- `Production.Status()` prints only the three BasketRisk items, so `grep -c 'EvalTest'` is 0 even with the items present. It was run (0), and `Ens_Config.Item` was queried as the real check (0).

**5. [Instance of the published run]**
- Task 3 asks for the instance to be a fresh install from the three commands, which `basket-risk-dev` is not. After stopping `basket-risk-dev`, a clone of `09caae1` in `build/eval-clone` was installed as project `basket-risk-eval` (web 52777, superserver 1976). This was not the D-05 clean-clone test: the author's containers were not stopped or touched.

**Total:** 5. No rule, threshold, duration or answer key changed.

## Notes and limits

- The author's instance was not evaluated or changed. The runner refuses it.
- The evaluation messages stay in the message store of an instance, with zone `DOCK`. The report ignores them; any other query of `BasketRisk_Issue.Request` by zone alone would see them.
- The three evaluation classes stay compiled on an instance after a run.
- The Ctrl-C path of the cleanup trap was not exercised; cleanup after a mismatch was.
- The probe rows EVAL-01 and EVAL-03 stay flagged assumptions, as the plan says.
- `basket-risk-dev` and `basket-risk-eval` are stopped; their volumes remain. `build/eval-clone` (not versioned) holds the files `basket-risk-eval` mounts. To remove that instance: `COMPOSE_PROJECT_NAME=basket-risk-eval docker compose down -v` from `build/eval-clone`.

## User Setup Required

None.

## Next Phase Readiness

- 06-13 writes the README summary from `docs/evaluation.md`. EVAL-03 stays pending until then, although it is listed in `requirements-completed` as copied from the plan.

## Self-Check: PASSED

Found: the six files above; commits `fd1cb9c`, `09caae1` and `9100354` are ancestors of HEAD.

---
*Phase: 06-packaging-and-demo*
*Completed: 2026-12-08*
