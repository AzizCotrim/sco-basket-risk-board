# Phase 7: Community Idea DPI-I-767 API docs - Context

**Gathered:** 2026-12-08
**Status:** Ready for planning

<domain>
## Phase Boundary

A `%CSP.REST` dispatch class gets interactive API documentation (`/docs`) automatically (Ideas Portal
idea DPI-I-767), applied to the Lot API, for the Community Idea bonus (BON-01). No new warehouse rule,
no change to the answers of the Lot API.

</domain>

<decisions>
## Implementation Decisions

### How /docs appears
- **D-01:** Goal: the developer only replaces `Extends %CSP.REST` with the project's class. If the spike shows this cannot work, one line in `UrlMap` is accepted as plan B.
- **D-02:** Hybrid specification: generated from the class's `UrlMap` for any class; when the class provides a hand-written spec (the Lot API does), its details (query parameters, descriptions, response schemas) are used.
- **D-03:** The component is generic (own package, for example `BasketRisk.Docs`, nothing CrunchCo inside) and ships in the same `module.xml`. No separate IPM module.
- **D-04:** Only the Lot API (`/api/SC/basketrisk/v1`) gets `/docs`. The briefing application is not changed.
- **D-05:** Phase 4 "GET only, nothing forwarded" stays. Exception, only if the mechanism needs it: one `Forward` to the documentation class. Every route stays GET and `TestUrlMapGetOnly` keeps proving it.

### The page
- **D-06:** Swagger UI vendored in the repository (no CDN, works offline), with its Apache 2.0 licence file.
- **D-07:** "Try it out" is on. The generic component enables execution for GET only.
- **D-08:** The page and the specification need the same login as the API. No anonymous access (Phase 4 D-21).
- **D-09:** A browser must get a password dialog on a local install. Reuse the approved briefing fix (front class mapped to `IRISLOCALDATA`, see `05-FIX-signin.md`) for the Lot API. Confirmed on 2026-12-08: an anonymous GET of `/api/SC/basketrisk/v1/lots/next` on the author's instance answers 401 with no `WWW-Authenticate` header.

### Public demo
- **D-10:** `/docs` is reachable on the public demo behind the same published login; `scripts/check_demo.sh` covers it.
- **D-11:** Discovery through the README only (demo script and Bonus Table). The briefing page is not changed.
- **D-12:** Plan 06-12 (first deploy) does not wait for Phase 7: it runs as soon as the author has the server ready. The 06-15 redeploy carries `/docs`.

### Cut rule and evidence
- **D-13:** Two-hour spike on 2026-12-09 (it includes D-09). If it fails, drop the idea at once. If `/docs` is not working and tested by the end of 2026-12-11 (extended by the author to 2026-12-14, the feature freeze, on 2026-12-14), remove it from the code and leave the bonus "Not claimed".
- **D-14:** README text is honest: Sam does not open `/docs`; whoever connects a scanner or warehouse system to the Lot API tries the calls there. Claude proposes the English wording and the author approves before it is published.

### Decided at planning, after research (2026-12-08)
- **D-15:** The setup changes the `DispatchClass` of an existing Lot API web application only when the stored value is exactly `BasketRisk.API.Lots` and everything else matches, and it prints a line saying so. Exception to "never rewritten"; no manual step on the server.
- **D-16:** If the spike shows the docs classes must be loadable before login, mapping them to `IRISLOCALDATA` is accepted (same pattern as the briefing fix).
- **D-17:** An anonymous `OPTIONS` on the Lot API may answer 200 after the sign-in fix, as the briefing does.
- **D-18:** If the idea is dropped (D-13), the Lot API sign-in fix is dropped with it.
- **D-19:** Stated limits of the generic component, to be written in the guide: `Forward` entries are not expanded; without a hand-written spec there are no query parameters or response schemas.

### Claude's Discretion
- Route names under the application (`/docs`, spec path), how the vendored assets are served, how the hand-written spec reaches the instance (install and IPM), server URL in the spec (it must work on another port and behind the demo proxy), test design.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

- `.planning/ROADMAP.md` ("Phase 7") — goal, order (before 06-14 and 06-15), freeze 2026-12-14. Idea: https://ideas.intersystems.com/ideas/DPI-I-767 (its text was not read in this discussion; the author states the "Community Opportunity" status was validated).
- `.planning/phases/05-monday-briefing/05-FIX-signin.md` — why a browser gets no password dialog and the approved fix.
- `src/BasketRiskFront/Briefing.cls`, `src/BasketRisk/Setup/Briefing.cls` — that fix in code (mapping before compile).
- `src/BasketRisk/API/Lots.cls`, `src/BasketRisk/Setup/WebApp.cls`, `src/BasketRisk/Test/LotApiTest.cls` — the class, its web application (never silently rewritten) and the GET-only test.
- `docs/openapi.json`, `scripts/check_openapi.py` — hand-written spec: also lists the briefing routes, server URL fixed at `localhost:52773`.
- `deploy/Caddyfile`, `scripts/check_demo.sh` — demo allow-list (`/api/SC/basketrisk/v1/*`, GET and HEAD) and surface check.
- `module.xml`, `.planning/phases/06-packaging-and-demo/06-CONTEXT.md` — IPM contents, demo decisions D-08 and D-26.

</canonical_refs>

<code_context>
## Existing Code Insights

- `BasketRisk.API.Lots` has two GET routes in `XData UrlMap`. Whether a subclass of our own class inherits or replaces routes was not tested.
- `scripts/compile.sh` skips `src/BasketRiskFront/`; a front class that extends the docs class needs that superclass to be loadable before login.
- An existing instance keeps the old `DispatchClass` of the web application: the setup reports it and does not rewrite it.
- The demo proxy already lets any path under `/api/SC/basketrisk/v1/` through and replaces the visitor's login with the read-only account's.
- Not checked: whether IRIS's own `/api/mgmnt` specification generator for `%CSP.REST` classes helps D-02.

</code_context>

<specifics>
## Specific Ideas

- No specific requirements beyond the decisions above.

</specifics>

<deferred>
## Deferred Ideas

None for Phase 7. Phase 6 items decided in the same session are recorded in
`.planning/phases/06-packaging-and-demo/deferred-items.md`.

</deferred>

---

*Phase: 07-community-idea-dpi-i-767-api-docs*
*Context gathered: 2026-12-08*
