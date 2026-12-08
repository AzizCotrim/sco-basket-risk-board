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

## From 06-04 (2026-12-08): the image's leftover IPM mapping blocks the IPM installer (author decides)

06-04 stopped at Task 1, as its flagged assumption A3 requires. Nothing from the image was removed.

**Observed**
- The mandatory image maps the routines `%IPM.*` of namespaces `SC`, `USER` and `%SYS` to `IRISSYS`.
  `IRISSYS` holds no `%IPM` routine and no `%IPM` class (counted on an instance without IPM). `SC` also
  keeps the IPM module records of `isc-supply-chain` 1.7.3 and `isc-supply-chain-ai-assistant`.
- The pinned installer (size and sha256 as planned) compiles its classes and then fails with
  `ERROR #5770: Object open failed because 'Name' key value of 'zpm' was not found`. It adds the class
  mapping of `%IPM` to `SC` and leaves the routine mapping pointing at `IRISSYS`.
- Spike on a fresh disposable instance: after
  `Config.MapRoutines.Modify("SC","%IPM.*",Database="SC")` in `%SYS`, the same installer succeeds.
  `zpm "list"` shows `zpm` 0.10.7 and the two SCO modules, the SCO production runs, and the Atelier,
  scdata and scmodel APIs answer 200. `scripts/install_ipm.sh` is written but not committed.
- Not checked: `zpm load` of our module, the transaction mode and the FileCopy variable.
- The installer also installs bundled Python wheels into `mgr/python` and leaves IPM analytics on
  (`analytics: 1`, tracking id `UA-126752118-1`).

**Options**
1. `install_ipm.sh` retargets that one routine mapping of `SC` to the `SC` database before loading the
   installer, only when it is the exact leftover (points at `IRISSYS`, no IPM installed), and says so.
2. Ship `module.xml` without installing IPM in the bootstrap, which keeps compiling with scripts; the
   README says IPM must already work on the target. On this image it does not, so PKG-06 is not verifiable.
3. Drop PKG-06 (IPM bonus, 2 points).

Suggested: option 1.

**Disposable instances left behind**
- `basket-risk-dev` runs again, but holds the failed install: partial `%IPM` classes, an extra class
  mapping and one probe record `zzprobe` in the IPM module store of `SC`. Rebuild it before using it for
  06-04 evidence.
- `basket-risk-spike` is stopped (its volumes remain).
- Both need `docker compose down -v` with their `COMPOSE_PROJECT_NAME`, which the executor's safety check
  does not allow without the author.

**Decided and done (2026-12-08): option 1, with IPM analytics turned off after the install.** The author
was asked with recommendations and answered "naoi rodei a limpeza e vou seguir suas recomendacoes".
`install_ipm.sh` redirects the mapping only in the exact leftover state, prints it, and turns analytics off
after its own install. `basket-risk-spike` and the old `basket-risk-dev` were removed by the author.

## From 06-04: obligations and open points for later plans

**README (06-13) must state openly**
- `scripts/install_ipm.sh` (run by `bootstrap.sh`) changes one routine mapping of the mandatory image:
  `%IPM.*` of namespace `SC`, from `IRISSYS` (which holds no IPM) to `SC`. Without it the IPM installer
  fails with `ERROR #5770`. Anyone installing IPM on this image without our scripts meets the same error,
  so `zpm "load"` or `zpm "install"` instructions must say so (also `docs/openexchange.md`, 06-14).
- IPM analytics is turned off after our install. The installer itself runs with analytics on; whether it
  sends anything during that run was not checked.
- The installer also adds the `ipm` and `iriscli` shell scripts and Python wheels to the instance.

**For 06-06**
- `bootstrap.sh` reloads the module on every run, which recompiles the app classes. On an instance whose
  hosts are already switched on, running hosts keep the old code until they are restarted (see 03-02).
- `BasketRisk.Setup.Install.AfterData()` expects `data/` (with the generated sensor readings) in
  `/tmp/basketrisk-data/` of the container.

**Not checked**
- Which first-time setup step ends the IPM load transaction (the reason `module.xml` sets
  `NoTransaction`).
- `zpm "install basket-risk-board"` from a registry (nothing is published).

**Candidate, not filed (the author did not decide)**
- A report to InterSystems about the image's leftover `%IPM` routine mapping.

**Disposable instances left behind**
- `basket-risk-dev` (web 52774, superserver 1973) is running.
- `basket-risk-clean` (web 52775, superserver 1974), used for one from-scratch run, is stopped; its two
  volumes remain. To remove it: `COMPOSE_PROJECT_NAME=basket-risk-clean docker compose down -v`.

## From 06-01: Workbench sample data folder

`scripts/fetch_dataset.sh` writes the 17 remapped CSVs directly into `build/sco-data/`, as 06-01 asks.
The Phase 1 Workbench load path used a subfolder (`build/sco-data/basketrisk/`), which is left as it was.
The plan that adds the optional Workbench step should check which layout the Workbench lists.

**Looked at in 06-05 (2026-12-08):** `scripts/workbench_up.sh` mounts no sample data folder, and the data is
loaded by `bootstrap.sh`, so the optional step needs neither layout. Which layout the Workbench lists was not
checked.

## From 06-05: optional Workbench step, not checked

- The default mode of `scripts/workbench_up.sh` (build and start) was not run on a real Docker: port 3000 is
  held by the author's Workbench. It was run with a stub that only records the `docker` calls. `--check` was
  run on the author's clone.
- On the author's machine the default mode would recreate the running Workbench without
  `build/workbench.override.yml` (the Phase 1 sample data mount).

## From 06-05: author's answers of 2026-12-08

**AC-22 (author's look at the polished briefing).** The author wrote: "a unica coisa do 1 que nao gostei é que
os quadros ao lado do quadro Supplier on-time delivery nao estao todos do mesmo tamanho", then "só a altura".
Recorded as: approved apart from the card height. The fix is applied (equal height in 65e8666, button directly
below the card text in f2bf620). **Open:** the author has not yet looked at the final version.

**Power BI screenshots (D-19): used as they are.** This is an exception to D-19, which asks for English reading
view:
- the filter buttons read "Filtrar (0)" (Portuguese), because the author could not get Power BI to change its
  language;
- the second image (`supplier-selected.png`) shows selection handles around the supplier table. Resize handles
  belong to an editing view; which view the two images were taken in was not confirmed.

**For 06-13:** the README caption of the two Power BI images must not say that the interface is fully English
or that they show reading view.

**Not committed:** `powerbi/basket-risk-board.pbit` is modified in the working tree (saved 2026-12-08 12:55,
after the two screenshots). `Report/Layout`, `DataModelSchema` and `[Content_Types].xml` differ from the
committed template and a `SecurityBindings` entry is new. The differences were not reviewed. The author decides
whether to keep or discard it.

## From 06-05: humidity issue Details as readable sentences (decided, not built)

**Decided by the author on 2026-12-08:** the Details of the humidity issue become readable sentences instead of
JSON. This changes Phase 3 D-22 (`issueData` stays a short JSON of at most 512 characters, from Phase 2 D-07).

- **Pending:** the author's approval of the exact wording. No code is written before it.
- **Deadline:** before the feature freeze, 2026-12-14.
- **Afterwards:** retake `docs/images/workbench-dock-issue.png`, which shows the JSON Details.


## Author's answers of 2026-12-08, given during 06-06 (record only, no code in 06-06)

**Humidity issue Details: wording approved** ("Aprovar (Recommended)"). This closes the pending approval of the
06-05 section above. A separate task implements it after 06-06; the 2026-12-14 deadline and the retake of
`docs/images/workbench-dock-issue.png` stand. The approved example, verbatim:

"Critical humidity in DOCK: 62.4% RH, since Nov 25 19:00 UTC (checked Nov 26 06:00). Peak 72.3% on Nov 22 10:00; 3 critical episodes. Exposed: 15 lots, 11,563 units. Orders at risk: 29. Baskets (orders): PROD007 (13), PROD008 (12), PROD002 (10), PROD004 (8), PROD001 (7). Stores (orders, first due): CUST007 (3, Dec 10), CUST009 (7, Dec 10), CUST001 (2, Dec 11), CUST003 (4, Dec 13), CUST005 (3, Dec 13), CUST004 (3, Dec 14), CUST010 (4, Dec 14). Not listed: 2."

If the text is over 512 characters, drop store rows first and then basket rows, as today, and the "Not listed"
count grows.

**AC-22 (final briefing look): approved** ("Aprovado (Recommended)"). This closes the open point of the 06-05
section above; WINDOWS.md entry 11 is marked fixed.

**Power BI template:** the modified, uncommitted `powerbi/basket-risk-board.pbit` was discarded by the
orchestrator with the author's approval.

## From 06-06 (2026-12-08): text that still points to the removed dataset/

`dataset/` is no longer tracked, so a clean clone does not have it. Not changed in 06-06:

- `README.md` line 6 still links to `dataset/` (README rewrite: 06-13).
- `CLAUDE.md`, "Gotchas already solved", still says that the contest CSVs are in `dataset/` and gives
  `scripts/remap_dataset.py dataset <out-dir>`. On a clean clone the files are in `build/download/dataset/`
  after `bash scripts/fetch_dataset.sh`. The author decides whether to edit it.

## From 06-06: git will delete the author's local dataset/ when main and this branch meet

`main` still tracks the 17 files. Checked in a scratch clone: switching to `main` and back to this branch, or
merging this branch into `main`, removes `dataset/` from the working tree. The author's files are untouched
today. To get them back afterwards: `bash scripts/fetch_dataset.sh` (identical files in
`build/download/dataset/`, checked against `data/dataset.sha256`) and copy them, or copy the folder aside before
the merge.

## From 06-06: disposable instances left behind

- `basket-risk-t1`, `basket-risk-t2`, `basket-risk-t3` and `basket-risk-proof` are stopped; their volumes
  remain. `basket-risk-t2` has one Carrier row removed (partial-table test).
- `basket-risk-dev` (running) and `basket-risk-clean` (stopped) are from earlier plans and were not touched.
- To remove one: `COMPOSE_PROJECT_NAME=<name> docker compose down -v`.

## Issue Details sentences built (2026-12-08)

The decided change of the two sections above is implemented: `issueData` is the approved sentences
(`BasketRisk.Issue.Details`, used by `Issue.Operation`; commits d643ecf, 5ba2d73, d4ff84f, 80c4ca7). It
replaces the JSON form of Phase 3 D-22 (Phase 2 D-07). The headline (D-23) is unchanged. No answer key in
`data/` asserted the JSON form, so none changed. An issue that still holds the old JSON is turned into sentences
at its next level change or close.

**Checked on disposable instances:** a fresh install (`basket-risk-details`) ended in `BOOTSTRAP-OK` with the
humidity, lot and briefing checks passing; all 25 test classes (291 methods) passed there; the full replay to
2026-12-11T23:00 passed `check_humidity.sh` (24 transitions) with no error in the BasketRisk event log; the 325
Python tests pass.

**For the author: the demo DOCK issue differs from the approved example in one point.** The example lists 7
stores and ends with `Not listed: 2.`, which is what the old JSON of that issue held. The sentences are shorter
than the JSON, so with the 512 limit and the shedding rule all 9 stores fit (487 characters): the list ends
`..., CUST010 (4, Dec 14), CUST006 (1, Dec 15), CUST008 (2, Dec 15).` and there is no `Not listed` sentence.
From the old JSON (7 stores, `more` 2) the code reproduces the approved example character for character.

**Wordings the example does not show, pending the author's approval** (executor choices, not author rules):

1. Alert level: `Alert humidity in STORAGE: 50.6% RH, since Nov 26 17:00 UTC (checked Nov 26 17:00). Exposed: ...`
2. Zone that never reached critical: no peak sentence at all (as in 1).
3. No exposed soft lot: `Critical humidity in RECEIVING: 61.6% RH, since Nov 25 20:00 UTC (checked Nov 26 15:00). Peak 61.6% on Nov 26 15:00; 1 critical episode. Exposed: 0 lots, 0 units. Orders at risk: 0.`
4. Exposed lots and no order: `Exposed: 2 lots, 1,500 units. Orders at risk: 0. Baskets (orders): PROD1 (0).` (no stores sentence).
5. Nothing left out: no `Not listed` sentence.
6. Singular: `1 lot, 1 unit`, `1 critical episode`.
7. One-digit day without a leading zero: `since Dec 2 23:00 UTC (checked Dec 3 04:00)`.
8. Thousands separator on the units only.
9. Closed issue: the text of the last level change stays (level, RH, `checked` hour); only the peak sentence is
   updated, and nothing says "closed": `Alert humidity in DOCK: 56.3% RH, since Nov 25 19:00 UTC (checked Nov 26 22:00). Peak 81.7% on Nov 26 17:00; 3 critical episodes. Exposed: 15 lots, ...`. The close comment is unchanged.
10. Reopened issue: rewritten like a new one, `since` being the start of the new event; peak and episodes carry on.
11. Details that cannot be read at a close (empty or edited by someone else): `Humidity in DOCK. Peak 72.3% on Nov 22 10:00; 3 critical episodes.`

**Changed with the format:** the sentences name no year, so `Production.Report()` prints an issue's peak hour as
`peakh=MM-DDTHH:00Z` and `check_humidity.sh` compares it that way. The Lot API reads an issue's level from the
first words, and from the severity when they name none, as before.

**For 06-13:** the planned wording of 04 IN-23 ("issueData holds the number of affected orders per basket")
should describe the sentences, not JSON keys. The three README paragraphs that described the keys are updated.

**Not done, needs the author's approval: the author's instance and the screenshot.** The commands were
rehearsed on `basket-risk-dev` with old JSON issues (replay not restarted; the three checks passed afterwards).
From the repository root, with the default container `sco-ce-setup-sco-1`:

```bash
bash scripts/compile.sh BasketRisk/Issue/Details.cls BasketRisk/Issue/Operation.cls \
  BasketRisk/Lot/Stock.cls BasketRisk/Setup/Production.cls

bash scripts/iris.sh <<'IRIS'
do ##class(Ens.Director).EnableConfigItem("BasketRisk.Issue.Operation",0,1)
do ##class(Ens.Director).EnableConfigItem("BasketRisk.Issue.Operation",1,1)
for z="DOCK","RECEIVING","STORAGE","PICKING" { set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 ID FROM BasketRisk_Issue.Request WHERE ZoneId = ? AND ""Action"" <> ? ORDER BY ID DESC",z,"reset") if rs.%Next() { set r=##class(BasketRisk.Issue.Request).%OpenId(rs.%GetData(1)) if r.Action'="close" { do ##class(BasketRisk.Issue.Operation).Apply(r,.p,"BasketRisk-humidity-","BasketRisk-humidity",7) write !,"@@REWRITE ",z," ",r.Action," ",r.Hour," ok=",p.Ok," ",p.Message,! } } }
IRIS

bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00
```

The block restarts only the Operation host (it would keep the old code otherwise) and writes each zone's last
request again, with the 7-day order window; an issue that is already closed is left as it is. Then retake
`docs/images/workbench-dock-issue.png` (06-05 Task step 1: DOCK issue in the Workbench, 1440 px wide or more)
and run `python3 -I scripts/check_images.py --strip docs/images/workbench-dock-issue.png` and
`python3 -I scripts/check_images.py --require all`. How the Workbench shows the sentences was not looked at.

**Disposable instances left behind:** `basket-risk-details` (web 52776, superserver 1975; full replay done) and
`basket-risk-dev` (now stopped; new code, the three issues rewritten as sentences). To remove one:
`COMPOSE_PROJECT_NAME=<name> docker compose down -v`.

## Issue Details applied to the author's instance (2026-12-08)

This closes the "pending the author's approval" and "Not done" parts of the section above.

**Author's answers (question dialog, 2026-12-08)**
- Stores: "As 9 (Recommended)". The demo DOCK issue lists all 9 stores; no new limit.
- Wording variations 1 to 11: "Aprovar (Recommended)".
- Applying: "Pode aplicar (Recommended)", for: compile the 4 classes, restart only the
  `BasketRisk.Issue.Operation` host, rewrite the open issues and retake
  `docs/images/workbench-dock-issue.png`, without restarting containers or the replay.

**Done on `sco-ce-setup-sco-1`**
- 4 classes compiled with 0 errors; only the Operation host was stopped and started.
- DOCK, RECEIVING and STORAGE issues rewritten (PICKING has none). Compared with the values saved before,
  only `issueData` changed in each (DOCK 487, RECEIVING 181, STORAGE 438 characters).
- `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00` OK (19 transitions, 3 issues);
  `check_lots.sh` OK (13 cases). `check_briefing.sh` was not run. No new error in the event log after the
  rewrite. The containers were not restarted.

**How the Workbench shows the text** (1440x900, Issue Management, By Severity, High, DOCK): one plain
paragraph under "Details", wrapped by the page into five lines, every sentence visible, nothing cut. The
RECEIVING and STORAGE issues were not opened in the Workbench. The retaken image passes
`check_images.py --require all`.

## Issue Details: markers and labels (2026-12-08)

**Author's decision.** The sentences above were still hard to read ("parece que tudo esta na mesma linha"). The
Workbench shows the field in a plain paragraph, and no break character forced a new line in headless Chrome. The
author chose option (a), markers and labels. This replaces the sentence form of the three sections above; the
512 limit, the stores-then-baskets shedding, all 9 DOCK stores and the approved cases stay.

**Built** (`BasketRisk.Issue.Details`; commits 78e6c8d, fbe5a37). The demo DOCK issue, 484 characters:

`▸ STATUS: critical, 62.4% RH since Nov 25 19:00 UTC (checked Nov 26 06:00) ▸ PEAK: 72.3% on Nov 22 10:00, 3 critical episodes ▸ EXPOSED: 15 lots, 11,563 units ▸ ORDERS AT RISK: 29 ▸ BASKETS (orders): PROD007 (13), PROD008 (12), PROD002 (10), PROD004 (8), PROD001 (7) ▸ STORES (orders, first due): CUST007 (3, Dec 10), CUST009 (7, Dec 10), CUST001 (2, Dec 11), CUST003 (4, Dec 13), CUST005 (3, Dec 13), CUST004 (3, Dec 14), CUST010 (4, Dec 14), CUST006 (1, Dec 15), CUST008 (2, Dec 15)`

**Executor choices, pending the author's approval:** the labels `BASKETS (orders)` and
`STORES (orders, first due)`; no full stops and one space between parts; the label of the zone-only fallback,
`▸ ZONE: DOCK ▸ PEAK: ...`, written when the details cannot be read at a close.

**Older forms.** The sentences and the old JSON are still read (Lot API level, humidity report, close). An issue
holding either is turned into the new form at its next level change or close.

**The marker in SCO** (checked on `basket-risk-dev`): `issueData` is a `%String` of 512 characters; U+25B8 counts
as one. 512 characters with 51 markers (614 bytes in UTF-8) were stored and read back unchanged through the SCO
issue classes, SQL and `GET /api/SC/scdata/v1/issues`; 513 were refused with code 400.

**Checked on `basket-risk-dev`:** whole `src/` compiled with 0 errors; 25 test classes, 294 methods, passed; 325
Python tests passed; three sentence-form issues rewritten with only `issueData` changed; then a replay restarted
with the new code passed the humidity (19 transitions), lot (13 cases) and briefing checks with no error in the
BasketRisk event log. The full replay to 2026-12-11T23:00 was not repeated.

**Not done, needs a new approval: the author's instance and the screenshot.** `sco-ce-setup-sco-1` still holds the
sentences and `docs/images/workbench-dock-issue.png` still shows them. How the Workbench shows the marked text
was not looked at. From the repository root, with the default container (rehearsed on `basket-risk-dev`):

```bash
bash scripts/compile.sh BasketRisk/Issue/Details.cls BasketRisk/Issue/Operation.cls \
  BasketRisk/Setup/Production.cls

bash scripts/iris.sh <<'IRIS'
do ##class(Ens.Director).EnableConfigItem("BasketRisk.Issue.Operation",0,1)
do ##class(Ens.Director).EnableConfigItem("BasketRisk.Issue.Operation",1,1)
for z="DOCK","RECEIVING","STORAGE","PICKING" { set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 ID FROM BasketRisk_Issue.Request WHERE ZoneId = ? AND ""Action"" <> ? ORDER BY ID DESC",z,"reset") if rs.%Next() { set r=##class(BasketRisk.Issue.Request).%OpenId(rs.%GetData(1)) if r.Action'="close" { do ##class(BasketRisk.Issue.Operation).Apply(r,.p,"BasketRisk-humidity-","BasketRisk-humidity",7) write !,"@@REWRITE ",z," ",r.Action," ",r.Hour," ok=",p.Ok," ",p.Message,! } } }
IRIS

bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00
```

The rewrite skips a zone whose last request was a close. An issue closed by hand in the Workbench, with a later
request that is not a close, is reopened by it. Afterwards retake the image and run
`python3 -I scripts/check_images.py --strip docs/images/workbench-dock-issue.png` and
`python3 -I scripts/check_images.py --require all`.

## Marked issue details applied to the author's instance (2026-12-08)

This closes the "pending the author's approval" and "Not done" parts of the section above, and WINDOWS.md
item 14.

**Author's answer (2026-12-08, relayed to the executor by the orchestrator)**
Asked: "Do you approve the three details (labels BASKETS (orders) / STORES (orders, first due), no full stops,
ZONE: label when unreadable) and may I apply it on your instance and retake the print? Same as last time:
compile 3 classes, restart only the Issue.Operation host, rewrite the issues, no container restart." The
recommendation shown was to approve. Reply, verbatim: "vou seguir sua recomendacao".

**Done on `sco-ce-setup-sco-1`**
- Before the change, the three humidity issues were open and no zone's last request was a close.
- 3 classes compiled with 0 errors; only the Operation host was stopped and started.
- DOCK, RECEIVING and STORAGE issues rewritten (PICKING has none). Compared with the values saved before,
  only `issueData` changed in each (DOCK 484, RECEIVING 171, STORAGE 430 characters).
- `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00` OK (19 transitions, 3 issues);
  `check_lots.sh` OK (13 cases). `check_briefing.sh` was not run. The event log shows only information entries
  from the host restart on. The container was not restarted and the replay was left as it was.

**How the Workbench shows the text** (1440x900, Issue Management, By Severity, High, DOCK): still one paragraph
under "Details", wrapped by the page into five lines, nothing cut. Each marker is a small triangle in front of
an upper-case label; a part can start in the middle of a line. The RECEIVING and STORAGE issues were not opened
in the Workbench. The retaken image (6da052f) passes `check_images.py --require all`.

## Author's answers of 2026-12-08, given during the Phase 7 discussion

- **LICENSE:** keep the InterSystems line (from the template) and add `Copyright (c) 2026 Aziz Cotrim`.
- **`%IPM` mapping bug:** prepare a draft report for sco-bug-reports; the author files it. Draft not written yet.
- **Screen reader test (backlog 999.1):** left out; stays in the backlog, no accessibility claim.
- **CLAUDE.md dataset note:** update that item only.
- **06-12:** runs as soon as the server is ready, without waiting for Phase 7.
