---
phase: 04-lot-api
plan: 05
subsystem: api
tags: [iris, objectscript, csp-rest, web-application, lots, fefo, sco-issue, unittest]

# Dependency graph
requires:
  - phase: 04-lot-api
    provides: "04-01 Exposure.CheckLinks and SOFTPRODUCTS; 04-03 ExpiryWindowDays setting and demo board in state A; 04-04 answer key data/lot-expected.json and the response contract"
provides:
  - "BasketRisk.Lot.Stock: Context, ValidWindow, Reason, Soft, ResolveItem, Holds, ItemLots, PrintContext (shared rules for next and packable)"
  - "BasketRisk.Lot.Next: Next service and Print marker line"
  - "BasketRisk.API.Lots: %CSP.REST, GET /lots/next, NextReply, Problem, Send"
  - "BasketRisk.Setup.WebApp and the web application /api/SC/basketrisk/v1 (password only)"
  - "BasketRisk.Test.LotRuleTest, LotServiceTest, LotApiTest"
affects: [04-06, 04-07, briefing, bootstrap]

# Actuals (#2632)
actuals:
  tokens: 12052
  tasks: 2
  commits: 3
plan_head_before: 053b1968c2e9e71556c6453ae35be8d24e47f47e
plan_head_after: 5f5a72523021a31e0dd75f056b454b1593b710a6

tech-stack:
  added: []
  patterns:
    - "Lot services return %Status, a %DynamicObject and a problem kind (badRequest, notFound, linkIncomplete, empty = internal); the REST class only maps kinds to status and fixed bodies"
    - "Services take today, windowDays and uidPrefix as arguments, so tests get state A and state B with test issue prefixes"
    - "Tests that change a live table do it in a transaction that is rolled back, with an OnAfterOneTest guard"

key-files:
  created:
    - src/BasketRisk/Lot/Stock.cls
    - src/BasketRisk/Lot/Next.cls
    - src/BasketRisk/API/Lots.cls
    - src/BasketRisk/Setup/WebApp.cls
    - src/BasketRisk/Test/LotRuleTest.cls
    - src/BasketRisk/Test/LotServiceTest.cls
    - src/BasketRisk/Test/LotApiTest.cls
  modified:
    - src/BasketRisk/Humidity/Exposure.cls

key-decisions:
  - "Executor choice, not an author rule: Exposure.CheckLinks returns the unlinked count, so only a counted missing link answers 503 linkIncomplete and a failed read of the check answers 500"
  - "Executor choice, not an author rule: order of checks in Next is today and window (500), blank item (400), unknown or over-long item (404), link check (503), holds and lot reads (500); in REST an unreadable context answers 500 first"

patterns-established:
  - "Stock.ItemLots element: uid, quantity, expirationDate, daysToExpiry, zone (null when none), reason (expired, expiringSoon, humidityIssue or empty), and level only for a soft lot in a holding zone"

requirements-completed: [LOT-01, LOT-03, LOT-04]

coverage:
  - id: D1
    description: "Authenticated GET /lots/next answers the key bodies of cases 1 to 4, the 404 body of case 6 and 400 for case 7 on the running board; anonymous and wrong password answer 401"
    requirement: LOT-01
    verification:
      - kind: e2e
        ref: "curl loops of 04-05-PLAN.md Task 1 and Task 2 verify against data/lot-expected.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "Key cases 1 to 5 and 7 through the service, id resolution, over-long and SQL-character text, FEFO tie, noStock, D-01 boundaries"
    requirement: LOT-01
    verification:
      - kind: integration
        ref: "bash scripts/run_tests.sh LotRuleTest LotServiceTest LotApiTest"
        status: pass
    human_judgment: false
  - id: D3
    description: "Soft lots in a zone with a non-closed issue are flagged, never skipped; closing the issue releases them; a missing link is 503"
    requirement: LOT-03
    verification:
      - kind: integration
        ref: "LotServiceTest#TestReleaseOnClose, #TestOtherStatusStillHolds, #TestLinkIncomplete, #TestResolution"
        status: pass
    human_judgment: false
  - id: D4
    description: "Rules and bound SQL only in service classes, GET only, no writing SQL, fixed error bodies"
    requirement: LOT-04
    verification:
      - kind: unit
        ref: "LotApiTest#TestUrlMapGetOnly, #TestProblemKinds, LotServiceTest#TestBadContext; grep acceptance criteria of both tasks"
        status: pass
    human_judgment: false
  - id: D5
    description: "Web application /api/SC/basketrisk/v1 created idempotently by code, password only, with only the conditional SCO read role"
    requirement: LOT-04
    verification:
      - kind: integration
        ref: "LotApiTest#TestWebAppIdempotent; Install() twice prints @@WEBAPP-OK twice"
        status: pass
    human_judgment: false

# Metrics
duration: 7min
completed: 2026-12-03
status: complete
---

# Phase 4 Plan 05: Next lot API Summary

**`GET /api/SC/basketrisk/v1/lots/next?item=` answers with the earliest-expiring good lot, flags soft lots held by an open SCO humidity issue, and equals the lot answer key through the service classes and over authenticated HTTP.**

## Performance

- **Duration:** about 7 min
- **Started:** 2026-12-03T18:47:38Z
- **Completed:** 2026-12-03T18:54Z
- **Tasks:** 2
- **Files modified:** 8 (7 new, 1 changed)

## Accomplishments

- Tracer end to end: `curl` with password, `API.Lots`, `Lot.Next`, `Lot.Stock`, `SC_Data` and the SCO issue, equal to key case 2.
- Errors are the contract bodies: 400, 404, 503, and a fixed 500 whose detail goes only to the application error log.
- The web application is created by `BasketRisk.Setup.WebApp.Install()`; the web gateway served it without a restart (research A6 confirmed).
- Over REST, cases 1 to 4 equal the key, case 6 is the 404 body, case 7 is 400. `part001`, `PART001  ` and an extra `today=`, `window=` or `prefix=` parameter give the same bytes as `PART001`. POST answers 405, an unknown route 404.

## Evidence

REST output of case 2 (`curl -u superuser:SYS '.../lots/next?item=PART004'`, `HTTP/1.1 200 OK`, `application/json; charset=utf-8`):

```json
{"item":"PART004","name":"Gingerbread Cookies (10 ct)","today":"2026-12-11","expiryWindowDays":21,"lot":{"uid":"d205327a-20e4-4eb7-a7a7-1fb601614e7a","item":"PART004","name":"Gingerbread Cookies (10 ct)","quantity":70,"expirationDate":"2027-01-01 11:05:00","daysToExpiry":21,"zone":"STORAGE","zoneIssue":{"zone":"STORAGE","level":"alert"}},"reason":null,"skipped":[{"uid":"dfed08d5-0030-47df-8786-98d6baad9e6b","quantity":320,"expirationDate":"2026-11-30 13:01:00","daysToExpiry":-11,"zone":"STORAGE","reason":"expired"},{"uid":"79a7fc07-8c2b-4077-966e-62aa595adb0b","quantity":30,"expirationDate":"2026-12-15 12:27:00","daysToExpiry":4,"zone":"STORAGE","reason":"expiringSoon"},{"uid":"aaa39af4-e716-4e5a-a25f-afe48f412ea7","quantity":30,"expirationDate":"2026-12-20 11:49:00","daysToExpiry":9,"zone":"STORAGE","reason":"expiringSoon"},{"uid":"efcbef4a-6fc6-46fc-babc-2ad17dda4c44","quantity":30,"expirationDate":"2026-12-24 06:56:00","daysToExpiry":13,"zone":"STORAGE","reason":"expiringSoon"}]}
```

The same call without credentials:

```
HTTP/1.1 401 Unauthorized
```

Test summary (`bash scripts/run_tests.sh LotRuleTest LotServiceTest LotApiTest`, 175 assertions passed, 0 failed):

```
BasketRisk.Test.LotApiTest passed       (4 methods)
BasketRisk.Test.LotRuleTest passed      (2 methods)
BasketRisk.Test.LotServiceTest passed   (10 methods)
All PASSED
```

After the tests: DOCK and RECEIVING open at severity 3, STORAGE open at severity 2, `@@OTHER 0`, no `BasketRisk-test-` issue left, 0 unlinked soft lots, test web application gone.

## Task Commits

1. **Task 1: tracer, GET /lots/next end to end** - `30fe2b2` (test, RED), `ed418ac` (feat, GREEN)
2. **Task 2: errors, holds release and key cases 1 to 7** - `5f5a725` (test)

The tracer gate ran after Task 1 (end-of-phase mode, automated verify only): LotRuleTest, the two `@@WEBAPP-OK` lines, case 2 over REST and through the service and the 401 all passed, so the expansion went on without a checkpoint.

## TDD evidence

`workflow.tdd_mode` is off; the RED runs were judged manually (no evidence classifier adapter for IRIS `%UnitTest`).

- **Task 1 RED:** a first run failed with `<CLASS DOES NOT EXIST>` (a load failure), so it was repeated against an uncommitted stub of `Reason` and `Soft`: the 12 assertions of `TestDayBoundaries` and the 3 of `TestSoftList` failed. GREEN: both pass.
- **Task 2:** the new tests passed on their first run, because the Task 1 action already required the error kinds, the link check and the status mapping. To check that they are not vacuous, `Stock.cls` was broken on purpose in three places (only `status="open"` holds; day 21 counted as expiring; the typed text echoed instead of the stored id) and compiled into the container: `TestDayBoundaries`, `TestKeyCasesStateA`, `TestOtherStatusStillHolds`, `TestReleaseOnClose` and `TestResolution` failed. The file was restored from `ed418ac`, recompiled, and the three classes passed again.

## Files Created/Modified

- `src/BasketRisk/Lot/Stock.cls` - context from the production settings, expiry classes, soft list, id resolution, holds from `SC_Data.Issue`, lots of an item
- `src/BasketRisk/Lot/Next.cls` - the next-lot answer and its `@@LOT-NEXT` line
- `src/BasketRisk/API/Lots.cls` - thin REST class, one GET route
- `src/BasketRisk/Setup/WebApp.cls` - idempotent web application setup
- `src/BasketRisk/Humidity/Exposure.cls` - `CheckLinks` gives the unlinked count as an optional output
- `src/BasketRisk/Test/LotRuleTest.cls`, `LotServiceTest.cls`, `LotApiTest.cls` - pure, service and REST/setup tests

## Decisions Made

No threshold, window, soft list or KPI definition was added or changed. The two executor choices are in `key-decisions`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] A failed read of the link check would have answered 503**
- **Found during:** Task 1
- **Issue:** the plan maps every `Exposure.CheckLinks` error to `linkIncomplete`, but the method also errors when its query fails, and the plan's must-have says any failed read answers 500.
- **Fix:** `CheckLinks(Output unlinked)` gives the counted lots, or "" when the count could not be read; `Next` sets `linkIncomplete` only for a count above 0. Existing callers are unchanged. The read-failure branch itself has no test: no safe way to make that query fail.
- **Files modified:** src/BasketRisk/Humidity/Exposure.cls (not in the plan's file list), src/BasketRisk/Lot/Next.cls
- **Verification:** `ZoneTest` All PASSED, `LotServiceTest#TestLinkIncomplete` passes
- **Committed in:** `ed418ac`

### Other differences from the plan text

- Task 1 has a RED and a GREEN commit (the TDD flow of `tdd="true"`) instead of one `feat` commit.
- Task 2 needed no change to production code, so its commit is `test(04-05)` and not the `feat(04-05)` the action names.
- Helpers beyond the artifact list: `Stock.ValidWindow`, `API.Lots.Record` (error log), private builders.
- Tests beyond the behavior list: `TestOtherStatusStillHolds` (D-35 and the missing level), `TestTieAndNoStock` (FEFO uid tie, `noStock`), `TestContext`, `TestProblemKinds`. The first two update a test issue row and the PART002 lots inside a rolled-back transaction, the same technique the plan allows for the link deletion.

---

**Total deviations:** 1 auto-fixed (1 missing critical).
**Impact on plan:** one backward-compatible output argument on an existing method. No scope creep.

## Issues Encountered

None.

## Known Stubs

None.

## User Setup Required

None - no external service configuration required. On a fresh `external/dur` the web application must be created again with `do ##class(BasketRisk.Setup.WebApp).Install()`.

## Next Phase Readiness

- 04-06 reuses `Stock` (`ResolveItem` is the analog for `ResolveBasket`, `Holds`, `ItemLots`) and `API.Lots.Problem` with subject `basket`. The link check is the same two lines as in `Next`, with `CheckLinks(.unlinked)`.
- No production setting was changed and no host restarted. `Exposure` was recompiled on the running instance with the replay complete.
- `TestBadContext` writes entries to the IRIS application error log on purpose.
- Research A5 (the grants of the Phase 6 read-only user) is still not run end to end.
- LOT-01, LOT-03 and LOT-04 are also declared by 04-06 and 04-07, so they stay open in REQUIREMENTS.md until those finish.

## Self-Check: PASSED

- FOUND: the 7 new classes and `Exposure.cls`
- FOUND: commits 30fe2b2, ed418ac, 5f5a725
- Verify commands and acceptance criteria of both tasks printed the expected counts

---
*Phase: 04-lot-api*
*Completed: 2026-12-03*
