---
phase: 06-packaging-and-demo
plan: 08
subsystem: testing
tags: [demo, caddy, curl, load-test, license, restart, tls]

requires:
  - phase: 06-packaging-and-demo
    provides: "06-07 demo mode behind Caddy (demo_up.sh, Caddyfile, deploy/demo.env)"
provides:
  - "bash scripts/check_demo.sh --base URL [--external] [--ca-file FILE] [--wait S]: 42 outside-in checks (46 with --external)"
  - "check_demo.sh --base URL --load N P: parallel load with the license reading of the instance named by SCO_CONTAINER"
  - "demo_up.sh --local ends by requiring CHECK-DEMO-OK"
  - "Sizing and restart figures in 06-NOTES.md, 'Local demo checks (06-08)'"
affects: [06-10, 06-12, 06-13, 06-15]

actuals:
  tokens: 5654
  tasks: 3
  commits: 3
plan_head_before: 9eb715edc938cd62ec81e9845c073d9582244c44
plan_head_after: 78111eda3e489d36e54772039858cc6bd06577f6

tech-stack:
  added: []
  patterns:
    - "One outside-in check for local and server: same script, same marker lines"

key-files:
  created:
    - scripts/check_demo.sh
  modified:
    - scripts/demo_up.sh
    - .planning/phases/06-packaging-and-demo/06-NOTES.md

key-decisions:
  - "Executor choice, not an author rule: --load is its own mode and runs none of the surface checks"
  - "Executor choice, not an author rule: a refused method must answer 4xx; the plan said never 2xx"
  - "Executor choice, not an author rule: wrong-password probes are sent only after Caddy itself answered the anonymous request"
  - "--ca-file passes --cacert and an empty --capath: --cacert alone still trusted the default directory"

patterns-established: []

# copied from the plan. DEMO-02 is NOT complete: this plan only measured one of its inputs (D-12)
requirements-completed: [DEMO-01, DEMO-02]

coverage:
  - id: D1
    description: "The demo surface is proven from outside: allowed requests, refused logins, blocked paths, tricks, methods and figures"
    requirement: DEMO-01
    verification:
      - kind: e2e
        ref: "bash scripts/check_demo.sh --base http://localhost:8080 -> CHECK-DEMO-OK checks=42 ca=none"
        status: pass
      - kind: integration
        ref: "mutation runs against a local stand-in server: each broken behaviour made its check fail"
        status: pass
    human_judgment: false
  - id: D2
    description: "--external and --ca-file: closed ports, https redirect, certificate chain and host name"
    requirement: DEMO-01
    verification:
      - kind: integration
        ref: "stand-in with a scratch CA in an isolated network namespace: right CA 46/46; system trust, other CA, wrong host name, open 1972, open 52773 and no redirect each fail"
        status: pass
    human_judgment: false
  - id: D3
    description: "The demo survives a restart of the SCO container with the same login and rebuilds the frozen board"
    requirement: DEMO-01
    verification:
      - kind: e2e
        ref: "docker compose -p basket-risk-demo restart sco; check_humidity.sh --wait 900 and check_demo.sh --wait 900 -> 1 and 1"
        status: pass
    human_judgment: false
  - id: D4
    description: "Parallel load and license units measured and recorded for the server size"
    requirement: DEMO-02
    verification:
      - kind: e2e
        ref: "CHECK-DEMO-LICENSE max_units=1 of=8; CHECK-DEMO-LOAD-OK requests=50 errors=0"
        status: pass
    human_judgment: true
    rationale: "What the figures mean for the server is the author's decision at the 06-12 approval (D-12)"

duration: 20min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 08: Outside-in demo checks, restart and load Summary

**One script proves from outside what the public demo serves, refuses and blocks (42 checks); the demo keeps
its login across a restart, rebuilds the frozen board in 338 s and answered 50 parallel requests with no
error.**

## Performance

- **Duration:** about 20 min of wall clock, from 2026-12-08T19:22:30Z
- **Tasks:** 3 of 3
- **Files:** 3
- **Commits:** 3 before this summary

## Task Commits

1. **Task 1 (tracer)** - `d34f05d`: login 200, anonymous 401, portal 404, `--wait`
2. **Task 2** - `aa33397`: full matrix, data equality, `--external`, `--ca-file`, `demo_up.sh`
3. **Task 3** - `78111ed`: `--load`, sizing and restart figures

## Measurements (DEMO-02 input)

| What | Value |
|------|-------|
| Load line | `CHECK-DEMO-LOAD-OK requests=50 errors=0` (10 at a time) |
| License line | `CHECK-DEMO-LICENSE max_units=1 of=8` |
| Restart rebuild time | 338 s from the restart command to the complete board |

`docker stats` (memory, CPU): before, during (peak sample), after.

| Container | Before | During | After |
|-----------|--------|--------|-------|
| sco | 675.2 MiB, 1.69% | 759.1 MiB, 136.68% | 759.1 MiB, 4.63% |
| webgateway | 33.71 MiB, 0.10% | 39.18 MiB, 2.43% | 38.97 MiB, 0.07% |
| caddy | 11.68 MiB, 0.00% | 14.46 MiB, 1.65% | 14.11 MiB, 0.00% |
| weather-mock | 9.73 MiB, 0.03% | 9.73 MiB, 0.02% | 9.73 MiB, 0.02% |

**For the author:** there is no LOAD-FAIL and no unreadable license count. The license figure still needs
care: the one unit includes the session that reads it, the license manager reported no web user
(`CSPUsers()` 0, `MaxCSPUsers()` 0) and a high-water mark of 1 since the start. No unit was seen taken for
visitors and the reason is not known. The author is told in the executor's report; no answer is recorded.

## Verification

| Check | Result |
|-------|--------|
| Task 1 verify and `-k`/`--insecure` grep | 1 and 0 |
| Task 2, fail lines; 25 or more checks; missing CA file | 0; 1; 1 |
| Task 2 greps `--path-as-is`, `--cacert` | 1 and 2 |
| Task 3, two lines in 06-NOTES.md | 2 |
| Task 3, restart verify | 1 and 1 |
| `demo_up.sh --local` on the running demo | `CHECK-DEMO-OK`, `DEMO-UP-OK`, 26 s |
| Prohibition (passwords) | the stand-in that does not answer as Caddy got no wrong password |

After the restart: the first-start password file was skipped (`admin-password.done found; skipping`),
`DemoUser.Verify` and `CheckDefaults` pass. The board was seen not complete at 2026-11-20T00:00 and advancing,
so the pass is not the old persisted row.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `--cacert` alone does not narrow trust**
- **Found during:** Task 2
- **Issue:** the plan says curl then trusts only the given roots. With curl 8.18 here, a request to a public
  test site with an unrelated CA file still answered 200
- **Fix:** also pass `--capath` with an empty directory; the same request then fails with curl exit 60
- **Commit:** `aa33397`

**2. [Rule 2 - Security] Checks beyond the plan's list**
- **Found during:** Task 2
- **Added:** anonymous, unknown-user and wrong-password probes on page, data and Lot API; query-string login
  names and a form-body login (asked by the 06-07 notes)
- **Commit:** `aa33397`

### Environment

- Task 1's precondition did not hold at the start (06-07 left the demo stopped). The demo project was started
  with `demo_up.sh --local`, as the dispatch allowed for this project, and the precondition then held (302).

**Total deviations:** 2 auto-fixed (1 bug, 1 security). **Impact:** none on the app; no privilege or setting
changed.

## Issues Encountered

A safety check refused one scratch command because it began with `rm -f` on a variable path. It was not
retried: the removal was not needed and the measurement ran in a new empty directory. Nothing was deleted.

## Known Stubs

None.

## User Setup Required

None.

## Next Phase Readiness

- For 06-10: run `check_demo.sh --base https://<host> --external [--ca-file FILE]` from the author's machine.
  A relative `--ca-file` is read from the caller's directory.
- For 06-12 and 06-13: after any restart of SCO the page shows an incomplete board for about 6 minutes.
- Not tested: a real server and certificate; a first install on an empty demo volume with the final scripts;
  load from several machines, a longer load, load during the rebuild, 2 vCPUs. The body-login check was shown
  failing on the stand-in only, not by removing the relabel from the Caddyfile.
- HEAD (405) and `/csp/sys/%2e%2e/%2e%2e/basketrisk/index.html` (serves the allowed page), seen in 06-07, have
  no check of their own.
- The `basket-risk-demo` containers are stopped and its volumes kept. The author's containers were not touched.

## Self-Check: PASSED

`scripts/check_demo.sh`, `scripts/demo_up.sh` and `06-NOTES.md` exist; `d34f05d`, `aa33397` and `78111ed`
are on the branch.
