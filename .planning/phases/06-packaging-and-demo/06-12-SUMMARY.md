---
phase: 06-packaging-and-demo
plan: 12
subsystem: deploy
tags: [deploy, vps, demo]
requires:
  - phase: 06-packaging-and-demo
    provides: "06-10 deploy_demo.sh; 06-09 clean-clone ref"
provides:
  - "Deploy 1 record in 06-NOTES.md (ref, rehearsal, connections, outcome)"
affects: [06-15]
actuals:
  tasks: 3
  commits: 2
---

# Plan 06-12 Summary: first online demo deploy

## Outcome

`Outcome: live CHECK-DEMO-OK base=https://sco.azizcotrim.tech checks=46 ca=system` (see 06-NOTES.md "Deploy 1 outcome").

## What happened

- Task 1: ref `08e5abc` rehearsed locally (`CHECK-DEMO-OK checks=42`, dry run 433 files), commit 754729a.
- Task 2: the author chose option "all" on 2026-12-09 and confirmed the DNS A record resolves.
- Task 3: two runs failed before the demo went up, both on the server and fixed by the author: `/opt` not writable (twice, directory then link), then an earlier demo with data but no secrets file. The author approved removing that earlier demo. Staging then passed (`ca=file`, 46 checks) and production passed (`ca=system`, 46 checks, `DEPLOY-MOUNTS ok`).

## Connections made

Preflight; four failed or passed staging runs (preflight, upload, demo_up, mounts and stats, external check as far as each got); one extra SSH session to remove the earlier demo, approved by the author; the production run. Nothing outside these.

## Deviations

The plan's executor did not run Task 3: it declined to act on an approval relayed by the orchestrator. The orchestrator ran the approved runs itself, within the approval.

## Next

The author opens https://sco.azizcotrim.tech on a phone and checks the four KPI cards against the README figures (human check of the plan). 06-15 deploys the final commit.
