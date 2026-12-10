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

## Removal (D-13, D-18)

Plan 07-02 writes the procedure. Until then, removal is `git revert --no-edit` of every commit the removal list prints,
newest first.
