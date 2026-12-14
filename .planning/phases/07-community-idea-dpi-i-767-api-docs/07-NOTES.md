# Phase 7 notes

## Legitimacy (07-01)

LEGITIMACY: approved 2026-12-09

The author's answer at the blocking checkpoint (Part A, package), verbatim: "approved" (typed "aproved" on 2026-12-09)
after checking the npm page of swagger-ui-dist: version 5.36.0 published 17 days ago, repository
github.com/swagger-api/swagger-ui, licence Apache-2.0, about 20.57 M weekly downloads, 1 dependency.

Tarball: `https://registry.npmjs.org/swagger-ui-dist/-/swagger-ui-dist-5.36.0.tgz`

- Integrity (sha512, recomputed from the downloaded file, equals the 07-RESEARCH.md value):
  `sha512-Lt6/Kb0gXmLdiabLhvso4VdJP9V7qJWB0zh0gzeXUV3+CMOTzMmvpJRSXN7EAjfwixwmoi9ezDbLHiexC7lA9A==`
- sha256 of the five vendored files (the first four equal the 07-RESEARCH.md values):
  - `b164c5a22535e40dae08c00271674a67e437ec195098c55fcedf8ffac7ac3c88` swagger-ui-bundle.js
  - `7eb9f5a125e4bc9b3f0b71869b66d1a3d7c501f972f53d44ef91c2ae6c5bda5e` swagger-ui.css
  - `cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30` LICENSE
  - `0d20d1adef18aee3f40dd258172155521ce702ac445cb5f7b7d60ed32dad2fb2` NOTICE
  - `37eb6e7e59aed57b2c1acf076574b818ea07b74265717e0bd67b59e0baf9abbb` swagger-ui-bundle.js.LICENSE.txt
- No package manager was used; the dependency `@scarf/scarf` (install analytics) never ran.

## Idea (07-01)

The author had the idea page checked in a browser on 2026-12-09 21:36 (Brasília time), without login. Title:
"Automatically Expose Interactive API Documentation". Categories: Initial Developer Experience, InterSystems
Products. Created 2025-07-01, author Ashok Kumar Thangavel, 6 votes.

IDEA-TEXT: confirmed summary: the idea asks that creating a %CSP.REST-based dispatch class automatically enables a documentation endpoint (such as /docs or /apidocs) serving an interactive OpenAPI (Swagger) UI generated from the class's OpenAPI-compliant definitions, with no extra configuration (analogy given on the page: the JWT option adding /login and /logout). The page text was a summary rather than a literal copy.
IDEA-STATUS: Community Opportunity 2026-12-09

The author's answer at the checkpoint (Part B), verbatim: "idea confirmed, status Community Opportunity", and
"bonus ok" (the author confirms the status qualifies for the contest bonus).

Notes for later plans:

- The status date: the admin reply that changed the status to Community Opportunity is dated 2025-08-20; the page shows
  no last-updated field. 2026-12-09 is the day the author checked it.
- The page mentions no contest and no bonus. The qualification for the bonus is the author's own confirmation.
- Scope nuance: for legacy REST (%CSP.REST) the idea also wants the schema generated from the routes and method
  signatures and kept in sync as the class changes. It does not ask for a particular OpenAPI version, a `/openapi`
  endpoint, or an authentication requirement.

## Spike (07-02)

All times are Brasília time (UTC-3). Every command of the spike targets the disposable dev instance
`basket-risk-dev-sco-1` (port 52774); the author's instance was not touched.

Preparation before the box: dev instance started with `docker compose up -d --wait`, the Phase 6 tree compiled there
(0 errors), the `BasketRiskFront` mapping to IRISLOCALDATA already present, the five signed before-answers saved.

SPIKE-START: 2026-12-09 21:56

G1: pass 1 minutes
G2: pass 3 minutes
DOCS-STORAGE: SC
D01-MECHANISM: hook

Evidence (dev instance, port 52774, base `/api/SC/basketrisk/v1`):

- G1: front class `BasketRiskFront.Lots Extends BasketRisk.Docs.REST` with a UrlMap of just the two Lot routes. Signed
  `GET docs` answered `HTTP/1.1 200 OK`, `Content-Type: text/html; charset=utf-8`, with `X-CONTENT-TYPE-OPTIONS: nosniff`,
  `CACHE-CONTROL: no-store` and the `CONTENT-SECURITY-POLICY` header, from the inherited `OnPreDispatch`. `GET docs/`
  answered `200 text/html; charset=utf-8`. The five saved Lot requests: the three fixed answers (`lots/next` with no
  item 400, `lots/next?item=BASKETRISK-NO-SUCH-ITEM` 404, `baskets/PROD999/packable` 404) are byte-equal before and
  after (`cmp` on status line and body); `lots/next?item=PART002` and `baskets/PROD002/packable` answer 200 with the
  same top-level keys. The hook works first time: plan B (`Extend="true"`) was not needed.
- G2: anonymous `GET docs`, `GET lots/next` and `GET docs/swagger-ui-bundle.js` answered `HTTP/1.1 401 Unauthorized`
  with `WWW-AUTHENTICATE: Basic`. Repeated on cold processes: the dev IRIS container was restarted (process age 11 s
  at the check) and the anonymous requests were the first requests after the start: `docs`, `lots/next` and
  `docs/openapi.json` all 401 with the Basic challenge, so the result does not depend on a routine already loaded by
  an earlier signed request. `%SYS.Namespace.GetPackageDest("SC","BasketRisk.Docs.REST")` gives
  `^/durable/iris/mgr/sc/data/` (the SC database): the docs package needed no mapping, D-16 was not applied. The front
  class is stored in `^/durable/iris/mgr/irislocaldata/` through the existing `BasketRiskFront` mapping.
- A2 of 07-RESEARCH.md (superclass must be readable before login) was wrong on this build: the challenge is built
  from the front class alone, because `%CSP.REST.Login` never calls `OnPreDispatch` and the route methods are
  generated into the front class.

G3: pass 3 minutes
G4: pass 1 minutes
APPLICATION-PATH: /api/SC/basketrisk/v1

- G3 (automated part; the browser part is the author's at the checkpoint): served `swagger-ui-bundle.js` sha256
  `b164c5a22535e40dae08c00271674a67e437ec195098c55fcedf8ffac7ac3c88` and `swagger-ui.css` sha256
  `7eb9f5a125e4bc9b3f0b71869b66d1a3d7c501f972f53d44ef91c2ae6c5bda5e`, both equal to `web/swagger-ui/SHA256SUMS`
  (so `NoCharSetConvert=1` inside the hook keeps the bytes, A4). Page and `init.js` hold 0 absolute URLs (`grep -c
  'https\?://'`). `init.js` sets `supportedSubmitMethods: ["get"]` and `validatorUrl: null`. The spec gate printed
  `SPEC-OK`: OpenAPI 3.0.3, exactly `/lots/next` and `/baskets/{id}/packable`, each only `get`, query parameter `item`,
  `servers[0].url` `/api/SC/basketrisk/v1`. Unknown names (`docs/nope`, `docs/Init.js`, `docs/swagger-ui-bundle.js.map`,
  `docs/openapi.json/x`, a `..` path) answer 404 with an empty body; `POST docs` answers 404.
- G4: temporary account `docsprobe` created with `BasketRisk.Setup.DemoUser.Ensure` (roles SC_SC_API_RO and
  SC_SC_KPI_Select, random password in a scratchpad file, never printed). Signed with it the page, the spec, the
  bundle, the stylesheet and `init.js` answered 200 (spec 12221 bytes, bundle 1806268 bytes, same sha256), and
  `lots/next` and `baskets/PROD002/packable` answered 200. The account was deleted afterwards
  (`Security.Users.Exists` prints 0).
- A7 was partly wrong, and the code takes it into account: `%request.Application` is lower-cased by the web server
  (`/api/sc/basketrisk/v1` for a request to `/api/SC/basketrisk/v1/docs`). The component therefore takes the
  first `$length(%request.Application)` characters of `%request.URL`, which keep the case the client used.
  Checked with three spellings: `/api/SC/basketrisk/v1`, `/api/sc/basketrisk/v1` and `/API/SC/BasketRisk/V1` each
  give a `servers[0].url` equal to the spelling of the request. The application path matches case-insensitively.
- A4 (bytes kept) held; A8 held for the demo roles (hook, `ParseUrlMap` and file reads work for the read-only
  account); A10 (CSP) and A6 (no second dialog) are for the author's browser check.
- Two defects found and fixed inside the box: `NormalizeFilename` strips the trailing slash of a directory (the
  asset directory is built with `NormalizeDirectory`), and the server URL case above.

SPIKE-END: 2026-12-09 22:00

Post-box regression on the dev instance (never counted against the box): `bash scripts/run_tests.sh LotApiTest
LotServiceTest` printed `All PASSED` (including `TestUrlMapGetOnly` on `BasketRiskFront.Lots` with the ParseUrlMap
checks, and the `BasketRiskFront.Lots` dispatch class assertion). `scripts/check_lots.sh` first reported
`CHECK-LOTS-PRECONDITION` (replay not at state A); after `scripts/check_humidity.sh --today 2026-12-11 --until
2026-11-26T17:00 --wait 900` printed `CHECK-HUMIDITY-OK transitions=19 issues=3 impact=3`, `check_lots.sh --base
http://localhost:52774/api/SC/basketrisk/v1` printed `CHECK-LOTS-OK cases=13`. The author's instance
`sco-ce-setup-sco-1` was not touched: its signed `GET docs` still answers 404 and `BasketRisk.Docs.REST` does not
exist there.

Browser check of G3 by the author, 2026-12-10 (Task 3 of 07-02), as reported:

- The browser reached the dev instance through the WSL address `http://172.30.186.28:52774`, because Windows
  `localhost` could not reach any WSL docker port (port 52773 included). The dev containers had been stopped and
  were restarted with the compose command of the plan.
- Step 3 of the checklist: Swagger UI showed `GET /lots/next` and `GET /baskets/{id}/packable`. "Try it out" on
  `/lots/next` with `item=PART002` returned 200 with a lot. The screenshots show the Request URL on the same host,
  and no second password dialog was reported (A6 held in this browser).
- `GET /baskets/{id}/packable` with `id=PART002` returned 404 `notFound` "basket has no bill of materials": PART002
  is a component, not a basket, so this is the expected behaviour.
- Step 4: the DevTools Network tab showed only requests to `172.30.186.28:52774`. The DevTools badge showed 3
  errors and 11 messages. The Console content was NOT reported, so the A10 check (no Content-Security-Policy error)
  is NOT confirmed by the author. OPEN: A10 is not confirmed. The Console of the docs page must be read in the
  later browser check (plan 07-06); until then the `Content-Security-Policy` header stays as built and this point
  stays open.

GO-NOGO: go 2026-12-10

The author's answer was `go` (the recommended option, "go (Recomendado)"), given on 2026-12-10. Mechanism as built
(`D01-MECHANISM: hook`): plans 07-03 to 07-06 run as written; no replan is needed.

## Generic probe (07-05)

A throwaway class `DocsProbe.Echo Extends BasketRisk.Docs.REST` (one GET route `/echo/:word`, fixed body, no
`DocsSpecFile`, so no hand-written spec) and its web application `/docsprobe` (password authentication) were created
on the dev instance `basket-risk-dev-sco-1` only, outside `src/`, checked over HTTP with the dev login and then deleted
(application, class, `/tmp/docsprobe/` and the scratchpad copy; cleanup gate printed 2). The docs came from what the IPM
module had just installed on dev (`install_app.sh`, `CHECK-IPM-OK`).

GENERIC-PROBE: pass 2026-12-14
GENERIC-PROBE-CHALLENGE: no

Log (`build/phase7/generic-probe.log`, not committed):

```
PROBE page 200 text/html
PROBE spec SKELETON-OK
PROBE bundle SHA-OK
PROBE anonymous 401 challenge=no
```

Finding for the guide (07-06): the page, the skeleton spec (one GET route, required path parameter `word`, no query
parameter, title and server URL from the class name and application path) and the byte-exact bundle work for any
%CSP.REST class that only changes its Extends line. An anonymous request to a class stored in the SC database gets
401 with no `WWW-Authenticate: Basic` header, so a browser shows no password dialog for it; that needs the class in a
package readable before login (as `BasketRiskFront` is, D-16).

## Commits (D-13, D-18)

PHASE7-BASE: 6c98d6270e0ece04a0aa30528cf417367d4dfa2a

This is the full hash of HEAD before the first Phase 7 code commit (the phase-07 branch tip, equal to the phase-06
tip). No commit scoped `(07-NN)` outside `.planning/` is reachable from it.

Removal list command (copy into later plans; newest first; Phase 6 commits interleaved on the branch carry `(06-NN)`
and are never listed):

```bash
N=.planning/phases/07-community-idea-dpi-i-767-api-docs/07-NOTES.md
B=$(sed -n 's/^PHASE7-BASE: \([0-9a-f]\{40\}\)$/\1/p' "$N")
T='feat|fix|chore|test|docs|refactor|perf|style|build|ci'
git log --format=%H -E --grep="^($T)\(07-0[1-6]\)" "$B"..HEAD -- . ':(exclude).planning'
```

Rules: every Phase 7 code commit carries its `(07-NN)` scope in the subject, and never mixes `.planning/` files with
code. Plans 07-02 to 07-06 add their own `CODE-COMMITS` line.

CODE-COMMITS 07-01: 149ecbc8a9f28594b0605ce243cdbde130453f83
CODE-COMMITS 07-02: e0a8450c1fde60a5b4e06c9c0719ca37fc20256e 5287a67cb89deb16bdb7189f8ffec4c31f63d770 3f132433fcdff4b35ca41adaddcb920b684cc0d5 b30c01cc8459f3f0ae847333ceb7bb5762a8b3c2
CODE-COMMITS 07-03: 3504de4e9a6e36bcd8c80248486398c26f025448 fa837b36fe5f2a319a43546f21d043b9978d413c
CODE-COMMITS 07-04: 0ee66d210b7e2ca1ad7c4eacb608e2458c945cd3 83376abb6923581239fe166459f7a5a1bb494a00 85eb3fc9a819c4181e2ead5defaf7170d036f53d 88bf4782204518d8e44085d1e4a45315b5cfb860 c4de8fbe1627c25ab79f01b3116287f43aa26f37
CODE-COMMITS 07-05: 31ce8284b28cf70b7915eadc58e85354cf9bef23 8e284499702531e39f29e91fa6c1181eea89ed2e 71fc1ca238935e4b36bdab470df695cc36faf074
CODE-COMMITS 07-06: a7c7ab058b0331181f6a6204d427acc9c3cff0fa e70ee51d719f32435239698447b1418aa0ad6706

## Removal (D-13, D-18)

This procedure works from any point of Phase 7 (after any plan), because the list of commits to revert is
computed from PHASE7-BASE and the scope `(07-NN)` of each commit message, not kept by hand. It removes the
interactive documentation and, with it, the Lot API sign-in fix (the front class and the DispatchClass change),
as decided in D-18. Phase 6 commits are never in the list. Written by plan 07-02 on 2026-12-09, before the
author's go/no-go, and valid whatever the spike showed.

(1) Reverts. Read PHASE7-BASE from `## Commits (D-13, D-18)` above, print the removal list with the command
    recorded there (newest first) and run `git revert --no-edit <hash>` for each hash, in that order. Keep git's
    default message: it carries "This reverts commit <hash>." and the gate in step (11) looks for it. Never
    reword or squash. A conflict with a Phase 6 commit interleaved on the branch keeps the Phase 6 change and
    drops the Phase 7 one; write the conflict down under this heading.
(2) Only on an instance that got Phase 7 (the author's instance, after plan 07-03): `bash scripts/compile.sh`
    from the reverted tree, so `BasketRisk.API.Lots` is a dispatch class again.
(3) In `%SYS`, set the `DispatchClass` of `/api/SC/basketrisk/v1` back to `BasketRisk.API.Lots`:
    `bash scripts/iris.sh` with namespace `%SYS`:
    `set a("DispatchClass")="BasketRisk.API.Lots" write ##class(Security.Applications).Modify("/api/SC/basketrisk/v1",.a)`
    (`IRIS_NS=%SYS bash scripts/iris.sh '<that line>'`).
(4) Delete `BasketRiskFront.Lots` and the `BasketRisk.Docs` classes:
    `bash scripts/iris.sh 'do $system.OBJ.Delete("BasketRiskFront.Lots")' 'do $system.OBJ.DeletePackage("BasketRisk.Docs")'`.
    Never delete `BasketRiskFront.Briefing`.
(5) Delete the `BasketRisk.Docs` package mapping if one was created (`Config.MapPackages.Delete("SC","BasketRisk.Docs")`
    in `%SYS`; the spike on 2026-12-09 needed none, DOCS-STORAGE is SC). Never delete the `BasketRiskFront`
    mapping: the Monday briefing needs it.
(6) Remove `<data directory>basketrisk-docs/` (`$system.Util.DataDirectory()`; in the container
    `docker exec -u root <container> rm -rf /durable/iris/basketrisk-docs`).
(7) `bash scripts/iris.sh 'do ##class(BasketRisk.Setup.WebApp).Install()'` prints `@@WEBAPP-OK`, and
    `bash scripts/check_lots.sh` prints `CHECK-LOTS-OK cases=13`.
(8) The local demo (`basket-risk-demo`): steps (2) to (7) with `SCO_CONTAINER` set to its container, or
    `docker compose -p basket-risk-demo down -v` and a new bootstrap from the reverted tree.
(9) The dev instance (`basket-risk-dev`, disposable): steps (3) to (6) with `SCO_CONTAINER=basket-risk-dev-sco-1`, or
    `docker compose -p basket-risk-dev down -v`.
(10) The public demo: when a deploy recorded in `06-NOTES.md` used a ref at or after PHASE7-GREEN, the server holds
    `DispatchClass` `BasketRiskFront.Lots` and the bootstrap of a reverted tree stops on it. Record
    `REMOVAL-SERVER: needed <ref>` and hand it to the author before 06-15: steps (3) to (6) on the server need a
    connection the author approves (Phase 6 allows no unapproved connection). Otherwise record
    `REMOVAL-SERVER: not needed <reason>`.
(11) Proof. The REMOVAL-COMPLETE gate (copied verbatim from the verify block of plan 07-06 Task 3) must print 1
    after the reverts, once `GO-NOGO: drop` (or `APPLIED: remove`) is in this file and once the next command has
    appended `PHASE7-REMOVED: <git rev-parse HEAD>` to `## Phase 7 interleave: deploy ref rule (07-01)` of
    `.planning/phases/06-packaging-and-demo/06-NOTES.md`:

```bash
N=.planning/phases/07-community-idea-dpi-i-767-api-docs/07-NOTES.md; T='feat|fix|chore|test|docs|refactor|perf|style|build|ci'; if grep -qE '^(APPLIED: remove|GO-NOGO: drop) ' "$N" 2>/dev/null; then B=$(sed -n 's/^PHASE7-BASE: \([0-9a-f]\{40\}\)$/\1/p' "$N"); C=$(git log --format=%H -E --grep="^($T)\(07-0[1-6]\)" "$B"..HEAD -- . ':(exclude).planning' 2>/dev/null) || C=; m=0; for c in $C; do r=$(git log --format=%H -F --grep="This reverts commit $c." "$B"..HEAD) || r=; test -n "$r" || m=$((m+1)); done; F=$(for c in $C; do git show --format= --name-only --diff-filter=A "$c" || exit 1; done) || m=$((m+1)); a=$(for f in $F; do git ls-files --error-unmatch -- "$f" >/dev/null 2>&1 && echo "$f"; done); test -n "$B" && test -n "$C" && test "$m" -eq 0 && test -z "$a" && grep -qE '^PHASE7-REMOVED: [0-9a-f]{40}$' .planning/phases/06-packaging-and-demo/06-NOTES.md && echo "REMOVAL-COMPLETE commits=$(printf '%s\n' $C | grep -c .)" | grep -c '^REMOVAL-COMPLETE commits=[1-9]'; else echo SKIP-NOT-REMOVE; fi
```

## D-13 date trail

D13-GREEN 07-03: 2026-12-10T06:20:13-03:00 et=2026-12-10
D13-GREEN 07-04: 2026-12-14T06:07:23-03:00 et=2026-12-14
D13-GREEN 07-05: 2026-12-14T06:26:09-03:00 et=2026-12-14

## D-13 deadline extension (author decision, 2026-12-14)

The author approved moving the D-13 deadline from the end of 2026-12-11 to the end of 2026-12-14 (feature freeze).
Plans 07-04 and 07-05 gates (`D13-GREEN ... et=2026-12-(0[1-9]|1[0-4])`) and the 07-06 date reading follow it.
07-04 was first dispatched on 2026-12-14 and stopped at the original guard; it is re-dispatched after this change.

## README gate (07-06)

IDEA-STATUS-RECHECK: not reported. The author chose `claim` without giving the portal status today; the status recorded at 07-01 is `IDEA-STATUS: Community Opportunity 2026-12-09`. The orchestrator had no network to re-read it.
BROWSER-CHECK: not reported. The author chose `claim` without describing the browser result. A10 (Console read for Content-Security-Policy errors) stays NOT confirmed by a Console read; the headless render check (DOCS-RENDER-OK operations=2, CSP forwarded) is the only evidence.
D13-DATE-CHECK: D13-GREEN 07-03 (et=2026-12-10), 07-04 and 07-05 (et=2026-12-14) shown in the question; no D13-LATE line; the author chose `claim` under the extended deadline of 2026-12-14.
README-DECISION: claim 2026-12-14 (the author's answer to the dialog was the option "claim (Recomendado)", wording unchanged)
APPLIED: claim 2026-12-14

## Author checks after verification (2026-12-14)

IDEA-STATUS-RECHECK: the author reports the portal still shows "community" (`continua como community`), read as Community Opportunity, the status recorded at 07-01.
BROWSER-CHECK: pass. Private window, screenshots in the session: GET /lots/next?item=PART002 answered 200; GET /baskets/PROD002/packable answered 200 (a first try with id=PART002 answered the expected 404 "basket has no bill of materials").
A10: the author reports no error (`nao deu erro`); the Console screenshot shows only that expected 404 and no Content-Security-Policy message. The Issues panel (11 issues) content was not reported.
