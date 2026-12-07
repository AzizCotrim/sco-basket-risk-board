# Phase 5 fix: browser sign-in for /basketrisk (plan B)

Author-approved fix outside the numbered plans, 2026-12-07 (author chose "plano-b"). Commit `1a4ce0b`.
It supersedes the option-3 waiver of 05-02 (no Basic dialog). 05-02-SUMMARY is left as written.

**Status: the HTTP behaviour is verified, and the author confirmed on 2026-12-07 that the browser password
dialog appeared and the signed-in page loaded (05-HUMAN-CHECKS.md).**

## What

- `BasketRiskFront.Briefing` (`src/BasketRiskFront/Briefing.cls`) is the dispatch class of `/basketrisk`: two GET
  routes, each a one-line call to `BasketRisk.API.Briefing`. No data, no property, no business rule.
- The package `BasketRiskFront` of namespace `SC` is mapped to `IRISLOCALDATA` (`Config.MapPackages`).
- `BasketRisk.API.Briefing` keeps the two methods and no longer holds the UrlMap or extends `%CSP.REST`.
- `BasketRisk.Setup.Briefing.InstallFront()` creates the mapping and only then compiles the class.
  `scripts/compile.sh` leaves `src/BasketRiskFront/` out; `scripts/setup_briefing.sh` compiles it.
  The setup line is now `SETUP-BRIEFING-OK role=1 front=1 webapp=1 ...`.
- Unchanged: role `BasketRiskBriefingRead` (`%DB_SC:R`), password-only authentication, `UnknownUser` (no roles),
  resource permissions, MatchRoles. No new database, grant, login form or authentication method.

## Why

A browser got 401 with no challenge, so Sam could not open the page (WINDOWS entry 7, BRF-01). Before the login the
process cannot read the SC database, so loading the dispatch class raised `<PROTECT>` and `%CSP.REST.Login` skipped
the `WWW-Authenticate` header (05-NOTES.md). `IRISLOCALDATA` has public read as shipped.

One detail found in `%CSP.REST.Login`: before the login it calls `ProcessCorsRequest` on the class named by the
matched route. A route written as `Call="BasketRisk.API.Briefing:Index"` would load an SC class and lose the
challenge, so the routes name methods of the front class. `BriefingApiTest` asserts this.

## Evidence (2026-12-07, running container)

Before (11:48 UTC): anonymous GET of both routes 401, empty body, no `WWW-Authenticate`.

After (11:51 UTC):

| Request | Result |
|---|---|
| anonymous `GET index.html` and `GET data` | 401, `WWW-AUTHENTICATE: Basic`, `CONTENT-LENGTH: 0`, 0 body bytes |
| user that does not exist | same 401 with the challenge, empty body |
| anonymous unknown path, `POST data`, `BasketRisk.API.Briefing.cls` under `/basketrisk/` | same 401, empty body |
| `superuser` `GET index.html` | 200, bytes equal `web/index.html`, `Cache-Control: no-store` |
| `superuser` `GET data` | 200 `application/json`, contract 1, state ok, today 2026-12-11 |

- Fresh-install order: the front class, mapping and `/basketrisk` application were removed, then `compile.sh` (whole
  tree) and `setup_briefing.sh` twice. After compile the front class did not exist; after setup its definition was in
  `IRISLOCALDATA` and not in the SC database. Both setup runs ended
  `SETUP-BRIEFING-OK role=1 front=1 webapp=1 page=68398 kpi=1 cube=1777 views=4`.
  This is a simulation on the existing instance; a new container with an empty `external/dur` was not tried.
- `compile.sh`: `@@COMPILE-ERRORS=0`.
- `run_tests.sh BriefingApiTest`: All PASSED (first run had one wrong expectation in the new test: the method list
  comes back as `Data,Index`; the test was corrected). The rest of the suite was not run.
- `check_briefing.sh`: `CHECK-BRIEFING-OK`, all nine checks; `auth` now requires a Basic challenge.
- `check_openapi.py`: `OPENAPI-KEYS-OK cases=13`; `test_preview_briefing.py`: 14 tests OK.
- Logging not switched on (`^%ISCLOG` = 0). License 1 of 8 units after the run.

## One behaviour that changed beyond GET

An anonymous `OPTIONS` request now answers `200`, `ALLOW: GET,OPTIONS`, empty body, no CORS header, also with a
foreign `Origin`. Before it was 401. This is stock `%CSP.REST` behaviour once the dispatch class can be loaded
(`/api/atelier` does the same). It runs no route method and reads nothing from SC. It was not part of the approved
description and no code was added to change it.

## Human check (passed)

The check asked for: open `http://localhost:52773/basketrisk/index.html` in a browser; expected the browser's sign-in
dialog and, after signing in, the page with its figures. The header IRIS sends is `Basic` with no realm.

2026-12-07, author: "caixa de senha ok" (the dialog appeared and the signed-in page loaded).
`gsd-tools windows fixed 7` was run.

## Undo

The state before the change is in 05-NOTES.md ("Sign-in fix (plan B ...)").

```
# SC namespace, while the mapping still exists
do $system.OBJ.Delete("BasketRiskFront.Briefing")
# %SYS
set p("DispatchClass")="BasketRisk.API.Briefing"
do ##class(Security.Applications).Modify("/basketrisk",.p)
do ##class(Config.MapPackages).Delete("SC","BasketRiskFront")
```

Then `git revert 1a4ce0b`, `bash scripts/compile.sh`, `bash scripts/setup_briefing.sh`.

An instance set up before this change keeps the old DispatchClass, and the setup reports it
(`web application /basketrisk exists with a different DispatchClass`) because it never rewrites an application.
Run in `%SYS`: `set p("DispatchClass")="BasketRiskFront.Briefing" do ##class(Security.Applications).Modify("/basketrisk",.p)`.
This instance is already on the new value.

## Risks and follow-up

- **Project code lives in an InterSystems system database.** An IRIS upgrade, a rebuilt durable directory or any
  handling of `external/dur` may replace or touch `IRISLOCALDATA`. The mapping lives in the instance configuration, so
  the two can drift: if the class is lost, `/basketrisk` stops answering until `setup_briefing.sh` is run again.
- The front class is readable by every process of the instance. It must stay free of data, rules and secrets.
- Phase 6 packaging (clean clone, IPM `module.xml` if used): the mapping must exist before `src/BasketRiskFront/` is
  compiled. A step that compiles all of `src/` first would store the class in SC.
- Basic authentication over plain HTTP sends the password in every request. Fine for the local container; a public
  demo (VPS) needs HTTPS and the read-only user planned for Phase 6.
- `BriefingApiTest` now needs the front class installed, so run `setup_briefing.sh` before it on a new instance.
