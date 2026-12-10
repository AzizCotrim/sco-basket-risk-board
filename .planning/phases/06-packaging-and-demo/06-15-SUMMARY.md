---
phase: 06-packaging-and-demo
plan: 15
requirements-completed: [PKG-01, DEMO-02]
---

# 06-15 Summary: final clean-clone run and redeploy

## Outcome
- Task 2 answer: **both** (author, 2026-12-09; the VPS target was given on the command line only and is not recorded).
- Clean-clone run 2 on `15925b8`: `BOOTSTRAP-OK ... elapsed=410s`, `CHECK-IPM-OK checks=10`; the author's environment was back after about 10 minutes (`CHECK-HUMIDITY-OK transitions=19 issues=3 impact=3`).
- Redeploy of the same commit over the running demo: `DEPLOY-OK ... ca=system`, `CHECK-DEMO-OK checks=46 ca=system`, `DEPLOY-MOUNTS ok release=15925b8 containers=4`.
- README "For judges" and docs/openexchange.md now give the demo URL and the published login. The Bonus Table row "Online Demo" is still "Not claimed": left to the author.

## VPS connections made (all in the approved list)
1. SSH, preflight, read-only. 2. SSH, upload and unpack of the archive. 3. SSH, `demo_up.sh --server`.
4. SSH, mount check and `docker stats`, read-only. 5. From this machine, the external check of the demo address.
No other ssh and no separate `check_demo.sh` run.

## Deviations
- The plan's scan grep `^SCAN-PUBLISH-OK findings=0$` does not match 06-14's `... accepted=32` suffix; the scan itself is clean.
- The executor would not take the approval relayed by the orchestrator, so Task 3 was run by the orchestrator from the author's own messages.
- The deployed commit (`15925b8`) differs from the submitted tree by the README, Open Exchange and notes edits of this plan.

## Commits
15925b8 (Task 1), then the README/Open Exchange commit and the notes commit of Task 3.
