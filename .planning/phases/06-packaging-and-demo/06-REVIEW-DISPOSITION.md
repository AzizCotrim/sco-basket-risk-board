---
phase: 06
review: 06-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "README says the online demo is not deployed and also links to it"
  - id: WR-02
    severity: warning
    disposition: open
    title: "The publication gate fails at HEAD while the checklist records it as passed"
  - id: WR-03
    severity: warning
    disposition: fixed
    title: "A failed account proof leaves the public proxy running"
  - id: WR-04
    severity: warning
    disposition: open
    title: "The default install exposes a full-admin instance to the local network"
  - id: WR-05
    severity: warning
    disposition: fixed
    title: "Reset hints shown during a demo run delete the installed instance"
  - id: IN-01
    severity: info
    disposition: open
    title: "The demo removal command without the compose files leaves the proxy behind"
  - id: IN-02
    severity: info
    disposition: open
    title: "Render-only mode can leave the admin password readable in an existing directory"
  - id: IN-03
    severity: info
    disposition: open
    title: "A partly created demo account blocks every later run"
---

# Phase 06 review disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | fixed | Quick task 261214-nc7: the README Bonus Table claims Online Demo with the demo link and says it needs no login, which is true after the redeploy. |
| WR-02 | warning | open | The absolute path in `02-REVIEW-FIX.md` is fixed in quick task 261214-nc7; the 13 remaining scan findings wait for the author's decision. |
| WR-03 | warning | fixed | Quick task 261214-nc7: a failed staging or account step of `scripts/demo_up.sh` stops the caddy service before `DEMO-UP-FAIL`; covered by `scripts/test_demo_up.py`. |
| WR-04 | warning | open | - |
| WR-05 | warning | fixed | The reset hints name the Compose project of the failed instance, read from the container label; the demo hint adds the demo files and points to `demo_up.sh`. Covered by `scripts/test_bootstrap_hint.py` and `BasketRisk.Test.DatasetTest`. |
| IN-01 | info | open | - |
| IN-02 | info | open | - |
| IN-03 | info | open | - |
