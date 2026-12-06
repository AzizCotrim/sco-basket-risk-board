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

## 05-02 Task 1: option-1 diagnostic (D-47) - still NO Basic challenge, stopped again for the author

Author answer to the first checkpoint: option-1 (one-time diagnostic at a higher privilege, then step back to the
least privilege that gives the challenge; nothing else). 2026-12-06, same container, no restart.

| Role resource (Security.Roles.Modify, MatchRoles unchanged `:BasketRiskBriefingRead,...`) | Anonymous `GET /basketrisk/data` |
|---|---|
| `%DB_SC:RW` | `HTTP/1.1 401 Unauthorized`, no `WWW-Authenticate` |
| `%DB_SC` (stored by IRIS as `%DB_SC:`, i.e. full access) | `HTTP/1.1 401 Unauthorized`, no `WWW-Authenticate` |

Log of the anonymous request with the role at `%DB_SC` (`^%ISCLOG=3`, category Login, on for that one request):

```
Error <PROTECT> 206 ^%CSP.REST.1 ^|^^/external/dur/mgr/sc/data/|BasketRisk.API.Briefing.1
```

Identical to the run with `%DB_SC:R`. Conclusion: the permission level is NOT the cause. The unconditional
application role is not held by the request process at the point where `%CSP.REST.Login` loads the dispatch class
(the request is still unauthenticated, process user UnknownUser). `Security.Users.Get("UnknownUser")` shows an empty
`Roles` value, so nothing else gives it read access to the SC database either.

Stepped back: the role was set to `%DB_SC:R` again (`Security.Roles.Modify`), `bash scripts/setup_briefing.sh` reports
`SETUP-BRIEFING-OK role=1 webapp=1 page=5649` (role check passes, so the code state equals the committed state), and
the signed-in check still answers 200. Final privilege level of the briefing role: `%DB_SC:R` (unchanged, no wider
privilege is kept anywhere).

Logging: `^%ISCLOG` held an unread value from the first diagnostic that was killed. It is set to `0` now and `^ISCLOG`
is killed (`$data(^ISCLOG)=0`); logging stays off.

Not tried, by the author's limit: `%All`, other authentication methods, a login form, `UnknownUser` grants.

## 05-02 Task 1: option-2 pre-check, which databases UnknownUser already reaches (D-47) - stopped for the author

Author answer to the second checkpoint: option-2 (a tiny dispatch class with no data and no business rules, placed
in a database/namespace UnknownUser can already enter without any new grant, serving the anonymous 401 with
`WWW-Authenticate: Basic` and calling into SC after login). Constraint: if that cannot be done without a grant or a
change beyond that description, stop. 2026-12-06, read-only queries only; nothing was created, mapped or changed.

`Security.Users.Get("UnknownUser")`: Roles empty, Enabled 1. Anonymous reach therefore comes only from the PUBLIC
permission of database resources (`Security.Resources`):

| Resource | Public permission | Database directory | Durable? |
|---|---|---|---|
| %DB_IRISLIB | R (1) | /usr/irissys/mgr/irislib/ | no, image layer, lost when the container is recreated or upgraded |
| %DB_ENSLIB | R (1) | /usr/irissys/mgr/enslib/ | no, same |
| %DB_IRISLOCALDATA | R (1) | /external/dur/mgr/irislocaldata/ | yes (the /external mount), but an InterSystems system database written by the instance (IRIS.DAT touched at 11:41) |
| %DB_IRISTEMP | RW (3) | /external/dur/mgr/iristemp/ | cleared at every IRIS start |
| %DB_SC, %DB_USER, %DB_%DEFAULT, %DB_IRISSYS, %DB_SCSECONDARY and the rest | 0 | | |

This explains the control: `/api/atelier` (namespace %SYS) answers the Basic challenge because its dispatch class
`%Api.Atelier` lives in IRISLIB (public read). `/csp/user` (auth 96, includes unauthenticated) works for anonymous
because it carries the unconditional application role `%DB_USER` and unauthenticated access is allowed; `/basketrisk`
is password only (32), so the application role is not applied before login and the SC database stays unreadable.

Consequence for option-2: no namespace of this instance has a default database that UnknownUser can read. The only
databases UnknownUser reaches are library and system databases. A front class there would need (a) a package mapping
added to namespace SC (`Config.MapPackages`, a change of the SC namespace configuration) and (b) code stored in a system
database: IRISLIB/ENSLIB are not durable, IRISTEMP is cleared on restart, IRISLOCALDATA is durable but a system
database. A dedicated new database would need a PUBLIC read permission on its resource, which is a new grant to
UnknownUser (and everyone). None of these fits "no new grant, nothing beyond the description", so the executor did not
create anything and returned a checkpoint (author's architecture decision).
