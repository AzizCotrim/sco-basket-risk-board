---
phase: 06-packaging-and-demo
plan: 16
status: partial
requirements-completed: []
requirements-pending: [PKG-05]
---

# 06-16 Summary: publication hand-over (partial)

Closed out manually on 2026-12-14 (safe-resume gate: Task 1 committed, no SUMMARY, Task 2 waits on the author).

## Done
- Task 1 (commit `6c98d62`): final publish-ready check recorded in `docs/submission-checklist.md`
  (390 quick tests OK, 22 README tests OK, `SCAN-PUBLISH-OK findings=0 accepted=32`, clean-clone run 2, `CHECK-DEMO-OK checks=46`),
  with the author's remaining steps first and their deadlines.

## Pending (author's accounts only, D-17)
- Task 2: repo public (by 2026-12-16), Open Exchange app with "Publish in Package manager" (right after), contest application (by 2026-12-18), video (by 2026-12-19).
- Task 3: add the public links to README and `docs/openexchange.md`, keep the TL;DR identical, run `test_readme.py`. Needs the links from Task 2. The Bonus Table Video row stays unclaimed until its link works.

PKG-05 is not complete. The phase must not be marked complete until Task 3 runs.
