# Phase 5 notes: sign-in and KPI evidence

## 05-02 Task 1: Basic challenge with the new role (D-47) - NOT PROVEN, stopped for the author

State at 2026-12-06 11:22 UTC after `bash scripts/setup_briefing.sh` (run twice, both `SETUP-BRIEFING-OK role=1 webapp=1 page=5649`):

- Role `BasketRiskBriefingRead`, resource `%DB_SC:R`, no granted role.
- Web application `/basketrisk`: NameSpace SC, DispatchClass BasketRisk.API.Briefing, AutheEnabled 32, Enabled 1, ServeFiles 0.
- `Security.Applications.Get` returns MatchRoles reordered:
  `:BasketRiskBriefingRead,SC_SC_API_Analytics:SC_SC_KPI_Select,SC_SC_API_RO:SC_SC_Dictionary_Select`
  (the set comparison in `SameSet` handles it).

Signed in (superuser, correct password) both routes work:

- `GET /basketrisk/index.html`: 200, bytes equal `web/index.html` (`cmp` equal).
- `GET /basketrisk/data`: 200, `Cache-Control: no-store`,
  `{"contract":1,"meta":{"state":"ok","fix":null,"today":"2026-12-11","todayText":"Fri, Dec 11, 2026","expiryWindowDays":21,"orderWindowDays":7,"orderWindowEnd":"2026-12-18"}}`

Anonymous (no credentials), both routes:

```
HTTP/1.1 401 Unauthorized
CACHE-CONTROL: no-cache
EXPIRES: Thu, 29 Oct 1998 17:04:19 GMT
PRAGMA: no-cache
CONTENT-LENGTH: 0
Content-Type: text/html; charset=utf-8
```

There is no `WWW-Authenticate` header, so a browser would show a blank page, not its password dialog.
Control: anonymous `GET /api/atelier/` (a %SYS application) answers 401 with `WWW-AUTHENTICATE: Basic`.
The same 401 without the header was seen before the role existed (research C3), so the role did not change it.

Cause, from the system log (`^%ISCLOG=3`, category Login, switched on for one anonymous request and then
removed; `^ISCLOG` killed and `^%ISCLOG` set to 0 afterwards):

```
Error <PROTECT> 206 ^%CSP.REST.1 ^|^^/external/dur/mgr/sc/data/|BasketRisk.API.Briefing.1
```

`%CSP.REST.Login` runs inside a Try; the `<PROTECT>` (no read permission on the SC database) is caught, the
catch block sets 401 and skips the line that sets `WWW-Authenticate`. So the anonymous process does NOT hold
`%DB_SC:R` at that point, although `BasketRiskBriefingRead` is an unconditional entry of MatchRoles. Open
question: either the unconditional application role is not applied to a request that has not authenticated
(password only application), or `:R` is not enough to load the dispatch class code.

Side note: the first attempt named the page route method `Page`, which overrides the `%CSP.REST` dispatcher
entry point and made every request return the page. Renamed to `Index` (Rule 1 fix in 05-02). The missing
header was not caused by that: it is the same after the rename.

Stopped as the plan says (Task 1 step 6): `%DB_SC`, `%All`, another authentication and a login form were not
tried. The author decides (D-47).
