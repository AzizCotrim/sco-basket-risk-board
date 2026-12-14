# Deploying the online demo

The online demo is `https://sco.azizcotrim.tech`, on the author's VPS. One script,
`scripts/deploy_demo.sh`, installs it over SSH, HTTPS included, and the same command updates or rolls it
back. Every run that connects to the server needs the author's approval.

No server address, user name or secret belongs in this repository. Below, `USER@SERVER` stands for the SSH
login, typed at run time.

## What the demo exposes and what it blocks

- Reachable from the internet, without a login: the briefing page and the Lot API, read requests only. The
  proxy (Caddy) forwards each request with the login of a read-only IRIS account whose password is generated
  on the server, and never passes on a visitor's login: the Authorization header is replaced, login
  parameters in the query string are refused, and a request body is never read as a form.
- Not reachable: the Management Portal, the SCO and Atelier APIs, the IRIS superserver (1972), the web port
  of the instance (52773) and the Workbench, which is not installed. Only ports 80 and 443 are published.
- No enabled account keeps the shipped password; the deploy stops and takes the proxy down if the instance
  cannot show that.
- The board is frozen: replayed weather up to `2026-11-26T17:00`, "today" `2026-12-11`.

The last step of every deploy checks this from outside (`scripts/check_demo.sh --external`).

## The one manual step in Hostinger

Create a DNS record for the demo:

| Type | Name | Value | TTL |
|------|------|-------|-----|
| A | `sco` (zone `azizcotrim.tech`) | the VPS address | the lowest offered |

Remove any other record of that name, such as an old `AAAA`, or the certificate request may go to the wrong
place. If a firewall is enabled for the VPS, it must allow SSH, 80 and 443 from the internet.

## Before the first deploy

On this machine:

- the repository, with `git`, `bash`, `python3`, `curl`, `openssl` and `ssh`;
- SSH key access without a password prompt (a key with a passphrase needs `ssh-agent`);
- the server's host key in `known_hosts`. The script never accepts an unknown key: connect once by hand and
  compare the fingerprint with the one of the server.

On the server (preflight checks these):

- Linux, with Docker and Compose 2.24 or later;
- `bash`, `python3`, `curl`, `flock` and `openssl`;
- at least 2560 MiB of memory, total and usable;
- at least 15360 MiB free on `/opt` for a first install, 5120 MiB when the demo is already running;
- ports 80 and 443 each free, or published by the demo's own Caddy (Compose project `basket-risk-demo`,
  service `caddy`). Any other holder, a host process or another container, is refused and named.

Memory used by the running demo counts as usable, because the deploy replaces those containers. So
production after staging, a redeploy, an update or a rollback needs no manual stop.

Preflight does not check these: the SSH user must be able to write in `/opt` and to use Docker, and the
server needs outbound internet access (container images, the dataset, the package manager, the certificate
authority).

**Docker missing:** preflight stops with `PREFLIGHT-FAIL docker missing`. The deploy never installs
software. Installing Docker is a separate step that the author approves first.

## Commands

To see what would be shipped and run, with no connection and no approval:

```bash
bash scripts/deploy_demo.sh deploy --host USER@SERVER --ref HEAD --target local --dry-run
```

It writes the archive and the server commands into `build/deploy-dryrun/`.

Then, each only after approval, with the same commit for staging and production:

```bash
DEPLOY_APPROVED=yes bash scripts/deploy_demo.sh preflight --host USER@SERVER --ref <commit>
DEPLOY_APPROVED=yes bash scripts/deploy_demo.sh deploy --staging --host USER@SERVER --ref <commit>
DEPLOY_APPROVED=yes bash scripts/deploy_demo.sh deploy --production --host USER@SERVER --ref <commit>
```

Type `DEPLOY_APPROVED=yes` on each command; do not export it. Without it the script prints its plan, answers
`DEPLOY-REFUSED not approved` and connects to nothing.

Only committed files are shipped, and the script refuses to run while tracked files have uncommitted
changes. The server needs no GitHub credential.

Before connecting, the script prints one `DEPLOY-PLAN connect` line per connection. This is what is approved:

| Command | Connections |
|---------|-------------|
| `preflight` | one SSH session, read-only |
| `deploy` | SSH: preflight; archive upload and unpack; `demo_up.sh --server`; mounted files and `docker stats` (read-only). Then, from this machine, HTTPS and HTTP requests to the demo and TCP probes of 1972 and 52773 |

On the server each commit is unpacked into `/opt/basket-risk-board-releases/<commit>`, and
`/opt/basket-risk-board` points at the last one unpacked.

## Certificates: staging first

The certificate comes from Let's Encrypt, free of charge, and Caddy renews it. Let's Encrypt limits how often
its production environment may be asked, so a mistake in DNS or firewall should be found with the staging
environment first.

| Mode | ACME directory sent to the server | The outside check trusts |
|------|-----------------------------------|--------------------------|
| `--staging` (default) | `https://acme-staging-v02.api.letsencrypt.org/directory` | only `deploy/letsencrypt-staging-roots.pem` |
| `--production` | `https://acme-v02.api.letsencrypt.org/directory` | only the system trust store |

The directory is the `acme=` of the first `DEPLOY-PLAN` line. The server answers with
`DEMO-UP caddy ca=<directory> host=sco.azizcotrim.tech`, read from the configuration Caddy runs with; if it
differs or is missing, the deploy fails.

- **Staging success** is `DEPLOY-OK ... ca=file`: the whole outside check passed with only the staging roots
  trusted. A browser still shows a certificate warning, which is expected. Do not publish the link yet.
- **The demo counts as live** only after the production deploy ends with `DEPLOY-OK ... ca=system`.

The staging roots are test certificates. Never add them to a system or browser trust store.

## Sizing

Measured on the author's machine (6 CPUs, 9.7 GiB), not yet on the server:

| What | Measured |
|------|----------|
| Peak memory during a clean install | `sco` 1213 MiB, `webgateway` 33 MiB, `weather-mock` 13 MiB |
| Memory under 50 requests, 10 at a time | `sco` 759 MiB, `webgateway` 39 MiB, `caddy` 14 MiB, `weather-mock` 10 MiB |
| Disk: images, data volume and container layer | about 7.6 GB (the Caddy image not counted) |
| Install (`bootstrap.sh`), images already present | 407 s |
| License units under that load | 1 of 8, including the session that read it |

The preflight limits are about twice the measured memory and disk use. Not measured: a 2 vCPU server, the
download of the images, a longer load or visitors from several machines. Why no license unit was seen taken
for web requests is not known.

## Reboot and restart

The demo containers restart on their own (`restart: unless-stopped`), as long as the Docker service starts at
boot.

After a restart of the `sco` container the replay rebuilds the board. That took 338 s (about 6 minutes) on the
author's machine, and a smaller server may take longer. Meanwhile the page is served with a board marked as
incomplete, and the data request can answer 500 for a few seconds at the start. A restart of `sco` was
tested; a reboot of a whole server was not.

## Update and rollback

Deploy a newer or an older commit over the running demo, with the same commands. Rolling back is deploying the
previous commit.

- The passwords and the data volumes stay.
- `demo_up.sh` runs from the real release directory, so every container that mounts files of the checkout is
  recreated on the shipped files. `DEPLOY-MOUNTS ok release=<commit> containers=<n>` confirms it; a container
  still on other files fails the deploy.
- The application code in IRIS is loaded again from the shipped release.
- If `sco` is recreated, the board rebuilds as after a restart, and the outside check waits up to 900 s for it.

What a deploy over a running demo does **not** do:

- It recreates `sco` only when the Compose definition of that service changed. Otherwise the production hosts
  keep running, and a change to the humidity pipeline may not take effect until `sco` is restarted
  (`docker compose -p basket-risk-demo restart sco` on the server, approved like any other connection).
- It keeps tables that are already filled and does not reload changed data files.
- It does not delete anything an older commit does not know about, in IRIS or among the old releases.

The outside check runs from this machine with the files of your working tree (expected figures, staging
roots), not those of `--ref`. After a rollback to a commit with other figures it fails even though the server
runs that commit. A rollback to a commit from before 2026-12-14, whose demo asks for a login, also fails this
check.

## Secrets

The IRIS passwords are generated on the server at the first deploy and kept in
`/opt/basket-risk-board-secrets`, outside the releases. They are never in git, never sent from this machine
and never printed, and no deploy removes them. Do not delete that directory while the demo's data volume
exists: the instance could not be opened with new passwords.

## When a deploy fails

The last line names the step: `DEPLOY-FAIL <step> <reason>`.

| Step | State of the server |
|------|---------------------|
| `ref`, `archive` | nothing was sent |
| `preflight` | nothing changed; see the `PREFLIGHT-FAIL` lines |
| `upload` | the pointer link was not moved; the running demo was not touched |
| `demo-up`, `caddy` | the link points at the new release and containers may be partly replaced |
| `mounts`, `stale-mount` | the demo was started; a container may still use other files |
| `check` | the demo was started but did not pass from outside (DNS, firewall, certificate, figures) |

After fixing the cause, run the same command again, or deploy the previous commit. If the superserver does not
answer after a restart of a healthy `sco`, restart it once more with a long stop time
(`docker restart -t 120 basket-risk-demo-sco-1`).

The demo never blocks the install instructions or the submission: if the server cannot be made to work in
time, the local demo (`bash scripts/demo_up.sh --local`) shows the same pages.

## Confirmed server facts (first deploy, 2026-12-09)

- Ubuntu 24.04.5 LTS, Docker 29.10.1, Compose 5.8.1, 7940 MiB RAM, about 89 GB free disk.
- The deploy user needs write access to `/opt` (it creates `/opt/basket-risk-board-releases` and the `/opt/basket-risk-board` link) and to `/opt/basket-risk-board-secrets`.
- Memory after the production deploy: sco 1.04 GiB, webgateway 32 MiB, caddy 14 MiB, weather-mock 12 MiB.
- If an earlier demo left data volumes but no `/opt/basket-risk-board-secrets/admin-password`, `demo_up.sh --server` stops with `DEMO-UP-FAIL secrets`; restore the file or run `docker compose -p basket-risk-demo down -v` and deploy again.
