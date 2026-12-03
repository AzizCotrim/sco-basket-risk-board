---
schema_version: 1
open_count: 3
waived_count: 0
fixed_count: 0
total_count: 3
last_updated: 2026-12-03T11:58:41.593Z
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
  }
]
````
