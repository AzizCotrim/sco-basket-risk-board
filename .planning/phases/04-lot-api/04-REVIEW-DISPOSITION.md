---
phase: 04
review: 04-REVIEW.md
titles: json
findings:
  - id: CR-01
    severity: critical
    disposition: open
    title: "In live mode the board reads `complete: true` right after a Service start, when no zone can have an issue yet"
  - id: WR-03
    severity: warning
    disposition: open
    title: "The board state is read before the holds, so a restart in between yields \"complete\" with deleted issues"
  - id: WR-04
    severity: warning
    disposition: open
    title: "A failed board save is only logged, so a live board can stay `complete: true` after a pending or failed sample"
  - id: WR-05
    severity: warning
    disposition: open
    title: "A zone hour lost to a failed `Step` is forgotten by the next answer, and the replay board still turns complete"
  - id: IN-08
    severity: info
    disposition: open
    title: "The Service class comment now contradicts itself about failed sends"
  - id: IN-09
    severity: info
    disposition: open
    title: "No test runs a live-mode Service cycle"
  - id: IN-10
    severity: info
    disposition: open
    title: "`TestContext` cannot tell whether `Context` returns the saved board"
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
open: 15
total: 16
recorded: 2026-12-04T00:36:54.499Z
---

# Phase 04: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| CR-01 | critical | open | Author decided on 2026-12-04 to fix (04-UAT.md test 9, gap G-04-9): option A, live board complete only after ConsecutiveHours answered samples |
| WR-03 | warning | open | Author decided on 2026-12-04 to fix (04-UAT.md test 9, gap G-04-9) |
| WR-04 | warning | open | Author decided on 2026-12-04 to fix (04-UAT.md test 9, gap G-04-9) |
| WR-05 | warning | open | Author decided on 2026-12-04 to fix (04-UAT.md test 9, gap G-04-9) |
| IN-08 | info | open | - |
| IN-09 | info | open | - |
| IN-10 | info | open | - |
| WR-01 | warning | fixed | Author chose option B on 2026-12-03 (04-UAT.md test 2, gap G-04-2, D-38 to D-40): humidityBoard {complete, lastHour} in both lot answers from BasketRisk.Humidity.BoardState, summary warning, README rebuild window; plans 04-09 to 04-13 (not in the current review) |
| WR-02 | warning | open | - (not in the current review) |
| IN-01 | info | open | - (not in the current review) |
| IN-02 | info | open | - (not in the current review) |
| IN-03 | info | open | - (not in the current review) |
| IN-04 | info | open | - (not in the current review) |
| IN-05 | info | open | - (not in the current review) |
| IN-06 | info | open | - (not in the current review) |
| IN-07 | info | open | - (not in the current review) |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
