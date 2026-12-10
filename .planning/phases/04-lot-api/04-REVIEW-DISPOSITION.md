---
phase: 04
review: 04-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: open
    title: "README Bonus Table says the Online Demo is \"Not claimed / Not deployed\" while the same README links the live demo"
  - id: WR-02
    severity: warning
    disposition: fixed
    title: "A level change resets any non-\"open\" status of the issue to \"open\" and clears its resolution fields, not only \"closed\""
  - id: WR-03
    severity: warning
    disposition: open
    title: "[necessity] The documentation-database branch of `WebApp` cannot run: `DOCSDATABASE` is `\"\"` and `docs-src/` does not exist"
  - id: WR-04
    severity: warning
    disposition: open
    title: "The install publishes the superserver and web port on all host interfaces while `superuser` / `SYS` is the login"
  - id: WR-05
    severity: warning
    disposition: fixed
    title: "Tests change live tables inside transactions that other processes can read, while the production may be running"
  - id: IN-01
    severity: info
    disposition: open
    title: "`PipelineTest.Clean` and `Feed` dereference `\"\".\"window_days\"` when the zone key has no run for the test date"
  - id: IN-02
    severity: info
    disposition: open
    title: "`docs/openapi.json` marks `BriefingData` keys as required and says unbuilt keys are left out, and points at an internal plan"
  - id: IN-03
    severity: info
    disposition: open
    title: "`Lots.Problem` accepts `subject=\"basket\"` for `badRequest` and answers with the item text"
  - id: IN-04
    severity: info
    disposition: open
    title: "`ItemLots` looks up holds by exact case, while `CheckLinks` joins zones by SQL equality"
  - id: IN-05
    severity: info
    disposition: open
    title: "`CheckLinks` builds its SQL by concatenating a class parameter"
  - id: IN-07
    severity: info
    disposition: open
    title: "In live mode the API date and the pipeline date differ, and the Service comment says otherwise"
  - id: IN-22
    severity: info
    disposition: deferred
    title: "The README does not say that `lastHour` is UTC, although it now tells the reader to judge the age of the board by it"
  - id: IN-23
    severity: info
    disposition: deferred
    title: "The README suggests that `issueData` lists the affected orders of each basket, but it holds only their number"
  - id: WR-13
    severity: warning
    disposition: fixed
    title: "In replay mode `lastHour` cannot show how old the board is, so the advice for a stopped Service does not work"
  - id: WR-12
    severity: warning
    disposition: fixed
    title: "A disabled or stopped humidity Service leaves the board `complete: true`, and the README rules do not say so"
  - id: IN-21
    severity: info
    disposition: fixed
    title: "The README says the answer key was written before the lot code, but the committed file was regenerated after it"
  - id: WR-11
    severity: warning
    disposition: open
    title: "Impossible-state guard: `LastSentLiveHour'=\"\"` in the clock set back guard"
  - id: IN-11
    severity: info
    disposition: open
    title: "A live sample that skips an hour restarts the count in memory only, so the board can read complete while it is in flight"
  - id: IN-14
    severity: info
    disposition: open
    title: "`OnProcessInput` is about 125 lines with interleaved replay and live rules"
  - id: IN-17
    severity: info
    disposition: open
    title: "`LastLiveHour` and `LastHour` are documented as \"handed to the Process\" but are set only on an answered sample"
  - id: IN-18
    severity: info
    disposition: open
    title: "The Service header still states the poll rule without the new exception, and \"the last live hour\" is now ambiguous"
  - id: IN-19
    severity: info
    disposition: fixed
    title: "The README says the last sent hour is later than `lastHour` after a lost or not-evaluated answer, which is not always so"
  - id: IN-20
    severity: info
    disposition: open
    title: "No test sets the clock back before any answer or after a not-evaluated answer, and one test comment still describes the D-47 rule"
  - id: WR-10
    severity: warning
    disposition: fixed
    title: "The clock set back guard ignores an hour that was sent but not answered, so the board can still turn complete on samples that evaluate nothing"
  - id: IN-16
    severity: info
    disposition: open
    title: "The OpenAPI description of `complete` does not mention a clock set back"
  - id: WR-08
    severity: warning
    disposition: fixed
    title: "A clock set back across an hour boundary makes the live Service send and count an earlier hour"
  - id: WR-09
    severity: warning
    disposition: fixed
    title: "Impossible-state guard: `LastLiveCall'=\"\"` in the live poll gate"
  - id: IN-10
    severity: info
    disposition: open
    title: "`TestContext` cannot tell whether `Context` returns the saved board"
  - id: IN-13
    severity: info
    disposition: open
    title: "No test fails if the REST methods stop passing the board source"
  - id: IN-15
    severity: info
    disposition: fixed
    title: "The documented causes of a skipped live hour leave out a weather answer without the current hour"
  - id: WR-06
    severity: warning
    disposition: fixed
    title: "A failed send discards an owed evaluated save, so `lastHour` loses the last answered sample"
  - id: WR-07
    severity: warning
    disposition: fixed
    title: "The live poll is timed from the end of the previous send, so with the defaults whole hours are bound to be skipped"
  - id: IN-12
    severity: info
    disposition: open
    title: "The Service header still says a live hour is never sent twice and polls are at most one per interval"
  - id: CR-01
    severity: critical
    disposition: fixed
    title: "In live mode the board reads `complete: true` right after a Service start, when no zone can have an issue yet"
  - id: IN-08
    severity: info
    disposition: fixed
    title: "The Service class comment now contradicts itself about failed sends"
  - id: IN-09
    severity: info
    disposition: fixed
    title: "No test runs a live-mode Service cycle"
  - id: IN-06
    severity: info
    disposition: open
    title: "The REST password is passed on the `curl` command line"
open: 20
total: 37
recorded: 2026-12-10T21:32:39.449Z
---

# Phase 04: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | open | - |
| WR-02 | warning | fixed | Fixed on 2026-12-10 by quick task 261210-q52 as the review proposes (D-04, D-35): `Upsert` reopens only a `closed` issue; an issue in any other status (open, a `workflow*` value or empty) keeps its status, `resolutionNote` and `resolutionType`, and its severity, urgency, description and issueData are updated in place; `IssueTest.TestWorkflowStatusKept` covers a workflow status and `TestReopenClearsResolution` still covers the closed reopen. |
| WR-03 | warning | open | - |
| WR-04 | warning | open | - |
| WR-05 | warning | fixed | Mitigated on 2026-12-10 by quick task 261210-qjg with a refuse-to-run guard, not a private copy (author's option (c): the Lot code names the live tables in fixed SQL, so a copy would need production changes). `LotServiceTest.OnBeforeAllTests` fails the class before any live row is changed while `BasketRisk.Humidity.Service` is enabled in the running SCO production and its humidity board is not complete, the review's fallback. The message names the cause and the two ways forward (wait for the board to be complete or disable the Service). The guard only reads the production and the board and never stops or reconfigures them. `TestReplayGuard` covers both outcomes and the fail-closed inputs. No production code, README or docs changed. |
| IN-01 | info | open | - |
| IN-02 | info | open | - |
| IN-03 | info | open | - |
| IN-04 | info | open | - |
| IN-05 | info | open | - |
| IN-07 | info | open | - (not in the current review) |
| IN-22 | info | deferred | Author decided on 2026-12-05, at the close of the phase 04 UAT, to defer this text-only finding to Phase 6, which already changes the README (author's gap round criterion); nothing changed (not in the current review) |
| IN-23 | info | deferred | Author decided on 2026-12-05, at the close of the phase 04 UAT, to defer this text-only finding to Phase 6, which already changes the README (author's gap round criterion); nothing changed (not in the current review) |
| WR-13 | warning | fixed | Author chose option A on 2026-12-05 (04-UAT.md test 46, gap G-04-46): the README "A Service that is not running" sub-bullet now has the review's text, which keeps the first sentence and says that in live mode `lastHour` shows how old the saved board is, while in replay `lastHour` is a replayed hour and a finished replay shows the same value whether the Service runs or not, so the host is checked with `BasketRisk.Setup.Production.Status()` (the `@@JOB` and `@@RUNNING` lines); text only, no code, setting, restart or openapi change; the WR-12 row keeps the plan 04-32 record; plan 04-33 (not in the current review) |
| WR-12 | warning | fixed | Author chose option A on 2026-12-05 (04-UAT.md test 43, gap G-04-43): the README "Humidity board" rule has the review's sub-bullet "A Service that is not running", which says that a disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, `complete: true` included, until the next start, and that `lastHour` shows how old it is; by the author's choice the code is unchanged (no OnTearDown) and no setting, restart or openapi change was made; plan 04-32 (not in the current review) |
| IN-21 | info | fixed | Author chose option A on 2026-12-05 (04-UAT.md test 44, gap G-04-44): the README "Check" paragraph now says, in the review's words, that the expected lots and counts were first committed before the lot code existed (4f1677a) and that the `humidityBoard` fields were added later by regenerating the file with the same script (2d6ce3a), before the answers carried them (6eb2b74); data/lot-expected.json and the scripts are unchanged; plan 04-32 (not in the current review) |
| WR-11 | warning | open | - (not in the current review) |
| IN-11 | info | open | - (not in the current review) |
| IN-14 | info | open | - (not in the current review) |
| IN-17 | info | open | - (not in the current review) |
| IN-18 | info | open | - (not in the current review) |
| IN-19 | info | fixed | Author decided on 2026-12-05 to correct the sentence with the review text (04-UAT.md test 38, gap G-04-38): the README "A clock set back" bullet now says the last sent hour can differ from `lastHour`, for example it is later when an answered run goes on and the next answer is lost or says a zone could not be evaluated; no code, setting or openapi change; plan 04-31 (not in the current review) |
| IN-20 | info | open | - (not in the current review) |
| WR-10 | warning | fixed | Author chose option A on 2026-12-05 (04-UAT.md test 32, gap G-04-32, D-48, a change to D-47): the live clock set back guard compares with the last hour sent, answered or not; plans 04-28, 04-29, 04-30. The Event Log warning and the README bullet both name the last sent hour, as recommended with test 33 (planner reading in D-48) (not in the current review) |
| IN-16 | info | open | - (not in the current review) |
| WR-08 | warning | fixed | Author chose option A on 2026-12-05 (04-UAT.md test 22, gap G-04-22, D-47): a live clock hour before the last answered one is neither sent nor counted; the Service writes a warning and saves the board incomplete; plans 04-25, 04-26, 04-27 (not in the current review) |
| WR-09 | warning | fixed | Author decided on 2026-12-05 to remove it with the WR-08 fix (04-UAT.md test 22, gap G-04-22, D-47): the live poll gate keeps the two conditions that can differ; plan 04-25 (not in the current review) |
| IN-10 | info | open | - (not in the current review) |
| IN-13 | info | open | - (not in the current review) |
| IN-15 | info | fixed | Author decided on 2026-12-05 to fix the text (04-UAT.md test 24, gap G-04-22, D-47): README.md and docs/openapi.json name a weather answer without the hour as a cause of a skipped live hour; plan 04-27 (not in the current review) |
| WR-06 | warning | fixed | Author decided on 2026-12-04 to fix as the review proposes (04-UAT.md test 17, gap G-04-17, D-45, D-46 (6)): an owed answered hour is carried into a newer not-complete save; plan 04-22 (not in the current review) |
| WR-07 | warning | fixed | Author chose option A on 2026-12-04 (04-UAT.md test 17, gap G-04-17, D-45, D-46 (1) to (4)): a new live clock hour is polled at once, LivePollSeconds only spaces repeated polls of the same hour, one Event Log warning per live count restart; LivePollSeconds above 3600 not decided; plans 04-21, 04-23, 04-24 (not in the current review) |
| IN-12 | info | open | - (plan 04-21 reworded the quoted header sentence for WR-07; the disposition stays the author's) (not in the current review) |
| CR-01 | critical | fixed | Author chose option A on 2026-12-04 (04-UAT.md test 9, gap G-04-9, D-42, D-43, D-44): live board complete only after ConsecutiveHours answered samples since the start or since a passed-over hour; plans 04-14, 04-19, 04-17, 04-18 (not in the current review) |
| IN-08 | info | fixed | Fixed with the Service header rewrite that gap G-04-9 lists; plan 04-19 (not in the current review) |
| IN-09 | info | fixed | Author chose a live cycle test over an override on 2026-12-04 (04-UAT.md test 10, gap G-04-10); plans 04-14, 04-15 and 04-19 (not in the current review) |
| IN-06 | info | open | - (not in the current review) |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
