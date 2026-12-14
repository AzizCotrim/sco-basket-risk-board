# Basket Risk Board: rules and operation

The detailed rules behind the [README](../README.md): [Humidity pipeline](#humidity-pipeline), [Zones and impact](#zones-and-impact), [Lot API](#lot-api), [Monday briefing](#monday-briefing) and [Power BI](#power-bi).

**Which instance the commands act on.** `bash scripts/bootstrap.sh` (README, "Install") already runs the setup described here on the instance of `compose.yaml`. To run a script by hand against that instance, export its container first, because the scripts otherwise target the contest template container `sco-ce-setup-sco-1`:

```bash
export SCO_CONTAINER=basket-risk-board-sco-1
```

The "Start", "Setup" and "Data setup" blocks below are the step by step path of the development stack ([development.md](development.md)).

## Humidity pipeline

One SCO issue per warehouse zone (DOCK, RECEIVING, STORAGE, PICKING) that rises from alert (relative humidity of 50% or more) to critical (60% or more) when the humidity stays high, and closes when the zone normalises. The zone humidity index is computed in Embedded Python (`BasketRisk.Humidity.Risk`); the production is `BasketRisk.Humidity.Service` -> `BasketRisk.Humidity.Process` -> `BasketRisk.Issue.Operation`. Replay mode is the default.

Each zone issue keeps, in its details (`issueData`), the highest estimated RH the zone reached while at critical level, its hour and the number of critical episodes since the replay started (the part `▸ PEAK: 72.3% on Nov 22 10:00, 3 critical episodes`, absent when the zone never reached critical). They stay on the issue after it is lowered to alert, closed or reopened, so a zone that was critical stays visible and repeated critical episodes can be investigated. The issue is written only when the zone changes level, so an open issue shows the peak as of its last level change and the zone may have reached a higher RH since. At the demo hour 2026-11-26T17:00 the DOCK issue shows a peak of 72.3 (2026-11-22T10:00) while the zone had reached 81.7 at 17:00, and the RECEIVING issue shows 61.6 (2026-11-26T15:00) against 64.0.

### Start

```bash
bash scripts/weather_up.sh                    # weather source: the weather-mock container (replay)
bash scripts/compile.sh                       # load and compile the BasketRisk classes
bash scripts/setup_zones.sh                   # zone objects, zone data, sensor readings and lot links
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).Install()'      # adds the three hosts, disabled
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).Enable(1)'      # enables them
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).Status()'       # hosts, settings, running state
```

`weather_up.sh` starts `sco-ce-setup/docker-compose.yml` together with `docker-compose.basketrisk.yml`; the first run recreates the `sco` container once (SCO data is durable and the production autostarts).

### Settings

Set in the Management Portal (Interoperability, Configure, Production) or with `BasketRisk.Setup.Production.SetSetting`.

| Host | Setting | Default |
|---|---|---|
| `BasketRisk.Humidity.Service` | Today | 2026-12-11 |
| `BasketRisk.Humidity.Service` | ReplayUntil | 2026-11-26T17:00 |
| `BasketRisk.Humidity.Service` | CallInterval (adapter) | 30 s as installed; `bootstrap.sh` sets 2 s and does not restore it |
| `BasketRisk.Humidity.Service` | LivePollSeconds | 3600 |
| `BasketRisk.Humidity.Process` | AlertThreshold | 50 |
| `BasketRisk.Humidity.Process` | CriticalThreshold | 60 |
| `BasketRisk.Humidity.Process` | ConsecutiveHours | 2 |
| `BasketRisk.Humidity.Process` | HoursToClose | 2 |
| `BasketRisk.Issue.Operation` | OrderWindowDays | 7 |
| `BasketRisk.Issue.Operation` | ExpiryWindowDays | 21 |

A lot whose expiration date is before Today plus `ExpiryWindowDays` days at 00:00 is "expiring soon" and is not good stock, a lot expiring exactly on day 21 is good, and changing the setting restarts only the Operation (the replay continues).

`ReplayUntil` (UTC hour, `YYYY-MM-DDTHH:00`, not later than 23:00 of Today; empty means the end of Today) stops the weather replay at that hour, while `Today` stays the business date for expiry, exposure and orders. The default 2026-11-26T17:00 is the hour the demo board shows: DOCK and RECEIVING critical and STORAGE at alert. To set `Today` earlier than 2026-11-26, change or clear `ReplayUntil` in the same step. `OrderWindowDays` is the "at risk this week" window: open orders requested before Today plus that many days are affected.

Changing a Service setting restarts the Service, which restarts the replay from 2026-11-20 and deletes only the `BasketRisk-humidity-*` issues; issues that are not ours are never touched. For a demo, a faster CallInterval shows DOCK going alert -> critical -> closed within minutes, for example:

```bash
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).SetSetting("BasketRisk.Humidity.Service","CallInterval",1,"Adapter")'
```

Set it back the same way (2 on a `bootstrap.sh` install, 30 where it was never changed).

Several settings of one host change at once, with one save and one restart of the Service, through `SetSettings` and a list of `$lb(target, name, value)`, for example:

```bash
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).SetSettings("BasketRisk.Humidity.Service",$lb($lb("Adapter","CallInterval",1),$lb("Host","ReplayUntil","2026-11-26T23:00")))'
```

The update prints `@@APPLY-OK`, or `@@APPLY-ERROR` with the Ensemble error text and the pending reason, and is not retried.

### Replay and live

```bash
BASKETRISK_WEATHER_URL=https://api.open-meteo.com bash scripts/weather_up.sh   # live Open-Meteo forecast
bash scripts/weather_up.sh                                                      # back to replay
```

Both commands recreate the `sco` container while SCO data persists, and the Service restarts with the new source. The Service logs `mode=replay host=weather-mock` or `mode=live host=api.open-meteo.com` at start.

These two commands act on the development stack. `compose.yaml` passes the same `BASKETRISK_WEATHER_URL` variable to its `sco` container; live weather on that install has not been run, and `bootstrap.sh` stops at its board step in live mode because there is no answer key for it.

In live mode the Service polls at its first cycle in every new UTC hour. `LivePollSeconds` only spaces repeated polls of an hour that was already evaluated. A failed weather fetch or send is retried at the next cycle.

For what happens when the server clock is set back, see the "A clock set back" rule of the Humidity board under "Lot API".

### Check

After `bootstrap.sh` the replay runs at a `CallInterval` of 2 s and the board is complete at the default `ReplayUntil`, so the check needs no setting change:

```bash
export SCO_CONTAINER=basket-risk-board-sco-1
bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900     # the default ReplayUntil
```

To replay to the end of Today, clear `ReplayUntil` (this restarts the replay) and check without `--until`. Nothing puts the default back by itself, and the Lot API and briefing checks expect the default board, so the last two commands restore it (another restart of the replay):

```bash
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).SetSetting("BasketRisk.Humidity.Service","ReplayUntil","")'
bash scripts/check_humidity.sh --today 2026-12-11 --wait 1800
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).SetSetting("BasketRisk.Humidity.Service","ReplayUntil","2026-11-26T17:00")'
bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --wait 900
```

Compares the running production with the answer key `data/humidity-expected.json` (requests received, zone state, one issue per zone, status and severity, and the peak RH, peak hour and critical episode count of every request, zone and issue) and prints `CHECK-HUMIDITY-OK` or the differences. For a still-open issue the expected peak and episode count are those of the zone's last level change, not the zone's current peak. `--until` names the `ReplayUntil` hour of the Service; the pair (Today, until) must be a run of the answer key. The check also compares the impact on every issue with the zone key `data/zone-expected.json` (exposed lots, units, affected orders and the impacted object) and enforces the SCO limits of 128 characters for the description and 512 for `issueData`. The details name hours without the year, so an issue's peak hour is compared as month, day and hour. `--wait` is the longest the check waits for the replay. At 2 s per simulated hour the default board takes about 5.5 minutes and the full replay about 18 minutes (estimated from the first figure); at 30 s a full replay takes more than four hours. `--report FILE` checks a saved `Report()` output instead of the running production.

### What the data is

- **Replay.** The replay is Open-Meteo archive weather of 2025-11-20 to 2025-12-11 for the CrunchCo warehouse, replayed with its dates moved to 2026 (2026-11-20 to 2026-12-11).
- **Synthetic zone values.** The zone temperatures, base dew points and draft factors in `data/zones.csv` are final synthetic values, and the thresholds are the project author's decisions.
- **Synthetic item placement and readings.** Which zone holds each item is a fixed synthetic table (`data/item-zones.csv`); the lot to zone link is computed from it at setup. The hourly zone temperatures are generated by `scripts/gen_sensor_readings.py`, which is deterministic and writes a file that is not committed (`data/sensor-readings.csv`).
- **Real weather.** The replayed weather in `data/weather-replay.json` is real Open-Meteo data, the one exception to the rule that the project's own data is synthetic and generated.
- **Zone temperature by mode.** Replay uses the hourly readings; live mode has no readings and uses the constant zone temperatures of `data/zones.csv`.
- **Live mode** is opt-in and not deterministic: it reads the current forecast, so two runs differ. The phase and the demo default to replay.
- **Open-Meteo** is used without an API key under its free, non-commercial terms (https://open-meteo.com/en/terms).

## Zones and impact

**Zones.** The four zones (DOCK, RECEIVING, STORAGE, PICKING) are defined in `data/zones.csv` (temperature, base dew point, draft factor, exposure rank) and loaded into the SCO custom object `BasketRiskZone`. Each item has a home zone in the fixed table `data/item-zones.csv`.

**Overflow rule.** For each soft item the lots are ordered by expiration date, then uid. The first 5 (`softLotSlots` on the STORAGE row) stay in STORAGE and every later lot goes to DOCK for lack of space in the December peak. A lot with zero quantity still takes a slot. The lot to zone link is computed at setup from the loaded lots and stored in the custom object `BasketRiskLotZone`.

**Exposure.** Only the five soft items (PART001, PART003, PART004, PART005, PART006) are exposed to humidity. A lot is exposed when it is in the zone, has stock and is not expired at Today.

**Impact.** The baskets at risk are those that use the item of an exposed lot, according to the bill of materials (`BOM.csv`). An affected order is an open store order (status `Open`) with a line of such a basket, requested before Today + 7 days. The window has no lower bound, so overdue orders are included. Totals count each order once, even when it holds several affected baskets. `BasketRisk.Humidity.Impact` computes the full chain (lots, baskets, orders, stores) on demand.

**On the issue.** The description of a zone issue is a headline: `<zone> <rh>% <level>: <n> lots, <n> baskets, <n> orders`, or `no exposed soft lots`. Its `issueData`, the Details in the Workbench, is one line of labelled parts, each starting with `▸` because the Workbench shows the field as a single paragraph: level, RH and since when (`STATUS`); the peak once the zone reached critical (`PEAK`); the exposed lots and units (`EXPOSED`) and the orders at risk (`ORDERS AT RISK`); each basket with its number of affected orders (`BASKETS`; the issue holds the number only, not a list of the orders); each store with its order count and earliest requested date (`STORES`). The zone is named by the headline only. For example: `▸ STATUS: critical, 62.4% RH since Nov 25 19:00 UTC (checked Nov 26 06:00) ▸ PEAK: 72.3% on Nov 22 10:00, 3 critical episodes ▸ EXPOSED: 15 lots, 11,563 units ▸ ORDERS AT RISK: 29 ▸ BASKETS (orders): ...`. Times are UTC. When all of that does not fit in 512 characters, store rows and then basket rows are left out and counted in a last part, `▸ NOT LISTED: N`. The issue is written when the zone changes level, so an open issue shows the values as of its last change. The impacted object of a new issue is the zone's earliest-expiring exposed lot, or the zone itself when it has none.

**Data setup.** With the SCO container running and the CrunchCo data loaded:

```bash
bash scripts/compile.sh       # load and compile the BasketRisk classes
bash scripts/setup_zones.sh   # zone data, sensor readings and lot links
```

`setup_zones.sh` generates the sensor readings, creates the three custom objects (`BasketRiskZone`, `BasketRiskSensorReading`, `BasketRiskLotZone`) if they are missing and reloads only these BasketRisk tables, so it can be rerun. It ends with `SETUP-ZONES-OK zones=4 readings=2112 lotzones=120`.

**One link row per lot.** Each lot needs exactly one zone link row. The Lot API refuses a lot with stock that has more than one: it answers 500 and writes the detail to the application error log. The humidity pipeline does not refuse it, which is a known limitation: the humidity issue of a zone counts such a soft lot once per link row, and a lot linked to two zones appears in the issues of both zones. Rerunning `setup_zones.sh` rebuilds one row per lot.

**Synthetic data.** The zones, the item placement and the hourly zone sensor readings are synthetic data made for this project.

## Lot API

Sam asks two questions: which lot of an item should be used next, and how many of a gift basket can be packed today. Both answers apply the expiry rules and the open humidity issues: the next-lot answer flags a soft lot whose zone has an open issue, and the packable count leaves it out and lists it.

### Setup

With the SCO container running, the CrunchCo data loaded, the humidity pipeline started (see "Start" above) and the lot to zone link built (`scripts/setup_zones.sh`):

```bash
bash scripts/compile.sh       # load and compile the BasketRisk classes
bash scripts/setup_lots.sh    # sign-in class, API documentation, web application
```

It ends with `SETUP-LOTS-OK docs=<SC|IRISLOCALDATA> front=1 files=<n> webapp=1 upgraded=<0|1>` and can be rerun. On an instance set up before the API documentation existed, it switches the dispatch class of the web application from `BasketRisk.API.Lots` to `BasketRiskFront.Lots` once and prints an `@@WEBAPP-UPGRADED` line; any other difference in the application is an error and nothing is rewritten. Between `compile.sh` and the end of `setup_lots.sh` the Lot API of such an instance answers 404 or 500, so run the two together. The base URL is `http://localhost:52773/api/SC/basketrisk/v1`. The application uses password authentication (no anonymous access), offers GET only and changes no data.

**What the sign-in changes in IRIS.** A browser only shows its password dialog when the dispatch class can be read before the login, so the dispatch class `BasketRiskFront.Lots` sits in the package `BasketRiskFront`, which `scripts/setup_lots.sh` maps from namespace `SC` to the system database `IRISLOCALDATA`, the same mapping the Monday briefing uses (see "What the sign-in changes in IRIS" under "Monday briefing"). The class has the two routes, calls the methods of `BasketRisk.API.Lots` and holds no data and no business rule. The documentation classes (`BasketRisk.Docs`) stay in the `SC` database: an anonymous request still gets the 401 with the Basic challenge. No user or role gets a new permission. One thing changes for a client: an anonymous `OPTIONS` request now answers 200 instead of 401, as it does for the briefing. Because the code sits in a system database, rerun the setup after an IRIS upgrade or a change of the durable data directory.

### API documentation

The Lot API documents itself. With the Lot API set up, open `http://localhost:52773/api/SC/basketrisk/v1/docs` in a browser. It asks for the same login as the API (`superuser` and `SYS` in the local development container) and shows Swagger UI with the two GET operations, `/lots/next` and `/baskets/{id}/packable`, with the `item` and `id` parameters and the response schemas. "Try it out" runs GET only, with the login the browser already holds, so there is no second dialog. The specification behind the page is served at `/docs/openapi.json`. It is generated from the routes of the class, with the details of the two Lot operations taken from `docs/openapi.json`, and its server URL is the application path the request came to. Nothing is anonymous: the page, its script, the files and the specification answer 401 with the Basic challenge without a login.

The page files are a vendored copy of Swagger UI, unmodified and pinned by checksum (see [web/swagger-ui/README.md](../web/swagger-ui/README.md)). They are served by this server, and the page calls no other host, so it works offline.

**For your own REST class.** Change `Extends %CSP.REST` to `Extends BasketRisk.Docs.REST`. The class then answers `GET /docs` below its application path with no route in its `UrlMap`; the component is generic and holds nothing of this project.

- `Parameter DOCSPATH = "/docs"` is where the documentation answers. Set another path when the class already owns `/docs`, or set it empty to switch the documentation off.
- Without anything else, the specification is generated from the `UrlMap`: one operation per route, with the path parameters. Override the class method `DocsSpecFile()` to return the full file name of a hand-written OpenAPI file; each operation in it with the same path and method as a route replaces the generated one, with query parameters, descriptions and response schemas, and its `info` and `components` are used. Paths that only the file has are not added. The Lot API does this with `docs/openapi.json`, which `scripts/setup_lots.sh` copies into the data directory.
- A class that overrides `OnPreDispatch` must call `##super`, or the documentation stops answering.

**Prerequisites for a class of your own.**

1. The component is installed in namespace `SC` only, by `scripts/setup_lots.sh` or by the IPM module (its step `apidocs`). Nothing in this project installs it in another namespace.
2. The page files are installed once per instance, into `<data directory>basketrisk-docs/swagger-ui/`, by that same setup. Every class on the instance uses them, so the Lot API setup (or the IPM module) must have run on the instance.
3. A browser shows its password dialog only when the dispatch class can be read before the login. On SCO that is the `IRISLOCALDATA` mapping the Lot API and the briefing use (see "What the sign-in changes in IRIS" above). The documentation classes did not need it: a request that has not signed in is answered from the dispatch class alone. Otherwise an anonymous request gets 401 without the challenge, so a browser shows an error page instead of the dialog, while a client that sends the login with its first request (`curl -u`, a scanner) works.

This was tried on a throwaway class, not only on the Lot API. A class stored in `SC` with one GET route, no hand-written specification and nothing else changed than its `Extends` line got the page, a generated specification with the route and its path parameter, and the byte-exact script files. Its anonymous request got 401 with no Basic challenge, which is prerequisite 3.

**Limits.**

- `Forward` entries of a `UrlMap` are not expanded in the generated specification.
- Without a hand-written specification there are no query parameters and no response schemas, only what the `UrlMap` says.
- "Try it out" is limited to GET.

**Warning.** The documentation is as public as the application it belongs to. `%CSP.REST` never runs the hook before the login, so on an application that requires a login the page needs it too; on an application that allows unauthenticated access, `/docs` is open to everyone. Set `DOCSPATH` to empty there.

### Rules

- **Today** is the `Today` setting of `BasketRisk.Humidity.Service` (default 2026-12-11); there is no date parameter. The expiry window is the `ExpiryWindowDays` setting of `BasketRisk.Issue.Operation` (default 21).
- **Expiry.** A lot is expired when it expires before Today at 00:00, and expiring soon when it expires before Today plus the window at 00:00. A lot expiring on day 21 (2027-01-01 with the defaults) is good. Only lots with stock count; reserved quantities and open sales orders are not subtracted.
- **Held.** A lot of a soft item (PART001, PART003, PART004, PART005, PART006) is held when its zone has a humidity issue that is not closed, at any level. Other items in the same zone are not held. Closing the zone's issue in the Workbench releases its lots, because the API reads the issue status on every request. The pipeline writes an issue only when the zone changes level, so after a manual close the lots stay good until the next level change, even if the zone is still humid.
- **Humidity board.** Both answers carry `humidityBoard` with `complete` and `lastHour`, the last hour the humidity pipeline evaluated (UTC, written without a zone suffix; `null` when it never ran).
  - **Replay.** The board is complete only when the replay reached its stop hour with no action pending.
  - **Live.** The board is complete only once at least `ConsecutiveHours` samples (default 2) were evaluated since the humidity Service started and the last one left nothing pending. So after every live start it stays incomplete until `ConsecutiveHours` - 1 more UTC hours have begun and been polled: with the default 2, until the first poll of the next UTC hour. A poll that finds the same hour again does not count.
  - **A sample that fails.** A failed send, or a sample in which a zone could not be evaluated, keeps the board incomplete. In replay this lasts at least until that hour is evaluated again, because the replay does not move past it. In live mode, once the clock has moved on to a later hour, the count starts again, so the board is complete again only after `ConsecutiveHours` new evaluated samples.
  - **A live hour with no sample.** An hour in which no sample was sent (every weather fetch of the hour failed, or the weather answer did not contain it, or the Service ran no cycle in it) also starts the count again at the next sample sent. While weather fetches keep failing the board keeps its last saved value, so a weather outage alone does not turn `complete` to `false`; `lastHour` shows how old that value is. Each time the count starts again in live mode, after a failed or skipped hour, the Service writes one warning to the Event Log that names the hour sent and the hour passed over.
  - **A Service that is not running.** A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, `complete: true` included, until the next start. In live mode `lastHour` shows how old that value is. In replay `lastHour` is a replayed hour, and a finished replay shows the same value whether the Service runs or not, so check the host with `BasketRisk.Setup.Production.Status()` (the `@@JOB` and `@@RUNNING` lines).
  - **A clock set back.** In live mode, the server clock can be set back to an hour before the last sent hour. The last sent hour is the last hour the Service tried to send to be evaluated, answered or not. The last sent hour can differ from `lastHour`, for example it is later when an answered run goes on and the next answer is lost or says a zone could not be evaluated. The rule still uses it, because that hour may have been evaluated, in full or in part. While the clock stays before the last sent hour, the Service sends and counts nothing, and writes a warning to the Event Log in every cycle. The warning names the clock hour and the last sent hour. The Service also saves the board incomplete. The board stays incomplete until the clock reaches the last sent hour again and a sample is answered (that hour again when its answer was lost or a zone was not evaluated, the next hour when it was answered; then the **Live** rule above decides again), or until the humidity Service restarts (then the **Live** rule applies from the start). So a clock that ran ahead and is corrected back keeps the board incomplete at least until it reaches the last sent hour again.
  - **Two reads.** Each answer reads the board before and after the humidity issues. It says `complete: false` when the board changed in between, so ask again.
  - **After a live start.** A zone that was humid before is held again only once it has been humid for `ConsecutiveHours` hours in a row after the start; until then its soft lots can read as good even with `complete: true`, and a zone that flickers around the threshold can stay that way for as long as it flickers.
  - **Rebuild window.** Every start of the humidity Service (a host or container restart, or a change of `Today` or `ReplayUntil`, which restarts the replay) removes the humidity issues with its first sample, and the following samples rebuild them hour by hour. Until the board is complete, a zone not evaluated again holds nothing, so its soft lots read as good and `packable` can be too high. During that window `complete` is `false` and the packable `summary` ends with `(humidity board incomplete: check again before shipping)`; right after a start, `lastHour` still shows the hour saved by the previous run, until the first sample of the new run is answered. In replay, rebuilding up to the default `ReplayUntil` took about 5.5 minutes at a `CallInterval` of 2 s (measured on two restarts) and takes about 81 minutes at the default 30 s (162 cycles of about 30 s).
- **Next lot.** `GET /lots/next?item=` returns the lot that expires first (FEFO: expiration date, then uid) among those that pass the expiry rules. A held lot is not skipped: it is returned and flagged with `zoneIssue` (zone and level). `skipped` lists the lots with stock that are expired or expiring soon. An item with no good lot answers 200 with `lot: null` and a `reason`.
- **Packable.** `GET /baskets/{id}/packable` counts good stock only (not expired, not expiring soon, not held), taken across lots in FEFO order. Each component shows its used lots and its excluded lots with a reason (`expired`, `expiringSoon` or `humidityIssue`), `limitingComponents` names what caps the count and `summary` says it in one sentence. `packableIncludingHeld` is the count if the lots held only by humidity were released after inspection, and `heldLots` lists them.
- **Each basket is computed on its own** against all good stock, so the basket numbers do not add up: PART016, for example, is a component of all 8 baskets.
- **Errors** are JSON `{error, message}`: 400 when `item` is missing or empty, 404 for an item that is not a basket component with a product record or a basket without a bill of materials, 503 when a soft lot with stock has no zone link (run `scripts/setup_zones.sh`; stock is never called good without knowing the zone of a soft lot), and 500 for an internal failure. A request without valid credentials answers 401 with an empty body.

### Try it

The outputs below are from the demo board: replay complete at the default `ReplayUntil`, DOCK and RECEIVING critical and STORAGE at alert. The login is the local development default.

Which Gingerbread Cookies lot is next? A 70-unit lot in STORAGE, flagged because STORAGE has an open alert (the command prints the `lot` of the answer, a short form of `skipped` and `humidityBoard`):

```bash
curl -s -u superuser:SYS 'http://localhost:52773/api/SC/basketrisk/v1/lots/next?item=PART004' | python3 -c 'import json,sys; b=json.load(sys.stdin); print(json.dumps(b["lot"], indent=2)); print("skipped:", ", ".join("%s %s (%s)" % (s["expirationDate"][:10], s["quantity"], s["reason"]) for s in b["skipped"])); print("humidityBoard:", json.dumps(b["humidityBoard"]))'
```

```
{
  "uid": "d205327a-20e4-4eb7-a7a7-1fb601614e7a",
  "item": "PART004",
  "name": "Gingerbread Cookies (10 ct)",
  "quantity": 70,
  "expirationDate": "2027-01-01 11:05:00",
  "daysToExpiry": 21,
  "zone": "STORAGE",
  "zoneIssue": {
    "zone": "STORAGE",
    "level": "alert"
  }
}
skipped: 2026-11-30 320 (expired), 2026-12-15 30 (expiringSoon), 2026-12-20 30 (expiringSoon), 2026-12-24 30 (expiringSoon)
humidityBoard: {"complete": true, "lastHour": "2026-11-26T17:00"}
```

How many Peppermint Lovers Baskets can be packed today?

```bash
curl -s -u superuser:SYS 'http://localhost:52773/api/SC/basketrisk/v1/baskets/PROD002/packable' | python3 -c 'import json,sys; b=json.load(sys.stdin); print(b["summary"]); print("packable:", b["packable"], " packableIncludingHeld:", b["packableIncludingHeld"]); print("humidityBoard:", json.dumps(b["humidityBoard"]))'
```

```
PROD002: 0 packable today, limited by PART001; 35 if lots held in STORAGE/DOCK are cleared
packable: 0  packableIncludingHeld: 35
humidityBoard: {"complete": true, "lastHour": "2026-11-26T17:00"}
```

A basket that does not exist (the body, then the HTTP status):

```bash
curl -s -u superuser:SYS -w '\n%{http_code}\n' 'http://localhost:52773/api/SC/basketrisk/v1/baskets/PROD999/packable'
```

```
{"error":"notFound","message":"basket has no bill of materials"}
404
```

Without credentials (the HTTP status only):

```bash
curl -s -o /dev/null -w '%{http_code}\n' 'http://localhost:52773/api/SC/basketrisk/v1/lots/next?item=PART004'
```

```
401
```

### Check

```bash
bash scripts/check_lots.sh
```

```
CHECK-LOTS-OK cases=13
```

The 13 lot queries and their expected answers are in `data/lot-expected.json`, written by `scripts/lot_oracle.py` from a raw table dump. The expected lots and counts were first committed before the lot code existed; the `humidityBoard` fields were added later by regenerating the file with the same script, before the answers carried them. The check confirms that a fresh dump still gives that key, then compares it with the service classes (all 13 cases), with REST (the 11 cases that apply to the demo board; the other 2 assume no open issue and run through the service classes only) and with independent SQL (next lot, the item without a good lot, `packable` and `packableIncludingHeld`, the unknown item and basket, the zones held by the issues, and the saved board row of the humidity Service), and that both endpoints answer 401 without credentials and for an unknown user. `humidityBoard` is compared in every body of the service classes and REST. It only reads.

It needs docker, curl and python3 on the host and the demo board described above, with a complete humidity board; on any other board it stops with `CHECK-LOTS-PRECONDITION` (exit 2). Mismatches print `CHECK-LOTS-FAIL` and one `DIFF` line each (exit 1). `BASKETRISK_API_USER` and `BASKETRISK_API_PASSWORD` replace the default login.

The documentation page has its own check, which only reads (one POST that must be refused):

```bash
bash scripts/check_docs.sh
```

```
CHECK-DOCS-OK base=http://localhost:52773/api/SC/basketrisk/v1 checks=17
```

It confirms from outside that the page, its script and its files are served (the Swagger UI files byte for byte), that the specification is OpenAPI 3.0.3 with exactly the two Lot paths, that page, specification, files and both endpoints answer 401 with the Basic challenge without a login, and that a POST on `/docs` is refused. `--render` adds a headless-browser check that the page draws the two operations (`checks=18`; with no browser on the machine it prints `render SKIP no browser` and still passes), and `--base URL` points it at another instance. A failure prints `CHECK-DOCS-FAIL <first failed check>` (exit 1); a server that does not answer exits 2.

The two endpoints are described in [openapi.json](openapi.json) (OpenAPI 3.0.3).

## Monday briefing

One page for Sam on a Monday morning: four KPI cards, the state of the humidity board and the suppliers to chase. It is served by IRIS at `/basketrisk`, offers GET only and changes no data.

### Setup

With the SCO container running, the CrunchCo data loaded, the humidity pipeline started (see "Start" above) and the lot to zone link built (`scripts/setup_zones.sh`):

```bash
bash scripts/compile.sh          # load and compile the BasketRisk classes
bash scripts/setup_briefing.sh   # role, sign-in class, web application, page, supplier KPI, cube and Power BI views
```

It ends with `SETUP-BRIEFING-OK role=1 front=1 webapp=1 page=<bytes> kpi=1 cube=<facts> views=<views created>` and can be rerun. Rerun it after a change to `web/index.html`, which installs the page again.

### Open

The address is `http://localhost:52773/basketrisk/index.html`; the page reads its figures from `http://localhost:52773/basketrisk/data`. The application uses password authentication (no anonymous access).

Open the address in a browser: a request without credentials answers 401 with an empty body and a `WWW-Authenticate: Basic` challenge, so the browser asks for a user name and password. With the local development container these are `superuser` and `SYS`. From the command line:

```bash
curl -s -u superuser:SYS http://localhost:52773/basketrisk/data
curl -s -u superuser:SYS http://localhost:52773/basketrisk/index.html
```

To look at the page with sample figures and no IRIS, use "Preview states" below. Both routes are described in [openapi.json](openapi.json).

**What the sign-in changes in IRIS.** The challenge is sent before the login, when the `SC` database cannot be read, so the dispatch class of `/basketrisk` cannot live there. `scripts/setup_briefing.sh` maps the package `BasketRiskFront` of namespace `SC` to the system database `IRISLOCALDATA`, whose public permission is read, and compiles one class into it: `src/BasketRiskFront/Briefing.cls`, two routes that call `BasketRisk.API.Briefing`, with no data and no business rule. No user or role gets a new permission. `scripts/compile.sh` leaves that class out, because it must be compiled after the mapping exists. Because the code sits in a system database, rerun the setup after an IRIS upgrade or a change of the durable data directory.

### What it shows

| Block | What it says |
|---|---|
| This week | Four sentences written by the server, at the top of the page: the baskets that cannot be packed today, the supplier with the most overdue POs, the item with the most expiring units and the open issues. Ties are all named. They give figures, no advice. |
| Supplier on-time delivery | Share of delivered shipments on time, with the worst supplier or suppliers. All delivered history, against the committed date (8-hour tolerance). |
| Late supplier POs | Overdue POs and promised late POs, with their units. Supplier shipments in transit. Overdue: committed day before today. Promised late: committed day after requested day. A PO can be in both numbers, so they are not added. |
| Expiring stock | Share of units in stock that expire inside the window, with the expired units apart and the items behind the figure. Share of all units in stock. Window starts today. |
| Open issues | SCO issues with any status other than closed, with the baskets that use components held in each humidity zone. |
| Humidity board | The last hour the humidity pipeline evaluated. A banner appears when the board is incomplete or cannot be read: check again before shipping. |
| Who to chase | Every supplier with its overdue and promised late POs and its on-time delivery: most overdue POs first, then most promised late, then supplier code. |

The Basket Risk Board has one row per gift basket: packable today (and the count if the lots held by humidity are cleared), store orders at risk (open, requested before Today + OrderWindowDays, overdue included), late supplier POs of its components (distinct POs and units, each unit once), expiring units of its components, the supplier of its components with the lowest on-time delivery, and units held by humidity. By default the baskets with the fewest packable today come first, then those with the most store orders at risk. Each basket is counted on its own against all good stock, so the basket numbers do not add up.

Show details opens a basket row in place: the packable summary, the components with the lots to use, the lots held by humidity, every late supplier PO of its components, the suppliers of those components and the stores with orders at risk. Several rows can be open, and they stay open after Refresh briefing. Nothing in the detail links out of the page.

Each card has a button that points the board at its baskets, in the order the server sends. Supplier on-time delivery orders all baskets by their worst supplier, lowest first, and lists every supplier of each basket. Late supplier POs, Expiring stock and Open issues narrow the board to the baskets with late POs (most late units first), with expiring components (most units first) and with components held by humidity (most units first). Expiring stock and Open issues also open a detail panel. Show all baskets restores the default board.

- **Late delivery** means delivered more than 8 hours after the committed arrival: the `actualVsCommittedDelivery` dimension of the supply shipment cube. The on-time figures come from the SCO Business KPI `BasketRiskSupplierLate` over that cube.
- **Supplier status** compares the exact late share with two thresholds: warning above 40%, watching above 35%, otherwise below watching.
- **A failure is never a figure.** A block that cannot be read says Unavailable with what to do, and a block whose source table has no rows says No data loaded. The other blocks stay.
- **Loading.** The page loads when it opens and on Refresh briefing, with no timer.

### Settings

The briefing reads the same settings of the running production as the Lot API, on every request; there is no date parameter.

| Setting | Host | Default |
|---|---|---|
| Today | `BasketRisk.Humidity.Service` | 2026-12-11 |
| ExpiryWindowDays | `BasketRisk.Issue.Operation` | 21 |
| OrderWindowDays | `BasketRisk.Issue.Operation` | 7 |

### Check

```bash
bash scripts/check_briefing.sh
```

It prints `CHECK-BRIEFING-OK sections=<data paths compared> checks=<checks run>`. It compares the answer key `data/briefing-expected.json` (written by `scripts/briefing_oracle.py` from a raw table dump) with the service classes, REST, the SCO KPI values endpoint and independent SQL, confirms that a fresh dump still gives that key, that both routes refuse a request without a valid login, that the served page is `web/index.html`, that [openapi.json](openapi.json) lists the body and that the `BasketRisk_BI` SQL views Power BI imports give the rows of the key. It only reads.

It needs docker and python3 on the host and the demo board of the Lot API: replay complete at the default `ReplayUntil`. On any other board it stops with one `CHECK-BRIEFING-PRECONDITION` line (exit 2); after a container restart, wait for the replay to finish. Mismatches print `CHECK-BRIEFING-FAIL` and `DIFF` lines (exit 1). `--only` runs some of the checks, and `BASKETRISK_API_USER` and `BASKETRISK_API_PASSWORD` replace the default login.

### Preview states

A local server shows the page with fixture data built from the answer key, so each state can be seen without changing anything in IRIS. It listens on `127.0.0.1` only and never calls IRIS.

```bash
python3 -I scripts/preview_briefing.py --state unavailable
```

Then open http://127.0.0.1:8765/index.html. The states are `ok`, `unavailable`, `nodata`, `incomplete`, `unreadable`, `notoday`, `empty`, `http401` and `fail`.

## Power BI

The external BI report reads the CrunchCo data in namespace `SC` through the IRIS ODBC driver on Windows. No `.pbix` file is stored in the repo (it would carry CrunchCo data). The repo holds the report as a template without data, [`powerbi/basket-risk-board.pbit`](../powerbi/basket-risk-board.pbit), and the steps below to build it.

### Connect

The first Power BI action only proves the connection: import `SC_Data.Supplier` (6 rows). Do this on Windows with the SCO container running.

1. Install Power BI Desktop (Microsoft Store or the Microsoft download).
2. Install the InterSystems IRIS ODBC35 x64 driver: the WRC distribution, or the courtesy copy `ODBC/windows/ODBC-2026.2.0.221.0-win_x64.exe` from [intersystems-community/iris-driver-distribution](https://github.com/intersystems-community/iris-driver-distribution), which comes without commitment from InterSystems. Prefer the WRC distribution.
3. In Power BI Desktop: Get Data, More, `InterSystems Health Insight`.
4. Enter host `localhost`, port `1972`, namespace `SC`.
5. Choose Basic authentication and sign in with the local development login (user `superuser`, password `SYS`, see [development.md](development.md)).
6. Choose Import mode.
7. In the navigator select `SC_Data.Supplier` and Load. It loads 6 rows (SUP-0001 to SUP-0006).

Keep the test report unsaved, or save it outside this repository folder.

If it fails:

- The connector is missing or fails: use Get Data, ODBC, with the same driver and a connection string for `localhost:1972`, namespace `SC`.
- The error names a driver or server version mismatch: install a 2026.1 driver from the WRC; the server image is 2026.1.
- A license error appears while loading several tables: in Power BI Desktop, File, Options and settings, Options, Data Load, turn off parallel loading of tables. If it still appears, load the tables one at a time.
- The connection times out: from Windows PowerShell, `(Test-NetConnection -ComputerName localhost -Port 1972).TcpTestSucceeded` must print `True`.

### Build the report

One page that answers which supplier to chase: click a supplier and see its late POs and the baskets they affect. It imports four SQL views that already carry the rules of the briefing page, so the report computes none of them again. The views are created by `bash scripts/setup_briefing.sh` (see "Monday briefing"). Menu names below are those of Power BI Desktop in English.

**Load and model**

1. Connect as above, in Import mode. In the navigator select the four views of schema `BasketRisk_BI`: `Context`, `SupplierRanking`, `LatePOLine` and `SupplierBasket`. Load.
2. In the Data pane rename the four tables, if needed, to exactly `Context`, `SupplierRanking`, `LatePOLine` and `SupplierBasket`.
3. In Model view keep exactly two relationships, each one-to-many, active, single cross-filter direction: `SupplierRanking[supplier]` to `LatePOLine[supplier]`, and `SupplierRanking[supplier]` to `SupplierBasket[supplier]`. Delete any other relationship Power BI created by itself.
4. Keep the imported data types. `onTimePct` and `nextDate` are text on purpose: do not turn `onTimePct` into a number (a locale with a decimal comma reads `67.0` as 670).
5. Set Summarization to Don't summarize on every numeric and date column: `businessToday`, `watching`, `warning`, `overduePos`, `promisedLatePos`, `delivered`, `lateDelivered`, `chaseRank`, `units`, `requested`, `committed`, `overdue`, `promisedLate`, `lateUnits`, `latePos`.
6. Select `SupplierRanking[name]`, then Sort by column, `chaseRank`.
7. Set the format of `Context[businessToday]`, `LatePOLine[requested]` and `LatePOLine[committed]` to `mmm d, yyyy` (Column tools, Format). `nextDate` is text and stays as the view sends it.
8. Add two measures to `SupplierRanking`. They only turn the status computed by the view into the colours of the briefing page; a blank status gets no colour.

```
OnTime ink = SWITCH(SELECTEDVALUE(SupplierRanking[status]), "warning", "#991B1B", "watching", "#78350F", "below", "#374151")
OnTime background = SWITCH(SELECTEDVALUE(SupplierRanking[status]), "warning", "#FEE2E2", "watching", "#FEF3C7", "below", "#F3F4F6")
```

**Page**

One page only, with no slicer, on a 1600 x 900 canvas (Format page, Canvas settings, Type Custom). Set the font to Segoe UI (View, Themes, Customize current theme, Text). Add a text box with the page title `Which supplier to chase`, and next to it a card with `Context[businessToday]`, renamed `Business today`.

Build the three visuals as tables and give each its title (Format visual, General, Title). Column names in the second column are the headers to show (Rename for this visual). Add date fields as the field itself, not as a date hierarchy. Turn totals off on all three tables (Format visual, Visual, Totals).

| Table title | Field = header, in this order | Place and order |
|---|---|---|
| `Supplier ranking` | `SupplierRanking[name]` = supplier, `overduePos` = overdue POs, `promisedLatePos` = promised late POs, `onTimePct` = % on time, `status` = status | Top left. Sort ascending by the supplier column, which follows `chaseRank` |
| `Late POs` | `LatePOLine[po]` = PO, `SupplierRanking[name]` = supplier, `LatePOLine[itemName]` = item, `item` = item code, `units` = units, `requested` = requested date, `committed` = committed date, `overdue` = overdue, `promisedLate` = promised late (the two flags read 1 or 0) | Full width below the other two tables. Power BI default order |
| `Affected baskets` | `SupplierBasket[basketName]` = basket, `basket` = basket code, `lateUnits` = units on late POs, `nextDate` = next date, `SupplierRanking[name]` = supplier | Top right. Power BI default order. With no supplier selected it has one row per supplier and basket; the supplier column keeps those rows apart |

Colour the `% on time` column of `Supplier ranking`: open the column menu, Conditional formatting, Background color, Format style Field value, based on `OnTime background`; then Font color the same way with `OnTime ink`. The result, with no green:

| status | Text | Background |
|---|---|---|
| `warning` | `#991B1B` | `#FEE2E2` |
| `watching` | `#78350F` | `#FEF3C7` |
| `below` | `#374151` | `#F3F4F6` |
| blank | no colour | no colour |

Leave the default interaction between visuals: clicking a supplier in `Supplier ranking` filters `Late POs` and `Affected baskets`, and clicking it again clears the filter.

### Export the template

1. Clear every selection and every filter, so that no data value is saved with the report. A supplier left selected is saved inside the template.
2. File, Export, Power BI template. Save it as `powerbi/basket-risk-board.pbit`.
3. Never save a `.pbix` inside this repository folder: it holds the data. `.gitignore` ignores `*.pbix`.

### What the import shows

- The figures are those of the last import; Refresh reads the views again.
- A table keeps its title when a filter leaves it with no row.
- A `0` is a value read by a successful import. Loading and import errors are Power BI's own messages.
- Next date reads `none` when no shipment in transit of that supplier carrying a component of the basket is committed for today or later.
- A blank `% on time` means the supplier has no delivered shipment. It is not 0% and it has no colour.
- Long tables scroll inside their visual.

### Screenshots

The template is [`powerbi/basket-risk-board.pbit`](../powerbi/basket-risk-board.pbit). It holds no data: open it in Power BI Desktop and sign in as in "Connect" to import the four views from `localhost:1972`, namespace `SC`.

The two images were taken by the author in a Power BI Desktop that is not fully in English: the filter buttons read "Filtrar (0)" (Portuguese). The second one also shows selection handles around the supplier table.

No supplier selected ([`supplier-ranking.png`](../powerbi/screenshots/supplier-ranking.png)):

![Which supplier to chase: supplier ranking, affected baskets and late POs, no supplier selected](../powerbi/screenshots/supplier-ranking.png)

Cocoa Ridge Chocolatiers selected, which filters the baskets and the late POs ([`supplier-selected.png`](../powerbi/screenshots/supplier-selected.png)):

![Which supplier to chase with Cocoa Ridge Chocolatiers selected](../powerbi/screenshots/supplier-selected.png)
