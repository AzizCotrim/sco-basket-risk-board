---
phase: 07-community-idea-dpi-i-767-api-docs
plan: 04
subsystem: api-docs
tags: [objectscript, openapi, unit-test, curl, headless-browser, swagger-ui]

requires:
  - phase: 07-community-idea-dpi-i-767-api-docs
    provides: BasketRisk.Docs.REST and Builder, BasketRiskFront.Lots, setup_lots.sh, the author's instance upgraded (plans 07-02, 07-03)
provides:
  - schema pruning in BasketRisk.Docs.Builder (the served Lot spec has the 2 paths and the 11 schemas they reach)
  - BasketRisk.Test.DocsTest (6 tests)
  - scripts/check_docs.sh, the outside-in HTTP check of /docs (17 checks, 18 with --render)
  - scripts/docs_render_check.py with scripts/test_docs_render_check.py, the headless render check
affects: [07-05, 07-06]

plan_head_before: 73df3885b2eaee1f5e77001449c9c84a7ad7c550
plan_head_after: 0ee66d210b7e2ca1ad7c4eacb608e2458c945cd3

actuals:
  # chars/4 over the added lines of src/ and scripts/ in 73df388..0ee66d2 (this SUMMARY and 07-NOTES.md not counted)
  tokens: 9900
  tasks: 3
  # MEASURED: git rev-list --count 73df388..0ee66d2 (five code commits; the docs commit with this SUMMARY comes after)
  commits: 5

tech-stack:
  added: []
  patterns:
    - "Pruning by reference walk: $ref strings collected with the dynamic object iterators (no text search), followed transitively, cycle safe"
    - "Check scripts send the login to curl on stdin (-K -) and probe only no login and a user name that does not exist"
    - "Loopback pass-through that adds the login lets a headless browser load a page that sits behind Basic auth"

key-files:
  created:
    - src/BasketRisk/Test/DocsTest.cls
    - scripts/check_docs.sh
    - scripts/docs_render_check.py
    - scripts/test_docs_render_check.py
  modified:
    - src/BasketRisk/Docs/Builder.cls
    - .planning/phases/07-community-idea-dpi-i-767-api-docs/07-NOTES.md

key-decisions:
  - "Prune also scans the component kinds other than schemas for $ref, because those kinds are kept as they are and what they refer to must stay"
  - "The render check passes Content-Security-Policy, X-Content-Type-Options and Cache-Control through the loopback server, so the browser enforces the real policy"

requirements-completed: [BON-01]

coverage:
  - id: D1
    description: "The served spec of the Lot API lists exactly the two Lot paths and the 11 schemas they reach; BriefingData and BlockState are gone"
    requirement: BON-01
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/DocsTest.cls#TestPrune, #TestOverlay (run_tests.sh DocsTest LotApiTest: All PASSED)"
        status: pass
      - kind: integration
        ref: "signed GET of docs/openapi.json on port 52773: PRUNED-OK (11 schemas, two paths)"
        status: pass
    human_judgment: false
  - id: D2
    description: "A class without a hand-written spec gets its GET routes as paths with no parameters or schemas (D-19)"
    requirement: BON-01
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/DocsTest.cls#TestSkeleton on BasketRiskFront.Briefing"
        status: pass
    human_judgment: false
  - id: D3
    description: "DocsTest pins the name table, install and storage of the docs and front classes"
    requirement: BON-01
    verification:
      - kind: unit
        ref: "src/BasketRisk/Test/DocsTest.cls#TestDocsName, #TestInstalledSpec, #TestStorage"
        status: pass
    human_judgment: false
  - id: D4
    description: "check_docs.sh proves page, assets byte-exact, spec shape, 404, the Basic challenge on page, spec, asset and both endpoints, OPTIONS and POST on the author's instance"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "bash scripts/check_docs.sh: CHECK-DOCS-OK base=http://localhost:52773/api/SC/basketrisk/v1 checks=17; unreachable base exits 2, bad --base exits 2, a base with no application prints CHECK-DOCS-FAIL page"
        status: pass
    human_judgment: false
  - id: D5
    description: "A headless browser renders the two GET operations of the docs page"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "bash scripts/check_docs.sh --render: render ok DOCS-RENDER-OK operations=2 (Chrome on the Windows side); wrong application path gives DOCS-RENDER-FAIL"
        status: pass
      - kind: unit
        ref: "scripts/test_docs_render_check.py (10 tests; full scripts/test_*.py suite: 402 tests OK)"
        status: pass
    human_judgment: false
  - id: D6
    description: "Date guard D-13 and commit trail in 07-NOTES.md"
    requirement: BON-01
    verification:
      - kind: other
        ref: "07-NOTES.md: D13-GREEN 07-04 with et=2026-12-14; CODE-COMMITS 07-04 equals the removal list for scope (07-04) (COMMITS-MATCH)"
        status: pass
    human_judgment: false

duration: 5min
completed: 2026-12-14
status: complete
---

# Phase 7 Plan 04: Pruned Lot spec and the evidence for /docs Summary

**The served Lot API spec now carries only the two Lot paths and the 11 schemas they reach, and `/docs` has three automated checks: `DocsTest` (6 unit tests), `scripts/check_docs.sh` (17 outside-in HTTP checks) and a headless-browser render check that counts the two GET operations Swagger UI draws.**

## Performance

- **Duration:** about 5 min of the executor's clock, 2026-12-14 06:02 to 06:08 (Brasilia time, UTC-3)
- **Tasks:** 3 (Task 1 tracer, Task 2 auto, Task 3 auto with tdd)
- **Files:** 5 in `src/` and `scripts/` (4 new), plus 07-NOTES.md

## Accomplishments

- `BasketRisk.Docs.Builder.Prune`: after the overlay, the `$ref` strings of the form `#/components/schemas/<name>` are collected under `paths` and under every component kind other than schemas, followed transitively into the referenced schemas (arrays and cycles included), and every other schema is removed. `securitySchemes` stay. The builder is still generic: no device output, no Lot API name (`grep -ciE 'crunch|lots/next|packable|/api/SC'` prints 0).
- `DocsTest` (new): `TestDocsName`, `TestSkeleton`, `TestOverlay`, `TestPrune`, `TestInstalledSpec`, `TestStorage`. The classes under test are called by name only, and the front class is reached with `$classmethod`, so a fresh `compile.sh` does not depend on the front package.
- `scripts/check_docs.sh`: reach, page, page-slash, init, no-external, bundle and css (sha256 equal to `web/swagger-ui/`), spec, unknown, five `anonymous-*`, unknown-user, options-anonymous, method-post-docs, and with `--render` the render check. The login goes to curl on stdin; the only wrong credentials sent are a user name that does not exist with a random password.
- `scripts/docs_render_check.py`: a 127.0.0.1 server on a free port forwards GETs below the base path to the API with the login added and answers 404 to anything else; the browser (found with the helper of `briefing_layout_check.py`, not copied) loads `<base>/docs` and the DOM dump is parsed with `html.parser`. With no browser it prints `DOCS-RENDER-SKIP no browser` (exit 2), which `check_docs.sh` reports as `render SKIP no browser` without failing.

## RED then GREEN (Task 1)

```
run_tests.sh DocsTest (after commit 83376ab, before pruning):
  TestDocsName passed, TestInstalledSpec passed, TestOverlay passed, TestSkeleton passed, TestStorage passed
  AssertEquals:the 11 schemas the Lot paths reach (failed)
  AssertEquals:BriefingData is gone (failed)
  AssertEquals:BlockState is gone (failed)
  AssertEquals:A and what it reaches stay, the unused chain C and E goes (failed)
  TestPrune failed            -> run_tests.sh: 'FAILED' in the output, rc=1
run_tests.sh DocsTest (after commit 85eb3fc): All PASSED, rc=0
```

The tracer feedback gate (auto-verifiable `<verify>` only): `compile.sh && setup_lots.sh && run_tests.sh DocsTest LotApiTest` printed `TESTS-OK`, and the served spec printed `PRUNED-OK`, before Tasks 2 and 3 started.

## Check results (author's instance `sco-ce-setup-sco-1`)

```
$ bash scripts/check_docs.sh --render
reach ok 400
page ok 200 text/html; charset=utf-8
page-slash ok 200
init ok 200 application/javascript; charset=utf-8
no-external ok page and init.js
bundle ok 200 sha256=b164c5a22535
css ok 200 sha256=7eb9f5a125e4
spec ok 200
unknown ok 404
anonymous-docs ok 401
anonymous-spec ok 401
anonymous-bundle ok 401
anonymous-lots ok 401
anonymous-packable ok 401
unknown-user ok 401
options-anonymous ok 200
method-post-docs ok 404
render ok DOCS-RENDER-OK operations=2
CHECK-DOCS-OK base=http://localhost:52773/api/SC/basketrisk/v1 checks=18
```

Without `--render` the last line is `checks=17`. `bash scripts/check_docs.sh --base http://localhost:9/api/SC/basketrisk/v1` exits 2, `--base 'not a url'` exits 2, a base whose application does not exist prints `CHECK-DOCS-FAIL page`, `BASKETRISK_CHROME=/nonexistent` makes `--render` print `render SKIP no browser` and the run still passes. The plan verification also passed: `python3 -I -m unittest discover -s scripts -p 'test_*.py'` ran 402 tests OK, and `run_tests.sh DocsTest LotApiTest` printed All PASSED after the last source change.

## Date guard (D-13)

`D13-GREEN 07-04: 2026-12-14T06:07:23-03:00 et=2026-12-14` is in `## D-13 date trail` of 07-NOTES.md, the last day allowed by the deadline the author moved to the end of 2026-12-14 (commit 73df388). `CODE-COMMITS 07-04` is the removal-list result for scope `(07-04)` (COMMITS-MATCH).

## Task Commits

1. **Task 1: tracer, pruned spec pinned by DocsTest**: `83376abb6923581239fe166459f7a5a1bb494a00` (test, RED), `85eb3fc9a819c4181e2ead5defaf7170d036f53d` (feat, GREEN)
2. **Task 2: check_docs.sh**: `88bf4782204518d8e44085d1e4a45315b5cfb860` (test)
3. **Task 3: render check**: `c4de8fbe1627c25ab79f01b3116287f43aa26f37` (test, RED), `0ee66d210b7e2ca1ad7c4eacb608e2458c945cd3` (feat, GREEN)

## Deviations from Plan

**1. [Rule 2 - Missing critical functionality] Prune also scans the other component kinds**
- **Found during:** Task 1
- **Issue:** the plan says to collect `$ref` under `paths` and inside referenced schemas, and to keep other component kinds as they are. A kept component (for example a shared response) that refers to a schema would otherwise leave a dangling reference after the prune.
- **Fix:** `CollectRefs` also runs over every component kind except schemas, so what they refer to stays. For the Lot spec this changes nothing (`securitySchemes` has no `$ref`): the result is the same 11 schemas.
- **Files modified:** `src/BasketRisk/Docs/Builder.cls`
- **Commit:** `85eb3fc`

**2. [Rule 2 - Missing critical functionality] The render check passes three headers through**
- **Issue:** the plan says status, content type and body are returned unchanged. Dropping the `Content-Security-Policy` header would have let the browser render under no policy and made the check weaker than real use.
- **Fix:** the pass-through also forwards `Content-Security-Policy`, `X-Content-Type-Options` and `Cache-Control`. The render succeeds under the real policy. This is evidence for A10 (the CSP does not stop Swagger UI from rendering), but the Console of a real browser was not read, so A10 stays open for plan 07-06 as recorded in 07-NOTES.md.
- **Files modified:** `scripts/docs_render_check.py`
- **Commit:** `0ee66d2`

**Total deviations:** 2 auto-fixed (both Rule 2). **Impact:** none on scope; both make the checks stricter.

Two small choices the plan left open: `TestSkeleton` also asserts the title falls back to the class name, and `TestStorage` counts exactly two classes in the docs package (REST and Builder), so a third class added later makes it fail on purpose until the author decides it belongs there.

## Known Stubs

None.

## Threat Flags

None. The mitigations of the plan hold: T-07-15 (login on curl stdin, never printed), T-07-16 (pass-through bound to 127.0.0.1, free port, run lifetime, 404 outside the base path, covered by `PathTest`), T-07-17 (only no login and a non-existent user name are probed), T-07-18 (pruning drops the briefing schemas, `PRUNED-OK`), T-07-SC (served sha256 of bundle and stylesheet compared with the repository files).

## Open points for later plans

- A10 (a real browser Console free of Content-Security-Policy errors) stays open for plan 07-06.
- The 06-15 redeploy has to run `bash scripts/setup_lots.sh` and then `bash scripts/check_docs.sh` on the server; the check takes `--base` and the login from `BASKETRISK_API_USER` / `BASKETRISK_API_PASSWORD`.

## Self-Check: PASSED

- Files present: `src/BasketRisk/Test/DocsTest.cls`, `scripts/check_docs.sh`, `scripts/docs_render_check.py`, `scripts/test_docs_render_check.py`.
- Commits `83376ab`, `85eb3fc`, `88bf478`, `c4de8fb` and `0ee66d2` are ancestors of HEAD.
- Acceptance criteria of the three tasks re-run: test method count 6, `Extends BasketRisk.Docs` 0, builder grep 0, `-K -` 2, check names 10, `127.0.0.1` 2, `briefing_layout_check` 3, `docs_render_check.py` in check_docs.sh 2, `bash -n` ok, `DOCS-RENDER-OK operations=2` on this machine (no SKIP).
