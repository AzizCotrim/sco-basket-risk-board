---
phase: 06-packaging-and-demo
plan: 07
subsystem: infra
tags: [demo, caddy, docker-compose, iris-security, read-only, deepsee]

requires:
  - phase: 06-packaging-and-demo
    provides: "06-01 compose.yaml and web gateway files, 06-06 bootstrap.sh, 06-09 the clean-clone install"
provides:
  - "bash scripts/demo_up.sh --local: demo mode behind Caddy on http://localhost:8080, Compose project basket-risk-demo"
  - "--server and --render-only: the CA and host given by the caller, proven with caddy adapt before any start"
  - "BasketRisk.Setup.DemoUser: Ensure, Verify, CheckDefaults, EnsureCacheMapping, ReplacePassword"
  - "deploy/demo.env: the published demo login"
  - "bootstrap.sh --no-http-checks"
affects: [06-08, 06-10, 06-12, 06-13, 06-15]

actuals:
  tokens: 12519
  tasks: 3
  commits: 7
plan_head_before: 22fc201c963a364bde6f02ed83f8c468d42a0d23
plan_head_after: 3f33e0887581da651f9679c8d91c27392dfd66b4

tech-stack:
  added: ["caddy:2.11@sha256:4851e54a46b206517c574821bb5cc67f170d2156041e9fbc4c9193b45e84a75b"]
  patterns:
    - "Allow-list proxy: it checks the published login and forwards an internal one"
    - "Account claims are proven inside IRIS (Verify, CheckDefaults), not through the proxy"

key-files:
  created:
    - compose.demo.yaml
    - compose.demo-server.yaml
    - deploy/Caddyfile
    - deploy/demo.env
    - scripts/demo_up.sh
    - src/BasketRisk/Setup/DemoUser.cls
    - src/BasketRisk/Test/DemoUserTest.cls
  modified:
    - scripts/bootstrap.sh
    - .planning/phases/06-packaging-and-demo/06-NOTES.md

key-decisions:
  - "Author, 2026-12-08: published demo user sam; the password was approved and is in deploy/demo.env, public on purpose"
  - "Author: demo mode only, DeepSee.Cache.* of SC is mapped to IRISTEMP; no new privilege; the README must say it (06-13)"
  - "Author: Verify refuses write on any %DB_ resource except %DB_IRISTEMP"
  - "Author: demo mode only, UnknownUser gets a random password that is not stored"

patterns-established: []

requirements-completed: [DEMO-01]

coverage:
  - id: D1
    description: "Demo mode comes up on its own project from the README command in a judge's shell and answers on port 8080 with the published login"
    requirement: DEMO-01
    verification:
      - kind: e2e
        ref: "SCO_CONTAINER=basket-risk-board-sco-1 bash scripts/demo_up.sh --local -> 5 required lines, DEMO-UP-OK user=sam; CHECK-LOTS-OK cases=13, CHECK-BRIEFING-OK"
        status: pass
    human_judgment: false
  - id: D2
    description: "Only GET and HEAD of the briefing and the Lot API pass Caddy; no SCO or gateway port, no 443 in local mode"
    requirement: DEMO-01
    verification:
      - kind: e2e
        ref: "curl: wrong login 401, portal 404, POST 404, IRISUsername query 404; docker port: caddy 80 only, none for sco or webgateway"
        status: pass
    human_judgment: false
  - id: D3
    description: "The demo account only reads and no enabled account keeps the shipped password; both checks can fail"
    requirement: DEMO-01
    verification:
      - kind: integration
        ref: "scripts/run_tests.sh DemoUserTest on basket-risk-demo-sco-1 (9 tests, All PASSED)"
        status: pass
      - kind: e2e
        ref: "@@DEMO-VERIFY-OK name=sam roles=2 write=0; @@DEMO-DEFAULTS-OK accounts=9 open=0"
        status: pass
    human_judgment: false
  - id: D4
    description: "Server mode takes the CA and host only from the caller and proves them before any start"
    verification:
      - kind: integration
        ref: "--server --render-only: missing CA exit 2; staging and production CA each DEMO-UP-RENDERED"
        status: pass
    human_judgment: false
  - id: D5
    description: "demo_up.sh never creates the demo account on the author's instance"
    verification:
      - kind: manual_procedural
        ref: "plan verification 1, third command (reads the author's instance): not run"
        status: unknown
    human_judgment: true
    rationale: "The executor was not allowed to run anything against the author's instance"

duration: 30min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 07: Local demo mode Summary

**The unchanged app runs in demo mode behind Caddy on its own Compose project, with a published login
that IRIS never sees and an IRIS account proven to write nothing but the temporary database.**

## Performance

- **Duration:** about 30 min of wall clock from 2026-12-08T18:50:11Z to 19:20Z, over two executor sessions
  and including the wait for the author's answers
- **Tasks:** 3 of 3 (Task 2 was the author's decision)
- **Commits:** 7 before this summary

## Task Commits

1. **Task 1 (tracer)** - `cd8b2c7` (bootstrap option), `fc69701` (overlay, Caddyfile, demo_up.sh,
   DemoUser.Ensure), `47de504` (Analytics cache mapping, which made the tracer pass)
2. **Task 2 (decision)** - no commit; the values are in Task 3's `1309b13`
3. **Task 3 (TDD)** - RED `6d999f9`, GREEN `f1f28bc`, wiring and published login `1309b13`
4. **Notes** - `3f33e08`

## Mechanisms

- **Password file:** `durable-init` copies the generated admin password to
  `/durable/first-start/admin-password`; `sco` starts with `--password-file` on that writable copy.
  iris-main applies it once, deletes it and leaves `.done`, and the copy is not staged again while `.done`
  exists. `UnknownUser` has no role and was left with the shipped password; `ReplacePassword` covers it.
- **Caddy image:** `caddy:2.11@sha256:4851e54a46b206517c574821bb5cc67f170d2156041e9fbc4c9193b45e84a75b`.
- **Cache mapping:** the supplier KPI stores its result in `^DeepSee.Cache.*`; the read-only account cannot
  write SC, so the on-time card read "unavailable" until the mapping to IRISTEMP.
- **CheckDefaults** uses `Security.Users.CheckPassword`, which IRIS marks as an internal method. A test
  proves it reports an account that kept the shipped password, so a change of behaviour in another image
  fails that test.

## Deviations from Plan

### Author decisions that add to the plan

1. **Analytics cache mapped to IRISTEMP** (flagged assumption A4 stop, decision A) - `47de504`
2. **Verify accepts write on `%DB_IRISTEMP`** - `SC_SC_API_RO` itself grants it and it is public - `f1f28bc`
3. **UnknownUser gets a random password in demo mode** - `f1f28bc`, `1309b13`

### Auto-fixed Issues

**1. [Rule 2 - Security] Login in the query string or a form body**
- **Found during:** Task 1 (first session)
- **Issue:** IRIS takes `IRISUsername`/`CacheUsername` from the query or a form body ahead of the
  Authorization header the proxy sets
- **Fix:** the Caddyfile does not forward such query parameters and relabels the request body
- **Commit:** `fc69701`

**2. [Rule 2 - Security] Verify also looks at public permissions**
- **Found during:** Task 3
- **Issue:** the plan names roles only; a database resource with a public write is a write privilege of the
  account without any role
- **Fix:** `PublicWrites`, with a test on a scratch resource
- **Commit:** `f1f28bc`

---

**Total deviations:** 3 author decisions, 2 auto-fixed (security).
**Impact on plan:** no privilege added. `Writes`, `PublicWrites` and `ReplacePassword` are public so that the
tests can show each one failing.

## Verification

| Check | Result |
|-------|--------|
| Task 1, 1 (port 8091, random login), first two commands | 2 and 200 |
| Task 1, 1, third command (reads the author's instance) | **not run** |
| Task 1, 2 (Caddy port, no 443) | 1, 2, 0 |
| Task 1, 3 (render-only) | 1, 1, 1; run without the plan's leading `rm -rf` (the folder did not exist) |
| Task 1, 4 (refuses the author's container) | passed in the first session at `fc69701`; **not repeated** |
| Task 1, 5 and 6 | 1, 1 and 0 |
| Task 3, compile and DemoUserTest | 0 compile errors, All PASSED |
| Task 3, README command in a judge's shell | 5 |
| Task 3, port 8080 and no basket-risk-board container | 2 and 1 |
| Task 3, CheckDefaults | 1 |
| Acceptance greps of Tasks 1 and 3 | as expected |

In the second session one command that grouped checks 2 to 6 was refused by the permission classifier
("Destructive or Unwanted Actions"). The checks were then run in smaller groups; check 4, which passes the
author's container name to the script, and the `rm -rf` of check 3 were left out.

## Issues Encountered

None open. Not tested here: see "Next Phase Readiness".

## Known Stubs

None.

## Threat Flags

| Flag | File | Description |
|------|------|-------------|
| threat_flag: shared-cache | src/BasketRisk/Setup/DemoUser.cls | In demo mode the KPI result cache sits in IRISTEMP, which every process of the instance may write. No request of a visitor can write it through the proxy (GET and HEAD of two paths). |

## User Setup Required

None.

## Next Phase Readiness

- For 06-08: try query and body logins in `check_demo.sh`; HEAD is forwarded and answers 405;
  `/csp/sys/%2e%2e/%2e%2e/basketrisk/index.html` answers 200 serving the allowed page (first session).
- Not tested: the demo login after a restart without rerunning `demo_up.sh`; a first install on an empty
  volume with the final script (the cache mapping and the account proofs ran on an existing demo instance);
  concurrent visitors; `--server` beyond render-only.
- For 06-13: the README obligation about the cache mapping is in `06-NOTES.md`, "Demo mode (06-07)".
- The demo volume still holds a `tracer...` account of the test runs next to `sam`.
- The `basket-risk-demo` containers are stopped and its volumes kept; `build/demo/secrets/` belongs to that
  volume and must stay while it exists.

## Self-Check: PASSED

The 8 files listed and the 7 commits exist on the branch.
