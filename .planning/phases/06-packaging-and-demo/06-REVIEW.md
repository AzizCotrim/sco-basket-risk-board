---
phase: 06-packaging-and-demo
reviewed: 2026-12-14T19:16:20Z
depth: standard
files_reviewed: 63
files_reviewed_list:
  - .gitignore
  - README.md
  - compose.demo-server.yaml
  - compose.demo.yaml
  - compose.yaml
  - data/briefing-expected.json
  - data/dataset.sha256
  - data/humidity-scenarios.json
  - deploy/Caddyfile
  - deploy/demo.env
  - deploy/letsencrypt-staging-roots.pem
  - deploy/webgateway/CSP.conf
  - deploy/webgateway/CSP.ini
  - docs/deploy.md
  - docs/development.md
  - docs/evaluation.md
  - docs/guide.md
  - docs/openexchange.md
  - docs/scan-accepted.txt
  - docs/submission-checklist.md
  - module.xml
  - scripts/bootstrap.sh
  - scripts/briefing_layout_check.js
  - scripts/briefing_layout_check.py
  - scripts/briefing_oracle.py
  - scripts/check_demo.sh
  - scripts/check_humidity.sh
  - scripts/check_images.py
  - scripts/check_ipm.sh
  - scripts/demo_up.sh
  - scripts/deploy_demo.sh
  - scripts/eval_oracle.py
  - scripts/fetch_dataset.sh
  - scripts/install_app.sh
  - scripts/install_ipm.sh
  - scripts/iris.sh
  - scripts/record_weather.py
  - scripts/run_eval.sh
  - scripts/scan_publish.sh
  - scripts/test_briefing_polish.py
  - scripts/test_check_humidity.py
  - scripts/test_deploy_demo.py
  - scripts/test_eval_oracle.py
  - scripts/test_fetch_dataset.py
  - scripts/test_readme.py
  - scripts/test_weather_data.py
  - scripts/workbench_up.sh
  - src/BasketRisk/Issue/Details.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Lot/Stock.cls
  - src/BasketRisk/Setup/Dataset.cls
  - src/BasketRisk/Setup/DemoUser.cls
  - src/BasketRisk/Setup/Install.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Test/DatasetTest.cls
  - src/BasketRisk/Test/DemoUserTest.cls
  - src/BasketRisk/Test/IssueTest.cls
  - src/BasketRisk/Test/LotServiceTest.cls
  - src/BasketRisk/Test/PipelineTest.cls
  - src/BasketRisk/TestSupport/EvalOperation.cls
  - src/BasketRisk/TestSupport/EvalProcess.cls
  - src/BasketRisk/TestSupport/EvalService.cls
  - web/index.html
findings:
  critical: 0
  warning: 5
  info: 3
  total: 8
  necessity: 0
status: issues_found
---

# Phase 06: Code Review Report

**Reviewed:** 2026-12-14T19:16:20Z
**Depth:** standard
**Files Reviewed:** 63
**Status:** issues_found

## Summary

No code-level blocker was found. In the files read, the briefing writes data with `textContent`, SQL is
parameterized or validated, demo secrets are generated on the machine and not committed, and the public
proxy forwards only read requests on an allow-list with a replaced `Authorization` header.

The five warnings are about what a judge or a user would meet: the README contradicts itself on the online
demo, the publication gate fails at HEAD (it must pass before the repository is made public), a failed
account proof leaves the public proxy running, the default install exposes a full-admin instance to the
local network, and the reset hints shown during a demo run delete the installed instance instead of the
demo.

Checks run on the host, read only, nothing against Docker or a remote server:

- Python unittests of the seven `scripts/test_*.py` modules: 166 tests, all OK.
- `check_images.py --require all`: `IMAGES-OK checked=5`.
- `scan_publish.sh`: `SCAN-PUBLISH-REVIEW findings=14 accepted=32`, exit 1 (see WR-02).

Limits of this review:

- The ObjectScript tests were not run. Test classes were reviewed mainly as diffs or for side effects.
- `scripts/briefing_layout_check.js` was only skimmed. The data files and the PEM file were checked
  through the unittests and pattern search.
- No Compose command was executed, so the statements about Compose behavior in WR-05 and IN-01 rest on
  the compose files and the documented behavior of Compose.
- The fresh-project bootstrap is recorded in the Phase 7 notes; a clone from the GitHub address was not
  tested.

## Narrative Findings (AI reviewer)

## Warnings

### WR-01: README says the online demo is not deployed and also links to it

**File:** `README.md:222` (also lines 11 and 282; `scripts/test_readme.py:303`)
**Severity:** WARNING (fix before submission)
**Issue:** The Bonus Table row reads `| Online Demo | 2 | Not claimed | Not deployed |`, while line 11 gives
the demo URL and login and line 282 describes the server it runs on. The phase notes record the deploy as
live and checked. "Not deployed" is false: judges see the contradiction in a mandatory table, and a
2-point bonus is not claimed.
**Fix:** Whether to claim the bonus is the author's decision. In either case correct the row, for example:
```markdown
| Online Demo | 2 | Claimed | [Online demo](https://<demo host>/basketrisk/index.html), [how it is deployed](docs/deploy.md) |
```
`test_bonus_fails_on_a_claim_with_a_dead_link` in `scripts/test_readme.py` replaces the old row by its
exact text, so update line 303 in the same commit and run the test module.

### WR-02: The publication gate fails at HEAD while the checklist records it as passed

**File:** `docs/submission-checklist.md:32` and `:42`; `.planning/phases/02-humidity-pipeline/02-REVIEW-FIX.md:4` and `:15`
**Severity:** WARNING (must be closed before the repository is made public)
**Issue:** The checklist records `SCAN-PUBLISH-OK findings=0 accepted=32` dated 2026-12-09. At HEAD the scan
ends with `findings=14`, because of files added later:

- 8 findings in `web/swagger-ui/swagger-ui-bundle.js` and its `LICENSE.txt` (token, password, ipv4, email
  patterns). These look like third-party false positives.
- 4 findings for private-range addresses in the Phase 7 planning notes (`07-NOTES.md`, `07-02-SUMMARY.md`).
- 2 findings for a real home-directory path, which holds the local user name, in `02-REVIEW-FIX.md`.
  `docs/scan-accepted.txt` says that other such paths were fixed at HEAD.

No credential was found among them. The risk is that the repository goes public on the strength of a
result that is no longer true.
**Fix:** Replace the absolute path in `02-REVIEW-FIX.md` with a repository-relative one. Then have the
author decide on each remaining finding, add the accepted ones to `docs/scan-accepted.txt` (the history
entries stay even after a file is fixed), rerun until the result is OK and update the checklist:
```bash
bash scripts/scan_publish.sh > build/scan-publish.txt; tail -1 build/scan-publish.txt
```

### WR-03: A failed account proof leaves the public proxy running

**File:** `scripts/demo_up.sh:280` and `:309-322`
**Severity:** WARNING
**Issue:** `docker compose up -d --wait` publishes Caddy before the account steps. `Verify` (the account only
reads) and `CheckDefaults` (no enabled account has the shipped password) run afterwards, and when one of
them fails the script exits while all containers keep serving. `docs/deploy.md:17` says the deploy stops
when the instance cannot show this; the script stops, the demo does not. Exposure is limited because the
proxy forwards only allow-listed read requests under its own `Authorization` header, but the proof that
the header belongs to a read-only account is exactly what failed.
**Fix:** Take the proxy down on a failed account step (a transient error then also takes the demo down,
which is the safe direction):
```bash
  if [ "$rc" -ne 0 ] || ! grep -q "^$marker " <<<"$out"; then
    printf '%s\n' "$out" >&2
    docker compose stop caddy >/dev/null 2>&1 || echo "DEMO-UP note the proxy could not be stopped" >&2
    fail "account $(grep -m 1 '^@@DEMO-' <<<"$out" || echo "no $marker line (iris.sh exit $rc)")"
  fi
```

### WR-04: The default install exposes a full-admin instance to the local network

**File:** `compose.yaml:41-42` and `:74-75`; `deploy/webgateway/CSP.ini` (`System_Manager=*.*.*.*`)
**Severity:** WARNING
**Issue:** The install publishes the superserver (1972) and the web port (52773) on all host interfaces,
with the shipped administrator login and the management pages open to any address. Anyone on the same
network can sign in as administrator and run code in the container, including Embedded Python. README
lines 45 and 280 disclose it, but the reader has no setting that closes it.
**Fix:** Make the bind address configurable, with loopback as the default:
```yaml
      - "${BASKETRISK_BIND_ADDRESS:-127.0.0.1}:${BASKETRISK_SUPERSERVER_PORT:-1972}:1972"
```
```yaml
      - "${BASKETRISK_BIND_ADDRESS:-127.0.0.1}:${BASKETRISK_WEB_PORT:-52773}:80"
```
The Workbench reaches the instance through `host.docker.internal`, which a loopback bind does not answer
on a plain Linux engine, so its instructions would need the override, and README lines 45 and 280 would
need the new wording. With the code freeze today, keeping the current default as a documented risk is a
defensible choice; it should then be a deliberate one.

### WR-05: Reset hints shown during a demo run delete the installed instance

**File:** `scripts/bootstrap.sh:73` and `:232`; `src/BasketRisk/Setup/Dataset.cls:84`
**Severity:** WARNING (possible data loss)
**Issue:** `demo_up.sh` runs `bootstrap.sh` in project `basket-risk-demo`, which it exports only inside its own
process. When the load fails, these messages tell the user to run `docker compose down -v`. Typed in the
user's shell at the repository root, that command takes the project name from `compose.yaml`
(`name: basket-risk-board`), so it removes the installed instance and its data and leaves the broken demo
in place.
**Fix:** Name the project in the shell messages:
```bash
    || echo "BOOTSTRAP-HINT rerun bash scripts/bootstrap.sh; if a table is partly loaded, reset with docker compose -p ${COMPOSE_PROJECT_NAME:-basket-risk-board} down -v"
```
```bash
    fail "unexpected zone, reading and lot link counts: ${counts:-none}; reset with docker compose -p ${COMPOSE_PROJECT_NAME:-basket-risk-board} down -v"
```
`Dataset.cls` cannot know the project name, so its message should say to remove the Compose project of
this instance with its volumes instead of giving a command without one. For the demo, the bootstrap rerun
in the same hint should also point to `demo_up.sh`.

## Info

### IN-01: The demo removal command without the compose files leaves the proxy behind

**File:** `scripts/demo_up.sh:14` and `:140`; `docs/deploy.md:198`
**Issue:** `docker compose -p basket-risk-demo down -v` run from the repository root loads only `compose.yaml`,
which does not define `caddy` or its two volumes. The proxy is then an orphan that is not removed, so
"remove the demo" can leave a published port. `README.md:146` has the correct form. The recovery described
in `docs/deploy.md` still removes the data volume it needs to remove.
**Fix:** Use `docker compose -p basket-risk-demo -f compose.yaml -f compose.demo.yaml down -v` in all three
places.

### IN-02: Render-only mode can leave the admin password readable in an existing directory

**File:** `scripts/demo_up.sh:147`
**Issue:** With `--render-only DIR` the script does not `chmod 700` the directory. A new one is private through
`umask 077`, but an existing `DIR` with open permissions receives `webgateway/CSP.ini` (mode 0644), which
holds the generated admin password.
**Fix:** Refuse a `DIR` that other users can enter, or render into a new private subdirectory of it.

### IN-03: A partly created demo account blocks every later run

**File:** `src/BasketRisk/Setup/DemoUser.cls:320-331`
**Issue:** If `Security.Users.Create` succeeds and the following `Modify` fails, the next run finds an account
that differs from the wanted one and refuses it, with no hint about what to do.
**Fix:** Delete the account when `Modify` fails after `Create`, or say in the error message that the account
must be removed by hand before running again.

---

_Reviewed: 2026-12-14T19:16:20Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
