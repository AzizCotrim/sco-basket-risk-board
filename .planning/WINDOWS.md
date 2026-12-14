---
schema_version: 1
open_count: 5
waived_count: 0
fixed_count: 12
total_count: 17
last_updated: 2026-12-14T21:45:40.983Z
---

# Broken Windows Ledger

> Cross-phase defect register. With `workflow.windows_enforce` enabled, `/gsd-ship` blocks while `open_count > 0`.
> Waive with `gsd-tools windows waive <id> "<reason>"` (reason required).
> Mark fixed with `gsd-tools windows fixed <id>`.

| id | phase | kind | file | line | description | status | reason | recorded_at | resolved_at |
|----|-------|------|------|------|-------------|--------|--------|-------------|-------------|
| 1 | 02 | unrun-verify | .planning/phases/02-humidity-pipeline/02-08-PLAN.md |  | 02-08 Task 3 Workbench human-check of the humidity issues (D-01) not run | open |  | 2026-12-02T00:46:31.890Z |  |
| 2 | 03 | deviation | .planning/phases/03-zones-and-impact/03-02-SUMMARY.md |  | 03-02 RED evidence has no machine proof: tdd-red-evidence rejects IRIS %UnitTest output (INVALID_RED invalid_record); GREEN went ahead on manual assessment | open |  | 2026-12-03T10:22:10.642Z |  |
| 3 | 03 | unrun-verify | .planning/phases/03-zones-and-impact/03-08-PLAN.md |  | 03-08 Task 3 Workbench human-check of the humidity issues and the BasketRisk data model not run | open |  | 2026-12-03T11:58:41.593Z |  |
| 4 | 05 | stub | web/index.html | 188 | Card buttons Order baskets by supplier and Show affected baskets are disabled until 05-09 wires the card views | fixed |  | 2026-12-06T12:12:02.862Z | 2026-12-07T09:29:12.325Z |
| 5 | 05 | stub | web/index.html | 199 | Basket Risk Board section holds only its heading and Loading until 05-08 builds the board | fixed |  | 2026-12-06T12:12:02.962Z | 2026-12-07T09:21:28.810Z |
| 6 | 05 | stub | README.md | 298 | Monday briefing section says the Basket Risk Board section is not filled yet and two card buttons are disabled; 05-08/05-09 must replace the sentence (neither lists README.md) | fixed |  | 2026-12-07T09:14:03.248Z | 2026-12-07T09:21:28.908Z |
| 7 | 05 | unmet-truth | src/BasketRisk/Setup/Briefing.cls |  | BRF-01: no working way to open /basketrisk signed in from a browser (no Basic challenge, no session: a query-string login serves the page but its data request answers 401). 2026-12-07: the author opened http://superuser:SYS@localhost:52773/basketrisk/index.html in a browser and got 401, so the pre-authenticated URL of 05-02 does not work there. Fix applied 2026-12-07 (plan B, 1a4ce0b, 05-FIX-signin.md): anonymous GET now answers 401 with WWW-Authenticate: Basic. Open only for the pending human check that a browser shows the dialog and loads the page | fixed |  | 2026-12-07T09:14:03.339Z | 2026-12-07T12:18:40.688Z |
| 8 | 05 | stub | README.md | 300 | Monday briefing section says the board has no view for the Expiring stock card (it reads Unavailable while selected) and two card buttons are disabled; 05-09 must replace the sentence (its file list lacks README.md) | fixed |  | 2026-12-07T09:21:29.003Z | 2026-12-07T09:29:12.414Z |
| 9 | 05 | stub | web/index.html | 1033 | Selecting card 3 (Expiring stock) shows the board as Unavailable until 05-09 sends views.expiring (a missing view is never replaced by the default order) | fixed |  | 2026-12-07T09:21:29.098Z | 2026-12-07T09:29:12.508Z |
| 10 | 05 | unrun-verify | powerbi/basket-risk-board.pbit |  | The committed Power BI template has not been opened in Power BI Desktop since its cached queries were removed by script | fixed |  | 2026-12-07T18:45:15.538Z | 2026-12-07T19:31:32.108Z |
| 11 | 06 | unrun-verify | .planning/phases/06-packaging-and-demo/06-02-PLAN.md |  | 06-02 AC-22 author's look at the polished briefing (desktop first screen and phone width with one row open) is pending for the end-of-phase check | fixed |  | 2026-12-08T11:55:38.937Z | 2026-12-08T16:47:27.094Z |
| 12 | 06 | unrun-verify | scripts/workbench_up.sh |  | 06-05 default mode of workbench_up.sh (build and start) only run with a fake docker, never on a real one | open |  | 2026-12-08T16:08:47.525Z |  |
| 13 | 06 | unrun-verify | docs/images/workbench-dock-issue.png |  | Issue Details sentences not yet looked at in the Workbench; the image still shows the JSON (needs the author's instance) | fixed |  | 2026-12-08T17:36:13.300Z | 2026-12-08T17:39:48.267Z |
| 14 | 06 | unrun-verify | docs/images/workbench-dock-issue.png |  | Marked and labelled issue Details not applied to the author's instance nor looked at in the Workbench; the image still shows the sentences (needs a new approval) | fixed |  | 2026-12-08T18:10:00.303Z | 2026-12-08T18:19:42.334Z |
| 15 | 06 | unrun-verify | .planning/phases/06-packaging-and-demo/06-07-PLAN.md |  | 06-07 Task 1 verification 1, third command (read of the author's instance proving the demo account was not created there) not run | fixed |  | 2026-12-08T19:21:16.691Z | 2026-12-08T19:21:58.371Z |
| 16 | 06 | unrun-verify | README.md |  | 06-13 documented commands not run as written: by-hand IPM step c, ReplayUntil clear and restore (docs/guide.md), second instance (docs/development.md), demo removal command | open |  | 2026-12-08T21:19:27.047Z |  |
| 17 | quick-261214-ont | unmet-truth | web/index.html |  | 261214-ont: the Humidity history section (author-locked place) puts the board heading at 1161.4px at 1440x900, over the 1060px limit of AC-2 (06-UI-SPEC); briefing_layout_check.py ends LAYOUT-CHECK-FAIL AC-2; author decides | fixed |  | 2026-12-14T21:23:28.658Z | 2026-12-14T21:45:40.983Z |

````json
[
  {
    "id": 1,
    "kind": "unrun-verify",
    "phase": "02",
    "file": ".planning/phases/02-humidity-pipeline/02-08-PLAN.md",
    "line": null,
    "description": "02-08 Task 3 Workbench human-check of the humidity issues (D-01) not run",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-02T00:46:31.890Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 2,
    "kind": "deviation",
    "phase": "03",
    "file": ".planning/phases/03-zones-and-impact/03-02-SUMMARY.md",
    "line": null,
    "description": "03-02 RED evidence has no machine proof: tdd-red-evidence rejects IRIS %UnitTest output (INVALID_RED invalid_record); GREEN went ahead on manual assessment",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-03T10:22:10.642Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 3,
    "kind": "unrun-verify",
    "phase": "03",
    "file": ".planning/phases/03-zones-and-impact/03-08-PLAN.md",
    "line": null,
    "description": "03-08 Task 3 Workbench human-check of the humidity issues and the BasketRisk data model not run",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-03T11:58:41.593Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 4,
    "kind": "stub",
    "phase": "05",
    "file": "web/index.html",
    "line": 188,
    "description": "Card buttons Order baskets by supplier and Show affected baskets are disabled until 05-09 wires the card views",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-06T12:12:02.862Z",
    "resolved_at": "2026-12-07T09:29:12.325Z",
    "milestone": null
  },
  {
    "id": 5,
    "kind": "stub",
    "phase": "05",
    "file": "web/index.html",
    "line": 199,
    "description": "Basket Risk Board section holds only its heading and Loading until 05-08 builds the board",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-06T12:12:02.962Z",
    "resolved_at": "2026-12-07T09:21:28.810Z",
    "milestone": null
  },
  {
    "id": 6,
    "kind": "stub",
    "phase": "05",
    "file": "README.md",
    "line": 298,
    "description": "Monday briefing section says the Basket Risk Board section is not filled yet and two card buttons are disabled; 05-08/05-09 must replace the sentence (neither lists README.md)",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-07T09:14:03.248Z",
    "resolved_at": "2026-12-07T09:21:28.908Z",
    "milestone": null
  },
  {
    "id": 7,
    "kind": "unmet-truth",
    "phase": "05",
    "file": "src/BasketRisk/Setup/Briefing.cls",
    "line": null,
    "description": "BRF-01: no working way to open /basketrisk signed in from a browser (no Basic challenge, no session: a query-string login serves the page but its data request answers 401). 2026-12-07: the author opened http://superuser:SYS@localhost:52773/basketrisk/index.html in a browser and got 401, so the pre-authenticated URL of 05-02 does not work there. Fix applied 2026-12-07 (plan B, 1a4ce0b, 05-FIX-signin.md): anonymous GET now answers 401 with WWW-Authenticate: Basic. Open only for the pending human check that a browser shows the dialog and loads the page",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-07T09:14:03.339Z",
    "resolved_at": "2026-12-07T12:18:40.688Z",
    "milestone": null
  },
  {
    "id": 8,
    "kind": "stub",
    "phase": "05",
    "file": "README.md",
    "line": 300,
    "description": "Monday briefing section says the board has no view for the Expiring stock card (it reads Unavailable while selected) and two card buttons are disabled; 05-09 must replace the sentence (its file list lacks README.md)",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-07T09:21:29.003Z",
    "resolved_at": "2026-12-07T09:29:12.414Z",
    "milestone": null
  },
  {
    "id": 9,
    "kind": "stub",
    "phase": "05",
    "file": "web/index.html",
    "line": 1033,
    "description": "Selecting card 3 (Expiring stock) shows the board as Unavailable until 05-09 sends views.expiring (a missing view is never replaced by the default order)",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-07T09:21:29.098Z",
    "resolved_at": "2026-12-07T09:29:12.508Z",
    "milestone": null
  },
  {
    "id": 10,
    "kind": "unrun-verify",
    "phase": "05",
    "file": "powerbi/basket-risk-board.pbit",
    "line": null,
    "description": "The committed Power BI template has not been opened in Power BI Desktop since its cached queries were removed by script",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-07T18:45:15.538Z",
    "resolved_at": "2026-12-07T19:31:32.108Z",
    "milestone": null
  },
  {
    "id": 11,
    "kind": "unrun-verify",
    "phase": "06",
    "file": ".planning/phases/06-packaging-and-demo/06-02-PLAN.md",
    "line": null,
    "description": "06-02 AC-22 author's look at the polished briefing (desktop first screen and phone width with one row open) is pending for the end-of-phase check",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-08T11:55:38.937Z",
    "resolved_at": "2026-12-08T16:47:27.094Z",
    "milestone": null
  },
  {
    "id": 12,
    "kind": "unrun-verify",
    "phase": "06",
    "file": "scripts/workbench_up.sh",
    "line": null,
    "description": "06-05 default mode of workbench_up.sh (build and start) only run with a fake docker, never on a real one",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-08T16:08:47.525Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 13,
    "kind": "unrun-verify",
    "phase": "06",
    "file": "docs/images/workbench-dock-issue.png",
    "line": null,
    "description": "Issue Details sentences not yet looked at in the Workbench; the image still shows the JSON (needs the author's instance)",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-08T17:36:13.300Z",
    "resolved_at": "2026-12-08T17:39:48.267Z",
    "milestone": null
  },
  {
    "id": 14,
    "kind": "unrun-verify",
    "phase": "06",
    "file": "docs/images/workbench-dock-issue.png",
    "line": null,
    "description": "Marked and labelled issue Details not applied to the author's instance nor looked at in the Workbench; the image still shows the sentences (needs a new approval)",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-08T18:10:00.303Z",
    "resolved_at": "2026-12-08T18:19:42.334Z",
    "milestone": null
  },
  {
    "id": 15,
    "kind": "unrun-verify",
    "phase": "06",
    "file": ".planning/phases/06-packaging-and-demo/06-07-PLAN.md",
    "line": null,
    "description": "06-07 Task 1 verification 1, third command (read of the author's instance proving the demo account was not created there) not run",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-08T19:21:16.691Z",
    "resolved_at": "2026-12-08T19:21:58.371Z",
    "milestone": null
  },
  {
    "id": 16,
    "kind": "unrun-verify",
    "phase": "06",
    "file": "README.md",
    "line": null,
    "description": "06-13 documented commands not run as written: by-hand IPM step c, ReplayUntil clear and restore (docs/guide.md), second instance (docs/development.md), demo removal command",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-08T21:19:27.047Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 17,
    "kind": "unmet-truth",
    "phase": "quick-261214-ont",
    "file": "web/index.html",
    "line": null,
    "description": "261214-ont: the Humidity history section (author-locked place) puts the board heading at 1161.4px at 1440x900, over the 1060px limit of AC-2 (06-UI-SPEC); briefing_layout_check.py ends LAYOUT-CHECK-FAIL AC-2; author decides",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-12-14T21:23:28.658Z",
    "resolved_at": "2026-12-14T21:45:40.983Z",
    "milestone": null
  }
]
````
