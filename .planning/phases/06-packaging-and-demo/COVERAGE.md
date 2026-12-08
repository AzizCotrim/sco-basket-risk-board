# API Coverage — external services used by Phase 6

> Full coverage by default. Opt-outs are explicit, reasoned decisions.
> The Lot API and the briefing data request named in the plans are the app's own endpoints, checked, not integrated.

| capability | decision | reason |
|---|---|---|
| github-codeload-archive-at-pinned-commit | INTEGRATE | 06-01 fetch_dataset.sh, sha256 manifest |
| ipm-installer-download-pinned-version | INTEGRATE | 06-04 install_ipm.sh, size and sha256 checked |
| ipm-load-local-module | INTEGRATE | 06-04 install_app.sh, used by every bootstrap |
| ipm-registry-install-after-publication | INTEGRATE | 06-13 README line, checked once in 06-16 after the IPM review |
| ipm-registry-publish | OPT-OUT | done by the author through Open Exchange with the IPM box ticked (D-17, D-27), not by code |
| acme-certificates-via-caddy | INTEGRATE | 06-07 Caddyfile, staging CA first then production in 06-12 |
| open-meteo-live-forecast | OPT-OUT | live mode is the Phase 2 opt-in; demo and install ship replay only (D-10) |
| hostinger-dns-api | OPT-OUT | the author creates the one A record by hand, the only manual Hostinger step (D-11) |
| hostinger-vps-api | OPT-OUT | deploy runs over SSH with the author's existing key; no provider API needed (D-11) |
