---
schema_version: 1
open_count: 1
waived_count: 0
fixed_count: 0
total_count: 1
last_updated: 2026-12-02T00:46:31.890Z
---

# Broken Windows Ledger

> Cross-phase defect register. With `workflow.windows_enforce` enabled, `/gsd-ship` blocks while `open_count > 0`.
> Waive with `gsd-tools windows waive <id> "<reason>"` (reason required).
> Mark fixed with `gsd-tools windows fixed <id>`.

| id | phase | kind | file | line | description | status | reason | recorded_at | resolved_at |
|----|-------|------|------|------|-------------|--------|--------|-------------|-------------|
| 1 | 02 | unrun-verify | .planning/phases/02-humidity-pipeline/02-08-PLAN.md |  | 02-08 Task 3 Workbench human-check of the humidity issues (D-01) not run | open |  | 2026-12-02T00:46:31.890Z |  |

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
  }
]
````
