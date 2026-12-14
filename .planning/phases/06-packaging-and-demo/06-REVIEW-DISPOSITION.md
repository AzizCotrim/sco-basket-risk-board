---
phase: 06
review: 06-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: open
    title: "README says the online demo is not deployed and also links to it"
  - id: WR-02
    severity: warning
    disposition: open
    title: "The publication gate fails at HEAD while the checklist records it as passed"
  - id: WR-03
    severity: warning
    disposition: open
    title: "A failed account proof leaves the public proxy running"
  - id: WR-04
    severity: warning
    disposition: open
    title: "The default install exposes a full-admin instance to the local network"
  - id: WR-05
    severity: warning
    disposition: open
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

All findings are open: none has been triaged yet.
