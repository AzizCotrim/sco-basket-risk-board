---
phase: 04
review: 04-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "A missing issue reads as \"stock is free\" while the board is being rebuilt or was never evaluated"
  - id: WR-02
    severity: warning
    disposition: open
    title: "A second zone link row for a lot silently double counts its stock"
  - id: IN-01
    severity: info
    disposition: open
    title: "Any `level` text in `issueData` is passed through to the API"
  - id: IN-02
    severity: info
    disposition: open
    title: "Impossible-state guard: stream handling of `issueData` in `Level`"
  - id: IN-03
    severity: info
    disposition: open
    title: "No test shows that the `issueData` level takes precedence over the severity"
  - id: IN-04
    severity: info
    disposition: open
    title: "Not every error body is `{error, message}`"
  - id: IN-05
    severity: info
    disposition: open
    title: "`check_lots.sh` does not take the shared container lock"
  - id: IN-06
    severity: info
    disposition: open
    title: "The REST password is passed on the `curl` command line"
  - id: IN-07
    severity: info
    disposition: open
    title: "In live mode the API date and the pipeline date differ, and the Service comment says otherwise"
open: 8
total: 9
recorded: 2026-12-03T19:17:10.156Z
---

# Phase 04: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | fixed | Author chose option B on 2026-12-03 (04-UAT.md test 2, gap G-04-2, D-38 to D-40): humidityBoard {complete, lastHour} in both lot answers from BasketRisk.Humidity.BoardState, summary warning, README rebuild window; plans 04-09 to 04-13 |
| WR-02 | warning | open | - |
| IN-01 | info | open | - |
| IN-02 | info | open | - |
| IN-03 | info | open | - |
| IN-04 | info | open | - |
| IN-05 | info | open | - |
| IN-06 | info | open | - |
| IN-07 | info | open | - |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
