# Quick task 261214-ont: "Play the week" - locked decisions

Approved by the author on 2026-12-14 (design and texts shown before coding). Do not revisit.
The author opened an exception to the 2026-12-14 feature freeze for this task only; last commit allowed 2026-12-20.

## Scope
One button and one timeline of the zones on web/index.html. The animation runs only in the browser.
No server replay, no write, no POST. KPIs, cards, board, "Who to chase", business rules and thresholds
do not change. `GET /data` and its contract do not change.

## Data source (checked in code and in the live instance)
- History = the Interoperability message archive: `BasketRisk_Issue.Request` joined with
  `Ens.MessageHeader` (`MessageBodyClassName='BasketRisk.Issue.Request'`, `MessageBodyId`=Request ID),
  only from `BasketRisk.Humidity.Process` to `BasketRisk.Issue.Operation`. `Level` and `Hour` are SQL
  reserved words (quote them).
- Only the rows after the last `reset` action (the current replay; there are dozens of older resets).
  No reset found, or nothing after it: empty history.
- A failed action is sent again: collapse consecutive rows of one zone that give the same resulting level
  (`close` = normal; `open`/`raise`/`lower` = the request's Level).
- Current replay: 19 changes, 2026-11-21T06:00 to 2026-11-26T17:00; final state DOCK critical,
  RECEIVING critical, STORAGE alert, PICKING normal.
- Zones and their order: the BasketRiskZone rows (BasketRisk.Humidity.Zones), in exposure rank order:
  Dock, Receiving, Storage, Picking. A zone with no change stays Normal the whole time.
- End of the timeline = the board's last evaluated hour (BasketRisk.Humidity.BoardState, as the briefing
  reads it); when it cannot be read or is empty, the last change hour.
- Start = 00:00 of the day of the first change.

## Server
- New route `GET /basketrisk/history` (BasketRiskFront.Briefing -> BasketRisk.API.Briefing), read only,
  `Cache-Control: no-store`, same fixed internal error body as the other routes. `/data` is untouched.
- The query lives in a service class (e.g. BasketRisk.Briefing.History), not in the REST class.
- No new privilege, role or grant. The public demo account (roles SC_SC_API_RO,SC_SC_KPI_Select, plus the
  web app's %DB_SC:R role) must be able to read it: dynamic SQL checks SQL privileges it probably does not
  have on these tables, so use embedded SQL or equivalent, and PROVE it with that account on the
  disposable instance.
- Nothing from the request reaches the query.
- deploy/Caddyfile already forwards GET/HEAD /basketrisk/*; do not change it.
- scripts/setup_briefing.sh / deploy must pick the new route and class up (the front class is compiled by
  setup_briefing.sh).

## Page: place and design
New section between "This week" and the KPI cards. Before the click: title, button, note.

```
Humidity history
[ Play the week ]
Playback of recorded history, not a live calculation.

Nov 23, 2026 13:00
            Nov 21  Nov 22  Nov 23  Nov 24  Nov 25  Nov 26
Dock        ··▒▒▒█▒▒▒▒████▒·····▒                            [Alert]
Receiving   ··▒▒▒▒▒▒▒▒▒▒▒▒······                             [Normal]
Storage     ·····················                            [Normal]
Picking     ·····················                            [Normal]

· Normal   ▒ Alert   █ Critical
```

Bars fill left to right in about 30 seconds; a readout shows the simulated date and hour; the label at the
right of each row shows that zone's state at that hour. History is fetched on click, not on page load.
The section is independent of "Refresh briefing" and must not change the unavailable-block count the page
announces for the other blocks. Text is never the only-colour signal: each state has its word. DOM through
textContent / created nodes only (the page's existing helpers). Must work at phone width.

## Page texts (English, exactly these; no other new visible text)
- Title: `Humidity history`
- Button: `Play the week` / `Stop` / `Play again`
- Note, always visible: `Playback of recorded history, not a live calculation.`
- Loading: `Loading history…`
- Legend and row labels: `Normal` / `Alert` / `Critical`
- End: `End of history: Nov 26, 2026 17:00.` (the date is the real end hour)
- Empty: `No humidity changes recorded since the last replay start.`
- Error: `The history could not be loaded. Press Play the week to try again.`
- No thresholds or percentages in the new section.

## Delivery rules
- Branch feat/play-the-week (already created from main and checked out). Return point: tag
  before-play-the-week (exists). NO merge, NO push, NO redeploy.
- Conventional Commits in English; code and comments in English. Commit messages end with
  `Co-Authored-By: Claude Sonnet 5.5 (noreply address)`.
- Never run tests, compile, or load code on the container sco-ce-setup-sco-1 (the author's). Use a
  disposable instance (own compose project, own volume, free ports) and remove only what this task started.
  Check how scripts/run_tests.sh, compile.sh, setup_briefing.sh select the container (SCO_CONTAINER).
- Required green: `python3 -I -m unittest discover -s scripts -p 'test_*.py'`, `scripts/run_tests.sh`
  on the disposable instance, `scripts/scan_publish.sh` OK. A screenshot of the page with the timeline is
  required (save it outside the repo unless the docs already hold such images).
- Leave the untracked .planning/research/ alone.
