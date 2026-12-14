---
phase: quick-261214-nc7
plan: 01
subsystem: packaging
tags: [caddy, public-demo, rename, readme, publication-scan]

requires:
  - phase: 06-packaging-and-demo
    provides: demo mode behind Caddy, the read-only IRIS account, the README and evidence images
provides:
  - "Public demo with no password; the visitor's login is replaced by the read-only account"
  - "A failed account step stops the public proxy (review WR-03)"
  - "Display name Basket Radar, Open Exchange link, Online Demo claimed (review WR-01)"
  - "Retaken briefing images; repository-relative paths in 02-REVIEW-FIX.md"
affects: [06-packaging-and-demo, redeploy, submission]

actuals:
  tokens: 17923
  tasks: 3
  commits: 8

tech-stack:
  added: []
  patterns:
    - "Host test of demo_up.sh with a fake docker and fake IRIS in a temporary tree, no container started"

key-files:
  created:
    - scripts/test_demo_up.py
  modified:
    - deploy/Caddyfile
    - deploy/demo.env
    - scripts/demo_up.sh
    - scripts/check_demo.sh
    - scripts/check_lots.sh
    - scripts/scan_publish.sh
    - scripts/test_readme.py
    - scripts/test_briefing_polish.py
    - web/index.html
    - module.xml
    - README.md
    - docs/openexchange.md
    - docs/guide.md
    - docs/deploy.md
    - docs/submission-checklist.md
    - docs/images/briefing-desktop.png
    - docs/images/briefing-phone.png
    - .planning/PROJECT.md
    - .planning/phases/02-humidity-pipeline/02-REVIEW-FIX.md
    - .planning/phases/06-packaging-and-demo/06-CONTEXT.md
    - .planning/phases/06-packaging-and-demo/06-REVIEW-DISPOSITION.md

key-decisions:
  - "Author, 2026-12-14: the public demo opens without a login (supersedes the published-password part of D-26)"
  - "Author, 2026-12-14: display name Basket Radar, identifiers unchanged"

# the plan's list; the server side of DEMO-02 still needs the author-approved redeploy
requirements-completed: [DEMO-01, DEMO-02, PKG-02, PKG-03, PKG-05]

coverage:
  - id: D1
    description: "Local demo opens without a login and passes CHECK-DEMO-OK (47 checks) through the open proxy"
    requirement: DEMO-01
    verification:
      - kind: e2e
        ref: "bash scripts/demo_up.sh --local (DEMO-UP-OK, log build/nc7-demo-up.log)"
        status: pass
    human_judgment: false
  - id: D2
    description: "A failed staging or account step stops the caddy service; a failed stop is said and the run still fails"
    requirement: DEMO-02
    verification:
      - kind: unit
        ref: "scripts/test_demo_up.py"
        status: pass
    human_judgment: false
  - id: D3
    description: "Display name, Open Exchange link and Online Demo row"
    requirement: PKG-02
    verification:
      - kind: unit
        ref: "scripts/test_readme.py, scripts/test_briefing_polish.py"
        status: pass
    human_judgment: false
  - id: D4
    description: "Briefing images retaken with the new name"
    requirement: PKG-03
    verification:
      - kind: automated_ui
        ref: "scripts/check_images.py --require all; scripts/briefing_layout_check.py"
        status: pass
    human_judgment: true
    rationale: "The author confirms the two images and the heading that now repeats the page title"
  - id: D5
    description: "The redeployed server demo opens without a login"
    requirement: DEMO-02
    verification: []
    human_judgment: true
    rationale: "Not run: the redeploy needs the author's approval; nothing was sent to the server"

duration: about 20min
completed: 2026-12-14
status: complete
commits: 8
plan_head_before: a7bf2ef0d0b87169edeaf0422bf215c927ce0a3b
plan_head_after: 6dba6a921e2a864cfc581149dfa48dfeee190a8b
---

# Quick task 261214-nc7: open demo and Basket Radar Summary

**The public demo now opens without a password while every forwarded request still carries the read-only account, a failed account proof stops the proxy, and the app shows the name Basket Radar.**

## Task commits

| Task | Commit | Content |
|------|--------|---------|
| 1 (RED) | 15e0a25 | failing tests for the open proxy and the fail-closed account proof |
| 1 | 88b9f95 | publication scan reads the retired demo password from history |
| 1 | 6925c58 | open demo: Caddyfile, demo.env, demo_up.sh, check_demo.sh, check_lots.sh |
| 2 (RED) | ddae9c6 | failing tests for the new name and the Open Exchange link |
| 2 | fad1c00 | display name in web/index.html and module.xml |
| 2 | 5caebad | README, Open Exchange text, guide, deploy guide, checklist |
| 3 | 2e7418c | two retaken briefing images |
| 3 | 6dba6a9 | decision records, review dispositions, 02-REVIEW-FIX.md path |

## Results

- Local demo end to end: `CHECK-LOTS-OK cases=13`, `CHECK-BRIEFING-OK`, `CHECK-DEMO-OK base=http://localhost:8080 checks=47`, `DEMO-UP-OK`. The demo project was stopped afterwards; the author's containers were not touched.
- Server render proof: `DEMO-UP-RENDERED` (the new Caddyfile adapts in the pinned image, nothing started).
- Host tests: 416, `OK` (402 before).
- Images: `IMAGES-OK checked=5`; layout check `LAYOUT-CHECK-OK criteria=20 states=9`.
- Publication scan: `findings=13 accepted=32` (14 before). Only the home-path tree line of 02-REVIEW-FIX.md is gone; no new finding. The history line of that file stays.

## Deviations from Plan

None - plan executed as written. `scripts/test_demo_up.py` checks the proxy stop for all five account steps, not only the two named in the behavior list.

The phone image was captured with the wrapper page option, from a throwaway helper in the session scratchpad.

## What the author has to do or look at

1. **Push to `main` only together with or after the approved redeploy.** The README, the Open Exchange text and the Bonus Table now say the online demo needs no login, but the server still runs commit 15925b8, which asks for it.
2. **Look at `docs/images/briefing-desktop.png` and `docs/images/briefing-phone.png`,** and at the board heading (h2), which now repeats the page title (h1). Recommendation: approve both as they are. Apart from the name and the load time they show the same blocks and figures, and another h2 text would be a new wording decision that also changes the page test and both images on the day of the feature freeze.

## Not changed

- `CLAUDE.md` and `docs/contest-brief.md` keep the old name (not in the author's list).
- `scripts/deploy_demo.sh`, `scripts/test_deploy_demo.py`, `compose.demo.yaml` and `compose.demo-server.yaml` needed no change.
- No ssh, no redeploy, no request to the public server, no git push, no history rewrite.

## Follow-ups found (outside this plan, nothing done)

- `src/BasketRisk/Setup/DemoUser.cls`, line 1 of the class comment, still says the reverse proxy checks the published login. It is now wrong; the plan kept `src/` unchanged.
- `src/BasketRisk/Setup/DataModel.cls`, line 20: the description of a custom object holds the old name, and it is not a code comment. Other leftovers of the old name are comments.
- A failure of `bootstrap.sh` during a rerun over a running demo still leaves the proxy serving with the account of the earlier run. WR-03 covers the account steps only.

## Known Stubs

None.

## Self-Check: PASSED

- FOUND: scripts/test_demo_up.py, docs/images/briefing-desktop.png, docs/images/briefing-phone.png
- FOUND: 15e0a25, 88b9f95, 6925c58, ddae9c6, fad1c00, 5caebad, 2e7418c, 6dba6a9
