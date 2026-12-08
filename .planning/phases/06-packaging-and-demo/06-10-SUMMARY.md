---
phase: 06-packaging-and-demo
plan: 10
subsystem: infra
tags: [deploy, ssh, caddy, lets-encrypt, docker-compose, preflight, runbook]

requires:
  - phase: 06-packaging-and-demo
    provides: "06-07 demo_up.sh --server (CA and host echo), 06-08 check_demo.sh --external --ca-file, 06-NOTES sizing"
provides:
  - "scripts/deploy_demo.sh preflight|deploy: approval-gated deploy over SSH, with a network-free local dry run"
  - "scripts/test_deploy_demo.py: 43 tests against a fake server and a fake check"
  - "deploy/letsencrypt-staging-roots.pem: trust of the staging check"
  - "docs/deploy.md: runbook of the online demo"
affects: [06-12, 06-13, 06-15]

actuals:
  tokens: 16851
  tasks: 3
  commits: 5
plan_head_before: dafdd2a31a5c177a3227aef3ac2e7a9e60bd932f
plan_head_after: dd32c4c6611e6251984d6a6bb2249419755ee9d1

tech-stack:
  added: []
  patterns:
    - "The fake ssh of the tests runs the script's real remote commands with bash against fake docker, ss and df"
    - "The remote side prints facts only; this machine judges them and fails closed on anything unreadable"

key-files:
  created:
    - scripts/deploy_demo.sh
    - scripts/test_deploy_demo.py
    - deploy/letsencrypt-staging-roots.pem
    - docs/deploy.md
  modified: []

key-decisions:
  - "Executor choice, not an author rule: preflight asks 2560 MiB of memory (twice the measured 1273 MiB) and 15360 MiB free on /opt (about twice the measured 7.6 GB), 5120 MiB when the demo is already running"
  - "Executor choice, not an author rule: a deploy is refused while any tracked file has an uncommitted change"
  - "Executor choice, not an author rule: preflight asks Linux only, no distribution and no minimum Docker version beyond Compose 2.24"
  - "Four staging roots are trusted: the documentation page lists Yearning Yucca YE and Yonder Yam YR besides Pretend Pear X1 and Bogus Broccoli X2 (the plan said to use what the page names)"

patterns-established: []

# copied from the plan. DEMO-02 is NOT complete: nothing was deployed; 06-11 and 06-12 are open
requirements-completed: [DEMO-02]

coverage:
  - id: D1
    description: "No connection without DEPLOY_APPROVED=yes; the dry run builds the archive and the server commands with no network use"
    requirement: DEMO-02
    verification:
      - kind: e2e
        ref: "plan Task 1 verify: DEPLOY-DRYRUN-OK; exit 3 without approval; demo_up.sh line found once per mode; archive holds the 5 files and no dataset/ or build/"
        status: pass
      - kind: integration
        ref: "scripts/test_deploy_demo.py#test_deploy_unapproved_sends_nothing"
        status: pass
    human_judgment: false
  - id: D2
    description: "Preflight accepts an empty server or the running demo and refuses every other holder of 80 and 443, low resources and missing tools"
    requirement: DEMO-02
    verification:
      - kind: integration
        ref: "scripts/test_deploy_demo.py, Preflight class (test_preflight_demo_* 8 cases)"
        status: pass
      - kind: manual_procedural
        ref: "the real preflight commands run on this machine through a local stand-in for ssh: PREFLIGHT-OK; docker publisher and stats output formats match the parser"
        status: pass
    human_judgment: true
    rationale: "The memory and disk limits are executor choices for the author to confirm, and no real server was read"
  - id: D3
    description: "Deploy sends the committed ref, requires the Caddy CA and host echo and the release's mounts, then the outside check with the mode's trust; reruns keep the secrets"
    requirement: DEMO-02
    verification:
      - kind: integration
        ref: "scripts/test_deploy_demo.py, test_deploy_acme_*, test_deploy_mounts_*, test_deploy_check_*; 9 broken copies of the script each failed at least one test"
        status: pass
    human_judgment: true
    rationale: "Proven against a fake server only; the first real run is 06-12"
  - id: D4
    description: "The staging check trusts only certificates whose subject carries (STAGING)"
    verification:
      - kind: integration
        ref: "plan Task 2 verify: STAGING-ROOTS-OK, 4 certificates, 4 staging subjects"
        status: pass
      - kind: other
        ref: "a certificate issued by the staging environment verified against this file"
        status: unknown
    human_judgment: true
    rationale: "No staging certificate was requested or fetched; the first one is seen in 06-12"
  - id: D5
    description: "Runbook with the DNS record, certificate order, sizing, restart, update and rollback"
    requirement: DEMO-02
    verification:
      - kind: other
        ref: "docs/deploy.md: 10 sections, DEPLOY_APPROVED=yes present, no IP address"
        status: pass
    human_judgment: true
    rationale: "Whether it is short and clear enough is for the author to read"

duration: 9min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 10: Deploy over SSH Summary

**One approval-gated script preflights the server, ships a committed ref, starts the demo, proves Caddy's
certificate authority and the mounted release and then checks the site from outside; it was tested against a
fake server only, and nothing was deployed.**

## Performance

- **Duration:** about 9 min of wall clock
- **Started:** 2026-12-08T19:45:09Z
- **Completed:** 2026-12-08T19:55Z
- **Tasks:** 3 of 3
- **Files:** 4 created
- **Commits:** 5 before this summary

## Task Commits

1. **Task 1 (tracer)** - `5144df8` (feat): approval gate and local dry run. Tracer verify rerun passed
2. **Task 2 (TDD)** - RED `cf1b676`, staging roots `f1f7056`, GREEN `6dd629d`
3. **Task 3** - `dd32c4c` (docs): runbook

## TDD record

- **RED:** `check tdd-red-evidence` answered `RED_EVIDENCE_OK` (target `test_preflight_demo_running_ok`; 43
  tests, 39 failed, 4 passed). Assessment: the target ran and failed on its assertion because the remote path
  answered `remote not built yet`. The 4 that passed cover what Task 1 had already built.
- **GREEN:** 43 of 43. No refactor commit.

## Verification

| Check | Result |
|-------|--------|
| Task 1 verify (3 commands) and acceptance | 1; 1; 1 and 1; 5 and 0 |
| Task 2, full suite / preflight_demo / acme and mounts | OK; 8 (6 or more); 11 (8 or more) |
| Task 2, staging roots and acceptance greps | 1; 0, 2, 2 and 13, 1 and 1 |
| Task 3 verify and acceptance | 10; 4; 0 |

Beyond the plan: the preflight commands ran on this machine through a stand-in for ssh that refuses anything
else, and the mount command ran against the stopped `basket-risk-demo` containers (`docker ps -aq`). Both only
read. The author's four containers stayed up.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Security] Host argument that ssh would read as an option**
- **Issue:** the plan's pattern allows a user or host that starts with `-`
- **Fix:** both refused, and `--` is passed before the host
- **Commit:** `5144df8`, `6dd629d`

**2. [Rule 2 - Correctness] Fail closed where the plan is silent**
- Unreadable `ss` or `docker ps`, an incomplete server answer, a ref without the files the server needs, a
  `/opt/basket-risk-board` that is a real directory and a mount source with `/../` are refused
- **Commit:** `5144df8`, `6dd629d`

**3. [Rule 1 - Bug] One disk limit would break the redeploy**
- **Issue:** the install takes about 7.6 GB, so a server that passed empty could fail the next deploy, against
  the plan's own truth
- **Fix:** a lower limit while the demo runs
- **Commit:** `6dd629d`

**4. [Rule 3] Added `ServerAliveInterval=30`:** the board step prints nothing for several minutes.

---

**Total deviations:** 4 auto-fixed. **Impact:** none on the app; no scope added.

## Issues Encountered

One editing command failed on a repeated heredoc delimiter. It changed no file (checked with `git status`),
and the script was written with the file tool.

## Known Stubs

None.

## User Setup Required

None now. Before 06-12 the author gives the SSH login, creates the DNS record and approves each run
(`docs/deploy.md`).

## Next Phase Readiness

- **Not tested:** a real SSH session, a real server, the ACME requests, the staging roots against a real
  staging certificate, a server reboot, and `demo_up.sh --server` beyond `--render-only` (06-07).
- **For 06-12, an update over a running demo:** `sco` mounts no file of the checkout, so it is recreated only
  when its Compose definition changes. `bootstrap.sh` then keeps filled tables and a replay that is on, and
  running production hosts are not restarted: a change to the humidity pipeline may not act until `sco` is
  restarted. The runbook says so. The plan's mount check does not cover this.
- Preflight does not check that the SSH user may write in `/opt`; the upload step would fail.
- The outside check uses this machine's working tree (figures, login, roots), not the files of `--ref`.
- The archive is the whole commit, `.planning/` included. Caddy serves none of it.
- DEMO-02 stays pending.

## Self-Check: PASSED

The 4 files and the 5 commits exist on the branch.
