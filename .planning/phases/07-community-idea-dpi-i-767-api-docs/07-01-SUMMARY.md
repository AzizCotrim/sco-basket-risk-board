---
phase: 07-community-idea-dpi-i-767-api-docs
plan: 01
subsystem: api-docs
tags: [swagger-ui, swagger-ui-dist, apache-2.0, vendoring, supply-chain, gitattributes]

requires:
  - phase: 06-packaging-and-demo
    provides: the phase-06 branch tip (PHASE7-BASE) and 06-NOTES.md, which plan 06-12 reads
provides:
  - web/swagger-ui/ with the five unmodified Swagger UI 5.36.0 files, SHA256SUMS and a provenance README
  - .gitattributes rule that stops line-ending conversion of the vendored bytes
  - 07-NOTES.md with the legitimacy answer, the idea text and status, PHASE7-BASE, the removal list command
  - the deploy ref rule for plan 06-12 in 06-NOTES.md
affects: [07-02, 07-03, 07-04, 07-05, 07-06, 06-12]

plan_head_before: 6c98d6270e0ece04a0aa30528cf417367d4dfa2a
plan_head_after: bd3c63bb7e318e081b0229326b749b04d81cc601

actuals:
  # chars/4 over the files authored here (README, .gitattributes, 07-NOTES.md, 06-NOTES.md section). The five
  # vendored third-party files (about 2.03 MB) are copied bytes, not authored work, and are left out of this count.
  tokens: 1700
  tasks: 2
  commits: 2

tech-stack:
  added: [swagger-ui-dist 5.36.0 (vendored files only, no package manager)]
  patterns: [vendored third-party bytes pinned by SHA256SUMS, -text in .gitattributes, commit scope (07-NN) for the removal list]

key-files:
  created:
    - web/swagger-ui/swagger-ui-bundle.js
    - web/swagger-ui/swagger-ui.css
    - web/swagger-ui/LICENSE
    - web/swagger-ui/NOTICE
    - web/swagger-ui/swagger-ui-bundle.js.LICENSE.txt
    - web/swagger-ui/SHA256SUMS
    - web/swagger-ui/README.md
    - .gitattributes
    - .planning/phases/07-community-idea-dpi-i-767-api-docs/07-NOTES.md
  modified:
    - .planning/phases/06-packaging-and-demo/06-NOTES.md

key-decisions:
  - "Swagger UI 5.36.0 is vendored from the sha512-checked tarball, never installed with a package manager (D-06)"
  - "PHASE7-BASE is 6c98d6270e0ece04a0aa30528cf417367d4dfa2a; every Phase 7 code commit carries (07-NN) and never mixes .planning/ files (D-13, D-18)"
  - "A deploy or install ref is at or before PHASE7-BASE, or at or after PHASE7-GREEN or PHASE7-REMOVED; 06-12 never waits for Phase 7 (D-12)"

requirements-completed: [BON-01]

coverage:
  - id: D1
    description: "Five unmodified Swagger UI 5.36.0 files vendored under web/swagger-ui/ and pinned by SHA256SUMS"
    requirement: BON-01
    verification:
      - kind: other
        ref: "(cd web/swagger-ui && sha256sum --strict --quiet -c SHA256SUMS)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Provenance README, licence texts and .gitattributes rule satisfy the vendoring and Apache 2.0 handling the plan describes"
    requirement: BON-01
    verification: []
    human_judgment: true
    rationale: "Whether the layout satisfies Apache 2.0 section 4 is a reading of the licence (assumption A13), not legal advice; the author owns that call"
  - id: D3
    description: "Removal trail and deploy ref rule recorded: PHASE7-BASE, CODE-COMMITS 07-01, removal list command, 06-NOTES.md section"
    requirement: BON-01
    verification:
      - kind: other
        ref: "plan 07-01 verify commands 4, 5 and 6 (BASE-OK, COMMITS-MATCH, REF-RULE-OK)"
        status: pass
    human_judgment: false

duration: 5min
completed: 2026-12-09
status: complete
---

# Phase 7 Plan 01: Vendor Swagger UI and open the Phase 7 trail Summary

**Swagger UI 5.36.0 (five unmodified files from the sha512-checked swagger-ui-dist tarball, no package manager) vendored under web/swagger-ui/ with licence texts, SHA256SUMS and a provenance README, plus the PHASE7-BASE removal trail and the deploy ref rule for plan 06-12.**

## Performance

- **Duration:** 5 min (Task 2; Task 1 was answered by the author before this run)
- **Started:** 2026-12-10T00:47:00Z (2026-12-09 21:47 Brasília time, approximate)
- **Completed:** 2026-12-10T00:52:00Z
- **Tasks:** 2 (Task 1 checkpoint answered by the author, Task 2 executed)
- **Files modified:** 10 (9 created, 1 appended)

## Accomplishments

- Tarball `swagger-ui-dist-5.36.0.tgz` downloaded into a new empty scratch directory and checked: computed sha512 equals the research value exactly. The four research-pinned sha256 values matched before anything entered the repository.
- Exactly five files copied with `cp` from `package/`: `swagger-ui-bundle.js`, `swagger-ui.css`, `LICENSE`, `NOTICE`, `swagger-ui-bundle.js.LICENSE.txt`. The `.LICENSE.txt` file was present. Nothing was run from the extracted archive, the bundle was never printed.
- `SHA256SUMS` (five lines, sorted by name), `web/swagger-ui/README.md` (origin, version, tarball URL, integrity, date, licence, unmodified) and `.gitattributes` (`web/swagger-ui/** -text`) committed with the files.
- `07-NOTES.md` opened with the legitimacy answer, idea text and status, PHASE7-BASE, the removal list command and the CODE-COMMITS line; `06-NOTES.md` carries the deploy ref rule section with the same PHASE7-BASE.

## Checkpoint Answers (Task 1, recorded verbatim)

**Part A, package (legitimacy gate):** the author's answer was "approved" (typed "aproved" on 2026-12-09), after checking the npm page of swagger-ui-dist: version 5.36.0 published 17 days ago, repository github.com/swagger-api/swagger-ui, licence Apache-2.0, about 20.57 M weekly downloads, 1 dependency.

**Part B, idea DPI-I-767:** the author had the idea page checked in a browser on 2026-12-09 21:36 (Brasília time), without login. Title "Automatically Expose Interactive API Documentation". It asks that creating a %CSP.REST-based dispatch class automatically enables a documentation endpoint (such as /docs or /apidocs) serving an interactive OpenAPI (Swagger) UI generated from the class's OpenAPI-compliant definitions, no extra configuration (analogy: the JWT option adding /login and /logout). Categories: Initial Developer Experience, InterSystems Products. Created 2025-07-01, author Ashok Kumar Thangavel, 6 votes. The page text was a summary rather than a literal copy ("confirmed summary:" form for IDEA-TEXT). Status shown: Community Opportunity (the admin reply changing it is dated 2025-08-20; the page shows no last-updated field). The author's answer: "idea confirmed, status Community Opportunity", and "bonus ok" (the author confirms the status qualifies for the contest bonus).

Notes: the page mentions no contest or bonus; the qualification is the author's own confirmation. Scope nuance: for legacy REST the idea also wants the schema generated from routes and method signatures, kept in sync as the class changes; no OpenAPI version, `/openapi` endpoint or authentication requirement is asked.

## Task Commits

1. **Task 1: package legitimacy and idea confirmation (checkpoint:human-verify, blocking-human)** - answered by the author before this run, no commit.
2. **Task 2: vendor the five files with checksums and provenance** - `149ecbc8a9f28594b0605ce243cdbde130453f83` (chore, code only, no `.planning/` file) and `bd3c63bb7e318e081b0229326b749b04d81cc601` (docs, 07-NOTES.md and 06-NOTES.md only).

**Plan base (PHASE7-BASE):** `6c98d6270e0ece04a0aa30528cf417367d4dfa2a`
**Plan metadata:** the commit that adds this SUMMARY and the tracking files (docs: complete plan).

## Evidence

- Tarball sha512 (base64, computed): `Lt6/Kb0gXmLdiabLhvso4VdJP9V7qJWB0zh0gzeXUV3+CMOTzMmvpJRSXN7EAjfwixwmoi9ezDbLHiexC7lA9A==` (equals the research value).
- sha256 of `swagger-ui-bundle.js.LICENSE.txt`: `37eb6e7e59aed57b2c1acf076574b818ea07b74265717e0bd67b59e0baf9abbb` (the plan pins no value for this file; it is now pinned in SHA256SUMS).
- Plan verify commands: SUMS-OK count 1; four pinned lines count 4; no extra tracked file under web/swagger-ui/ 1; BASE-OK 1; COMMITS-MATCH 1; REF-RULE-OK 1.
- Acceptance criteria: `.gitattributes` rule count 1; README `5.36.0` count 2 and `Apache` count 2; all five files tracked (exit 0); NO-NPM 1; `LEGITIMACY: approved` count 1; IDEA-TEXT and IDEA-STATUS count 2; code commit `149ecbc` shows `NO-PLANNING`.

## Files Created/Modified

- `web/swagger-ui/swagger-ui-bundle.js`, `swagger-ui.css` - Swagger UI 5.36.0, unmodified
- `web/swagger-ui/LICENSE`, `NOTICE`, `swagger-ui-bundle.js.LICENSE.txt` - licence and attribution texts, unmodified
- `web/swagger-ui/SHA256SUMS` - sha256 of the five files, sha256sum format
- `web/swagger-ui/README.md` - provenance note
- `.gitattributes` - `web/swagger-ui/** -text`
- `.planning/phases/07-community-idea-dpi-i-767-api-docs/07-NOTES.md` - legitimacy, idea, commits, removal sections
- `.planning/phases/06-packaging-and-demo/06-NOTES.md` - deploy ref rule section (appended)

## Decisions Made

- Followed the plan as specified. The README names `BasketRisk.Docs.REST` and `docs/guide.md` as the place the component is described; the guide section itself comes in plan 07-06.

## Deviations from Plan

None - plan executed exactly as written.

Note on execution: Task 1 was presented to and answered by the author before this run, so this run started at Task 2 with that answer recorded above. The orchestrator gave one extra instruction beyond the plan: use two new empty scratch directories and never run anything from the extracted archive; this was followed.

## Issues Encountered

None.

## Known Stubs

None.

## Threat Flags

None. The only new trust boundary (npm registry to repository) is the one in the plan's threat model (T-07-SC), mitigated as planned.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 07-02 can serve the vendored bytes; it writes the removal procedure into 07-NOTES.md and adds its own `CODE-COMMITS 07-02` line.
- Plan 07-05 appends `PHASE7-GREEN:` to 06-NOTES.md; until then, plan 06-12 must deploy a ref at or before PHASE7-BASE.
- Open assumption A13 (Apache 2.0 section 4 satisfied by the kept LICENSE, NOTICE, .LICENSE.txt and README) is a reading of the licence, not legal advice.

## Self-Check: PASSED

- Files found: all five vendored files, `SHA256SUMS`, `README.md`, `.gitattributes`, `07-NOTES.md`, `06-NOTES.md` section.
- Commits found as ancestors of HEAD: `149ecbc8a9f28594b0605ce243cdbde130453f83`, `bd3c63bb7e318e081b0229326b749b04d81cc601`.

---
*Phase: 07-community-idea-dpi-i-767-api-docs*
*Completed: 2026-12-09*
