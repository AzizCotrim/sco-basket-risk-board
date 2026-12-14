---
phase: quick-261214-ont
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - src/BasketRisk/Briefing/History.cls
  - src/BasketRisk/API/Briefing.cls
  - src/BasketRiskFront/Briefing.cls
  - src/BasketRisk/Test/BriefingHistoryTest.cls
  - src/BasketRisk/Test/BriefingApiTest.cls
  - web/index.html
  - scripts/test_briefing_polish.py
  - scripts/test_briefing_history.py
  - scripts/check_briefing.sh
autonomous: true
requirements: [BRF-01]

estimate:
  tokens: 170000
  raw_tokens: 170000
  tasks: 3
  confidence: low

must_haves:
  truths:
    - "Pressing Play the week on the briefing page fetches GET /basketrisk/history (on that click only, never on page load) and plays the zones from 00:00 of the first change day to the board's last evaluated hour in about 30 seconds; a readout shows the simulated date and hour and the label at the right of each zone row shows its state word (Normal, Alert, Critical) at that hour"
    - "On the current replay the playback ends with the text End of history: Nov 26, 2026 17:00. and the rows Dock Critical, Receiving Critical, Storage Alert, Picking Normal; the route answers 19 changes from 2026-11-21T06:00, start 2026-11-21T00:00, end 2026-11-26T17:00, equal to the run until 2026-11-26T17:00 of data/humidity-expected.json"
    - "Only rows sent by BasketRisk.Humidity.Process to BasketRisk.Issue.Operation after the last reset count; a resent action of a zone with the same resulting level is collapsed; no reset or nothing after it gives the empty history"
    - "The public demo account (SC_SC_API_RO, SC_SC_KPI_Select, plus the web application's %DB_SC:R role) reads GET /basketrisk/history with 200, application/json and Cache-Control no-store, proven on a disposable instance after DemoUser.Verify prints write=0; anonymous and unknown users get 401 with a Basic challenge; no role, privilege or grant was added"
    - "Nothing else changes: GET /data and its contract, the KPI cards, the board, Who to chase, the business rules and thresholds, deploy/Caddyfile; Refresh briefing and the announced unavailable-block count are independent of the new section; a failure of the route answers 500 with the fixed internal body"
    - "The loading, end, empty and error states show exactly the CONTEXT texts, the note is always visible, no threshold or percentage appears in the section, colour is never the only signal (bar height and the state word), and the section works at 375 px width without horizontal scroll"
  artifacts:
    - path: src/BasketRisk/Briefing/History.cls
      provides: "Build, Collapse, Window: the current replay's zone changes read from the message archive with embedded SQL"
      contains: "&sql("
    - path: src/BasketRisk/API/Briefing.cls
      provides: "History(): no-store, Build, fixed internal error body"
      contains: "ClassMethod History()"
    - path: src/BasketRiskFront/Briefing.cls
      provides: "route GET /history to the front method History"
      contains: 'Url="/history"'
    - path: src/BasketRisk/Test/BriefingHistoryTest.cls
      provides: "collapse, window, refusals, live build against the humidity key and Zones.List"
    - path: web/index.html
      provides: "section sec-history between This week and the KPI cards, one marked playback script region"
      contains: 'id="sec-history"'
    - path: scripts/test_briefing_history.py
      provides: "static rules of the section: place, texts, no other text, DOM through nodes, click-only fetch, independence, phone rule"
  key_links:
    - from: web/index.html
      to: src/BasketRiskFront/Briefing.cls
      via: 'fetch("history") in the Play the week click handler -> Route Url="/history" Call="History"'
    - from: src/BasketRiskFront/Briefing.cls
      to: src/BasketRisk/API/Briefing.cls
      via: "##class(BasketRisk.API.Briefing).History()"
    - from: src/BasketRisk/API/Briefing.cls
      to: src/BasketRisk/Briefing/History.cls
      via: "##class(BasketRisk.Briefing.History).Build(.body)"
    - from: src/BasketRisk/Briefing/History.cls
      to: src/BasketRisk/Humidity/BoardState.cls
      via: "BoardState.Read(##class(BasketRisk.Lot.Stock).#SERVICE) then Stock.ValidBoard, as Briefing.Data.LiveContext reads it"
---

<objective>
"Play the week": one button and one zone timeline on the Monday briefing page that replay, in the browser only, the humidity changes of the current replay as recorded in the Interoperability message archive. A new read-only route GET /basketrisk/history serves the data; a service class holds the query and the collapse rule; the page animates it in about 30 seconds.

Purpose: a judge (and Sam) sees in 30 seconds how the week's humidity built up zone by zone, without any server replay, write or POST, while every existing block of the briefing stays as it is.
Output: BasketRisk.Briefing.History, the History route (API and front class), the page section, unit and static tests, the /history sign-in check, a proof with the demo account on a disposable instance, and screenshots outside the repo.

Explicit non-goals (CONTEXT scope): no change to GET /data or its contract, KPIs, cards, board, Who to chase, thresholds, deploy/Caddyfile, roles or grants; no docs/README/openapi.json text (doc work goes to Phase 6); no merge, no push, no redeploy.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@.planning/quick/261214-ont-play-the-week-button-browser-only-playba/261214-ont-CONTEXT.md
@CLAUDE.md
@src/BasketRisk/API/Briefing.cls
@src/BasketRiskFront/Briefing.cls
@src/BasketRisk/Test/BriefingApiTest.cls
@src/BasketRisk/Humidity/BoardState.cls
@src/BasketRisk/Humidity/Zones.cls
@src/BasketRisk/Issue/Request.cls
@scripts/test_briefing_polish.py

Read only the named ranges of these large files:
- src/BasketRisk/Briefing/Data.cls lines 24-70 (LiveContext: how the briefing reads the board) and 543-549 (Record).
- src/BasketRisk/Setup/Production.cls lines 469-487 (the existing archive query: last reset by MAX(r.ID), rows after it ordered by r.ID, EXISTS on Ens.MessageHeader, quoted "Action", "Level", "Hour").
- src/BasketRisk/Lot/Stock.cls lines 17 (SERVICE) and 91-97 (ValidBoard); src/BasketRisk/Humidity/Weather.cls lines 170-175 (ValidHour).
- src/BasketRisk/Setup/DemoUser.cls lines 60-120 (Ensure, Verify); scripts/demo_up.sh lines 286-320 (how the password file is staged: mkdir -m 700, docker cp, chown 51773:51773).
- web/index.html lines 1-130 and 183-252 (CSS tokens, .note, .chip-*, .week box, the one phone @media block), 255-316 (markup), 316-430 (helpers el, clear, MONTHS, ELLIPSIS), 609-621 (dayText), 777-801 (hourText), 1776-1917 (page states, announce(), load, the last two listener lines).
- scripts/check_briefing.sh lines 1-60 (header) and 490-503 (check_auth).
- data/humidity-expected.json: the "runs" entry whose "until" is 2026-11-26T17:00 (19 "transitions" with hour, zone, action, level).

Facts gathered by the planner (HEAD bd6d296, branch feat/play-the-week, return tag before-play-the-week):
- BasketRisk.API.Briefing is thin: Index(), Data() with Cache-Control no-store, Problem() (500 + {"error":"internal","message":"internal error"}), private Record(), Send(). BasketRiskFront.Briefing (front package mapped to IRISLOCALDATA, readable before login) has two routes, Index and Data, each calling the API method of the same name. scripts/compile.sh refuses BasketRiskFront; scripts/setup_briefing.sh copies src/BasketRiskFront/ and web/ and compiles the front class. IPM (module.xml) installs BasketRisk.Briefing.PKG, so a new class in src/BasketRisk/Briefing/ is deployed with no manifest change, and the front class travels as a file compiled by Setup.Install.
- BriefingApiTest asserts routes=2 (line 50) and the front methods "Data,Index" (line 72, collated order): both must become 3 and "Data,History,Index".
- The briefing reads SC_Data tables with dynamic SQL, which the demo roles allow; BasketRisk_Issue.Request and Ens.MessageHeader are not covered, hence embedded SQL (CONTEXT Server). No class of src/ uses embedded SQL yet.
- data/zones.csv: DOCK Dock 1, RECEIVING Receiving 2, STORAGE Storage 3, PICKING Picking 4 (zoneName, exposureRank). Zones.List() orders by exposureRank, uid.
- data/humidity-expected.json run until 2026-11-26T17:00: 19 transitions, first 2026-11-21T06:00, last 2026-11-26T17:00, final DOCK critical, RECEIVING critical, STORAGE alert (PICKING none). This is an independent oracle for the route.
- Unit tests send no Issue.Request through the production (PipelineTest and IssueTest call Operation.Apply directly), so run_tests.sh does not add archive rows with the Process/Operation header pair.
- web/index.html: one style block, one script block (one IIFE); test_briefing_polish.py requires the markup and the script to equal commit ee47da6 except the rename and the components class, so it must learn the new section and one marked script region. announce() counts elements carrying the page-area attribute that contain or carry the unavailable marker; the new section must carry neither. The page must stay printable ASCII (use the existing ELLIPSIS constant). hourText("2026-11-26T17:00") gives "Nov 26, 2026 17:00"; days are never parsed through the local time zone.
- Baselines: python3 -I -m unittest discover -s scripts -p 'test_*.py' runs 416 tests, OK. bash scripts/scan_publish.sh ends SCAN-PUBLISH-OK findings=0 accepted=45.
- Containers: none of basket-risk-* runs (demo, dev, eval, proof, details, t1-t3 exist stopped, with volumes); the author's sco-ce-setup-sco-1 runs on 52773/1972. Ports 52796 and 1996 are free. D-31: at most one disposable instance next to the author's stack. Every script defaults SCO_CONTAINER to the author's container, so EVERY call in this plan sets SCO_CONTAINER=basket-risk-ptw-sco-1 inline (shell state does not persist between calls).
- Windows Chrome is at /mnt/c/Program Files/Google/Chrome/Application/chrome.exe; find_browser() in scripts/briefing_layout_check.py; a --screenshot target must be a Windows path (wslpath -w), then move the file. --virtual-time-budget fast-forwards timers.

Coverage of 261214-ont-CONTEXT.md (no D-IDs there; sections cited by name):
- Scope (button + timeline, browser only, no POST/write, /data untouched) -> Tasks 1, 2, gates in Tasks 1 and 3.
- Data source (archive join, Process->Operation only, after last reset, empty cases, collapse, zones and order, end hour, start hour, quoted reserved words) -> Task 1.
- Server (route, no-store, fixed error body, service class, no grant, demo account proof, nothing from the request, Caddyfile untouched, setup_briefing/deploy pick-up) -> Task 1 (proof) and Task 3 (auth check).
- Page place and design (section position, before-click content, 30 s fill, readout, row labels, fetch on click, independence from Refresh and the announced count, words for states, DOM through nodes, phone width) -> Task 2, proven in Task 3.
- Page texts (exact list, no other text, no thresholds or percentages) -> Task 2 (static tests), Task 3 (DOM assertions).
- Delivery rules (branch, no merge/push/redeploy, commits, disposable instance only, required greens, screenshot, .planning/research/ untouched) -> every task, final gates in Task 3.

Planner choices (not author rules, reversible; the SUMMARY lists them for the author):
- JSON of GET /history: {"zones":[{"id","name"}...], "start", "end", "changes":[{"zone","hour","level"}...]}; level is normal, alert or critical; start and end are null and changes is [] for the empty history; zones are always sent.
- Zone names come from zoneName of the same SC_Data.BasketRiskZone rows, read in the order of Zones.List (exposureRank, uid); the test asserts the id order equals Zones.List().
- Collapse compares a row with the previous row of the same zone only; the first row of a zone is always kept.
- The board hour is used when BoardState.Read is OK, Stock.ValidBoard passes and the hour is not empty, whatever the complete flag (as LiveContext reads it).
- Fail closed, never a guess: an unknown action, an open/raise/lower without alert or critical, an hour that fails ValidHour, an hour earlier than the previous change, a change for a zone that is not listed, or a board hour earlier than the last change make Build return an error (500, page error text). No reordering and no dropped change.
- Page: the button is disabled while loading; after Stop or the end it reads Play again; the error and empty states keep Play the week; every press fetches again; the readout is not a live region; one status line with role status carries loading, end, empty and error texts.
- State encoding: bar height (thin, half, full, after the mock glyphs) plus the existing palette (text-muted, mid-ink, high-ink) plus the chip word; step = 30000 ms / number of hours.
- Disposable instance: Compose project basket-risk-ptw, web port 52796, superserver 1996, demo account name sam (as deploy/demo.env).
- Screenshots go outside the repo to ../basketrisk-evidence/261214-ont/: docs/images holds README evidence images listed in scripts/check_images.py, and this task changes no docs.
</context>

<tasks>

<task type="tracer" tdd="true">
  <name>Task 1: GET /basketrisk/history end to end: archive -> History service -> REST -> front route, read by the demo account on a disposable instance</name>
  <files>src/BasketRisk/Briefing/History.cls, src/BasketRisk/API/Briefing.cls, src/BasketRiskFront/Briefing.cls, src/BasketRisk/Test/BriefingHistoryTest.cls, src/BasketRisk/Test/BriefingApiTest.cls</files>
  <precondition>No basket-risk-* container is running and ports 52796 and 1996 are free (docker ps, ss -ltn); otherwise stop and report, never stop a container this task did not start.</precondition>
  <behavior>
    - Collapse on fixed rows: DOCK open alert, RECEIVING open alert, DOCK open alert (resent), DOCK raise critical, DOCK lower alert, DOCK close, DOCK close (resent) gives DOCK alert, RECEIVING alert, DOCK critical, DOCK alert, DOCK normal, with the hours of the kept rows; a row of another zone in between does not stop the collapse
    - Level after a row: close gives normal; open, raise and lower give the row's Level (alert or critical)
    - Collapse refuses (error status, changes empty): an action outside open/raise/lower/close, open/raise/lower with an empty or other Level, an hour that fails Weather.ValidHour, an hour earlier than the previous kept change
    - Window: start is 00:00 of the first change's day; end is the board hour when it is given; end is the last change hour when the board hour is empty; no change gives empty start and end; a board hour earlier than the last change hour is an error
    - Live (needs the bootstrap replay): Build is OK; the zone ids equal $listtostring(Zones.List()) in order with non-empty names; the changes equal, in order, the transitions of the humidity key run whose until equals the board's last hour (zone, hour, close -> normal else level); start and end as Window gives; a missing key run is a failure with a clear message, never a silent pass
    - BriefingApiTest: three GET routes, none forwarded, none naming another class; front methods "Data,History,Index"
  </behavior>
  <action>
Implements CONTEXT "Data source" and "Server". Tracer reason: the riskiest unknown is whether the read-only demo account can read the message archive; this slice proves it over HTTP through every server layer before the page is built.

A. Disposable instance (start it first, it takes minutes; run the bootstrap in the background while coding). Every command carries SCO_CONTAINER=basket-risk-ptw-sco-1 inline, and the Compose commands carry COMPOSE_PROJECT_NAME=basket-risk-ptw BASKETRISK_WEB_PORT=52796 BASKETRISK_SUPERSERVER_PORT=1996. Never run anything on sco-ce-setup-sco-1 and never touch another project.
- docker compose -f compose.yaml up -d --wait with the three variables, then bash scripts/bootstrap.sh with the same variables plus SCO_CONTAINER, output to build/ont-bootstrap.log. Expect BOOTSTRAP-OK (the board replays to 2026-11-26T17:00 with CallInterval 2).

B. RED: write src/BasketRisk/Test/BriefingHistoryTest.cls (%UnitTest.TestCase, doc comment in the style of BriefingWeekTest: what is pure, what needs the replay, the key file /tmp/basketrisk-data/humidity-expected.json that run_tests.sh copies) with the behavior above, and update BriefingApiTest (routes 3, methods "Data,History,Index", the two doc comments that say two routes). Run them on the disposable instance and see them fail.

C. GREEN: src/BasketRisk/Briefing/History.cls, Extends %RegisteredObject, doc comment citing quick 261214-ont and the CONTEXT data source. Parameters SOURCE = BasketRisk.Humidity.Process, TARGET = BasketRisk.Issue.Operation, BODYCLASS = BasketRisk.Issue.Request.
- Build(Output body As %DynamicObject) As %Status: reads the zones, the rows, collapses, checks every change zone is listed, reads the board hour, applies Window, and builds the JSON of the planner choice (start/end set with type "null" when empty). Any error status is returned unchanged for the API to record.
- Zones: embedded SQL cursor over SC_Data.BasketRiskZone selecting uid and zoneName ORDER BY exposureRank, uid (the order of Zones.List).
- Rows: first the last reset as embedded SQL SELECT MAX(r.ID) INTO a host variable from BasketRisk_Issue.Request r WHERE r."Action" = 'reset' AND EXISTS (SELECT 1 FROM Ens.MessageHeader h WHERE h.MessageBodyId = r.ID AND h.MessageBodyClassName = :bodyClass AND h.SourceConfigName = :source AND h.TargetConfigName = :target), the three host variables set from the parameters. No reset (SQLCODE 100 or a null MAX) gives the empty history without reading rows. Then a cursor over r.ID, r.ZoneId, r."Action", r."Level", r."Hour" with r.ID greater than that reset, r."Action" not 'reset', the same EXISTS, ORDER BY r.ID. Quote "Action", "Level" and "Hour" (reserved words). SQLCODE below 0 anywhere is an error status carrying SQLCODE and %msg. Cursor names unique in the class; every cursor closed. Only embedded SQL in this class, no dynamic SQL statement class: dynamic SQL checks SQL privileges the demo account does not hold (CONTEXT Server). Nothing from the HTTP request is a parameter of Build.
- Collapse(rows As %DynamicArray, Output changes As %DynamicArray) As %Status and Window(changes As %DynamicArray, boardHour As %String, Output start As %String, Output end As %String) As %Status: pure, as in the behavior and the planner choices.
- Board hour: inside try/catch, BoardState.Read(##class(BasketRisk.Lot.Stock).#SERVICE,.complete,.hour); usable when the status is OK, Stock.ValidBoard(complete,hour) is 1 and hour is not empty; otherwise "" and, for an error, ##class(BasketRisk.Briefing.Data).Record(sc). "" means Window falls back to the last change hour (CONTEXT).
- src/BasketRisk/API/Briefing.cls: History() mirrors Data(): Cache-Control no-store, Build, 200 with the body or Record + Problem on an error status or exception, then Send. It reads nothing from the request object. Update the class doc comment to list GET /history.
- src/BasketRiskFront/Briefing.cls: add the route Url="/history" Method="GET" Call="History" after the data route and ClassMethod History() that quits ##class(BasketRisk.API.Briefing).History(); update the doc comment. No other method, no data, no rule.
- Deploy on the disposable instance: SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/compile.sh BasketRisk/Briefing/History.cls BasketRisk/API/Briefing.cls (read the output, expect @@COMPILE-ERRORS=0), then SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/setup_briefing.sh (SETUP-BRIEFING-OK). Run the two test classes until green.

D. Proof with the demo account, through the deploy path, first execution by that account:
- SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/install_app.sh (INSTALL-APP-OK): IPM reinstalls the app from the working tree, which recompiles History and the front class the way a deploy does, and drops cached query code, so the next call is the first one after a compile.
- Stage the account as demo_up.sh does: a random password generated on the host into a mode-600 file in the executor's scratchpad (never printed, never in the repo), copied to a mode-700 directory in the container owned by 51773:51773; then through scripts/iris.sh with SCO_CONTAINER: DemoUser.Ensure("sam",file) (@@DEMO-USER-OK; it deletes the file), DemoUser.EnsureCacheMapping() (@@DEMO-CACHE-OK, as the demo has it), DemoUser.Verify("sam") (@@DEMO-VERIFY-OK name=sam roles=2 write=0). Remove the staging directory.
- Before any other call of Build, request http://localhost:52796/basketrisk/history with curl using a mode-600 netrc file in the scratchpad (headers and body saved there), and once without credentials. Write a scratch checker check_history_body.py (stdlib, run with python3 -I) that prints HISTORY-BODY-OK or the first difference: status 200; Content-Type application/json; Cache-Control no-store; zones DOCK, RECEIVING, STORAGE, PICKING named Dock, Receiving, Storage, Picking; start 2026-11-21T00:00; end 2026-11-26T17:00; changes equal to the key run until 2026-11-26T17:00 (19 entries, zone, hour, close -> normal else level). The anonymous call answers 401 with a Basic WWW-Authenticate header.
- If the demo account gets 500 or a privilege error: read the application error log, do not add any role, grant or privilege, do not switch to another access method on your own; stop and report (deviation rule 4: architectural, the author decides).
- If History is changed after this proof, repeat D from install_app.sh.

Commit (Conventional Commits, English): feat: add the humidity history route for the briefing. Message ends with Co-Authored-By: Claude Sonnet 5.5 (noreply address) (CONTEXT delivery rules). Keep the instance running for Tasks 2 and 3.
  </action>
  <verify>
    <automated>SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/run_tests.sh BriefingHistoryTest BriefingApiTest && python3 -I "$SCRATCH/check_history_body.py" "$SCRATCH/history.headers" "$SCRATCH/history.json" data/humidity-expected.json</automated>
    The variable SCRATCH above holds the executor's session scratchpad path (outside the repo); check_history_body.py, the netrc and the saved headers and body live there.
    Gates (run each, record the result):
    - grep -c 'Route Url=' src/BasketRiskFront/Briefing.cls [HEAD=2 EXPECT==3]
    - grep -c 'Url="/history" Method="GET" Call="History"' src/BasketRiskFront/Briefing.cls [HEAD=0 EXPECT==1]
    - grep -c '&sql(' src/BasketRisk/Briefing/History.cls (file absent at HEAD) [HEAD=0 EXPECT>=3]
    - grep -c -E '%SQL\.Statement|%ExecDirect|%Prepare' src/BasketRisk/Briefing/History.cls (file absent at HEAD) [HEAD=0 EXPECT==0 @bd6d296 GUARD MUTATION: reading the archive with dynamic SQL, which the demo account may not run]
    - grep -c '%request' src/BasketRisk/API/Briefing.cls [HEAD=0 EXPECT==0 @bd6d296 GUARD MUTATION: History() passing a query or form value of the request to the service]
    - grep -c 'AssertEquals(routes,3' src/BasketRisk/Test/BriefingApiTest.cls [HEAD=0 EXPECT==1]; grep -c '"Data,History,Index"' src/BasketRisk/Test/BriefingApiTest.cls [HEAD=0 EXPECT==1]
    - git diff --quiet before-play-the-week -- src/BasketRisk/Setup src/BasketRisk/Humidity src/BasketRisk/Lot src/BasketRisk/Briefing/Data.cls deploy/Caddyfile docs/openapi.json module.xml (exit 0: no grant, role, rule, proxy or /data change)
    - the install_app.sh output has INSTALL-APP-OK, the iris.sh output has @@DEMO-VERIFY-OK name=sam roles=2 write=0, the anonymous call status is 401
  </verify>
  <done>On the disposable instance, after an IPM install, the demo account sam (verified read only) gets 200 JSON with no-store from GET /basketrisk/history equal to the 2026-11-26T17:00 key run (19 changes, start 2026-11-21T00:00, end 2026-11-26T17:00); anonymous gets 401; BriefingHistoryTest and BriefingApiTest pass; no Setup, Humidity, Lot, Data, Caddyfile or manifest change; one feat commit.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: The Humidity history section on the briefing page: Play the week, Stop, Play again, timeline, readout, legend, phone layout</name>
  <files>web/index.html, scripts/test_briefing_polish.py, scripts/test_briefing_history.py</files>
  <behavior>
    - test_briefing_history.py (stdlib unittest, self-contained, docstring cites quick 261214-ont and CONTEXT): the section sec-history appears once, after the This week section and before the KPI cards section; it and the region carry neither of the two attributes announce() reads
    - Texts: the markup and the region hold exactly the CONTEXT texts: Humidity history; Play the week, Stop, Play again; Playback of recorded history, not a live calculation.; Loading history followed by the ELLIPSIS constant; Normal, Alert, Critical; End of history: (followed by the end hour and a period); No humidity changes recorded since the last replay start.; The history could not be loaded. Press Play the week to try again.
    - No other visible text: every double-quoted literal of the region that holds a letter is one of those texts, or matches ^[a-z][a-z0-9 -]*$ (ids, classes, keys, options, event names), or is in a short TECHNICAL set (for example "T" of the hour text); no visible text holds a digit or a percent sign; a percent sign appears only as the exact literal of a CSS width unit
    - DOM through nodes: the region holds none of the HTML-string sinks and code-from-text calls of threat T-ont-04 and no on-property handler assignment
    - Fetch on click only: the whole script has one fetch of "history", inside the region, with credentials same-origin and cache no-store and no method or POST; the region has no page-load listener
    - Independence: the region does not call announce, load, render or setBusy and does not use live, inFlight, lastData or clearOldValues; every var and function the region declares starts with "history"
    - Phone: the style block has a rule inside the phone media query whose selector names a history class
    - Each check fails on a broken in-memory copy (an extra visible literal, a sink, a second fetch, a page-load fetch, a shadowing name, the section moved)
    - test_briefing_polish.py: the markup equals ee47da6 with RENAMED and HISTORY_MARKUP inserted before the KPI cards section; the script equals ee47da6 with the components class once the one marked history region is removed; strip_history fails with no region, two regions, or a region not directly before the Refresh click listener line
  </behavior>
  <action>
Implements CONTEXT "Page: place and design" and "Page texts". The author opened an exception to the feature freeze for this task (CONTEXT).

RED first: write scripts/test_briefing_history.py and the polish test changes below, run them, see them fail on the current page.

Markup (static, 4-space indent like its neighbours), inserted on its own lines directly before the KPI cards section line: a section with class block, id sec-history and aria-labelledby h-history; an h2 id h-history with Humidity history; a div class history-controls holding a button type button id history-play with Play the week and a p class note id history-note with the note text; an empty p id history-status class history-status with role status and the hidden attribute; a div id history-view class history-view with the hidden attribute holding an empty p id history-readout class history-readout, an empty div id history-chart, and a ul class history-legend with three li, each an empty span with aria-hidden true and classes history-swatch plus history-normal, history-alert or history-critical, followed by the word Normal, Alert or Critical. Nothing else, no other attribute. Before a click only the title, the button and the note show.

Script: one region inside the existing IIFE, directly before the line that adds the Refresh click listener, opened by the line "  /* ---------- humidity history (quick 261214-ont) ---------- */" and closed by "  /* ---------- end of humidity history ---------- */". Everything of the feature lives in it; nothing outside it changes. It reuses el, clear, hourText, MONTHS and ELLIPSIS read only, writes DOM only through those helpers, textContent, created nodes, classList/className, hidden, disabled and style.left/style.width, and declares only names starting with history.
- Texts are constants of the region, exactly as CONTEXT lists them.
- Click: while loading, ignore; while playing, Stop; otherwise load: clear the timer, hide the view, clear the chart, status shows the loading text, button disabled. fetch("history", { credentials: "same-origin", cache: "no-store" }). A non-ok status (401 included), a JSON failure or an invalid model shows the error text, the button reads Play the week and is enabled, the view stays hidden. An empty history shows the empty text with Play the week. Every press fetches again.
- historyModel(data): zones a non-empty array of {id, name} non-empty strings with unique ids; changes an array; empty changes need start and end null; otherwise start and end match yyyy-mm-ddThh:00 and hourText accepts them, start not after end, every change has a listed zone, a level among normal/alert/critical, a valid hour between start and end, hours never decreasing. Anything else is invalid (fail closed, as the rest of the page).
- Hours: a yyyy-mm-ddThh:00 text is turned into milliseconds with Date.UTC and back with the getUTC fields only, then shown with hourText, never through the local time zone (page convention). Hour count N = hours from start to end inclusive.
- Chart, built once per play with created nodes: the readout; an axis aligned with the bars holding one label per 00:00 within the range, MONTHS[month] + " " + day, placed with style.left at offset/N percent; per zone, in the order received, a row with the zone name, a track of N empty cells (aria-hidden), and a chip label. Per-zone states are computed once: Normal before the zone's first change, then each change's level from its hour on; a zone with no change stays Normal.
- Playback: draw hour 0 at once, then window.setInterval with step 30000 / N ms; each step gives cell i of every zone the class of its state, sets the readout to hourText of hour i and each chip to its word and class (Normal chip chip-neutral, Alert chip chip-mid, Critical chip chip-high); the button reads Stop. After the last hour: clear the timer, the status shows End of history: + hourText(end) + ".", the button reads Play again. Stop: clear the timer, keep what is drawn, status hidden, button Play again.
- The section never calls the page-wide announcement or the Refresh code, and the Refresh code never touches the section; the readout is not a live region.

CSS, in the existing style block: base rules placed before the phone media block for .history-controls (flex, wrap, centered, gap var(--md)), .history-status (margin-top var(--sm)), .history-view (surface box like .week: padding var(--lg), surface background, border, radius 8px, margin-top var(--md)) with .history-view[hidden] display none, .history-readout (font-weight 600, tabular numbers), .history-row (grid: name 112px, track minmax(0,1fr), label about 104px, gap var(--sm), aligned at the end), the axis (relative, absolutely placed labels, 14px muted), .history-track (flex, items at the end, fixed height about 20px, bottom border var(--border)), .history-cell (flex 1 1 0, min-width 0, height 0), state classes giving the cells and the legend swatches the non-colour signal by height: history-normal thin (4px, var(--text-muted)), history-alert half (var(--mid-ink)), history-critical full (var(--high-ink)); .history-legend (flex, wrap, no bullets, gap, 14px). Inside the existing phone media block: the row becomes two columns (name, chip) with the track and the axis spanning the full width on their own line; nothing makes the page scroll sideways at 375 px. No new colour value and no percentage text.

scripts/test_briefing_polish.py: update the docstring (the author's exception of 2026-12-14, quick 261214-ont: the history section markup and one marked script region). Add HISTORY_START and HISTORY_END (the two marker lines), the anchor line of the Refresh click listener, HISTORY_MARKUP (the exact section lines) and the anchor line of the KPI cards section. strip_history(script) returns the script without the region and raises AssertionError for zero or two regions, an end before a start, or a region not followed directly by the anchor. test_script_changes_only_by_the_components_class compares the base with strip_history of the page script; test_markup_is_unchanged inserts HISTORY_MARKUP before the cards anchor of the renamed base. Keep every existing rule test and checker test; add discriminating tests for strip_history and the markup insertion. scripts/test_briefing_history.py implements the behavior above with its own copy of the two marker lines and, like the polish test, checks as functions that its discriminating tests call on broken copies.

Deploy the page on the disposable instance: SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/setup_briefing.sh (SETUP-BRIEFING-OK).

Commit: feat: play the week on the briefing page, ending with Co-Authored-By: Claude Sonnet 5.5 (noreply address).
  </action>
  <verify>
    <automated>python3 -I -m unittest discover -s scripts -p 'test_briefing_*.py' && python3 -I scripts/briefing_layout_check.py; test $? -ne 1</automated>
    Gates:
    - grep -c 'id="sec-history"' web/index.html [HEAD=0 EXPECT==1]
    - grep -c 'humidity history (quick 261214-ont)' web/index.html [HEAD=0 EXPECT==1]; grep -c 'end of humidity history' web/index.html [HEAD=0 EXPECT==1]
    - grep -c 'fetch(' web/index.html [HEAD=1 EXPECT==2]; grep -c 'DOMContentLoaded' web/index.html [HEAD=1 EXPECT==1 @bd6d296 GUARD MUTATION: fetching the history on page load]
    - grep -c 'data-area' web/index.html [HEAD=11 EXPECT==11 @bd6d296 GUARD MUTATION: giving the history section a page area, which announce() would count]; grep -c 'data-unavailable' web/index.html [HEAD=12 EXPECT==12 @bd6d296 GUARD MUTATION: marking the history error as an unavailable block]
    - grep -c -E 'innerHTML|outerHTML|insertAdjacentHTML|document\.write' web/index.html [HEAD=0 EXPECT==0 @bd6d296 GUARD MUTATION: building the timeline from an HTML string]
<!-- planner-discipline-allow: http -->
    - grep -c 'http' web/index.html [HEAD=0 EXPECT==0 @bd6d296 GUARD MUTATION: an absolute URL for the history fetch, which check_briefing page refuses] (the URLs in the Task 1 and Task 3 actions are curl and check_briefing targets, never page text)
    - briefing_layout_check.py ends LAYOUT-CHECK-OK (exit 0) or LAYOUT-CHECK-SKIP no browser (exit 2); a LAYOUT-CHECK-FAIL is compared with the same run on git show before-play-the-week:web/index.html passed through --page, and only a new failure blocks
    - setup_briefing.sh with SCO_CONTAINER=basket-risk-ptw-sco-1 prints SETUP-BRIEFING-OK
  </verify>
  <done>The page has the section with exactly the CONTEXT texts between This week and the cards, the playback lives in one marked region that fetches history on click only, the polish and history static tests pass (each check fails on a broken copy), the existing layout criteria hold, the page is deployed on the disposable instance, one feat commit.</done>
</task>

<task type="auto">
  <name>Task 3: Prove it in a browser and close: /history sign-in check, DOM assertions and screenshots, required greens, cleanup of the disposable instance</name>
  <files>scripts/check_briefing.sh</files>
  <precondition>The basket-risk-ptw instance from Task 1 runs with the Task 2 page deployed and the demo account sam staged.</precondition>
  <action>
Covers CONTEXT "Server" (sign-in of the new route), "Page" (proof in a browser) and "Delivery rules".

A. scripts/check_briefing.sh: in check_auth, check /history as well as /index.html and /data (same anonymous and unknown-user probes, 401, empty body, Basic challenge); update the header lines that describe the auth check to name the three routes. Nothing else changes. Run the full check on the disposable instance: SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/check_briefing.sh --base http://localhost:52796/basketrisk (default dev login of a fresh instance). Expect CHECK-BRIEFING-OK: it also proves the served page equals web/index.html and that GET /data still equals the answer key. Commit: test: check the sign-in of the history route, ending with Co-Authored-By: Claude Sonnet 5.5 (noreply address).

B. Browser proof, all files in the executor's scratchpad, nothing committed:
- A stdlib loopback proxy (python3 -I) that serves a harness page and forwards GET /basketrisk/* to http://localhost:52796 with the Basic login of sam read from the scratch netrc, as the demo proxy does; a mode argument makes /basketrisk/history answer the real body (ok), {"zones":[{"id":"DOCK","name":"Dock"}],"start":null,"end":null,"changes":[]} (empty) or 500 with the fixed internal body (error).
- The harness loads /basketrisk/index.html in a same-origin iframe sized to the window, waits until the Loaded line no longer says not yet, records the polite announcement, clicks Play the week, and in ok mode: after about 8 s records the button text (Stop) and a non-empty readout, clicks Stop and records the button (Play again), the status hidden and the readout unchanged one second later, clicks Play again, waits for the status to start with End of history, then records the status, readout, every row's zone name and chip word, the announcement and whether the iframe document scrolls sideways; in empty and error modes it records the status, the button and the announcement. It writes the result as JSON into its own DOM.
- Run Chrome from find_browser() of scripts/briefing_layout_check.py with --headless=new --disable-gpu --virtual-time-budget=120000 and --dump-dom once per mode at 1440x1100, and the ok mode once at 375x900. A scratch assertion script prints HARNESS-OK per run or the first difference. Expected: ok: status exactly End of history: Nov 26, 2026 17:00., readout Nov 26, 2026 17:00, rows Dock Critical, Receiving Critical, Storage Alert, Picking Normal, announcement equal before and after, no sideways scroll at 375; empty: the empty text and Play the week; error: the error text and Play the week; the announcement unchanged in every mode.
- Screenshots of the ok mode at the end of the playback, desktop 1440x1100 and phone 375x900 (the harness scrolls the iframe to the section), --hide-scrollbars, with a wslpath -w target, then moved to ../basketrisk-evidence/261214-ont/history-desktop.png and history-phone.png (outside the repo). Look at both images and describe them in the SUMMARY.

C. Required greens, in this order: SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/run_tests.sh (every class, exit 0); repeat the demo-account curl and check_history_body.py from Task 1 (HISTORY-BODY-OK, the archive did not move); python3 -I -m unittest discover -s scripts -p 'test_*.py' (OK, 416 plus the new tests); bash scripts/scan_publish.sh (SCAN-PUBLISH-OK findings=0).

D. Cleanup of only what this task started: COMPOSE_PROJECT_NAME=basket-risk-ptw docker compose -f compose.yaml down -v (containers, network and the two named volumes of basket-risk-ptw); delete the scratch password, netrc and proxy files; leave every other project, the author's sco-ce-setup-sco-1 and the untracked .planning/research/ untouched. No merge, no push, no redeploy. The SUMMARY lists the planner choices of this plan, the screenshot paths, the result lines and the cleanup.
  </action>
  <verify>
    <automated>SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/check_briefing.sh --base http://localhost:52796/basketrisk | tail -n 1 | grep -q '^CHECK-BRIEFING-OK' && SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/run_tests.sh && python3 -I -m unittest discover -s scripts -p 'test_*.py' && bash scripts/scan_publish.sh | tail -n 1 | grep -q '^SCAN-PUBLISH-OK findings=0'</automated>
    Gates:
    - grep -c '"/index.html", "/data", "/history"' scripts/check_briefing.sh [HEAD=0 EXPECT==1]
    - the four harness runs print HARNESS-OK; ls ../basketrisk-evidence/261214-ont/history-desktop.png ../basketrisk-evidence/261214-ont/history-phone.png succeeds
    - git diff --name-only before-play-the-week -- . ':!.planning' lists exactly the nine files of files_modified
    - git status --porcelain .planning/research/ still shows it untracked and unchanged; git log origin/main..HEAD is not pushed (no push made)
    - after cleanup: docker ps -a --format '{{.Names}}' | grep -c '^basket-risk-ptw-' [HEAD=0 EXPECT==0 @bd6d296 GUARD MUTATION: leaving the disposable containers behind]; docker volume ls -q | grep -c '^basket-risk-ptw_' [HEAD=0 EXPECT==0 @bd6d296 GUARD MUTATION: a down without -v that keeps the volumes]
  </verify>
  <done>/history is in the sign-in check and the full check_briefing passes on the disposable instance; a headless browser proves the ok, empty and error states with the exact texts, the end state Dock Critical, Receiving Critical, Storage Alert, Picking Normal, an unchanged announcement and no sideways scroll at 375 px; desktop and phone screenshots are saved outside the repo; run_tests.sh, the Python tests and the publication scan are green; the disposable instance and its volumes are gone; nothing was pushed, merged or redeployed.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| browser -> /basketrisk/history | the public demo forwards visitors' GET requests with the read-only account's login; the local install asks for a login |
| route -> message archive | the History service reads BasketRisk_Issue.Request and Ens.MessageHeader with embedded SQL, which checks no SQL privilege |
| server JSON -> page DOM | zone names and hours from the server are written into the page |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-ont-01 | Information Disclosure | GET /basketrisk/history body | low | mitigate | the body holds only zone id and name, hour and level of the current replay (already public as SCO issues and on the board); no RH value, threshold, peak, issue text or message id; BriefingHistoryTest checks the keys |
| T-ont-02 | Elevation of Privilege | embedded SQL in BasketRisk.Briefing.History | medium | mitigate | constant statements, read only, over three tables; the route stays behind the web application's password login with unchanged roles; no role, grant or privilege added (git diff gate on src/BasketRisk/Setup); proven with the demo account only after DemoUser.Verify prints write=0 (Task 1) |
| T-ont-03 | Tampering | request -> query | low | mitigate | the route has no path parameter and History() reads nothing from the request (gate: zero request-object references in src/BasketRisk/API/Briefing.cls); host variables come from class parameters |
| T-ont-04 | Tampering (XSS) | playback region of web/index.html | medium | mitigate | server values reach the DOM only through textContent and created nodes; scripts/test_briefing_history.py fails on innerHTML, outerHTML, insertAdjacentHTML, document.write, eval, new Function and on-property handlers in the region; the page gate keeps their count at 0 |
| T-ont-05 | Information Disclosure | error answers | low | mitigate | any failure answers 500 with the fixed internal body through Problem(); the status text goes only to the application error log (Record) |
| T-ont-06 | Spoofing | sign-in of the new route | medium | mitigate | the route method is in the front class, readable before login, so anonymous and unknown users get 401 with a Basic challenge; check_briefing.sh check_auth covers /history (Task 3) |
| T-ont-07 | Denial of Service | archive read on every request of the public demo | low | accept | read only and bounded by one instance's archive; fetched only on a click; no-store is the author's decision; deploy/Caddyfile unchanged |
| T-ont-SC | Tampering | npm/pip/cargo installs | high | accept | this plan installs no package (no package-manager task); the Compose images are the pinned ones already in compose.yaml |
</threat_model>

<verification>
- Disposable instance only: every script call carried SCO_CONTAINER=basket-risk-ptw-sco-1; the author's sco-ce-setup-sco-1 was never the target; at most one disposable instance ran (D-31) and it is removed with its volumes.
- Route: demo account sam, verified read only, gets 200 application/json no-store equal to the 2026-11-26T17:00 humidity key run after an IPM install; anonymous gets 401 with a Basic challenge (Task 1, check_briefing auth in Task 3).
- Page: static tests (texts, no other text, DOM through nodes, click-only fetch, independence, phone rule) and the polish test pass; the headless browser proves ok, empty and error states, the end state and the unchanged announcement; screenshots saved outside the repo.
- Required greens: python3 -I -m unittest discover -s scripts -p 'test_*.py' OK; SCO_CONTAINER=basket-risk-ptw-sco-1 bash scripts/run_tests.sh exit 0; bash scripts/scan_publish.sh SCAN-PUBLISH-OK findings=0; full check_briefing.sh CHECK-BRIEFING-OK.
- Scope: git diff --name-only before-play-the-week outside .planning lists only the nine files; no push, merge or redeploy; .planning/research/ untouched.
</verification>

<success_criteria>
- A December-Monday user presses Play the week and watches the four zones fill from Nov 21 to Nov 26, 2026 17:00 in about 30 seconds, with the hour readout and a state word per zone, ending Dock Critical, Receiving Critical, Storage Alert, Picking Normal.
- The data comes only from the current replay in the message archive through a read-only route that the public demo account can read with no new privilege.
- Every existing block, rule, threshold and the /data contract are unchanged, and the work is three commits on feat/play-the-week, not pushed.
</success_criteria>

<output>
Create `.planning/quick/261214-ont-play-the-week-button-browser-only-playba/261214-ont-SUMMARY.md` when done
</output>
