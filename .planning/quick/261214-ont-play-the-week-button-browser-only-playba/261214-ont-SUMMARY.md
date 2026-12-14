---
phase: quick-261214-ont
plan: 01
subsystem: briefing
tags: [iris, csp-rest, embedded-sql, message-archive, web-page, demo-account]
requires:
  - briefing application /basketrisk (BasketRisk.API.Briefing, BasketRiskFront.Briefing, web/index.html)
  - humidity replay in the Interoperability message archive (BasketRisk_Issue.Request, Ens.MessageHeader)
provides:
  - GET /basketrisk/history (read only, no-store)
  - BasketRisk.Briefing.History (Build, Collapse, Window)
  - Play the week button in the briefing header and the Humidity history section it opens
affects:
  - briefing page header and the space between This week and the KPI cards
tech-stack:
  added: []
  patterns:
    - embedded SQL for reads the read-only demo account holds no SQL privilege for
key-files:
  created:
    - src/BasketRisk/Briefing/History.cls
    - src/BasketRisk/Test/BriefingHistoryTest.cls
    - scripts/test_briefing_history.py
  modified:
    - src/BasketRisk/API/Briefing.cls
    - src/BasketRiskFront/Briefing.cls
    - src/BasketRisk/Test/BriefingApiTest.cls
    - src/BasketRisk/Test/DocsTest.cls
    - web/index.html
    - scripts/test_briefing_polish.py
    - scripts/check_briefing.sh
key-decisions:
  - "Author, 2026-12-14: the button stands in the page header, the section shows only after the click, alert bars are amber; this replaces the CONTEXT placement and design"
  - "History is read with embedded SQL only, so the public demo account needs no new privilege (proven on a disposable instance)"
requirements-completed: [BRF-01]
duration: about 45 min of work in two rounds
completed: 2026-12-14
status: complete
actuals:
  tokens: 16797
  tasks: 3
  commits: 7
commits: 7
plan_head_before: bd6d2960c729cabd46601c04307471d77c3fe88f
plan_head_after: 3abd3a5f23605351d81b638903459fe2667d0891
---

# Quick task 261214-ont: "Play the week" Summary

A read-only route GET /basketrisk/history, and a Play the week button in the page header that opens a Humidity
history section and plays the current replay's zone changes in about 30 seconds.

## Author decision of 2026-12-14 (replaces the CONTEXT placement and design)

After the first round left AC-2 failing (the section pushed the board heading to 1161.4px, limit 1060px), the
author approved, as relayed by the orchestrator: "pode mover o botao para o cabecalho e usar ambar no Alert".

1. The button stands in the header next to Refresh briefing, the note directly below it, always visible.
2. The section between This week and the KPI cards shows only after the click. Texts are unchanged.
3. Alert bars and the legend swatch are amber (#D97706, 3.19:1 on white). Critical stays #991B1B. The Alert
   word keeps the chip-mid style. Cards, chips and board keep their colours.

AC-2 now passes with the criterion unchanged: board heading at 1041.4px, the same as before the feature.

## One behaviour added that nobody asked for

With the button in the header, the section starts at 959px on a 375x812 phone: a tap showed only the button
turning to Stop while the playback ran off screen. The task locks "must work at phone width", so after a click the
page brings the section's title to the top of the screen, only when the section is not already fully on screen
(`historyReveal` in web/index.html). At 1440x900 nothing moves. It does not move during playback or at its end.
To drop it, remove `historyReveal` and its three calls, and `check_revealed` in scripts/test_briefing_history.py.

## Commits (feat/play-the-week, not pushed)

| Hash | Message |
|------|---------|
| 985f3ea | feat: add the humidity history route for the briefing |
| 9d379de | feat: play the week on the briefing page |
| 54d3fed | test: check the sign-in of the history route |
| 8c4de63 | fix: align the legend words of the humidity history |
| 4873e2d | test: expect the history route in the docs skeleton |
| fc577ce | feat: move Play the week to the page header |
| 3abd3a5 | feat: use amber for the alert bars of the humidity history |

## Results on the final commit (3abd3a5)

On a disposable instance (compose project basket-risk-ptw, web 52796, superserver 1996, fresh bootstrap).

- `scripts/run_tests.sh` (all 28 classes): All PASSED.
- `scripts/check_briefing.sh`: `CHECK-BRIEFING-OK`, nine checks, sign-in of /history included.
- `python3 -I -m unittest discover -s scripts -p 'test_*.py'`: Ran 447 tests, OK.
- `scripts/briefing_layout_check.py`: `LAYOUT-CHECK-OK criteria=20 states=9`; AC-2 1041.4px.
- AC-20 (words of the page, not in the default run): against the tag page it fails, only because of the approved
  header words. Against the tag page plus just that button and note: `LAYOUT-CHECK-OK criteria=1 states=9`.
- `scripts/scan_publish.sh`: `SCAN-PUBLISH-OK findings=0 accepted=45`.
- Headless Chrome on the live instance: ok at 1440x900, 375x812 and 320x812; empty and error at 1440x900 and
  375x812. Before the click: section hidden, no history request, button beside Refresh (stacked below it on
  phone), note below the button. After: what the click gave is fully on screen, the playback ran 30 s to
  `End of history: Nov 26, 2026 17:00.` with Dock Critical, Receiving Critical, Storage Alert, Picking Normal,
  Refresh briefing left the section as it was, and the announcement did not change.
- One browser run (empty state, 1440) returned no output at all after 10 attempts. The same run passed before and
  in more than six runs after it. The cause was not identified; it was probably the Windows browser not reaching
  the WSL port.

## Results from the first round, still valid (no server code changed since)

- Demo account: after an IPM reinstall, `@@DEMO-VERIFY-OK name=sam roles=2 write=0`, then its first call of the
  route answered 200, `application/json`, `no-store`, `HISTORY-BODY-OK changes=19 start=2026-11-21T00:00
  end=2026-11-26T17:00`. Anonymous and unknown user: 401. No role, privilege or grant added.
- `scripts/check_docs.sh`: `CHECK-DOCS-OK checks=17`.

## Screenshots (outside the repo)

- `../basketrisk-evidence/261214-ont/history-header.png` (1440x900, before the click): both
  buttons in the header, the note below Play the week, then This week and the cards.
- `../basketrisk-evidence/261214-ont/history-desktop.png` (1440x1100, playback at its end):
  Play again in the header, the timeline between This week and the cards, amber and dark-red bars.
- `../basketrisk-evidence/261214-ont/history-phone.png` (375x900, playback at its end): the
  section at the top of the screen, state words, bars, day labels and legend without sideways scroll.

## Deviations from Plan

1. **Author decision** above: new placement, section hidden until the click, amber.
2. **Scroll into view** above, the executor's own addition.
3. **[Rule 3]** The disposable instance needs `scripts/compile.sh` for the `BasketRisk.TestSupport` classes before
   the full test run (an IPM install does not load them). No repository change.
4. **[Rule 1]** `DocsTest.TestSkeleton` lists the briefing routes literally and now expects `/history` too. It is a
   tenth changed file, not in the plan's list.
5. **[Rule 1]** Legend words aligned (the tall Critical swatch pushed its word lower).
6. **Commits.** Seven instead of three. The failing-first test runs are in build/ont-red*.log, not in separate
   `test:` commits.

## Planner choices (reversible, not author rules)

- JSON: `{zones:[{id,name}], start, end, changes:[{zone,hour,level}]}`; level normal, alert or critical; start and
  end null and changes empty for the empty history; zones always sent.
- Zone names are zoneName of SC_Data.BasketRiskZone in Zones.List order.
- Collapse compares a row with the previous row of the same zone only; the first row of a zone is kept.
- The board hour is used when BoardState.Read is OK, Stock.ValidBoard passes and the hour is not empty, whatever
  the complete flag.
- Fail closed: unknown action, missing or unknown level, invalid or earlier hour, unlisted zone, or a board hour
  before the last change give 500 and the page's error text.
- Page: button disabled while loading; Play again after Stop or the end; Play the week after error or empty; every
  press fetches again; the readout is not a live region.
- State by bar height (4px, 10px, 20px), colour and word; step = 30000 ms / number of hours.
- Header order: Refresh briefing, then Play the week.
- Disposable instance basket-risk-ptw, ports 52796 and 1996, demo account sam.

## Known limits and follow-ups

- Day labels are one per day with no thinning. The current replay has six days. A replay running to Dec 11 would
  have about 21 and the labels would overlap, above all at phone width (an estimate, not tested).
- `docs/openapi.json` and the README do not describe `/history` or the button yet (doc work goes to Phase 6).

## Known Stubs

None.

## Ledger

`.planning/WINDOWS.md` entry 17 (AC-2) is marked fixed with `gsd-tools windows fixed 17`. The file is modified and
not committed.

## Cleanup

Both disposable instances were removed with `docker compose down -v` (0 containers, volumes and networks left);
other containers and volumes unchanged; sco-ce-setup-sco-1 was never a target. Scratch credentials, proxy and
harness deleted. Logs stay in build/ont-*.log (gitignored). No push, merge or redeploy; tag before-play-the-week
and .planning/research/ untouched.

## Self-Check: PASSED

The listed files and the three screenshots exist and the seven commits are on the branch.
