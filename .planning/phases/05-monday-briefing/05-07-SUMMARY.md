---
phase: 05-monday-briefing
plan: 07
subsystem: testing
tags: [briefing, check-script, openapi, preview-server, readme, python-stdlib, embedded-sql]

requires:
  - phase: 05-monday-briefing
    provides: "answer key data/briefing-expected.json (05-01, 05-05), Data.PrintLive and the /basketrisk routes (05-02), the four cards and Who to chase (05-04, 05-06)"
provides:
  - "scripts/check_briefing.sh: eight read-only checks of the running briefing against the answer key"
  - "docs/openapi.json: GET /index.html and GET /data with the contract 1 body"
  - "scripts/preview_briefing.py: every UI state in a browser, loopback only, no IRIS"
  - "README Monday briefing section"
affects: [05-08, 05-09, 05-10, 05-11, 05-12, 05-13, phase-6-packaging]

actuals:
  tokens: 14197
  tasks: 3
  commits: 5

plan_head_before: aa056790bae017eb864b95e66703de5dcd9beb13
plan_head_after: afb84e5260751961b4cbbff609977bfacbfd09e9
commits: 5

tech-stack:
  added: []
  patterns:
    - "SECTIONS list at the top of check_briefing.sh: later plans append data paths; a path absent from the body or the key is a DIFF"
    - "Preview fixtures are the key data with fixed per-state changes (pure functions)"

key-files:
  created:
    - scripts/check_briefing.sh
    - scripts/preview_briefing.py
    - scripts/test_preview_briefing.py
  modified:
    - docs/openapi.json
    - README.md

key-decisions:
  - "auth check asserts the accepted option-3 behaviour: 401, empty body, no WWW-Authenticate header (not the plan's Basic challenge)"
  - "README does not offer the user:password@ URL of 05-02: it was never tested in a browser and the application sends no challenge"
  - "A failing check prints CHECK-BRIEFING-FAIL, the DIFF lines and a last line CHECK-BRIEFING-FAIL diffs=N"

patterns-established:
  - "Every later briefing plan proves itself with bash scripts/check_briefing.sh"

requirements-completed: [BRF-01, BRF-02, BRF-03, BRF-04]

coverage:
  - id: D1
    description: "check_briefing.sh compares the key with service, REST, SCO KPI and SQL, plus oracle, auth, page and openapi, and refuses a board that is not in the state of the key"
    verification:
      - kind: integration
        ref: "bash scripts/check_briefing.sh -> CHECK-BRIEFING-OK with eight checks"
        status: pass
      - kind: integration
        ref: "same script with mutated keys, a closed port, an incomplete humidity board and substituted page/auth responses: DIFF (exit 1) or PRECONDITION (exit 2)"
        status: pass
    human_judgment: false
  - id: D2
    description: "GET /index.html and GET /data documented in docs/openapi.json; Lot API part unchanged"
    verification:
      - kind: other
        ref: "python3 -I scripts/check_openapi.py -> OPENAPI-KEYS-OK cases=13; plan one-liner -> OPENAPI-BRIEFING-OK"
        status: pass
    human_judgment: false
  - id: D3
    description: "Preview server and one fixture per UI state, bound to 127.0.0.1"
    verification:
      - kind: unit
        ref: "python3 -I scripts/test_preview_briefing.py (14 tests)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Each UI state renders as the UI-SPEC says (unavailable, incomplete, unreadable, notoday, empty, http401, fail)"
    verification: []
    human_judgment: true
    rationale: "No browser in the execution environment; end-of-phase human check of 05-07 Task 3"
  - id: D5
    description: "README Monday briefing section: setup, address, sign-in, blocks, definitions, settings, check, preview"
    verification:
      - kind: other
        ref: "plan README one-liner -> README-ORDER-OK"
        status: pass
    human_judgment: true
    rationale: "Wording is for a reader, and the browser sign-in paragraph depends on an open author decision"

duration: 12min
completed: 2026-12-07
status: complete
---

# Phase 5 Plan 07: Briefing check, OpenAPI routes, preview and README Summary

**One read-only command now proves the briefing against the answer key in eight ways, the two routes are documented, and every UI state can be opened from a loopback preview. A browser still has no verified way to sign in to `/basketrisk` (open item below).**

## Performance

- **Duration:** about 12 min (approximate; the start time was not recorded)
- **Completed:** 2026-12-07T09:14Z
- **Tasks:** 3
- **Files modified:** 5

## Check output

```
CHECK-BRIEFING-OK sections=meta,board,cards,suppliers checks=oracle,service,rest,kpi,sql,auth,page,openapi
```

Also run at the end: `OPENAPI-KEYS-OK cases=13`, `CHECK-LOTS-OK cases=13`, 136 oracle tests OK, 14 preview tests OK. `data/briefing-expected.json` was not touched.

**KPI values envelope read by the `kpi` check** (`GET /api/SC/scbi/v1/kpi/values/BasketRiskSupplierLate`, also with `?expandDimension=supplier`): `values[].label` (supplier name when expanded), `values[].details.rawValue` (late) and `values[].details.baseValue` (delivered). The rounded `value` field is not read. Total 673 of 1667, six supplier rows as in the key.

## State after the container restart

At dispatch the humidity replay was rebuilding (board incomplete at 2026-11-22), so board, holds and issues differed from state A. The new precondition refused to compare (exit 2). After the replay finished, `check_humidity.sh` printed `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3` and every briefing check passed. No data or setting was changed. The running `CallInterval` is 2 s (README default: 30 s).

## Task Commits

1. **Task 1 (tracer): precondition, oracle, service, rest** - `0529a28` (feat). Tracer verified end to end before the expansion tasks.
2. **Task 2: kpi, sql, auth, page, openapi and the documented routes** - `acdd4db` (feat)
3. **Task 3: preview and README** - `ff6e775` (test, RED), `1994605` (feat, GREEN), `afb84e5` (docs)

**RED evidence (Task 3):** `tdd-red-evidence` gave `RED_EVIDENCE_OK` for `test_ok_is_the_key_data` (unittest, exit 1). The target ran and failed on its planned assertion (`{}` from the skeleton against the key data). The skeleton was not committed. No refactor commit.

## Files Created/Modified

- `scripts/check_briefing.sh` - the D-35 check
- `docs/openapi.json` - `/index.html`, `/data`, `BlockState`, `BriefingData`
- `scripts/preview_briefing.py`, `scripts/test_preview_briefing.py` - preview and tests
- `README.md` - "Monday briefing", before "Power BI"

## Decisions Made

See `key-decisions`. Implementation choices: the check uses Python `urllib` (no proxy, no redirect) instead of `curl`, so the password is never on a command line.

## Deviations from Plan

**1. [Author decision 05-02, option-3] No Basic challenge**
- The plan's truth and interfaces expect a Basic challenge. The `auth` check, the OpenAPI 401 descriptions and the README assert and describe 401, empty body, no `WWW-Authenticate`.

**2. [Accuracy] README "Open" does not describe a browser password dialog**
- The plan asked for "the browser password dialog, one login", which does not exist. The section gives `curl -u` and says browser sign-in is not provided yet. The `user:password@` URL is left out (see Open item).

**3. [Accuracy] README says what is not built yet**
- The Basket Risk Board table is empty and two card buttons are disabled until 05-08 and 05-09. Neither plan lists README.md, so the sentence is in the windows ledger (entry 6).

**4. [Rule 1 - Bug] Query without bound values** - the `sql` check passed an empty argument to `%ExecDirect` (SQLCODE -400). Fixed before the Task 2 commit (`acdd4db`).

**5. [Rule 2] Fixtures follow the later server rules** - `nodata` also sets views and weekly sentences to noData and `baskets` to `[]` (05-08 choice); `unreadable` also applies the default-order fallback line, the row detail components and held lots (05-10) and the packable and issues sentences (D-39).

**6. [Wording conflict in the plan] Failure output** - interfaces say FAIL then DIFF lines; Task 1 says FAIL is the last line. Both hold: header, DIFF lines (at most 50), `CHECK-BRIEFING-FAIL diffs=N`.

## Open item for the author: browser sign-in (BRF-01)

Observed with curl on the running instance:
- anonymous and unknown user: 401, empty body, no `WWW-Authenticate`;
- `?IRISUsername=...&IRISPassword=...` (or `CacheUserName`): the page file answers 200, no session cookie is kept, and `GET data` right after answers 401. The page fetches `data` without those parameters, so it would show "Not signed in".

05-02 recorded `http://user:password@host/...` as the way to open the page. That was not tested in a browser. Browsers normally send URL credentials only after a challenge, so it will probably show a blank page. If so, Sam cannot open the briefing in a plain browser. Nothing about authentication was changed here. Windows ledger entry 7 (unmet-truth).

**Recommendation:** open the `user:password@` URL once in the Windows browser. If it stays blank, take up plan B of 05-02 (a small front dispatch class that answers the Basic challenge) before Phase 5 UAT, because the UAT of the live page needs it.

## Issues Encountered

None beyond the items above.

## Known Stubs

None added by code. `docs/openapi.json` lists `views` and `baskets` as required (as the plan says) while the live body does not send them until 05-08 and 05-09; the schema description says a key not built yet is left out.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- 05-08: append its paths to `SECTIONS` in `scripts/check_briefing.sh`.
- 05-11: add `thisWeek` to `SECTIONS`, the schema and the h2; the check then requires all of them.
- Pending human check (end of phase): `python3 -I scripts/preview_briefing.py --state <state>` for unavailable, incomplete, unreadable, notoday, empty, http401, fail.
- The page's HTTP 401 text still says to enter a user and password (noted in 05-02 and 05-04).

## Self-Check: PASSED

- FOUND: scripts/check_briefing.sh, scripts/preview_briefing.py, scripts/test_preview_briefing.py, docs/openapi.json, README.md
- FOUND: 0529a28, acdd4db, ff6e775, 1994605, afb84e5 on HEAD
