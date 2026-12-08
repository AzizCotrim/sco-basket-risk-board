# Phase 6 deferred items

## From 06-01 (2026-12-08): expired root certificate alert can make the SCO container "unhealthy"

Not fixed: the cause is in Phase 2 code (`BasketRisk.Setup.SSL`), not in the files of 06-01, and each fix
is a trade-off for the author.

**Observed**
- The author's instance logged `SSL/TLS, X.509 Certificate(s) have expired` (Entrust Root Certification
  Authority, expired 2026-11-27) at 11:00:22 UTC, reported state `alert` and was `unhealthy` until
  11:31:24 UTC, when it turned `healthy` again without any action.
- A fresh instance of `compose.yaml` logged no certificate alert in 18 minutes.
- On the same disposable instance, after `BasketRisk.Setup.SSL.Ensure()` and a restart, the alert was
  logged 62 s after the start. `BasketRisk.OpenMeteo` is the only TLS config with a CA file
  (`/etc/ssl/certs/ca-certificates.crt`), so that config is what brings the expired root into the check.
- In that second run the instance stayed in state `warn` and `healthy` for 6 minutes. Why it did not go
  to `alert` as the author's instance did is not known.
- The image health check (`/irisHealth.sh`) fails for any state other than `ok` or `warn`.

**Why it matters**
Once a later plan installs the production (which calls `SSL.Ensure`), `docker compose up -d --wait` can
fail and the `ready` step of `scripts/bootstrap.sh` (600 s wait for `healthy`) can fail during an alert
window. `scripts/weather_up.sh` waits for `healthy` too.

**Options (author decides)**
1. Override the health check of `sco` in `compose.yaml` to accept `alert` as well. Small and local; it
   also hides any other alert from Docker.
2. Give the live weather TLS config a CA file without expired roots. Keeps the image health check; changes
   Phase 2 code and adds a generated CA file to maintain.
3. Create the TLS config only when live weather is selected. Replay installs never see the alert; changes
   Phase 2 behaviour and leaves the live mode with the same alert.

Suggested: option 1, decided before the plan that installs the app (06-04).

**Decided and done (2026-12-08): option 1.** The author was asked with the three options and the
recommendation above and answered "vou seguir a sua recomendacao". Fixed in 06-04: the `sco` service of
`compose.yaml` accepts the states `ok`, `warn` and `alert` of a running instance and fails for anything
else. `BasketRisk.Setup.SSL` is unchanged. Accepted trade-off: Docker no longer reports other causes of
`alert`. The author's development stack (`sco-ce-setup/` plus `docker-compose.basketrisk.yml`, which
`scripts/weather_up.sh` uses) does not read `compose.yaml` and keeps the image health check, so that
script can still time out there during an alert window.

## From 06-01: Workbench sample data folder

`scripts/fetch_dataset.sh` writes the 17 remapped CSVs directly into `build/sco-data/`, as 06-01 asks.
The Phase 1 Workbench load path used a subfolder (`build/sco-data/basketrisk/`), which is left as it was.
The plan that adds the optional Workbench step should check which layout the Workbench lists.
