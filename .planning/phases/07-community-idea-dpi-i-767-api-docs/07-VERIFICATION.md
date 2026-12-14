---
phase: 07-community-idea-dpi-i-767-api-docs
verified: 2026-12-14T12:00:00Z
status: passed
score: 6/6 must-haves verified
covered_files:
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-01-PLAN.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-01-SUMMARY.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-02-PLAN.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-02-SUMMARY.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-03-PLAN.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-03-SUMMARY.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-04-PLAN.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-04-SUMMARY.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-05-PLAN.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-05-SUMMARY.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-06-PLAN.md"
  - ".planning/phases/07-community-idea-dpi-i-767-api-docs/07-06-SUMMARY.md"
  - "README.md"
  - "docs/guide.md"
  - "module.xml"
  - "scripts/check_docs.sh"
  - "scripts/docs_render_check.py"
  - "scripts/setup_lots.sh"
  - "src/BasketRisk/Docs/Builder.cls"
  - "src/BasketRisk/Docs/REST.cls"
  - "src/BasketRisk/Setup/WebApp.cls"
  - "src/BasketRisk/Test/DocsTest.cls"
  - "src/BasketRiskFront/Lots.cls"
  - "web/swagger-ui/SHA256SUMS"
covered_digest: "v4:sha256:818c40777294bb86feee3a0ab4a9d162f95afbf0d0666373ace6aace63d14942"
behavior_unverified: 0
overrides_applied: 0
human_verification:
  - test: "Open http://localhost:52773/api/SC/basketrisk/v1/docs in a real browser, sign in, run Try it out on /lots/next?item=PART002, and read the DevTools Console"
    expected: "Password dialog appears, Swagger UI lists the two GET operations, Try it out returns 200 without a second dialog, and the Console shows no Content-Security-Policy error"
    why_human: "A10 (no CSP error in a real Console) was never read by the author; the only evidence is the headless render check (DOCS-RENDER-OK operations=2, CSP header forwarded). A native password dialog cannot be asserted by a script."
  - test: "Re-read https://ideas.intersystems.com/ideas/DPI-I-767 and confirm the status is still Community Opportunity"
    expected: "Status Community Opportunity (last recorded 2026-12-09; the admin reply dates from 2025-08-20)"
    why_human: "The README claims the 4-point Community Idea bonus. The status re-check on 2026-12-14 was not reported by the author, and the verifier has no network access to the portal. Whether the idea qualifies for the contest bonus rests on the author's own confirmation ('bonus ok', 2026-12-09)."
---

# Phase 7: Community Idea DPI-I-767 API docs Verification Report

**Phase Goal:** Implement Ideas Portal idea DPI-I-767: a `%CSP.REST` dispatch class gets interactive API documentation (`/docs`) automatically, applied to the Lot API (bonus Community Idea, BON-01).
**Verified:** 2026-12-14
**Status:** human_needed
**Re-verification:** No, initial verification

ROADMAP Phase 7 lists no Success Criteria, so the truths below are derived from the phase goal and CONTEXT.md decisions (Option C).

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | A `%CSP.REST` class gets `/docs` by changing only its `Extends` line (D-01) | VERIFIED | `BasketRisk.Docs.REST` overrides `OnPreDispatch` and answers `DOCSPATH` from a fixed name table. `BasketRiskFront.Lots` only extends it and its UrlMap has just the two Lot routes. 07-05 generic probe (`DocsProbe.Echo`, throwaway, dev instance only) got page 200, skeleton spec and byte-exact bundle. |
| 2 | The Lot API serves the page and spec with the same login as the API, no anonymous access (D-08, D-09) | VERIFIED | Re-run `scripts/check_docs.sh` against the running SCO: `CHECK-DOCS-OK checks=17`. It includes anonymous-docs, anonymous-spec, anonymous-bundle, anonymous-lots and anonymous-packable all 401, and `unknown-user` 401. The 401 carries the Basic challenge (07-02 G2, 07-03). |
| 3 | The spec merges the hand-written Lot details; Swagger UI renders two GET operations, Try it out GET-only (D-02, D-07) | VERIFIED | `check_docs.sh --render` printed `DOCS-RENDER-OK operations=2` (18 checks). `init.js` sets `supportedSubmitMethods: ["get"]` and `validatorUrl: null`. `scripts/check_openapi.py` printed `OPENAPI-KEYS-OK cases=13`. |
| 4 | Swagger UI is vendored offline, byte-exact, with its Apache-2.0 licence (D-06) | VERIFIED | `sha256sum --strict -c web/swagger-ui/SHA256SUMS`: LICENSE, NOTICE, bundle.js, bundle LICENSE.txt and css all OK. `check_docs.sh` serves the same sha256 for bundle and css. The page and `init.js` hold no absolute URLs (`no-external ok`). |
| 5 | Lot API answers unchanged and GET-only (D-05); the briefing is untouched (D-04) | VERIFIED | `scripts/run_tests.sh DocsTest LotApiTest` printed `All PASSED` (includes `TestUrlMapGetOnly` on `BasketRiskFront.Lots`). `check_docs.sh`: `method-post-docs ok 404`. The Python suite ran 402 tests, OK. 07-02 recorded byte-equal before/after answers for three fixed Lot cases. |
| 6 | Packaged and covered by the demo checks, with the exact-state setup upgrade (D-03, D-10, D-12, D-15) | VERIFIED (local) | `module.xml` carries the `BasketRisk.Docs.PKG` resource, the openapi `FileCopy` and step `apidocs`. Logs in `build/phase7/`: `CHECK-IPM-OK checks=14`, `p7-bootstrap.log` has `BOOTSTRAP-OK` and `CHECK-DOCS-OK`, `demo-up.log` has `DEMO-UP-OK`, and `CHECK-DEMO-OK checks=52` includes docs, docs-spec, docs-bundle, docs-anonymous and docs-wrong-password. The logs are not committed and were read, not re-run. The public demo is not deployed yet, so D-10 is proven on the local demo behind the same proxy only. |

**Score:** 6/6 truths verified (0 present, behavior-unverified).

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `src/BasketRisk/Docs/REST.cls` | Generic docs component | VERIFIED | 247 lines. No TBD/FIXME/XXX. No project names. Fixed-table routing, no request value reaches a file name. |
| `src/BasketRisk/Docs/Builder.cls` | Spec from UrlMap plus hand-written overlay | VERIFIED | 203 lines, used by `DocsSpecSend`. |
| `src/BasketRiskFront/Lots.cls` | Front dispatch class | VERIFIED | Extends `BasketRisk.Docs.REST`, delegates both routes to `BasketRisk.API.Lots`, `DocsSpecFile` set. |
| `src/BasketRisk/Setup/WebApp.cls`, `scripts/setup_lots.sh` | Exact-state DispatchClass upgrade | VERIFIED | `DocsTest` and `LotApiTest` pass. The running instance answers `/docs` 200. |
| `src/BasketRisk/Test/DocsTest.cls`, `scripts/check_docs.sh`, `scripts/docs_render_check.py` | Tests and checks | VERIFIED | Re-run green (see above). |
| `web/swagger-ui/*` | Vendored files | VERIFIED | Checksums OK. |
| `module.xml`, `docs/guide.md`, `README.md` | Package, guide, claim | VERIFIED | `scripts/test_readme.py` ran 22 tests, OK. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| Web application `/api/SC/basketrisk/v1` | `BasketRiskFront.Lots` | DispatchClass | WIRED | `check_docs.sh` reaches `/docs` and `lots/next` (400 for a missing item, as designed). |
| `BasketRiskFront.Lots` | `BasketRisk.API.Lots` | `Next` and `Packable` | WIRED | `LotApiTest` passes. |
| `/docs` page | spec, bundle, init.js | relative URLs | WIRED | `page ok`, `init ok`, `bundle ok`, `css ok`, `spec ok`; render check finds 2 operations. |
| Demo proxy | `/docs` | existing `/api/SC/basketrisk/v1/*` allow-list | WIRED (local) | `check_demo.sh` check_docs (log). `deploy/Caddyfile` unchanged. |

### Data-Flow Trace (Level 4)

| Artifact | Data | Source | Real data | Status |
|----------|------|--------|-----------|--------|
| `/docs/openapi.json` | paths and schemas | `Builder.Build` over the class UrlMap plus `docs/openapi.json` copied into the data directory | Yes (12 KB spec, 2 operations) | FLOWING |
| Swagger page | spec URL | `data-spec` attribute to the same server | Yes (render check) | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Outside-in docs checks | `bash scripts/check_docs.sh` | `CHECK-DOCS-OK checks=17` | PASS |
| Headless render | `bash scripts/check_docs.sh --render` | `DOCS-RENDER-OK operations=2`, `checks=18` | PASS |
| Unit tests | `bash scripts/run_tests.sh DocsTest LotApiTest` | `All PASSED` | PASS |
| Vendored checksums | `sha256sum --strict -c SHA256SUMS` | 5 OK | PASS |
| README guards | `python3 -I -m unittest discover -s scripts -p test_readme.py` | 22 tests OK | PASS |
| Full Python suite | `python3 -I -m unittest discover -s scripts -p 'test_*.py'` | 402 tests OK | PASS |
| OpenAPI keys | `python3 -I scripts/check_openapi.py` | `OPENAPI-KEYS-OK cases=13` | PASS |

Not re-run: `check_lots.sh` (needs replay state), bootstrap and demo rebuilds (as instructed).

### Probe Execution

No `probe-*.sh` declared by this phase. SKIPPED.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| BON-01 | 07-01 to 07-06 | A fitting Community Opportunity idea is implemented by 2026-12-20 | SATISFIED in code, claim pending author confirmation | Implementation verified above. Eligibility rests on the author's confirmation of the idea status (07-NOTES.md, 2026-12-09), not re-checked on 2026-12-14. REQUIREMENTS.md still shows BON-01 as Pending with "Outside phases". |

### Anti-Patterns Found

None blocking. No TBD, FIXME or XXX in the Phase 7 source files. The removal gate (D-13, D-18) is correctly inactive: no `GO-NOGO: drop` or `APPLIED: remove` line exists, and `APPLIED: claim 2026-12-14` is recorded.

### Known Limits (reported, not hidden)

- **Portal status re-check not reported.** `IDEA-STATUS-RECHECK: not reported`. The last recorded status is Community Opportunity on 2026-12-09. The page itself mentions no contest or bonus; the bonus qualification is the author's own confirmation.
- **Browser result and Console read (A10) not reported.** The Content-Security-Policy header is built and forwarded in the headless render check, but no human has read a Console for CSP errors. On 2026-12-10 the author saw Swagger UI, a working Try it out and no second dialog (07-02 checkpoint), but the DevTools badge showed 3 errors whose content was not reported.
- **D-13 deadline extended by the author** from 2026-12-11 to 2026-12-14 on 2026-12-14 (commit 73df388). `D13-GREEN 07-04` and `07-05` are dated 2026-12-14 ET (07-03 is 2026-12-10). The extension is recorded and the README claim stands under it.
- **README claim applied from the author's dialog answer** `claim (Recomendado)`, wording unchanged, not from a written approval. The text matches D-14: Sam does not open `/docs`, and the guide states prerequisites and the D-19 limits.
- **Public demo not deployed.** D-10 is verified on the local demo only. The server redeploy belongs to Phase 6 (06-12 and 06-15).
- **Evidence logs are local.** `build/phase7/*.log` is not committed. I read them and did not re-run bootstrap or demo.
- `07-VALIDATION.md` is still `status: draft` with an unticked sign-off. It is an administrative leftover and does not affect behavior.

### Human Verification Required

1. **Real-browser check with Console read.** Test: open `http://localhost:52773/api/SC/basketrisk/v1/docs`, sign in, run Try it out on `/lots/next?item=PART002`, then read the DevTools Console. Expected: password dialog, two GET operations, 200 with no second dialog, and no Content-Security-Policy error. Why human: the Console was never read and a native dialog cannot be asserted.
2. **Portal status re-check.** Test: open https://ideas.intersystems.com/ideas/DPI-I-767. Expected: still Community Opportunity. Why human: the claim is in the README Bonus Table; the verifier has no network access to the portal.

### Gaps Summary

No code or wiring gaps. Every must-have is backed by checks re-run against the running SCO instance. The phase is `human_needed` only because two author-side checks were not reported: the real-browser Console read and the portal status re-check. If the Console shows a CSP error, that is a code defect to fix. If the portal no longer shows Community Opportunity, change the README Bonus Table row to Not claimed or remove the feature per D-13.

---

_Verified: 2026-12-14_
_Verifier: Claude (gsd-verifier)_

## Human verification closed (2026-12-14)

The author ran the browser check and re-read the portal status; see "Author checks after verification" in 07-NOTES.md. Status changed from human_needed to passed. The content of the DevTools Issues panel was not reported.
