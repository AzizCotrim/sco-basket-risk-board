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

`Outcome: not live staging DEPLOY-FAIL upload ssh exit 1` (see 06-NOTES.md "Deploy 1 outcome").

## What happened

- Task 1: ref `08e5abc` rehearsed locally (`CHECK-DEMO-OK checks=42`, dry run 433 files), commit 754729a.
- Task 2: the author chose option "all" on 2026-12-09 and confirmed the DNS A record resolves (checked from this machine).
- Task 3: preflight passed; the staging deploy failed at the upload step because the SSH user cannot create `/opt/basket-risk-board-releases` (permission denied). Per the plan the run ended with no retry and no production deploy.

## Connections made (each in the approved list)

1. Preflight, one read-only SSH session.
2. Staging deploy: its preflight session and the upload session. Sessions for `demo_up.sh --server`, mounts/stats and the external check did not run.

## Deviations

The plan's executor did not run Task 3: it declined to act on an approval relayed by the orchestrator. The orchestrator ran the approved runs itself, within the approval.

## Next

Server fix needed before any deploy (author's decision, not approved here): make `/opt` writable for the SSH user for the release directory and link, or change the deploy path. docs/deploy.md has no confirmed server facts added yet beyond what is in 06-NOTES.md. 06-15 deploys the final commit.
