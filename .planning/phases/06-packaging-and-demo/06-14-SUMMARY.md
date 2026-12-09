---
phase: 06-packaging-and-demo
plan: 14
subsystem: packaging
tags: [publication-scan, secrets, checklist, open-exchange, bash]

requires:
  - phase: 06-packaging-and-demo
    provides: "06-13 README and docs/openexchange.md, 06-07 deploy/demo.env"
provides:
  - "scripts/scan_publish.sh: tree and full-history scan with 9 rules, image list and author addresses"
  - "docs/submission-checklist.md: dated, ordered publication steps with the texts taken from docs/openexchange.md"
  - "docs/scan-accepted.txt: the findings the author accepted, with reasons"
affects: [06-15, 06-16]

actuals:
  tokens: 4700
  tasks: 3
  commits: 4
plan_head_before: 994a5f5ccc23538836a12b2958a4f306dc1ec30e
plan_head_after: be1f34d979e488bf2eb419f8adb7300d05f0c42c

tech-stack:
  added: []
  patterns:
    - "Findings print rule, place, file and commit only; the allow rule is applied to the matched text, not to the line"

key-files:
  created:
    - scripts/scan_publish.sh
    - docs/submission-checklist.md
    - docs/scan-accepted.txt
  modified:
    - .planning/codebase/ARCHITECTURE.md
    - .planning/phases/01-sco-spike/01-RESEARCH.md
    - .planning/phases/02-humidity-pipeline/02-RESEARCH.md
    - .planning/phases/03-zones-and-impact/03-NOTES.md
    - .planning/phases/05-monday-briefing/05-01-SUMMARY.md

key-decisions:
  - "Author, 2026-12-09, Task 3: accept findings 1-6 and 12-37, fix 7-11 in HEAD, rotate none (followed the recommendation)"
  - "History is not rewritten (D-28); the home path stays in 5 old commits and is accepted"

patterns-established: []

requirements-completed: [PKG-05]

coverage:
  - id: D1
    description: "The scan finds a secret that only lives in history (added in one commit, removed in the next)"
    requirement: PKG-05
    verification:
      - kind: other
        ref: "planted repo: scan_publish.sh --repo <tmp> | grep -c '^SCAN-FINDING private-key history ' prints 1"
        status: pass
    human_judgment: false
  - id: D2
    description: "Rules for tokens, passwords, ignored files, IPv4, home paths and e-mail fire on a planted repo; SYS and the demo password of deploy/demo.env are allowed; no matched text is printed"
    requirement: PKG-05
    verification:
      - kind: other
        ref: "two planted repos, output grepped for the planted values (0 hits)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Checklist with every step dated (2026-12-16, 12-18, 12-19), the IPM box and the order"
    requirement: PKG-05
    verification:
      - kind: other
        ref: "grep -Ec '2026-12-16|2026-12-18|2026-12-19|Publish in Package manager' docs/submission-checklist.md prints 10"
        status: pass
    human_judgment: true
    rationale: "The author follows the checklist; the Open Exchange form fields and the contest application button were not seen by the agent"
  - id: D4
    description: "After the author's decisions the scan ends with SCAN-PUBLISH-OK findings=0"
    requirement: PKG-05
    verification:
      - kind: other
        ref: "bash scripts/scan_publish.sh | tail -1 -> SCAN-PUBLISH-OK findings=0 accepted=32"
        status: pass
    human_judgment: false

duration: 25min
completed: 2026-12-09
status: complete
---

# Phase 6 Plan 14: Publication scan and checklist Summary

**A bash/git/grep scan of HEAD and the full history of every branch that ends in SCAN-PUBLISH-OK once the author has
decided each finding, plus a dated checklist for repo, Open Exchange, contest and video.**

## Performance

- **Duration:** about 25 min of wall clock, the wait for the author's decision included
- **Tasks:** 3 of 3 (Task 3 was the author's decision)
- **Commits:** 4 before this summary

## Task Commits

1. **Task 1 (tracer)** - `07a395f` (feat): the private-key rule over tree and history, proven on a planted repo
2. **Task 2** - `cd33317` (feat): full rule set, image list, author counts, checklist, empty accepted file
3. **Task 3 (decision)** - `08904db` (docs) fixes items 7-11 in HEAD, `be1f34d` (docs) records the accepted items

## What the scan does

`bash scripts/scan_publish.sh [--repo DIR]` prints `SCAN-FINDING <rule> <tree|history> <file> <HEAD|commit>` and never
the matched text. Rules: private-key, token-github, token-aws, token-generic, password, ipv4, home-path, email,
ignored-file. It also prints `SCAN-IMAGE` for every tracked image and `SCAN-AUTHOR <n> <address>` for the commit
authors (information, not findings). The last line is `SCAN-PUBLISH-OK` or `SCAN-PUBLISH-REVIEW` (exit 1).

History is read with `git log -G` and a second look at the added lines only, so a commit that merely removed a secret
is not a finding. The refs are all branches, the branches of `origin` and the tags; `upstream` is left out because a push
does not publish it.

The allow rules are in the script: `SYS` (the documented local login), the demo password read from
`deploy/demo.env` of the scanned repo, example/localhost/`.invalid` e-mail domains, loopback and `0.0.0.0`,
`/home/irisowner` and a few generic users, and values that are not literals (paths, `:-` defaults, `...`, `%s`, a
markdown code span, the IRIS ini placeholder). An allow rule is applied to the matched text, so one allowed match does
not hide another on the same line.

## The author's decisions (Task 3, 2026-12-09)

"accept 1-6,12-37; fix 7-11; rotate none" (the author followed the recommendation; relayed by the coordinator).

| Items | Rule | Decision |
|---|---|---|
| 1-6 | email | accepted: public contact of the Open Exchange team |
| 7-11 | home-path (HEAD) | fixed: the local checkout path replaced by `<repo>` in 5 `.planning` files |
| 12-16 | home-path (history) | accepted: Linux user name in old commits, history not rewritten (D-28) |
| 17-33 | ignored-file | accepted: contest CSVs from one commit that is also on `upstream/main` |
| 34-35 | password | accepted: false positive, prose in an error message |
| 36-37 | private-key | accepted: fake key header in this plan's own planted test |

Nothing was rotated: no real password ever passed through the repo. The published demo login and `superuser` / `SYS`
are public on purpose. The result: `SCAN-PUBLISH-OK findings=0 accepted=32`
(`build/scan-publish.txt`, not tracked).

`docs/scan-accepted.txt` matches by rule and file for tree and history alike; a new file with the same name and rule
would be accepted without a look. Review it again if a listed file is edited before publication.

## Deviations from Plan

**1. [Rule 1 - Bug] Patterns tuned after the first full run.** The first run had 71 findings, most of them noise:
`:-SYS` shell defaults, `SECRETS=/opt/...` paths, `IRISPassword=...`, format placeholders, calls such as
`password=..Random()`. The password rule now needs a delimiter after the value and the allow rule for non-literals was
added. The allow rule first applied to the whole line, which hid a second address on the same line (found with a planted
repo); it now applies to the matched text.

**2. [Rule 2 - Missing statement] The checklist states two things the plan did not list:** the GitHub visibility steps,
and a GitHub release only if the Open Exchange form asks for one.

**Total:** 2. No threshold, duration, zone factor, soft-product list or KPI definition changed.

## Notes and limits

- **The author still has to open the 5 tracked images personally before publication.** This is not confirmed. The
  scan only lists them: `docs/images/briefing-desktop.png`, `docs/images/briefing-phone.png`,
  `docs/images/workbench-dock-issue.png`, `powerbi/screenshots/supplier-ranking.png`,
  `powerbi/screenshots/supplier-selected.png`.
- PKG-05 is marked complete in REQUIREMENTS.md at the coordinator's instruction, but this plan only prepares it:
  the Open Exchange publication, the contest application (by 2026-12-18) and the video (by 2026-12-19) are the
  author's steps and none was done (D-17). The probe row PKG-05 stays a flagged assumption for 06-16.
- The commit author address (597 commits of the author) becomes public with the repo; the scan reports it as information.
- The wording of the contest application button and the Open Exchange form fields come from past practice, not from
  the contest description; the checklist says so.
- Patterns can miss an unknown secret format; the author's look at the list stays part of the gate.
- Nothing was made public, published or submitted. History was not rewritten.

## Known Stubs

None.

## Threat Flags

None. The scan only reads the repository; output goes to `build/`, which is not tracked.

## User Setup Required

None for this plan. For publication: the steps of `docs/submission-checklist.md`.

## Next Phase Readiness

06-15 (clean-clone run and redeploy) and the author's publication can follow. Re-run the scan before making the repo
public: any commit after this one is not covered by the decisions above.

## Self-Check: PASSED

Found: `scripts/scan_publish.sh`, `docs/submission-checklist.md`, `docs/scan-accepted.txt`; commits `07a395f`, `cd33317`,
`08904db` and `be1f34d` are ancestors of HEAD.

---
*Phase: 06-packaging-and-demo*
*Completed: 2026-12-09*
