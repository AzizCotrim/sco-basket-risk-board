---
status: complete
---
# Quick 261211-8bs: B1, bootstrap installs the /docs component

Source: v1 milestone audit (.planning/v1-MILESTONE-AUDIT.md), blocker B1.

- `scripts/bootstrap.sh`: step `app` runs `setup_lots.sh` right after `install_app.sh`; step `checks` expects `/docs` to answer 200 (prints `CHECK-DOCS-OK`).
- Verified: `bash -n`, `setup_lots.sh` on the live container (SETUP-LOTS-OK, rerun changes nothing), `/docs` 200, `test_deploy_demo.py` 43 tests OK.
- Not run: a full `bootstrap.sh` on a clean clone (about 15 min). The IPM-only install (`install_app.sh`) still lacks `/docs`; this is documented in the script comment.
