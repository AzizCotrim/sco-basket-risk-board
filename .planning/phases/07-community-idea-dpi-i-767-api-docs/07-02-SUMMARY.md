---
phase: 07-community-idea-dpi-i-767-api-docs
plan: 02
subsystem: api-docs
tags: [objectscript, cspREST, onpredispatch, swagger-ui, openapi, spike, parseurlmap]

requires:
  - phase: 07-community-idea-dpi-i-767-api-docs
    provides: vendored Swagger UI 5.36.0 files with SHA256SUMS, PHASE7-BASE and the removal list command (plan 07-01)
  - phase: 05-monday-briefing
    provides: the front-class pattern (BasketRiskFront.Briefing, 05-FIX-signin.md) that BasketRiskFront.Lots copies
provides:
  - BasketRisk.Docs.REST, a generic %CSP.REST base class that serves /docs from an inherited OnPreDispatch hook
  - BasketRisk.Docs.Builder, a pure OpenAPI 3.0.3 builder (ParseUrlMap skeleton plus the hand-written overlay)
  - BasketRiskFront.Lots, the front dispatch class of the Lot API (two GET routes, one-line delegates)
  - BasketRisk.API.Lots reduced to the reply logic (Extends %RegisteredObject, no routes)
  - WebApp.cls constant and LotApiTest retargeted to the front class
  - spike evidence G1..G4, DOCS-STORAGE, D01-MECHANISM, APPLICATION-PATH, the removal procedure and the author's GO in 07-NOTES.md
affects: [07-03, 07-04, 07-05, 07-06]

plan_head_before: aaaf48645170ef246ebf0c9c5a31d9ed5667f775
plan_head_after: 39b5a495d1bfddc5502142999d1925ae6ec8b595

actuals:
  # chars/4 over the added lines of the diff aaaf486..39b5a49 (code and 07-NOTES.md; this SUMMARY and the
  # tracking files come after the measurement and are not counted).
  tokens: 8300
  tasks: 3
  # Measured at SUMMARY write time (git rev-list --count plan_head_before..plan_head_after): four code commits,
  # two notes commits written before the author's answer, one notes commit with the author's answer. The commits
  # that add this SUMMARY and the tracking files come after this count.
  commits: 7

tech-stack:
  added: []
  patterns:
    - "Docs served from an inherited OnPreDispatch hook: a front class changes only its Extends line"
    - "Fixed name table for docs requests (exact comparison, no file name derived from the URL)"
    - "Front dispatch class whose routes name its own one-line delegates, so the Basic challenge is built from the front class alone"
    - "Spec built from ParseUrlMap, with a hand-written spec overlaying operations, info and components"

key-files:
  created:
    - src/BasketRisk/Docs/REST.cls
    - src/BasketRisk/Docs/Builder.cls
    - src/BasketRiskFront/Lots.cls
  modified:
    - src/BasketRisk/API/Lots.cls
    - src/BasketRisk/Setup/WebApp.cls
    - src/BasketRisk/Test/LotApiTest.cls
    - .planning/phases/07-community-idea-dpi-i-767-api-docs/07-NOTES.md

key-decisions:
  - "GO-NOGO: go 2026-12-10 with the hook mechanism as built (D01-MECHANISM: hook); plans 07-03 to 07-06 run as written"
  - "DOCS-STORAGE is SC: the BasketRisk.Docs package needs no mapping to IRISLOCALDATA, so D-16 is not applied"
  - "The server URL of the spec is the first length(%request.Application) characters of %request.URL, because %request.Application is lower-cased by the web server"
  - "A10 (Content-Security-Policy) stays open: the Console content of the browser check was not reported"

requirements-completed: [BON-01]

coverage:
  - id: D1
    description: "Signed GET of /docs answers 200 text/html from the inherited OnPreDispatch hook; the front class only changes Extends and holds the two Lot routes"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "07-NOTES.md G1: signed GET docs 200 text/html, docs/ 200, on basket-risk-dev-sco-1 port 52774"
        status: pass
      - kind: unit
        ref: "src/BasketRisk/Test/LotApiTest.cls#TestUrlMapGetOnly (scripts/run_tests.sh LotApiTest LotServiceTest: All PASSED)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Anonymous GET of docs, lots/next and docs/openapi.json answers 401 with WWW-Authenticate: Basic, also on cold processes"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "07-NOTES.md G2: anonymous curl after a dev IRIS restart, three paths, all 401 with the Basic challenge"
        status: pass
    human_judgment: false
  - id: D3
    description: "Lot routes answer as before and stay GET-only, no route forwarded"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "07-NOTES.md G1: three fixed answers byte-equal before and after, two shape comparisons equal; scripts/check_lots.sh --base http://localhost:52774/api/SC/basketrisk/v1 printed CHECK-LOTS-OK cases=13"
        status: pass
      - kind: unit
        ref: "src/BasketRisk/Test/LotApiTest.cls#TestUrlMapGetOnly and the dispatch class assertion"
        status: pass
    human_judgment: false
  - id: D4
    description: "Byte-exact vendored assets, third-party-free page and init.js with GET-only Try it out, and a two-path OpenAPI 3.0.3 spec, also for a read-only account"
    requirement: BON-01
    verification:
      - kind: integration
        ref: "07-NOTES.md G3 and G4: served bundle and stylesheet sha256 equal web/swagger-ui/SHA256SUMS, 0 absolute URLs, SPEC-OK, temporary account docsprobe 200 on page, spec, bundle, stylesheet and init.js"
        status: pass
    human_judgment: false
  - id: D5
    description: "Author's browser check of the docs page and the go/no-go"
    requirement: BON-01
    verification: []
    human_judgment: true
    rationale: "A native password dialog and the browser Console cannot be asserted by a script; the author saw the page and Try it out working, but did not report the Console, so A10 is not confirmed"
  - id: D6
    description: "Removal procedure of 11 steps in 07-NOTES.md and CODE-COMMITS 07-02 line"
    requirement: BON-01
    verification:
      - kind: other
        ref: "plan 07-02 verify commands on 07-NOTES.md (step count 11, COMMITS-MATCH)"
        status: unknown
    human_judgment: true
    rationale: "The procedure was written for the drop case and never executed, because the answer was go; its REMOVAL-COMPLETE gate has not run"

duration: 11min
completed: 2026-12-10
status: complete
---

# Phase 7 Plan 02: Spike of the /docs hook and the Lot API front class Summary

**A generic `BasketRisk.Docs.REST` base class serves a GET-only, third-party-free Swagger UI at `/docs` from an inherited `OnPreDispatch`, behind the same Basic login as the Lot API, and the author answered `go` on 2026-12-10 after the browser check.**

## Performance

- **Duration:** 11 min of execution on 2026-12-09 (about 21:52 to 22:03 Brasília time), plus the wait for the author's browser check, answered on 2026-12-10.
- **Time box (D-13):** SPIKE-START 2026-12-09 21:56, SPIKE-END 2026-12-09 22:00, four minutes by the clock. The gate minutes recorded in 07-NOTES.md are G1 1, G2 3, G3 3, G4 1 (8 in total), which do not add up to the clock difference; both figures are far inside the 120 minutes, and the box did not overrun.
- **Started:** 2026-12-10T00:53:00Z (approximate)
- **Completed:** 2026-12-10
- **Tasks:** 3 (Task 1 tracer, Task 2 auto, Task 3 checkpoint:decision answered `go`)
- **Files modified:** 7 (3 classes created, 3 classes changed, 07-NOTES.md changed; 6 source files in `src/`)

## Accomplishments

- G1 and G2 passed on the first attempt: `BasketRiskFront.Lots Extends BasketRisk.Docs.REST` answers `GET docs` (200 `text/html`) from the inherited hook, anonymous requests get 401 with `WWW-Authenticate: Basic`, so the browser shows its own password dialog. Plan B (`Extend="true"`) was not needed.
- G3 and G4 passed: served bundle and stylesheet have the sha256 of the vendored files, the page and `init.js` hold no absolute URL, `init.js` sets `supportedSubmitMethods: ["get"]` and `validatorUrl: null`, the spec is OpenAPI 3.0.3 with exactly the two Lot paths. A temporary read-only account (`docsprobe`, deleted afterwards) got 200 on page, spec, bundle, stylesheet and `init.js`.
- The Lot API answers unchanged: three fixed answers byte-equal before and after, two shape comparisons equal, `LotApiTest` and `LotServiceTest` print `All PASSED`, `check_lots.sh` on the dev instance prints `CHECK-LOTS-OK cases=13`.
- The author's browser check (reported 2026-12-10): Swagger UI showed both operations, "Try it out" on `/lots/next` with `item=PART002` returned 200 with a lot and no second password dialog, and the Network tab listed only requests to the dev host. The author answered `go`.
- The removal procedure (11 numbered steps, computed from PHASE7-BASE and the `(07-NN)` scopes) is in 07-NOTES.md together with `CODE-COMMITS 07-02`.

## Task Commits

1. **Task 1: tracer (G1, G2)** - `e0a8450c1fde60a5b4e06c9c0719ca37fc20256e` (feat, code only)
2. **Task 2: G3, G4, builder and assets** - `5287a67cb89deb16bdb7189f8ffec4c31f63d770` (feat, code only); post-box: `3f132433fcdff4b35ca41adaddcb920b684cc0d5` (feat, WebApp.cls constant) and `b30c01cc8459f3f0ae847333ceb7bb5762a8b3c2` (test, LotApiTest retarget)
3. **Task 3: go/no-go (checkpoint:decision)** - no code; recorded in `39b5a495d1bfddc5502142999d1925ae6ec8b595` (docs, 07-NOTES.md only)

Notes commits: `ddba103510c4be7332e7acdad5425619ddc71b4a` (spike evidence, removal procedure, commit list), `5b3cea4dcdd161fc3ba0ab380634bf5bc641458f` (post-box regression results).

**Plan metadata:** the commit that adds this SUMMARY and the tracking files (docs: complete plan).

Commit times next to the box (Brasília time): SPIKE-START 21:56; `e0a8450` 21:57:43; `5287a67` 22:00:33; SPIKE-END 22:00; the two post-box commits `3f13243` and `b30c01c` 22:01:10, after SPIKE-END.

## Evidence

- **Anonymous and signed requests, dev instance (port 52774):** see G1 and G2 in `07-NOTES.md` (`## Spike (07-02)`); status lines, headers, hashes and the spec gate are recorded there.
- **Spec gate:** `SPEC-OK` (OpenAPI 3.0.3, exactly `/lots/next` and `/baskets/{id}/packable`, each only `get`, query parameter `item`, `servers[0].url` `/api/SC/basketrisk/v1`).
- **Temporary account:** `docsprobe` was created with `BasketRisk.Setup.DemoUser.Ensure`, password in a scratchpad file, never printed, and deleted afterwards (`Security.Users.Exists` printed 0 on the dev instance, recorded in 07-NOTES.md G4).
- **Regression after the box:** `bash scripts/run_tests.sh LotApiTest LotServiceTest` printed `All PASSED`; `scripts/check_lots.sh` first reported `CHECK-LOTS-PRECONDITION`, `scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900` printed `CHECK-HUMIDITY-OK transitions=19 issues=3 impact=3`, then `check_lots.sh` printed `CHECK-LOTS-OK cases=13`.
- **Author's instance:** `sco-ce-setup-sco-1` was not touched; its signed `GET docs` still answered 404 after the spike (07-NOTES.md). This continuation did not touch it either, nor `sco-ce-setup/` or `sco-workbench/`.

## Files Created/Modified

- `src/BasketRisk/Docs/REST.cls` - generic docs base class: `DOCSPATH`, `OnPreDispatch` hook, `DocsName` table, page, `init.js`, assets, spec endpoint
- `src/BasketRisk/Docs/Builder.cls` - pure `Build(dispatchClass, serverUrl, handSpec, .spec)` from `ParseUrlMap` plus the hand-written overlay
- `src/BasketRiskFront/Lots.cls` - Lot API dispatch class: two GET routes, one-line delegates, `DocsSpecFile()`
- `src/BasketRisk/API/Lots.cls` - reply logic only, `Extends %RegisteredObject`, no UrlMap
- `src/BasketRisk/Setup/WebApp.cls` - `DispatchClass` constant is `BasketRiskFront.Lots`
- `src/BasketRisk/Test/LotApiTest.cls` - route test on `BasketRiskFront.Lots||UrlMap` plus a `ParseUrlMap` check, dispatch class assertion
- `.planning/phases/07-community-idea-dpi-i-767-api-docs/07-NOTES.md` - spike evidence, removal procedure, commit list, GO-NOGO

## Decisions Made

- **Go with the hook mechanism as built**, as recommended and answered by the author on 2026-12-10. Nothing in plans 07-03 to 07-06 changes.
- **DOCS-STORAGE is SC.** `%SYS.Namespace.GetPackageDest("SC","BasketRisk.Docs.REST")` gives the SC database, so plans 07-03 to 07-05 need no package mapping for `BasketRisk.Docs`: `DOCSDATABASE` is `""` in the setup class of 07-03, `scripts/compile.sh` stays unchanged, and the IPM module of 07-05 uses the SC branch (no `FileCopy` of `src/BasketRisk/Docs/`). Only the existing `BasketRiskFront` mapping is used, by the front class.
- **Server URL case.** The component builds the spec `servers[0].url` from the request URL, not from `%request.Application`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Server URL took the lower-cased application path (assumption A7 partly wrong)**
- **Found during:** Task 2, G3/G4 spec check
- **Issue:** `%request.Application` is lower-cased by the web server (`/api/sc/basketrisk/v1` for a request to `/api/SC/basketrisk/v1/docs`), so a spec built from it would name a path whose case differs from the URL in the browser.
- **Fix:** the component takes the first `$length(%request.Application)` characters of `%request.URL`, which keep the case the client used. The application path matches case-insensitively, so all spellings reach the same application.
- **Files modified:** `src/BasketRisk/Docs/REST.cls`
- **Verification:** three spellings (`/api/SC/basketrisk/v1`, `/api/sc/basketrisk/v1`, `/API/SC/BasketRisk/V1`) each gave a `servers[0].url` equal to the request's spelling.
- **Committed in:** `5287a67` (inside the box)

**2. [Rule 1 - Bug] Asset directory lost its trailing slash**
- **Found during:** Task 2, asset serving
- **Issue:** `NormalizeFilename` strips the trailing slash of a directory path, so `AssetDirectory()_name` pointed at the wrong file.
- **Fix:** the asset directory is built with `NormalizeDirectory`.
- **Files modified:** `src/BasketRisk/Docs/REST.cls`
- **Verification:** served bundle and stylesheet sha256 equal the vendored values.
- **Committed in:** `5287a67` (inside the box)

### Research assumption that turned out wrong (no code deviation)

**A2 of 07-RESEARCH.md** (the superclass must be readable before login) was wrong on this build: the Basic challenge is built from the front class alone, because `%CSP.REST.Login` never calls `OnPreDispatch` and the route methods are generated into the front class. The effect is positive: the docs package needs no mapping to IRISLOCALDATA (D-16 not applied) and the plan's fallback (front class keeps `Extends %CSP.REST`) is not needed. A4 (bytes kept with `NoCharSetConvert=1`) and A8 (hook, `ParseUrlMap` and file reads work for the read-only demo roles) held.

---

**Total deviations:** 2 auto-fixed (2 Rule 1 bugs), both found and fixed inside the box.
**Impact on plan:** no scope change; both fixes were needed for a correct spec URL and byte-exact assets.

## Issues Encountered

- `check_lots.sh` first reported `CHECK-LOTS-PRECONDITION` because the dev replay was not at state A; the plan's fallback (one `check_humidity.sh --wait 900` run, then `check_lots.sh` again) cleared it.
- The author's browser could not reach the dev instance through Windows `localhost` (no WSL docker port was reachable, 52773 included), so the browser check used the WSL address `http://172.30.186.28:52774`. The dev containers had been stopped and were restarted with the plan's compose command. The page, Try it out and the Request URL all used that same host.
- `GET /baskets/PART002/packable` returned 404 `notFound` "basket has no bill of materials": PART002 is a component, the answer is correct.

## Open Points

- **A10 (Content-Security-Policy) is NOT confirmed.** The DevTools badge showed 3 errors and 11 messages, but the Console content was not reported, so it is unknown whether any of them is a CSP violation. Nothing was changed; the header stays as built. The Console of the docs page must be read in the browser check of plan 07-06 (and the header dropped and recorded only if it breaks the UI).
- Assumption A6 (no second password dialog) held in the author's browser; the check was done through the WSL address, not `localhost`.

## Known Stubs

None.

## Threat Flags

None. The new surface (docs routes under the Lot API application, vendored assets, spec endpoint, GET-only Try it out) is the one in the plan's threat model (T-07-03 to T-07-10), with the mitigations built and checked in G2 to G4.

## User Setup Required

None - no external service configuration required. For later browser checks on this machine, use the WSL address of the container (`http://172.30.186.28:52774` for the dev instance) when Windows `localhost` cannot reach a WSL docker port.

## Next Phase Readiness

- Plan 07-03 may start: GO-NOGO is recorded. It records `D13-GREEN 07-03` with a date on or before 2026-12-11 ET, otherwise the phase goes to the removal choice of 07-06 Task 2. DOCS-STORAGE is SC, so `DOCSDATABASE` is `""` and `compile.sh` needs no change.
- What the setup of 07-03 must reproduce, because it was done by hand on the dev instance: `Security.Applications` `DispatchClass` set to `BasketRiskFront.Lots` for `/api/SC/basketrisk/v1`; the front class loaded from `/tmp/basketrisk-front/` (the `BasketRiskFront` mapping already existed); `swagger-ui-bundle.js` and `swagger-ui.css` copied to `<data directory>basketrisk-docs/swagger-ui/` and `docs/openapi.json` to `<data directory>basketrisk-docs/lot-api/openapi.json`, then `chmod -R a+rX` as root. The author's instance still has the Phase 6 `BasketRisk.API.Lots` dispatch class and none of the Phase 7 classes.
- The removal procedure and the `CODE-COMMITS 07-02` line are in 07-NOTES.md; later plans add their own `CODE-COMMITS` lines.
- BON-01 stays unchecked in REQUIREMENTS.md: the requirement is delivered when the phase ends and the claim is decided in plan 07-06.

## Self-Check: PASSED

- Files found: `src/BasketRisk/Docs/REST.cls`, `src/BasketRisk/Docs/Builder.cls`, `src/BasketRiskFront/Lots.cls`, `src/BasketRisk/API/Lots.cls`, `src/BasketRisk/Setup/WebApp.cls`, `src/BasketRisk/Test/LotApiTest.cls`, `07-NOTES.md`.
- Commits found as ancestors of HEAD: `e0a8450`, `5287a67`, `3f13243`, `b30c01c`, `ddba103`, `5b3cea4`, `39b5a49`.

---
*Phase: 07-community-idea-dpi-i-767-api-docs*
*Completed: 2026-12-10*
