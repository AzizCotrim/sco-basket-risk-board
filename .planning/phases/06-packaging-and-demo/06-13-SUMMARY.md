---
phase: 06-packaging-and-demo
plan: 13
subsystem: docs
tags: [readme, open-exchange, bonus-table, unittest]

requires:
  - phase: 06-packaging-and-demo
    provides: "06-05 images, 06-09 clean-clone timings, 06-07/06-08 local demo mode, 06-11 docs/evaluation.md"
provides:
  - "Judge-facing README.md with the author-approved tagline, TL;DR and demo script"
  - "docs/openexchange.md with the identical TL;DR"
  - "docs/guide.md and docs/development.md with the detailed rules moved out of the README"
  - "scripts/test_readme.py: order, commands, IPM path, links, data nature, shared TL;DR, bonus evidence, demo command"
affects: [06-14, 06-15, 06-16]

actuals:
  tokens: 31094
  tasks: 3
  commits: 2
plan_head_before: 95f048feaa0c942e3a32369275173fef735fc1c0
plan_head_after: e2032756957dfeee6fd167245b14bf6889881037

tech-stack:
  added: []
  patterns:
    - "README claims are checked by a stdlib test that also runs each check on a broken copy"

key-files:
  created:
    - docs/guide.md
    - docs/development.md
    - docs/openexchange.md
    - scripts/test_readme.py
  modified:
    - README.md

key-decisions:
  - "Author, 2026-12-08: tagline 1; TL;DR and demo script approved as in build/readme-proposal.md, Sam's decision paragraph and 'Friday 2026-12-11' included"
  - "Author: claim Dataset, Embedded Python, BI, Docker and IPM (not published to the registry); Online Demo not claimed until deployed"
  - "Author: BON-01 Community Idea and BON-02 Find a Bug not claimed for now (no links yet); can be updated later"
  - "The LICENSE copyright line was not decided; LICENSE is unchanged"

patterns-established: []

requirements-completed: [PKG-02, PKG-03, PKG-04, EVAL-03]

coverage:
  - id: D1
    description: "README in the judge order with the approved texts, evaluation results, criteria table and Bonus Table; claimed rows link to evidence"
    requirement: PKG-02
    verification:
      - kind: unit
        ref: "python3 -I -m unittest discover -s scripts -p 'test_readme.py' (22 tests, OK)"
        status: pass
    human_judgment: true
    rationale: "The author approved the proposal, not the finished page: wording outside the three approved texts and the figures' framing need a read"
  - id: D2
    description: "Open Exchange description with a TL;DR identical to the README's"
    requirement: PKG-02
    verification:
      - kind: unit
        ref: "scripts/test_readme.py#test_tldr_is_the_open_exchange_one"
        status: pass
    human_judgment: false
  - id: D3
    description: "Every tracked data file named with its nature; the weather replay is the one recorded file; Open-Meteo terms cited"
    requirement: PKG-04
    verification:
      - kind: unit
        ref: "scripts/test_readme.py#test_data_nature, #test_data_files_named"
        status: pass
    human_judgment: false
  - id: D4
    description: "Local demo mode: exact command, separate-instance announcement, removal command"
    verification:
      - kind: unit
        ref: "scripts/test_readme.py#test_local_demo_mode"
        status: pass
      - kind: other
        ref: "docker compose -p basket-risk-demo -f compose.yaml -f compose.demo.yaml config -q (exit 0; the removal command itself was not run)"
        status: pass
    human_judgment: false

duration: 18min
completed: 2026-12-08
status: complete
---

# Phase 6 Plan 13: README for judges Summary

**The README now opens with the approved tagline and TL;DR, publishes both evaluations (10/10 humidity
scenarios, 13/13 lot cases), claims 13 bonus points each with a link, and lists what was not tested.**

## Performance

- **Duration:** about 18 min of wall clock from 2026-12-08T21:01Z to 21:19Z, over two executor sessions,
  the wait for the author's answer included
- **Tasks:** 3 of 3 (Task 2 was the author's decision)
- **Commits:** 2 before this summary

## Task Commits

1. **Task 1 (tracer)** - `7169a20` (docs)
2. **Task 2 (decision)** - no commit
3. **Task 3** - `e203275` (docs)

## Author's answer to Task 2 (2026-12-08, verbatim)

"vou seguir suas recomendacoes só nao entendi esse da idea e find a bug, eu que tenho que passar as coisas?"

Source of the approved texts: the proposal, unedited. The author was then told what BON-01 and BON-02 require.

| Bonus | Pts | Status in the README |
|---|---|---|
| Build Your Own Dataset | 3 | Claimed |
| Embedded Python | 3 | Claimed |
| BI Visualization | 3 | Claimed |
| Docker | 2 | Claimed |
| IPM | 2 | Claimed (not published to the registry) |
| Online Demo | 2 | Not claimed (not deployed) |
| Community Idea (BON-01) | 4 | Not claimed (no link) |
| Find a Bug in SCO (BON-02) | 2 + 1 | Not claimed (no link) |
| Video | 3 | Not claimed (06-16) |
| Survey, First Article, Second Article | 1, 2, 1 | Not claimed (voting period) |

## Verification

| Check | Result |
|---|---|
| `test_readme.py` | 22 tests, OK |
| All host tests (`test_*.py`) | 390, OK |
| `check_images.py --require all` | `IMAGES-OK checked=5` |
| "non-commercial" under Data / exact demo line in Local demo mode | 1 / 1 |
| `docs/evaluation.md` in README | 2 mentions |
| README size | 22,763 bytes (below 40 KB) |
| Demo script figures against `data/briefing-expected.json` | match |

No container was started, stopped or changed. `src/`, `data/` and `scripts/check_lots.sh` are unchanged since
`09caae1`, the commit of the latest fresh install the README cites.

## Deviations from Plan

**1. The video line of the proposal is not in the README.** The demo script is copied byte for byte up to
"**Video (PKG-05, later):** the same arc, question, checks, decision.", a planning note with a requirement id.
The author can ask for it back.

**2. [Rule 2 - Missing statements] Limits added beyond the plan's list**, from the shipped documents: the
rebuild window and the manual close (both can show a lot as good), the double zone link, the measured runs
being on one WSL2 machine, the empty-volume demo start not tested, and the commands not run as written.

**Total:** 2. No threshold, duration, zone factor, soft-product list or KPI definition changed.

## Notes and limits

- Not run as written: the by-hand step c of the IPM path, clearing and restoring `ReplayUntil`
  (`docs/guide.md`), the second instance (`docs/development.md`) and the demo removal command. The README says so.
- The online demo is not deployed: there is no "Deploy 1" outcome in `06-NOTES.md`. 06-15 adds the URL, claims
  the Online Demo row and updates `docs/openexchange.md` after the redeploy.
- The links in `docs/openexchange.md` point to the GitHub repository, which is still private.
- How GitHub renders the new README (anchors, tables, images) was not looked at.

## Open for the author

- `LICENSE` reads "Copyright (c) 2026 InterSystems Corporation". Not decided, not changed; it matters before the
  repository becomes public.
- BON-01 and BON-02: when there are links, change the two Bonus Table rows (the test requires a link for a
  claimed row).

## Known Stubs

None.

## User Setup Required

None.

## Next Phase Readiness

06-14 can scan and publish; 06-15 aligns the demo lines with the final external check.

## Self-Check: PASSED

Found: `README.md`, `docs/guide.md`, `docs/development.md`, `docs/openexchange.md`, `scripts/test_readme.py`;
commits `7169a20` and `e203275` are ancestors of HEAD.

---
*Phase: 06-packaging-and-demo*
*Completed: 2026-12-08*
