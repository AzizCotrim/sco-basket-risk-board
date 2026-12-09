# Phase 7: Community Idea DPI-I-767 API docs - Research

**Researched:** 2026-12-08
**Domain:** IRIS 2026.1 `%CSP.REST` routing, in-process API specification, vendored Swagger UI, sign-in and packaging
**Confidence:** HIGH for the route mechanism (system source read), MEDIUM for how it combines with the sign-in fix (needs the spike)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### How /docs appears
- **D-01:** Goal: the developer only replaces `Extends %CSP.REST` with the project's class. If the spike shows this cannot work, one line in `UrlMap` is accepted as plan B.
- **D-02:** Hybrid specification: generated from the class's `UrlMap` for any class; when the class provides a hand-written spec (the Lot API does), its details (query parameters, descriptions, response schemas) are used.
- **D-03:** The component is generic (own package, for example `BasketRisk.Docs`, nothing CrunchCo inside) and ships in the same `module.xml`. No separate IPM module.
- **D-04:** Only the Lot API (`/api/SC/basketrisk/v1`) gets `/docs`. The briefing application is not changed.
- **D-05:** Phase 4 "GET only, nothing forwarded" stays. Exception, only if the mechanism needs it: one `Forward` to the documentation class. Every route stays GET and `TestUrlMapGetOnly` keeps proving it.

#### The page
- **D-06:** Swagger UI vendored in the repository (no CDN, works offline), with its Apache 2.0 licence file.
- **D-07:** "Try it out" is on. The generic component enables execution for GET only.
- **D-08:** The page and the specification need the same login as the API. No anonymous access (Phase 4 D-21).
- **D-09:** A browser must get a password dialog on a local install. Reuse the approved briefing fix (front class mapped to `IRISLOCALDATA`, see `05-FIX-signin.md`) for the Lot API. Confirmed on 2026-12-08: an anonymous GET of `/api/SC/basketrisk/v1/lots/next` on the author's instance answers 401 with no `WWW-Authenticate` header.

#### Public demo
- **D-10:** `/docs` is reachable on the public demo behind the same published login; `scripts/check_demo.sh` covers it.
- **D-11:** Discovery through the README only (demo script and Bonus Table). The briefing page is not changed.
- **D-12:** Plan 06-12 (first deploy) does not wait for Phase 7: it runs as soon as the author has the server ready. The 06-15 redeploy carries `/docs`.

#### Cut rule and evidence
- **D-13:** Two-hour spike on 2026-12-09 (it includes D-09). If it fails, drop the idea at once. If `/docs` is not working and tested by the end of 2026-12-11, remove it from the code and leave the bonus "Not claimed".
- **D-14:** README text is honest: Sam does not open `/docs`; whoever connects a scanner or warehouse system to the Lot API tries the calls there. Claude proposes the English wording and the author approves before it is published.

### Claude's Discretion
- Route names under the application (`/docs`, spec path), how the vendored assets are served, how the hand-written spec reaches the instance (install and IPM), server URL in the spec (it must work on another port and behind the demo proxy), test design.

### Deferred Ideas (OUT OF SCOPE)
None for Phase 7. Phase 6 items decided in the same session are recorded in
`.planning/phases/06-packaging-and-demo/deferred-items.md`.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| BON-01 | A "Community Opportunity" idea from ideas.intersystems.com that fits is chosen by 2026-12-06 and implemented by 2026-12-20; without a reasonable fit, the 4 points are dropped | `OnPreDispatch` gives `/docs` with no UrlMap change (D-01); `ParseUrlMap` gives the routes for the generated spec (D-02); Swagger UI file set and licence (D-06); sign-in, install, demo and test paths below |
</phase_requirements>

## Summary

The D-01 goal looks achievable without touching `UrlMap`. `%CSP.REST` does **not** merge a superclass `UrlMap` into a subclass that declares its own (only `<Routes Extend="true">` does that), so "inherit the routes" is not the mechanism. The mechanism is the public, non-final hook `OnPreDispatch(pUrl, pMethod, .pContinue)`, which `DispatchRequest` calls before any route matching. A base class that overrides it, answers `GET /docs...` itself and sets `pContinue=0` needs only the `Extends` line in the developer's class, adds no route and no `Forward`, and leaves `TestUrlMapGetOnly` meaningful (D-05). The hook was read in the running system source; it has not been compiled or run.

The real risk is D-09, not D-01. The password dialog needs the dispatch class to be loadable before login. A front class that extends a base class stored in the `SC` database will very likely lose the challenge, so the generic docs package probably needs the same `IRISLOCALDATA` package mapping as the front class. That is `[ASSUMED]` until the spike tries it, and it should be the first thing tried. It also changes the Lot API web application's `DispatchClass`, which the setup refuses to rewrite: every existing instance, including a demo server deployed by 06-12 before this phase, would make the 06-15 redeploy fail at the `app` step and could leave the Lot API broken. That needs an author decision before planning the install tasks.

For the specification, IRIS can already generate one (`%REST.API.GetWebRESTApplication`, run in-process on this instance), but it is Swagger **2.0**, has no query parameters and no schemas, while `docs/openapi.json` is OpenAPI **3.0.3**. A small builder on top of `%CSP.REST.ParseUrlMap`, with the hand-written operations laid over it, is simpler than converting. Swagger UI needs only two files plus licence texts (about 2.0 MB raw, 503 KB gzipped).

**Primary recommendation:** `BasketRisk.Docs.REST` overriding `OnPreDispatch`; new `BasketRiskFront.Lots Extends BasketRisk.Docs.REST` as the dispatch class; map both packages to `IRISLOCALDATA` before compiling; builder = `ParseUrlMap` plus overlay of `docs/openapi.json`; `swagger-ui-dist` files vendored under `web/swagger-ui/` and served from the durable data directory.

## Project Constraints (from CLAUDE.md)

- SCO image is mandatory and never changed. Namespace `SC`.
- Never edit files inside `sco-ce-setup/` or `sco-workbench/`; our code lives at the repo root.
- Never edit the downloaded CSVs (not touched by this phase).
- Package `BasketRisk`, sources in `src/`, one `.cls` per class, path mirrors package. Interop naming `.Service` / `.Process` / `.Operation` (no production host in this phase).
- Code, comments, README and commit messages in English. Conventional Commits, one logical change per commit.
- Parameterized SQL only. Business rules in the process or service classes, not in the REST layer (this phase adds no warehouse rule).
- Always compile after changing a class and read the output; never report success without it.
- Decisions belong to the human author: never invent or change thresholds, durations, zone factors, soft lists or KPI definitions. If the brief or CONTEXT does not answer, ask.
- Read the Workbench skills before touching SCO APIs. This phase touches none (issues, KPIs, cubes, data model, production).
- Repo edits go through a GSD command. Deadlines (ET): MVP 12-13, feature freeze 12-14, delivery 12-18, last commit 12-20.
- README keeps the required opening sections, criteria table and Bonus Table.
- Project skills: no `.claude/skills/` or `.agents/skills/` directory exists in the repository.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Intercept `GET /docs...` | API / Backend (docs base class) | none | `OnPreDispatch` of the dispatch class |
| Build the specification | API / Backend (in-process) | none | Reads compiled `UrlMap` after login; no call to `/api/mgmnt` (blocked by the demo proxy) |
| Hand-written details | Static file in the IRIS data directory | none | Single source `docs/openapi.json` |
| Swagger UI assets | Static files in the IRIS data directory, streamed by the dispatch class | CDN: none (D-06) | A REST application sends every path under it to the dispatch class |
| Rendering and "Try it out" | Browser | none | Same-origin GET with the browser's cached Basic login |
| Login and challenge | API / Backend (front class, web application) | Demo proxy (Caddy) | D-08, D-09 |

## Findings by Question

### 1. How `%CSP.REST` processes `XData UrlMap` in subclasses

All from the class source in the running container (IRIS for UNIX 2026.1, Build 234U), printed with `%Compiler.UDL.TextServices.GetTextAsStream`. `[VERIFIED: %CSP.REST source, container sco-ce-setup-sco-1]`

- `ParseUrlMap(classname, .routes)` (`[ Final, Internal ]`) opens the class's compiled `UrlMap`; if the block was inherited it follows `xdata.Origin`. It then reads: `Set extend = (map(1,"a","Extend")="true")`. Only when `extend` is true does it continue with the first superclass that has a `UrlMap`.
- The schema declares `<xs:attribute name="Extend" type="xs:boolean" use="optional" default="false"/>` on `<Routes>`.
- Consequence: a subclass **with** its own `UrlMap` (every real API) replaces the superclass routes; a subclass **without** one inherits them. `Extend="true"` appends superclass routes, the subclass's own taking precedence.
- `DispatchMap` and `SupportedVerbs` are object generators, so each subclass gets its own compiled router. For an inherited or extended route the class is `$classname()`.
- `DispatchRequest` calls `..OnPreDispatch(url,method,.continue)` **before** `..DispatchMap`, with `method` upper-cased, and does `If continue=0 Quit`. `OnPreDispatch` is a plain `ClassMethod` (not Final, not Internal) documented as the hook for code run on every request; when it sets 0 "it's the responsibility of the user to return a response".
- `Page` sets `%response.CharSet` and `%response.ContentType` from the class parameters before dispatching, and passes `url = "/"_$Extract(tURL,$Length(%request.Application)+1,*)`, so the docs path arrives as `/docs`. Headers are not yet written, so the hook can override both.
- `Login` (the pre-login path) calls `DispatchMap`, `ProcessCorsRequest` and `GetAuthChallenge`, never `OnPreDispatch`. So docs code does not run for anonymous requests.
- A `<Map>` entry makes `DispatchMap` call `OnPreDispatch` and `DispatchMap` of the **forwarded** class, also during `Login`.

**Answer for D-01:** yes, by overriding `OnPreDispatch`; zero UrlMap lines. `[ASSUMED]` until compiled and run (spike gate G1).

**Plan B for D-01, only if G1 fails:** docs routes in the base class `UrlMap` plus `<Routes Extend="true">` in the developer's class (one attribute). Prefer it over the `Forward` line of D-05: the forwarded class would not know which class it documents and would also have to be loadable before login. With plan B, `TestUrlMapGetOnly` must switch to `ParseUrlMap`, because reading only the subclass XData no longer sees every route.

Observed on the current application `[VERIFIED: curl GET, 2026-12-08]`: signed GETs of `/docs`, `/docs/`, `/docs/swagger-ui.css` and `/x.js` answer `404` with `Content-Type: application/json; charset=utf-8` and length 0, that is, they reach the dispatcher (file extensions are not intercepted as static files, even though the application has `ServeFiles=1`).

### 2. Does IRIS's own specification generator help D-02?

Run in-process in namespace `SC` as a superuser terminal session `[VERIFIED: ##class(%REST.API).GetWebRESTApplication("SC","/api/SC/basketrisk/v1",.s)]`:

```json
{"basePath":"/api/SC/basketrisk/v1","paths":{"/lots/next":{"get":{"description":" GET /lots/next?item= ","x-ISC_ServiceMethod":"Next","operationId":"Next","responses":{"default":{"description":"(Unexpected Error)"},"200":{"description":"(Expected Result)"}}}},"/baskets/{id}/packable":{"get":{"description":" GET /baskets/{id}/packable ","parameters":[{"name":"id","in":"path","required":true,"type":"string"}],"x-ISC_ServiceMethod":"Packable","operationId":"Packable","responses":{"default":{"description":"(Unexpected Error)"},"200":{"description":"(Expected Result)"}}}}},"info":{"title":"","description":"","version":"","x-ISC_Namespace":"SC"},"swagger":"2.0"}
```

- Gives: paths, path parameters, `operationId`, descriptions from method comments. Lacks: query parameters, response schemas, title, version. Format is Swagger 2.0.
- Path: `%REST.API` -> `%REST.Utils.GetSwagger2Specification` (`[ Internal ]`) -> `%SYS.REST.GetRESTApplications`, which uses `$$$AddAllRoleTemporary` to read `Security.Applications`. `[VERIFIED: system source]` Whether the rest of the chain works for the read-only demo account is **not observed** (no such account was used).
- It looks up the web application and its dispatch class, so it needs more than the class name.
- HTTP form: `/api/mgmnt/v1/SC/spec/api/SC/basketrisk/v1`. `/api/mgmnt` is a `%SYS` application with password authentication, and the demo blocks it (`mgmnt:/api/mgmnt/` expects 404, `scripts/check_demo.sh:261`). The browser must not depend on it.

**Recommendation:** do not use it as the spec source. Use `##class(%CSP.REST).ParseUrlMap(classname,.routes)`, the same logic the router uses. Run on the Lot API it returned `[VERIFIED: ParseUrlMap call, 2026-12-08]`:

```
1 {"type":"R","regex":"/lots/next","url":"/lots/next","call":"Next","disabled":0,"cors":"false","verbs":["GET","OPTIONS"]}
2 {"type":"R","regex":"/baskets/([^/]+)/packable","url":"/baskets/:id/packable","call":"Packable","disabled":0,"cors":"false","verbs":["GET","OPTIONS"]}
```

It is `Internal`, acceptable because the image is pinned; a unit test pins the shape. `OPTIONS` is appended to every route and must be left out of the spec. `type` `"M"` entries carry `forward` instead of `call`.

### 3. Swagger UI vendoring

| Item | Value |
|------|-------|
| Package | `swagger-ui-dist` 5.36.0, published 2026-11-23 (latest) `[VERIFIED: npm view]` `[CITED: github.com/swagger-api/swagger-ui]` |
| Tarball | `https://registry.npmjs.org/swagger-ui-dist/-/swagger-ui-dist-5.36.0.tgz` |
| Integrity | `sha512-Lt6/Kb0gXmLdiabLhvso4VdJP9V7qJWB0zh0gzeXUV3+CMOTzMmvpJRSXN7EAjfwixwmoi9ezDbLHiexC7lA9A==` (recomputed from the downloaded file, matches) |
| License | Apache-2.0; `NOTICE` reads `swagger-ui` / `Copyright 2020-2021 SmartBear Software Inc.` |
| Advisories | npm bulk advisory endpoint returned `{}` for 5.36.0 on 2026-12-08 |

Minimal file set (copy unmodified into `web/swagger-ui/`):

| File | Bytes | gzip | sha256 |
|------|------:|-----:|--------|
| `swagger-ui-bundle.js` | 1806268 | 473158 | `b164c5a22535e40dae08c00271674a67e437ec195098c55fcedf8ffac7ac3c88` |
| `swagger-ui.css` | 205828 | 29673 | `7eb9f5a125e4bc9b3f0b71869b66d1a3d7c501f972f53d44ef91c2ae6c5bda5e` |
| `LICENSE` | 11358 | 3976 | `cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30` |
| `NOTICE` | 55 | 80 | `0d20d1adef18aee3f40dd258172155521ce702ac445cb5f7b7d60ed32dad2fb2` |
| `swagger-ui-bundle.js.LICENSE.txt` | 4606 | - | third-party notices named by the bundle's first line |

- Not needed: `swagger-ui-standalone-preset.js` (only for the top bar layout; the default `BaseLayout` is enough), source maps, ES bundles, `oauth2-redirect*`, favicons, the shipped `index.html` and `swagger-initializer.js` (it points at `petstore.swagger.io`).
- Licence handling: keep `LICENSE`, `NOTICE` and the `.LICENSE.txt` next to the files, do not edit them, and say in the README or the folder that the files are third party (version, source URL, integrity). Section 4 asks redistributors to give a copy of the License, mark modified files, keep attribution notices and carry the NOTICE contents `[CITED: apache.org/licenses/LICENSE-2.0]`; that the layout above satisfies it is a reading, not legal advice. The existing `deploy/webgateway/LICENSE` is the repository's precedent.
- The CSS references only `data:` URLs; no web fonts. `[VERIFIED: grep of dist files]`
- The bundle's default is `validatorUrl:"https://validator.swagger.io/validator"`. Set `validatorUrl: null` or a public demo calls a third party. `[VERIFIED: bundle grep]` `[CITED: swagger-ui docs/usage/configuration.md]`
- Configuration: `supportedSubmitMethods: ["get"]` (D-07; lists the methods with "Try it out", it does not hide operations), `queryConfigEnabled` stays at its default `false`, `persistAuthorization` stays `false`. `[CITED: swagger-ui docs/usage/configuration.md]`
- Do **not** `npm install` it: the package depends on `@scarf/scarf` 1.4.0 (install analytics) `[VERIFIED: npm view dependencies]`. Download the tarball, check the integrity, copy the files. The bundle contains no `scarf` string.

**Serving.** A fixed table maps each docs path to one file name and content type; nothing from the request reaches a file path. Stream with `%Stream.FileBinary.OutputToDevice()`, as `BasketRisk.API.Briefing.Index` does. The briefing page has no byte above 127, so it proves nothing about UTF-8 files; the bundle has 1921 such bytes. Set `%response.NoCharSetConvert=1` (as `%CSP.StreamServer` does) `[VERIFIED: system source]`; whether that is enough when set inside the hook is `[ASSUMED]`: compare sha256 of the served bytes in the spike.

**Compression.** The gateway already gzips the briefing page (`CONTENT-ENCODING: gzip`) `[VERIFIED: curl]`. That it also gzips JavaScript and CSS is `[ASSUMED]`.

**Content Security Policy.** Neither IRIS nor `deploy/Caddyfile` sends one today. Optional hardening on the docs responses: `default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:`, which requires the initializer to be an external file. That the UI renders cleanly under it is `[ASSUMED]`; verify in a browser or drop it. Send `X-Content-Type-Options: nosniff`.

**Same login for "Try it out".** The page, the spec and both endpoints share the directory `/api/SC/basketrisk/v1/`, so the browser should attach its cached Basic login to the same-origin calls. `[ASSUMED]`: check in a real browser.

### 4. Sign-in fix, install, existing instances, server URL, demo

**Sign-in.** Today's failure is `<PROTECT>` while reading a routine of the `SC` database before login (`05-NOTES.md:38`). With `BasketRiskFront.Lots Extends BasketRisk.Docs.REST`, loading the front class probably needs the superclass too. `[ASSUMED]` Spike: try the superclass in `SC` first (cheaper if it works), then mapped.

Recommended shape (mirrors the briefing):

| Class | Database | Content |
|-------|----------|---------|
| `BasketRisk.Docs.REST` (+ builder class) | `IRISLOCALDATA` if the spike requires it | Generic; no data, no secret, nothing CrunchCo |
| `BasketRiskFront.Lots` | `IRISLOCALDATA` | The two GET routes, one-line calls to `BasketRisk.API.Lots`, one method naming the spec file |
| `BasketRisk.API.Lots` | `SC` | Keeps `Next`, `Packable`, `NextReply`, `PackableReply`, `Problem`; stops being the dispatch class |

- Routes must name methods of the front class (`Call="Next"`, never `Call="BasketRisk.API.Lots:Next"`); `05-FIX-signin.md` explains why.
- A subpackage mapping such as `BasketRisk.Docs` is plausible: namespace `SC` already has one (`CSPX.Dashboard -> ENSLIB`) `[VERIFIED: Config.MapPackages:List]`. Creating one for our package is `[ASSUMED]` until the spike.
- `IRISLOCALDATA`'s resource `%DB_IRISLOCALDATA` has public permission `R` on this instance `[VERIFIED: %SYS read]`.
- Behaviour change to expect, same as the briefing: an anonymous `OPTIONS` will answer 200 with an `Allow` header instead of 401 (`05-FIX-signin.md`). The demo proxy forwards only GET and HEAD, so it is not visible there.
- `/docs` and its assets are behind login automatically (D-08): anonymous requests never reach `OnPreDispatch`.

**Compile order (do not miss).** `scripts/compile.sh` removes only `BasketRiskFront` from its copy (`scripts/compile.sh:62`: `rm -rf "$DIR/BasketRiskFront"`). If the docs package must be mapped, `compile.sh` must also leave `src/BasketRisk/Docs` out, and **no class under `src/BasketRisk/` may extend a docs class** (a fresh `compile.sh` would fail). So no probe subclass in `TestSupport`; test the builder by class name instead.

Order: `compile.sh` -> map docs package -> map front package -> compile docs -> compile front classes -> copy assets and spec file -> ensure web application.

**Install through scripts.** `scripts/setup_briefing.sh` compiles the front class today; the Lot API web application is created by hand with `bash scripts/iris.sh 'do ##class(BasketRisk.Setup.WebApp).Install()'` (`docs/guide.md:148`). That single command can no longer work alone: a Lot API setup script (or an extension of `setup_briefing.sh`) must copy the sources, assets and spec into the container, and the guide changes.

**Install through IPM** (the path `bootstrap.sh` uses):
- `module.xml:30-31` has `<FileCopy Name="web/" InstallDirectory="${dataDir}basketrisk-module/web/" />` and `<FileCopy Name="src/BasketRiskFront/" InstallDirectory="${dataDir}basketrisk-module/front/" />`. Assets under `web/swagger-ui/` and a new `src/BasketRiskFront/Lots.cls` therefore travel with no manifest change.
- To add: a `FileCopy` for the docs package source (it must **not** be a `Resource`, or IPM compiles it into `SC`) and one for `docs/openapi.json`; `scripts/install_app.sh:37-39` copies only `module.xml`, `src` and `web`, so it must also stage `docs/openapi.json`. Whether `FileCopy` accepts a single file is `[ASSUMED]`; `web/spec/` or a small directory avoids the question.
- `BasketRisk.Setup.Install.Step("front")` loads one file; extend it for docs first, then both front classes. `InstallFront`'s default `source` is `/tmp/basketrisk-front/Briefing.cls`.

**Existing instances keep the old `DispatchClass` (highest risk).** `src/BasketRisk/Setup/WebApp.cls:17-22`:

```
set props("NameSpace")="SC"
set props("DispatchClass")="BasketRisk.API.Lots"
set props("AutheEnabled")=32
set props("Enabled")=1
set props("MatchRoles")="SC_SC_API_RO:SC_SC_Dictionary_Select"
```

An existing application that differs is an error. After this phase: the module load compiles the new `BasketRisk.API.Lots` (no longer a dispatch class), then `apiapp` fails on the old value, and the Lot API stays broken until someone changes it. This hits the author's instance, the local `basket-risk-demo` volumes and any server deployed by 06-12 before this phase; 06-15 redeploys over the running demo and runs `bootstrap.sh`. See Open Question 1. `docker compose down -v` is a poor remedy on the server: it also drops `caddy-data`, forcing new certificates.

**Server URL.** Set it per request instead of using the committed `http://localhost:52773/...`: `servers: [{"url": <%request.Application without the trailing slash>}]`. A path-only URL resolves against the origin that served the spec, so it works on any port and behind Caddy, which keeps paths. `[CITED: spec.openapis.org/oas/v3.0.3.html, Server Object: the URL may be relative to where the document is served]` `[ASSUMED]`: the letter case of `%request.Application` equals the URL the browser used; print it in the spike.

**Spec overlay.** `docs/openapi.json` has paths `/lots/next`, `/baskets/{id}/packable`, `/index.html`, `/data`; the last two carry path-level `servers` for the briefing. Driving the output from the class routes drops them with no special case. Its schemas `BriefingData` and `BlockState` are used only by the briefing and would still show in the "Schemas" section: set `defaultModelsExpandDepth: -1` or prune unreferenced components. Keep `docs/openapi.json` as the single source (`scripts/check_openapi.py` and `scripts/check_briefing.sh` read it); copy it to the data directory at install and let `BasketRiskFront.Lots` name it. An XData copy would avoid the file step but creates two sources that drift.

**Demo proxy.** `deploy/Caddyfile:18-22` forwards `method GET HEAD` of `path /basketrisk/* /api/SC/basketrisk/v1/*`, excluding query names that start with `iris`, `cache`, `csp` or contain `%`. `/docs`, its assets and the spec are already covered: **no Caddyfile change** is expected. The proxy replaces the visitor's login with the read-only account's, so `/docs` runs as `SC_SC_API_RO,SC_SC_KPI_Select`; confirm in local demo mode that route parsing and file reading work for it. That account may write only `IRISTEMP`.

**`scripts/check_demo.sh` additions:** `docs` 200, spec 200 with exactly the two Lot paths, bundle 200, `docs-anonymous` and `docs-wrong-password` 401 with challenge (reuse `challenged`; send wrong passwords only under the existing Caddy guard), `method-post-docs` 4xx. The check count changes (42 today per STATE); `deploy_demo.sh` runs it from outside.

### 5. What the idea asks

The page could **not** be read directly: TLS verification of `ideas.intersystems.com` failed from this machine (`unable to get local issuer certificate`, both WebFetch and curl); verification was not bypassed. The following comes from a search tool's summary of the indexed page, not verbatim text. `[ASSUMED]`

- Title: "Automatically Expose Interactive API" (this title is the search result's link title).
- Ask: a `%CSP.REST`-based dispatch class automatically serves an interactive OpenAPI (Swagger) UI at a default path such as `/docs` (or `/apidocs`), generated from the class's definitions or annotations, with no extra configuration, compared to how enabling JWT adds `/login` and `/logout`.
- Comments mention newer InterSystems REST documentation, and a generator class plus a wish for a FastAPI-like `/docs`.
- Status (planned, delivered) was not shown. CONTEXT records that the author validated "Community Opportunity".

Related Open Exchange packages (`iris-web-swagger-ui`, `iris-redoc`, `openapi-suite`) came up as serving a UI at a fixed location that is pointed at a spec; none found that adds `/docs` per dispatch class. `[ASSUMED]` (search summary, packages not inspected). The README should claim only what was built, not novelty.

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| `%CSP.REST` | IRIS 2026.1 Build 234U | Base of the docs class; `OnPreDispatch`, `ParseUrlMap` | Already the project's REST layer |
| `swagger-ui-dist` [WARNING: flagged as suspicious - verify before using.] | 5.36.0 | Vendored page | Official distribution of Swagger UI; D-06 |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `%Stream.FileBinary` | system | Stream assets | Every asset |
| `%DynamicObject` | system | Build and merge the spec | Spec builder |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `ParseUrlMap` + overlay | `%REST.API.GetWebRESTApplication` | Public API, but Swagger 2.0; would need conversion to merge a 3.0.3 file; demo-account privileges not observed |
| `OnPreDispatch` | `Extend="true"` routes | Needs a developer edit; plan B only |
| Files in the data directory | XData in classes | 2 MB of minified JavaScript inside class sources; not recommended |
| 5.36.0 | An earlier 5.x | 5.35.1 is only 4 days older; no reason found to prefer it |

**Installation:** none with a package manager. Download once, verify the sha512 above, extract into an empty scratch directory, copy the five files to `web/swagger-ui/`, commit them.

## Package Legitimacy Audit

| Package | Registry | Age | Downloads | Source Repo | Verdict | Disposition |
|---------|----------|-----|-----------|-------------|---------|-------------|
| `swagger-ui-dist` | npm | latest version 15 days old | 20.8 M/week | github.com/swagger-api/swagger-ui | SUS (`too-new`) | Flagged: planner adds a `checkpoint:human-verify` before vendoring |

**Packages removed due to [SLOP] verdict:** none
**Packages flagged as suspicious [SUS]:** `swagger-ui-dist` (only reason: recency of the latest version; no `postinstall`; dependency `@scarf/scarf` never runs because nothing is installed).

## Architecture Patterns

### System Architecture Diagram

```
browser ──GET /api/SC/basketrisk/v1/docs──> web gateway ──> web application (password only)
                                  (demo: Caddy checks the published login first)
                                                              │
                         no valid login ──> %CSP.REST.Login ──┤ (front class loadable from IRISLOCALDATA)
                                            401 + WWW-Authenticate: Basic
                         signed in ──> Page ──> DispatchRequest ──> OnPreDispatch (docs base class)
                                                              │
        path under /docs and GET? ── no ──> normal UrlMap routing ──> BasketRisk.API.Lots (unchanged answers)
                 │ yes (continue=0)
                 ├─ /docs                  -> small HTML page
                 ├─ /docs/init.js          -> SwaggerUIBundle({url:"docs/openapi.json", GET only, no validator})
                 ├─ /docs/swagger-ui*.{js,css} -> fixed file from the data directory
                 ├─ /docs/openapi.json     -> ParseUrlMap(class) + overlay of openapi.json + servers = app path
                 └─ anything else          -> 404
```

### Recommended Project Structure
```
src/BasketRisk/Docs/REST.cls        # generic base: hook, page, initializer, assets
src/BasketRisk/Docs/Builder.cls     # generic spec builder (name it Builder, not Spec: %REST treats <class>.Spec specially)
src/BasketRiskFront/Lots.cls        # dispatch class of the Lot API
web/swagger-ui/                     # vendored files and licences
scripts/check_docs.sh               # outside-in check of /docs
src/BasketRisk/Test/DocsTest.cls    # builder and routing tests
```

### Pattern 1: Hook, not routes
Answer under one prefix in `OnPreDispatch`; fall through with `##super` for everything else. A parameter `DOCSPATH` (default `/docs`, empty disables) lets a developer who already owns `/docs` move it. A subclass that overrides `OnPreDispatch` itself must call `##super`; say so in the class comment.

### Pattern 2: Pure builder, thin HTTP
`Build(dispatchClass, serverUrl, handSpec, .spec)` writes nothing to the device and is unit-testable, the same split as `NextReply` / `Send` in `BasketRisk.API.Lots`.

### Pattern 3: Overlay rule
Skeleton from the routes (`:name` becomes `{name}`, `OPTIONS` skipped, `operationId` from `Call`, description from the method comment, path parameters required strings, a plain `200`). When the hand-written spec has the same path and method, its operation replaces the skeleton one (drop `servers`). Take `info`, `components`, `security` from the hand-written spec. Routes only in the file are ignored; routes only in the class keep the skeleton. `Forward` entries are not expanded (state this limit).

### Anti-Patterns to Avoid
- Building a file path from `pUrl`.
- Calling `/api/mgmnt` from the page.
- Redirects or asset links that start with `/` or a host name; keep them relative to the page.
- Putting the hand-written spec, rules or any data in the `IRISLOCALDATA` classes.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| UrlMap parsing | Own XML reader for the spec | `%CSP.REST.ParseUrlMap` | Handles inheritance, `Extend`, overrides, `Disabled` |
| Documentation UI | Own HTML forms | Swagger UI | D-06 |
| Login | Own login form or token | Web application password authentication + front class | D-08, D-09 |
| Front class install | New mechanism | `EnsureFrontMapping` / `InstallFront` pattern | Approved fix, tested |
| JSON merge | String concatenation | `%DynamicObject` | Escaping |

## Runtime State Inventory

| Category | Items Found | Action Required |
|----------|-------------|-----------------|
| Stored data | None: no SC_Data table, global or issue refers to the dispatch class (verified by reading the setup classes; not by a global search) | none |
| Live service config | Web application `/api/SC/basketrisk/v1` stores `DispatchClass=BasketRisk.API.Lots` (read in `%SYS`, 2026-12-08); same in every instance volume set up so far (assumed for the stopped `basket-risk-*` volumes, not opened). Package mappings live in the instance configuration (CPF): a new one for the docs package | Instance change plus code change (Open Question 1) |
| OS-registered state | None: no scheduled task or service names these classes | none |
| Secrets/env vars | None change | none |
| Build artifacts | Compiled `BasketRisk.API.Lots` router in each instance; `${dataDir}basketrisk-module/` and the new asset directory | Recompile / reload |

Code that names the old dispatch class and must change: `Setup/WebApp.cls:18`, `Test/LotApiTest.cls` (`TestUrlMapGetOnly` reads `BasketRisk.API.Lots||UrlMap` at line 86; line 117 asserts `DispatchClass`), `scripts/check_ipm.sh:86` (`class=BasketRisk.API.Lots`), `docs/guide.md` (setup command). `LotServiceTest` and `LotApiTest` calls to `NextReply`, `PackableReply`, `Problem` keep working.

## Common Pitfalls

1. **Redeploy over an old instance** fails at `apiapp` and breaks the Lot API. Decide the upgrade path before writing install code; test it on a volume set up with the current code.
2. **No password dialog after all:** the superclass is not readable before login. Symptom: 401 without `WWW-Authenticate`. Always check the header, not only the status.
3. **`compile.sh` stores the docs package in `SC`** before the mapping exists, or fails on a subclass. Exclude the directory; check where the definition is stored (as `TestFrontPackage` does).
4. **`TestFrontPackage` style assertions:** it lists the exact methods of the briefing front class; add the matching test for `Lots` (route methods plus the spec-file method, no property).
5. **Relative URL and trailing slash:** at `/docs/` the links `docs/...` resolve to `/docs/docs/...`. Redirect `/docs/` to `../docs` (relative `Location`) or answer 404. Relative redirect behaviour through the gateway is `[ASSUMED]`.
6. **Corrupted bundle:** charset conversion of UTF-8 bytes. Compare sha256.
7. **Wrong content type:** the class parameter sends `application/json`; set the type on every docs response.
8. **Third-party call** by the validator badge: `validatorUrl: null`.
9. **Failure modes leaking text:** missing asset or unreadable spec answers a fixed message and logs the status, as `Record` does.
10. **License units** (Community Edition): a page load is about five requests of one user and address. That they share one unit is `[ASSUMED]`; 06-08 measured `max_units=1 of=8` for API load. Check once with `/docs` open.
11. **Cut rule needs a clean revert** (D-13): keep the phase's commits separable, and write the instance undo (web application back to `BasketRisk.API.Lots`, delete mappings and classes), as `05-FIX-signin.md` did.

## Code Examples

Sketches, not compiled `[ASSUMED]`; the APIs they call are the ones quoted above.

```objectscript
Class BasketRisk.Docs.REST Extends %CSP.REST
{
Parameter DOCSPATH = "/docs";

ClassMethod OnPreDispatch(pUrl As %String, pMethod As %String, ByRef pContinue As %Boolean) As %Status
{
    set root=..#DOCSPATH
    if (root="")||(pMethod'="GET")||((pUrl'=root)&&($extract(pUrl,1,$length(root)+1)'=(root_"/"))) {
        quit ##super(pUrl,pMethod,.pContinue)
    }
    set pContinue=0
    quit ..DocsServe($extract(pUrl,$length(root)+2,*))   // "" page, "init.js", asset name, "openapi.json"
}
}
```

```objectscript
// one asset; name comes from a fixed list, never from the request
set %response.ContentType="application/javascript"
set %response.NoCharSetConvert=1
set stream=##class(%Stream.FileBinary).%New()
$$$ThrowOnError(stream.LinkToFile(file))
$$$ThrowOnError(stream.OutputToDevice())
```

```javascript
// served as docs/init.js; the page lives at <app>/docs, so URLs are relative to <app>/
window.ui = SwaggerUIBundle({
  url: "docs/openapi.json",
  dom_id: "#swagger-ui",
  supportedSubmitMethods: ["get"],
  validatorUrl: null,
  defaultModelsExpandDepth: -1
});
```

Developer's side (the whole D-01 change):

```objectscript
Class BasketRiskFront.Lots Extends BasketRisk.Docs.REST   // was: Extends %CSP.REST
```

## Spike Plan (2026-12-09, 120 minutes, D-13)

Run on a disposable instance, not the author's: the stopped `basket-risk-dev` project exists (`COMPOSE_PROJECT_NAME=basket-risk-dev BASKETRISK_WEB_PORT=52774 BASKETRISK_SUPERSERVER_PORT=1973`, per `compose.yaml`).

| Gate | Time box | Pass | If it fails |
|------|----------|------|-------------|
| G1 hook | 30 min | Probe subclass with its own UrlMap: signed `GET docs` 200 from the hook, its own routes unchanged, no UrlMap edit | Try plan B (`Extend="true"`); both fail: drop |
| G2 sign-in | 45 min | Anonymous `GET docs` and a route: 401 **with** `WWW-Authenticate: Basic`; record whether the superclass needed the mapping | Fallback to ask the author: front class stays `Extends %CSP.REST` and calls the component from its own `OnPreDispatch` after login (D-01 not shown on the Lot API); otherwise drop |
| G3 page | 30 min | Bundle sha256 equals the vendored file; browser shows the dialog, renders the UI, "Try it out" returns 200 for `lots/next` without a second login | Drop |
| G4 read-only account | 15 min | Spec and page 200 for an account with the demo roles; print `%request.Application` | Record and fix in the plan |

## State of the Art

| Old Approach | Current Approach | Impact |
|--------------|------------------|--------|
| Generate Swagger 2.0 through `/api/mgmnt` and host a UI separately | OpenAPI 3.x with a self-served UI | IRIS's UrlMap generator still emits 2.0 on this build |
| Swagger UI standalone layout from the dist `index.html` | Own initializer with `BaseLayout` | Fewer files, no petstore default |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `OnPreDispatch` override behaves as the source reads once compiled | Q1 | D-01 needs plan B |
| A2 | The superclass must be readable before login | Q4 | One mapping fewer (good) |
| A3 | A `BasketRisk.Docs` subpackage mapping works like the front one | Q4 | Use a top-level package |
| A4 | `NoCharSetConvert=1` inside the hook preserves bytes | Q3 | Corrupt JavaScript |
| A5 | The gateway gzips JS and CSS | Q3 | Slower first load |
| A6 | Browser reuses the Basic login for "Try it out" | Q3 | User needs "Authorize" |
| A7 | `%request.Application` case matches the browser URL | Q4 | Calls fail or ask login again; use a relative server URL |
| A8 | Hook, `ParseUrlMap` and file reads work for the read-only account | Q4 | Demo `/docs` broken |
| A9 | IPM `FileCopy` of a single file | Q4 | Use a directory |
| A10 | Optional CSP does not break the UI | Q3 | Drop the header |
| A11 | Idea text and comments as summarized by search | Q5 | Feature misses what was asked |
| A12 | Relative redirect and license-unit sharing | Pitfalls | Minor |
| A13 | The vendored layout satisfies Apache 2.0 section 4 | Q3 | Licence gap |

## Open Questions (RESOLVED)

Questions for the author. Q1-Q4 and Q6 were answered at planning (07-CONTEXT.md, D-15 to D-19). Q5 needs the
author's reading of a page this machine cannot open; no answer is assumed here, the plans ask for it.

1. **How does an existing web application get the new `DispatchClass`?**
   - Options: (a) the setup changes it only when the stored value is exactly `BasketRisk.API.Lots` and everything else matches, printing a line that says so; (b) a documented manual command, run on each instance (server included) before redeploying; (c) reset volumes.
   - Recommendation: (a). The redeploy script then needs no manual step on the server, and there is a precedent of an announced, exact-state-only change (06-04, `install_ipm.sh`). It is an exception to "never rewritten", so it needs your approval.
   - RESOLVED: D-15, option (a). Implemented by plan 07-03 (`WebApp.Ensure`, `@@WEBAPP-UPGRADED`), proven over IPM on old demo volumes by 07-05.
2. **More project code in `IRISLOCALDATA`** (the docs package, if G2 requires it). Recommendation: accept; same pattern and risk as the briefing fix, and the classes hold no data.
   - RESOLVED: D-16, accepted if the spike shows it is needed. The spike (07-02 G2) records `DOCS-STORAGE`; 07-03 and 07-05 follow it.
3. **Anonymous `OPTIONS` on the Lot API will answer 200** after the sign-in fix. Recommendation: accept, as for the briefing.
   - RESOLVED: D-17, accepted. `check_docs.sh` (07-04) accepts 200 or 401 with an empty body; the guide states it (07-06).
4. **If the idea is dropped (D-13), does the Lot API sign-in fix stay?** Recommendation: drop it with the rest unless you want the dialog on its own; it carries the `DispatchClass` change.
   - RESOLVED: D-18, dropped with the rest. The removal procedure in 07-NOTES.md (written by 07-02) reverts every Phase 7 code commit, the sign-in fix included.
5. **Idea page.** Please read https://ideas.intersystems.com/ideas/DPI-I-767 once and paste the text into the phase notes, to confirm A11 before the README wording (D-14).
   - RESOLVED (routed to the author, no answer assumed): asked at the blocking checkpoint of plan 07-01 Task 1, before any Phase 7 file enters the repository. The author's text (or confirmation of the summary in section 5) and the portal status are recorded as `IDEA-TEXT:` and `IDEA-STATUS:` in 07-NOTES.md. A mismatch or a non-qualifying status stops 07-01 before anything is vendored. The status is asked again at 07-06 Task 2, before any README claim, because it can change.
6. **Stated limits of the generic component** (`Forward` entries not expanded; without a hand-written spec there are no query parameters or schemas). Recommendation: accept and write them in the guide.
   - RESOLVED: D-19, accepted. The guide section of 07-06 states both limits; the 07-05 generic probe exercises the second one over HTTP.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Docker + SCO containers | everything | yes | Docker 29.9.3; `sco-ce-setup-sco-1`, `webgateway` up | - |
| Disposable instance | spike | yes (stopped `basket-risk-dev` volumes) | - | new compose project |
| curl, python3, openssl | checks | yes | Python 3.14.4 | - |
| Node / npm | only to read registry metadata | yes | Node 26.13.1 | curl the tarball |
| Chrome on Windows side | headless render check | yes (`/mnt/c/Program Files/Google/Chrome/Application/chrome.exe`) | not checked | Edge; manual look |
| Access to ideas.intersystems.com | reading the idea | TLS verification fails from here | - | author reads it |

Side observation, outside this phase: the author's instance serves a `/basketrisk/index.html` of 70043 bytes (equal to the installed file) while `web/index.html` in the repository has 71794; `check_briefing.sh` check `page` compares the two, so rerun `setup_briefing.sh` there before relying on it.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | IRIS `%UnitTest` (via `scripts/run_tests.sh`), Python `unittest` (stdlib), shell checks `scripts/check_*.sh` |
| Config file | none |
| Quick run command | `bash scripts/run_tests.sh DocsTest LotApiTest` |
| Full suite command | `bash scripts/compile.sh && <docs/front setup> && bash scripts/run_tests.sh && bash scripts/check_lots.sh && python3 -I scripts/check_openapi.py && python3 -I -m unittest discover -s scripts -p 'test_*.py'` |

`check_lots.sh` needs demo board state A. The full suite takes longer than 30 s; use the quick command per task.

### Phase Requirements -> Test Map (BON-01)
| Behavior (decision) | Test Type | Automated Command | File Exists? |
|----------|-----------|-------------------|-------------|
| Builder: Lot routes give exactly two GET paths, `{id}` parameter, no `OPTIONS` (D-02) | unit | `bash scripts/run_tests.sh DocsTest` | Wave 0 |
| Overlay: query parameter `item` and schemas come from the file; briefing paths absent; a class with no file gets the skeleton (briefing front class used as read-only input); server URL equals the argument | unit | same | Wave 0 |
| Hook falls through for non-docs paths and non-GET; unknown docs name 404 | unit + HTTP | `bash scripts/check_docs.sh` | Wave 0 |
| UrlMap GET only, no forward (D-05) | unit | `bash scripts/run_tests.sh LotApiTest` | exists, retarget to `BasketRiskFront.Lots` |
| Front and docs packages stored where intended; front class holds only thin methods | unit | `DocsTest` or `LotApiTest` | Wave 0 |
| Web application upgrade path (Open Question 1): old value handled, any other difference still an error | unit on the test application | `LotApiTest.TestWebAppIdempotent` | exists, extend |
| Anonymous and unknown user: 401 with `WWW-Authenticate: Basic`, empty body, for `docs`, spec, asset, both endpoints (D-08, D-09) | integration | `check_docs.sh` | Wave 0 |
| Signed: page, spec, assets 200 with content types; bundle sha256 equals repository file; no absolute external URL in page or initializer; `supportedSubmitMethods` is `["get"]`, `validatorUrl: null` (D-06, D-07) | integration | `check_docs.sh` | Wave 0 |
| UI renders both operations | smoke (headless Chrome through a local pass-through that adds the login, as `briefing_layout_check.py` does for its server) | `check_docs.sh --render` (exit 2 when no browser) | Wave 0 |
| Lot answers unchanged | regression | `bash scripts/check_lots.sh` (`CHECK-LOTS-OK cases=13`) | exists |
| IPM install carries docs | integration | `bash scripts/check_ipm.sh` | exists, update class and add a docs check |
| Demo through the proxy (D-10) | integration | `bash scripts/check_demo.sh --base URL` | exists, extend |
| README claim and evidence link (D-14) | static | `python3 -I -m unittest discover -s scripts -p 'test_readme.py'` | exists |
| Password dialog and "Try it out" in a real browser | manual (author) | none: native dialog cannot be asserted | - |

### Sampling Rate
- **Per task commit:** compile, then `bash scripts/run_tests.sh DocsTest LotApiTest`
- **Per wave merge:** full suite plus `check_docs.sh`
- **Phase gate (by end of 2026-12-11):** full suite, clean install on a fresh compose project, upgrade over an old volume, `check_demo.sh` on local demo mode, author browser check

### Wave 0 Gaps
- [ ] `src/BasketRisk/Test/DocsTest.cls`
- [ ] `scripts/check_docs.sh`
- [ ] A way to produce an "old" instance for the upgrade test (existing `basket-risk-demo` volumes may serve)
- [ ] Framework install: none

## Security Domain

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | yes | Web application password authentication; challenge via front class; demo proxy checks the published password |
| V3 Session Management | no | `UseSession` stays 0 |
| V4 Access Control | yes | Everything under the same application and login; no new role, user or grant; GET only |
| V5 Input Validation | yes | Fixed allow-list of docs paths; no request value reaches a file path, a class name or the spec; HTML-escape any name placed in the page |
| V6 Cryptography | no | none added |
| V12 Files and resources | yes | Constant asset directory; checksum-pinned third-party files |
| V14 Configuration | yes | No third-party calls; `nosniff`; optional CSP |

### Known Threat Patterns

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Path traversal through `/docs/<name>` | Information disclosure | Exact-match table, never concatenation |
| `?url=` or config override loading a hostile spec | Spoofing / XSS | `queryConfigEnabled` default false; `url` fixed |
| Spec sent to an external validator | Information disclosure | `validatorUrl: null` |
| Vendored supply chain | Tampering | sha512 of the tarball, sha256 per file in `check_docs.sh`, no `npm install` |
| Code readable before login | Information disclosure | Docs and front classes hold no data or secret; no route method runs anonymously |
| Generic component documents a write API | Elevation | Execution limited to GET in the UI; documentation does not change what the API allows; say so |
| Generic component on a public API | Information disclosure | Docs require the application's login; on an application that allows unauthenticated access, `/docs` would be public too: write this in the guide, or set `DOCSPATH` empty |

## Sources

### Primary (HIGH confidence)
- Running container system source: `%CSP.REST`, `%CSP.Login` (method list), `%CSP.Response`, `%CSP.StreamServer`, `%REST.API`, `%REST.Utils`, `%SYS.REST`, `%Api.Mgmnt.v2.disp/impl`, `%Stream.FileBinary`
- Read-only calls and GET requests on the author's instance (2026-12-08)
- Repository files cited above
- `swagger-ui-dist-5.36.0.tgz` (downloaded to the session scratchpad, integrity checked); `npm view`

### Secondary (MEDIUM confidence)
- https://raw.githubusercontent.com/swagger-api/swagger-ui/master/docs/usage/configuration.md
- https://spec.openapis.org/oas/v3.0.3.html (Server Object)
- https://www.apache.org/licenses/LICENSE-2.0 (section 4)

### Tertiary (LOW confidence)
- Search summaries: https://ideas.intersystems.com/ideas/DPI-I-767 , https://openexchange.intersystems.com/package/iris-web-swagger-ui , https://openexchange.intersystems.com/package/iris-redoc , https://openexchange.intersystems.com/package/openapi-suite

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH (file set and version checked; recency flag only)
- Route mechanism: HIGH as source reading, unproven as running code
- Sign-in and install combination: MEDIUM (mapping need and upgrade path)
- Pitfalls: MEDIUM

**Research date:** 2026-12-08
**Valid until:** 2026-12-14 (feature freeze)
