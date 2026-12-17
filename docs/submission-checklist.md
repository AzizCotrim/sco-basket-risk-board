# Submission checklist

For the author. Claude never makes the repo public, publishes on Open Exchange or submits to the contest (D-17): every step below is yours. The dates are **ceilings, not start dates** (D-33): do each step as soon as it can be done, and no step waits for its date.

Contest dates (ET): internal delivery 2026-12-18, video 2026-12-19, **last commit 2026-12-20 23:59**. Voting runs 2026-12-21 to 2026-12-27; an article or a video can still be added then, code cannot.

**A late run never holds publication or the submission (D-12, D-33).** The repo goes public by 2026-12-16 even when the final clean-clone run or the redeploy (06-15) is still pending.

## What is left for you (as of 2026-12-16)

The repository is public, the app is on Open Exchange, the package `basket-risk-board` 1.0.2 is in the IPM registry and the application to the contest is done. What remains:

| Your step | Latest by | Section |
|-----------|-----------|---------|
| Record the video (5 minutes at most) and add its link | **2026-12-19** | [6](#6-video) |
| Publish the articles and complete the survey; an article link reaches the README only before the last commit | 2026-12-20 for the README | articles published and linked 2026-12-17; survey submitted 2026-12-17 |

When you have the links (video, articles), give them to Claude: it adds them to the README and `docs/openexchange.md` and runs `test_readme.py`. The Bonus Table row Video stays unclaimed until the video link works.

## Checks done

Final publish-ready check on commit `f8d7c5b` (2026-12-09). No request was sent to the server for it (D-11): the demo state is copied from the outcome lines of `.planning/phases/06-packaging-and-demo/06-NOTES.md`.

| Check | Result | Date |
|-------|--------|------|
| Quick tests: `python3 -I -m unittest discover -s scripts -p 'test_*.py'` | 452 tests, `OK` | 2026-12-14 |
| README test: `python3 -I -m unittest discover -s scripts -p 'test_readme.py'` | 26 tests, `OK` | 2026-12-14 |
| Publication scan: `bash scripts/scan_publish.sh` | `SCAN-PUBLISH-OK findings=0 accepted=45` | 2026-12-14 |
| Registry install of 1.0.0 on a new instance: `zpm "repo -reset-defaults"`, `zpm "install basket-risk-board"`, then README steps b to d | `CHECK-IPM-OK checks=14`, `CHECK-HUMIDITY-OK`, `CHECK-LOTS-OK cases=13`, `CHECK-DOCS-OK checks=17`; `CHECK-BRIEFING-FAIL diffs=1` (page bytes only), `CHECK-BRIEFING-OK` after loading from the clone | 2026-12-14 |
| Registry install of 1.0.1 on a new instance: `zpm "repo -reset-defaults"`, `zpm "install basket-risk-board"`, then README steps b to d | `CHECK-IPM-OK version=1.0.1 checks=14`, `CHECK-HUMIDITY-OK`, `CHECK-LOTS-OK cases=13`, `CHECK-BRIEFING-OK`, `CHECK-DOCS-OK checks=17` | 2026-12-16 |
| Registry install of 1.0.2 on a new instance: `zpm "repo -reset-defaults"`, `zpm "install basket-risk-board"`, then README steps b to d | `CHECK-IPM-OK version=1.0.2 checks=14`, `CHECK-HUMIDITY-OK`, `CHECK-LOTS-OK cases=13`, `CHECK-BRIEFING-OK`, `CHECK-DOCS-OK checks=17` | 2026-12-17 |
| Bootstrap of 1.0.1 on a new instance, then `check_ipm.sh` and `DatasetTest` | `BOOTSTRAP-OK elapsed=405s`, `CHECK-IPM-OK version=1.0.1 checks=14`, `All PASSED` | 2026-12-14 |
| Clean-clone run 2 (06-NOTES.md, "Clean-clone run 2") | `BOOTSTRAP-OK steps=ready,passwords,production,dataset-fetch,ipm,app,dataset,weather,zone-data,replay,board,checks elapsed=410s`, `CHECK-IPM-OK module=basket-risk-board version=1.0.0 checks=10` | 2026-12-09 |
| Demo redeploy of commit `6e01648` (`scripts/deploy_demo.sh deploy --production`) | `CHECK-DEMO-OK base=https://sco.azizcotrim.tech checks=51 ca=system`, `DEPLOY-OK` | 2026-12-14 |

The deployed commit (`6e01648`) is behind the submitted tree in documentation, in the text of the reset hints (`scripts/bootstrap.sh`, `BasketRisk.Setup.Dataset`) and in the package version 1.0.2. The briefing and the Lot API are the same.

## Order of the steps

| # | Step | Latest by | Done when | Status |
|---|------|-----------|-----------|--------|
| 1 | Run the publication scan and decide each finding | as soon as 06-13 is complete | `bash scripts/scan_publish.sh` ends with `SCAN-PUBLISH-OK` | scan done 2026-12-09 (`findings=0 accepted=32`); images checked 2026-12-14 |
| 2 | Final clean-clone run and redeploy of the demo (06-15) | before step 3 when possible, never holding it | the clean-clone run and `CHECK-DEMO-OK` pass, or the run is recorded as pending | done 2026-12-09 (`BOOTSTRAP-OK`, `CHECK-IPM-OK checks=10`, `CHECK-DEMO-OK checks=46 ca=system`) |
| 3 | Make the repo public | 2026-12-16 | the repo opens in a private browser window without signing in | done |
| 4 | Open Exchange: new app, with "Publish in Package manager" ticked | right after step 3, well before 2026-12-18 | the app is submitted for review | done, 1.0.2 in the registry |
| 5 | Apply to the contest | 2026-12-18 | the application shows on the Open Exchange page | done |
| 6 | Record the video and add its link | 2026-12-19 | the link is on Open Exchange and in the README | in the README 2026-12-17; Open Exchange page pending |
| 7 | After the IPM review, install once with `zpm` | after the review, before 2026-12-20 | the install works on a disposable instance | done 2026-12-14 for 1.0.0, 2026-12-16 for 1.0.1 and 2026-12-17 for 1.0.2 |

## 1. Run the scan

```bash
bash scripts/scan_publish.sh > build/scan-publish.txt; tail -1 build/scan-publish.txt
```

The scan reads HEAD and the full history of every branch. It prints the rule, the place, the file and the commit of each finding, never the matched text, and it lists every tracked image (`SCAN-IMAGE`) and the commit author addresses (`SCAN-AUTHOR`).

- Open every tracked image yourself: a screenshot can show a name, an address or a token that no pattern finds.
- Commit author addresses are public with any public repo. The scan only counts them.
- History is **not** rewritten (D-28). A live secret found in history is **rotated**, not erased.
- A finding you accept goes into `docs/scan-accepted.txt` as `rule<TAB>file<TAB>reason`. Items you fix in HEAD disappear from the tree list on the next run, but stay in the history list until you accept them.
- The patterns are written for this repository and can miss an unknown secret format, so your look at the list is part of the gate.

Known and expected by D-28: `.planning/` becomes public, the past commit of the CrunchCo CSVs stays in history, the documented local login `superuser` / `SYS` appears in text, and the retired demo password stays in history; it only ever opened the proxy, never an IRIS account.

## 2. Final run and redeploy (06-15)

Do these before step 3 when you can. If they are late, publish anyway and finish them afterwards; record in the README what was last verified.

Push the README that claims the open online demo to `main` together with or after the redeploy.

## 3. Make the repo public

On GitHub: repository **Settings**, **General**, last section **Danger Zone**, **Change visibility**, **Make public**. Then open https://github.com/AzizCotrim/sco-basket-risk-board in a private browser window and check that README, `LICENSE`, `module.xml` and `docs/` open without signing in.

## 4. Open Exchange

Create the app from the Open Exchange site, signed in with your account. Every text comes from [`docs/openexchange.md`](openexchange.md), copied unchanged; do not retype them.

| Open Exchange field | Value |
|---------------------|-------|
| Repository URL | https://github.com/AzizCotrim/sco-basket-risk-board |
| Title | the title line of `docs/openexchange.md` (Basket Radar) |
| Short description | the line under the title in `docs/openexchange.md` |
| Description / TL;DR | the text of the **TL;DR** section of `docs/openexchange.md`, identical to the README TL;DR |
| Demo URL | https://sco.azizcotrim.tech (opens without a login) |
| Tags | your choice; suggestions: InterSystems Supply Chain Orchestrator, Interoperability, Embedded Python, IPM, Docker |
| Publish in Package manager | **tick the box** (D-27); the package is `basket-risk-board`, version from `module.xml` |

- If the form asks for a release or a version, create a GitHub release whose tag matches the `Version` of `module.xml`.
- Keep the **Install**, **IPM** and **Data** notes of `docs/openexchange.md`: on the mandatory SCO image the `%IPM.*` mapping has to be redirected first (`scripts/install_ipm.sh` does it).
- Submit for review well before 2026-12-18: the registry publication follows the review.

## 5. Apply to the contest

Apply by 2026-12-18 from the app page on Open Exchange (internal delivery). The hard deadline is the last commit at 2026-12-20 23:59 ET. The exact wording of the application button comes from the Open Exchange page, not from the contest description; if the page shows nothing, write to the Open Exchange team before 2026-12-18.

Before applying, check the README [Bonus Table](../README.md#bonus-table): claim a bonus only when its evidence is in place, and update the rows that changed since the last edit (Online Demo, IPM, Video, Survey, articles, Community Idea, Find a Bug).

## 6. Video

Record by 2026-12-19, **5 minutes at most**. Follow the [demo script of the README](../README.md#demo-script), in this order:

1. Sam's question: which baskets and which store orders are at risk this week.
2. What Sam checks: the briefing at the demo URL, the four cards, one basket row and who to chase.
3. The decision: what Sam does about it on Monday morning.

Add the link to the Open Exchange page and to the README (Bonus Table row Video, then claim it).

## 7. After the IPM review

Once the registry lists the package, run once on a disposable instance (D-31):

```
zpm "repo -reset-defaults"
zpm "install basket-risk-board"
```

If it fails on the mandatory image, see the IPM section of `docs/openexchange.md` and [Install with IPM](../README.md#install-with-ipm), then correct the README text and the Bonus Table row (IPM).
