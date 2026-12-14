# Phase 6: Packaging and Demo - Context

**Gathered:** 2026-12-07
**Status:** Ready for planning

<domain>
## Phase Boundary

A judge runs the app from a clean clone on a new container and reads the evidence: clean-clone install,
IPM package, local demo mode and online demo, humidity evaluation, judge-facing README, Open Exchange
submission material, and the polish items listed below.
Requirements: EVAL-01, EVAL-03, PKG-01 to PKG-06, DEMO-01, DEMO-02.

Not in this phase: new app capabilities (replay loop included), Community Idea / bug report / survey /
articles (bonus tasks outside the phases).

</domain>

<decisions>
## Implementation Decisions

### Install and IPM
- **D-01:** The setup finishes only when the humidity board is complete (replay run at an accelerated pace up to the demo hour). The judge never opens an empty or half-built board.
- **D-02:** SCO Workbench is an optional extra step of the local install. The main commands bring up SCO, webgateway and weather-mock only, so the dataset load must not depend on clicking in the Workbench. The README includes a screenshot of the humidity issue in the Workbench as evidence.
- **D-03:** The IPM package covers the app components (classes, page, in-IRIS setup: production, web apps, KPI and the like). Dataset download/remap and weather-mock stay in scripts. The README shows the IPM install and how to verify it.
- **D-04:** Supported platforms: Linux and WSL2. macOS and Windows without WSL are declared untested.
- **D-05:** The clean-clone test runs on the author's machine: stop the current containers without deleting data, install from a clone in another folder, then bring the current environment back. Ask the author's approval before each run.

### Online demo
- **D-06:** Host: the author's Hostinger VPS (plan KVM 2; specs to be confirmed on the server). Only the SSH key is configured so far. Developer Cloud is not used.
- **D-07:** Address: `sco.azizcotrim.tech`.
- **D-08:** Publicly reachable: the briefing and the API only, read-only user. Management Portal blocked from outside, port 1972 not exposed, no default password, no Workbench.
- **D-09:** HTTPS must be free of charge (for example Let's Encrypt).
- **D-10:** State: frozen board, replay stopped at 2026-11-26T17:00, "today" 2026-12-11, same figures as the README.
- **D-11:** The author wants as little manual work in Hostinger as possible and a lot of testing: test demo mode locally first; a repeatable deploy script over SSH installs everything, HTTPS included; the author creates the DNS record and approves every deploy; Claude runs the script. Never connect to the server without that approval.
- **D-12:** First publication as soon as the clean-clone install works, then updates. This changes the ROADMAP note that puts DEMO-02 last. DEMO-02 still never blocks the install, README or submission.

### Evaluation and README
- **D-13:** Humidity scenarios (approved list; existing thresholds and durations, no new rule):
  1. Several hours just below 50% -> no issue
  2. A single hour at 50% or more -> no issue
  3. 2 hours at exactly 50% -> opens as alert
  4. Jump straight to 60% or more for 2 hours -> opens directly as critical
  5. In alert, 2 hours at 60% or more -> the same issue rises to critical
  6. In alert, a single hour at 60% or more -> stays alert
  7. In critical, drop to between 50% and 60% -> lowers to alert at once
  8. In critical, 1 hour below 50% -> stays critical
  9. 2 hours below 50% -> closes
  10. After closing, 2 hours high again -> the same issue reopens
- **D-14:** Scenarios use controlled hourly sequences that go through the production down to the SCO issue, checked by independent SQL, with the expected result committed before running. They must not leave the demo board changed.
- **D-15:** Short README (tagline, TL;DR, "For judges: two minutes", install, demo, evaluation results, criteria -> evidence table, Bonus Table, synthetic data and Open-Meteo notes); detailed rules move to `docs/` with links.
- **D-16:** Claude proposes tagline, TL;DR and demo script in English; the author approves at a checkpoint.
- **D-17:** The author does the Open Exchange publication, the contest submission and making the repo public. The plan delivers a checklist with the texts ready.

### Deferred items taken into this phase
- **D-18:** Briefing polish: shorten the distance from cards to board (compact cards, keep the block order of Phase 5 D-23); small visual fixes (nested table header weight, disabled buttons, spacing); readable layout below 640px. Source: `05-UI-REVIEW.md`.
- **D-19:** Power BI: the author opens the final `.pbit` once and retakes the screenshots in English reading view. Raw values and formatting stay.
- **D-20:** The two undecided limits (BI views accept untrusted supply rows; "Who to chase" omits a shipment whose supplier has no row) are documented as known limitations, no code change.
- **D-21:** Carried forward (2026-12-05 criterion): only a code error that can show a lot as good is fixed; README wording items (including 03 WR-06, 04 IN-22 and IN-23) are handled in the README rewrite; other open review findings stay as recorded.

### Added during planning (2026-12-07, after research)
- **D-22:** "At most 3 commands" means: `git clone`, `docker compose up -d --wait`, `bash scripts/bootstrap.sh`.
- **D-23:** The replay stays at 2 s per simulated hour after install and on the demo; `CallInterval` is not restored.
- **D-24:** Humidity scenarios run with temporary production items on the local production (real classes, own issue prefix), cleaned up afterwards and checked that the board is unchanged; never on the public demo. The exact input values of D-13 are approved by the author in the committed answer key.
- **D-25:** A second disposable SCO instance on other ports may run next to the current one for development. D-05 still governs the official clean-clone run.
- **D-26:** Public demo login: the reverse proxy checks the published demo password, so wrong passwords never reach IRIS, and forwards requests with an internal strong password generated on the server (never in git) for the read-only account. IRIS `InvalidLoginLimit` is not changed. Not tested yet: verify locally before the first deploy.
  - Changed 2026-12-14 (author): the published password and the proxy's password check are removed, so the demo opens without a login; the generated internal password of the read-only account, the replaced Authorization header and the other proxy rules stay (quick 261214-nc7).
- **D-27:** IPM: publish to the community registry through Open Exchange (the author ticks the box; the repo must be public well before 12-18). An IPM install leaves the production hosts disabled, with a documented step to enable them; the bootstrap enables them after the data load.
- **D-28:** Git history is not rewritten (`.planning/` and past CSVs become public). Scan for secrets and personal data before publishing.
- **D-29:** The template `setup.sh` stays unedited; the README points judges to `bootstrap.sh` and mentions `setup.sh` only for the optional Workbench.

- **D-30:** Refines D-24: the temporary eval items run on the production of the disposable development instance, not on the author's production.
- **D-31:** At most one disposable instance runs next to the author's stack (D-25): stop the development instance before starting the local demo-mode instance.
- **D-32:** Spikes and tests on disposable instances need no per-run approval. Approval stays mandatory for anything that stops or changes the author's environment, each clean-clone run (D-05) and every VPS connection (D-11).
- **D-33:** Latest-by dates: clean-clone install working 12-12, first deploy 12-13, feature freeze 12-14, README and public repo 12-16, submission 12-18. They are ceilings: finishing earlier is better and no step waits for its date. A late deploy never holds the README or the submission (D-12).

### Claude's Discretion
- How the dataset is loaded by script, the replay pace used during setup (and restoring settings), password and user creation, reverse proxy choice, pinned dataset commit, file layout under `docs/`.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope and rules
- `CLAUDE.md` - environment, commands, gotchas (password expiry, `external/` ownership, header remap)
- `docs/contest-brief.md` - contest rules, bonus table, decisions
- `CONTEST_DESCRIPTION.md` - official tasks and rules
- `.planning/REQUIREMENTS.md` - EVAL-01, EVAL-03, PKG-*, DEMO-*
- `.planning/ROADMAP.md` - Phase 6 success criteria and notes; backlog 999.1

### Security and demo
- `.planning/phases/05-monday-briefing/05-SECURITY.md` - accepted risks that a public demo must close

### Humidity rule and evaluation
- `.planning/phases/02-humidity-pipeline/02-CONTEXT.md` - D-08, D-10, D-11, D-23, D-25
- `src/BasketRisk/Humidity/Rule.cls` - the rule as implemented (GRACE=keep)

### Pending items
- `.planning/phases/05-monday-briefing/05-UI-REVIEW.md`
- `.planning/phases/05-monday-briefing/deferred-items.md`
- `.planning/phases/05-monday-briefing/05-REVIEW-DISPOSITION.md`
- `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md`
- `.planning/phases/03-zones-and-impact/03-REVIEW-DISPOSITION.md`

### SCO
- `sco-workbench/backend/.claude/skills/data-integration/SKILL.md` - data loading (needed for D-02)
- `sco-workbench/backend/.claude/skills/manage-production/SKILL.md`

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/weather_up.sh`, `compile.sh`, `setup_zones.sh`, `setup_briefing.sh`, `iris.sh`: setup steps for the bootstrap to chain
- `src/BasketRisk/Setup/`: installers for production, web apps, data model, briefing, BI views, SSL (written to be rerun)
- `scripts/remap_dataset.py`: CSV header remap
- `scripts/check_humidity.sh`, `check_lots.sh`, `check_briefing.sh`: post-install and post-deploy verification
- `scripts/humidity_oracle.py`: independent answer-key pattern for EVAL-01

### Established Patterns
- Answer key committed before the code or run it checks
- Briefing web app and Lot API are GET only and require a password
- `sco-ce-setup/`, `sco-workbench/`, `dataset/` contents and the template `setup.sh` are not edited

### Integration Points (observed 2026-12-07)
- Dataset source: `https://github.com/isc-chlangle/sc-developer-contest-setup` (git remote `upstream`), readable without login, HEAD `90f15b9`; local `dataset/` has no diff against it. Tracked CSVs leave the repo
- `setup.sh` clones `sco-community-setup-example` and `sco-workbench` without a pinned commit
- The CE compose publishes 1972 and 52773 (webgateway, fixed `container_name`)
- Dataset load is currently manual through the Workbench
- `docker stats` idle: sco 867 MiB, webgateway 128 MiB, weather-mock 11 MiB. Peak during load and replay not measured
- Not checked: whether IPM is present in the SCO image

</code_context>

<specifics>
## Specific Ideas

- "Without an online demo the judges do not even look": the demo has to explain the value on its own.
- "I want to touch Hostinger as little as possible, but it is good to test a lot."

</specifics>

<deferred>
## Deferred Ideas

- Replay running in a loop on the online demo: the author may switch to it after everything else is ready. New capability, after the 12-14 feature freeze, would break the match between demo and README figures; needs the author's approval then.
- Screen reader test of the briefing page: stays in backlog 999.1.
- Outside the phases, no choice recorded in the docs although due by 2026-12-06: Community Idea (BON-01) and SCO bug report (BON-02). The Bonus Table depends on both.

</deferred>

---

*Phase: 06-packaging-and-demo*
*Context gathered: 2026-12-07*
