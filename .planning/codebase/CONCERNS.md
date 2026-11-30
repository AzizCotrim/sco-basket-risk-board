---
last_mapped_commit: a0272bcd269124ef10195c72333246ee118aa53f
last_mapped_at: 2026-11-30
---
# Codebase Concerns

**Analysis Date:** 2026-11-30

## Scope of This Snapshot

The repo is early-stage. There is no `src/` tree yet (coding starts 2026-12-07 per `CLAUDE.md`). The concerns below come from the existing files: `setup.sh`, `scripts/remap_dataset.py`, `dataset/*.csv`, `docs/contest-brief.md`, `CLAUDE.md`, `CONTEST_DESCRIPTION.md`, `README.md`, `.planning/config.json`, and the gitignored clones `sco-ce-setup/` and `sco-workbench/` (read only, never edited).

## Tech Debt

**Remap is a manual, one-off step that is not wired into setup:**
- Issue: `setup.sh` ends with "Load the challenge data from dataset folder," but the dataset uses friendly headers that the SCO loader rejects. The fix is `scripts/remap_dataset.py`, run by hand, then a manual upload via Workbench → Load sample data.
- Files: `setup.sh` (final `echo`), `scripts/remap_dataset.py`, `dataset/`
- Impact: A judge who follows the README gets a loader error or missing data. This conflicts with the "install in up to 3 commands from a clean clone" requirement in `docs/contest-brief.md`.
- Fix approach: Run the remap inside `setup.sh` (or a `make`/compose init step) and document the exact Workbench step in the README. Test the full path from a clean clone.

**Remap mapping is hand-written and unverified against SC_Data:**
- Issue: `HEADER_MAP` in `scripts/remap_dataset.py` encodes SC_Data column names from memory. It was not checked against the real `SC_Data.*` schema. Several columns are passed through unchanged (for example `ProductId`, `ItemId`, `TransportMode`, `LatestCoordinate`, `Status`, `CarrierID`), so the loader may still drop or reject them.
- Files: `scripts/remap_dataset.py` (`HEADER_MAP`, `VALUE_FIXES`)
- Impact: Silent data loss. The script prints "ok" even when the loader later rejects a column.
- Fix approach: Derive the expected headers from `SC_Data` (for example via `%Dictionary` queries in the container) and make the script fail on any unmapped header. Add a check that compares row counts after load with the CSV counts.

**Remap writes into the gitignored Workbench clone:**
- Issue: The usage line in `scripts/remap_dataset.py` writes to `sco-workbench/SampleData/CrunchCo Holiday Rush`. `CLAUDE.md` says never edit files inside `sco-workbench/` or `sco-ce-setup/`.
- Files: `scripts/remap_dataset.py` (docstring and `main()`), `sco-workbench/SampleData/CrunchCo Holiday Rush`
- Impact: Violates the stated rule. Re-running `setup.sh` (which does `git pull --ff-only` on the clone) can overwrite or conflict with the copied data.
- Fix approach: Write to a repo-owned output directory (for example `build/sco-data/`, gitignored) and point the Workbench loader at it. Do not write into `sco-workbench/`.

**Hard-coded dataset quirks are hidden, not fixed:**
- Issue: `dataset/products.csv` has `ImageUrl` set to `USD` in all 24 product and part rows. The `ImageUrl` column is dropped silently by `remap_dataset.py` (`"ImageUrl": None`), so the bad values never show up.
- Files: `dataset/products.csv`, `scripts/remap_dataset.py` (`HEADER_MAP["products"]`)
- Impact: The column is useless and suggests a column shift in the source extract. It may hide other shifts.
- Fix approach: Confirm with the contest source whether the extract is shifted. Document the finding in the README data notes (dataset quality is part of the judging context).

**Config path points to a missing location:**
- Issue: `.planning/config.json` sets `"claude_md_path": "./.claude/CLAUDE.md"`. The project's CLAUDE.md is at the repo root (`CLAUDE.md`), and no `.claude/CLAUDE.md` exists.
- Files: `.planning/config.json`, `CLAUDE.md`
- Impact: GSD tooling that reads this path will not load the project rules.
- Fix approach: Change the value to `./CLAUDE.md`, or move the file if that layout is intended.

**Commit convention is stated two ways:**
- Issue: `CLAUDE.md` requires Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`). `docs/contest-brief.md` section 6 says "Commits no padrão fix/chore/add". Recent history uses `docs:` and `chore:`, but also `updated README` with no prefix.
- Files: `CLAUDE.md`, `docs/contest-brief.md`
- Impact: Mixed style in the history that judges may read.
- Fix approach: Keep `CLAUDE.md` as the single source. Update the brief to match.

**Documentation placeholders and inconsistencies in README:**
- Issue: `README.md` table row for `dataset/` is missing its closing pipe. The README does not yet have the required structure (TL;DR, "For judges: two minutes", criteria → evidence table, Bonus Table). It also calls the setup "one-step" while the actual flow needs manual steps.
- Files: `README.md`
- Impact: Judges' first impression. The README is a contest criterion ("Clarity of Instructions").
- Fix approach: Rewrite the README per `CLAUDE.md` before the internal delivery date (2026-12-18).

## Security Considerations

**`setup.sh` pulls third-party repos on every run without pinning:**
- Risk: `get_repo` runs `git pull --ff-only` on `sco-ce-setup/` and `sco-workbench/` from `main`. Upstream changes land silently, and the Workbench is built with `docker compose up -d --build`. A compromised or changed upstream would run on the developer's machine.
- Files: `setup.sh` (`get_repo`, `CE_REPO`, `WORKBENCH_REPO`)
- Current mitigation: `--ff-only` prevents history rewriting. The SCO image is pinned in the CE compose file (`image: containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`).
- Recommendations: Pin both clones to a known commit or tag. Verify the pinned image tag in the CE compose file against `CLAUDE.md` before every release.

**Default credentials are documented and used by `setup.sh`:**
- Risk: The README and `setup.sh` rely on the default SCO superuser account. The SCO image ships with expired default passwords. `CLAUDE.md` says the fix is `UnExpireUserPasswords("*")`, which runs in `%SYS` and is required on every fresh `external/dur`.
- Files: `README.md` (Dev setup section), `setup.sh`, `CLAUDE.md` (Gotchas)
- Current mitigation: Local-only ports (`52773`, `1972`) bound by default compose config.
- Recommendations: The demo server (decision 9, VPS) must not use default credentials. Use a separate read-only user for the online demo, as planned in `docs/contest-brief.md` (MVP item 10). Never publish the default password in an online deployment.

**Outbound weather API and data licensing:**
- Risk: The humidity source is Open-Meteo. The brief (decision 5) states that free use is non-commercial. A public demo on a VPS with a custom domain may fall outside that. Replay data is recorded from the historical API (2026-11-20 to 2026-12-11), so the recording step needs network access before the replay file exists.
- Files: `docs/contest-brief.md` (sections 3 and 5), the future `BasketRisk.Humidity.Service`
- Current mitigation: Replay is the default, so judges do not need network access to run the demo.
- Recommendations: Confirm the Open-Meteo terms for a public, non-revenue demo before 2026-12-14. Commit the recorded replay file (or a generator that makes it) so the build does not depend on the API.

**Secrets handling in future code:**
- Risk: `CLAUDE.md` requires parameterized SQL only. No code exists yet, so nothing enforces this. The `.gitignore` covers only `sco-workbench/`, `sco-ce-setup/`, `.DS_Store`, and `__pycache__/`. It does not cover `.env`, so a future `.env` could be committed.
- Files: `.gitignore`
- Current mitigation: `setup.sh` copies `.env.example` to `.env` in the Workbench clone only.
- Recommendations: Add `.env`, `.env.*` (keeping `.env.example`), and `build/` to `.gitignore` before the first code commit.

## Performance Bottlenecks

**Not assessable yet:**
- Problem: No runtime code exists. The dataset is small (largest file `dataset/salesShipmentLines.csv`, 6,626 lines; `dataset/salesOrderLines.csv`, 7,162 lines), so load time is unlikely to matter.
- Files: `dataset/`
- Cause: N/A
- Improvement path: Measure once the lot API and the packable query exist. The brief's plan to size the VPS with `docker stats` (decision 9) is the right check.

## Fragile Areas

**`setup.sh` depends on an unset environment and on shell behavior:**
- Files: `setup.sh`
- Why fragile:
  - `set -e` with `[ -s ... ] && . ... && nvm install` chains. A missing `nvm.sh` does not stop the script, so the `--dev` path can continue without Node 22.
  - In `--dev` mode, `$ROOT` is written unquoted into `.env`. A repo path with spaces breaks the value.
  - `docker compose up -d` for the CE stack runs before the `external/` directory is checked.
- Safe modification: Test both modes on a clean clone after every change. Quote the path values.
- Test coverage: None. No script tests exist.

**Linux data directory permission gotcha is not handled:**
- Files: `setup.sh`, `sco-ce-setup/external/` (currently owned `51773:51773`)
- Why fragile: On a fresh clone, `sco-ce-setup/external` does not exist. The CE compose mounts `./external:/external`. If the directory is missing or not owned by `51773:51773`, IRIS cannot write its durable data. `CLAUDE.md` records this as a known gotcha, but `setup.sh` does not create or chown it, and does not run the password fix.
- Safe modification: Add `mkdir -p sco-ce-setup/external` and a `sudo chown 51773:51773` step (or a Docker-based fix) to `setup.sh`, with a clear message if sudo is not available.
- Test coverage: None. This will break a judge's first run on Linux.

**Password expiry fix is manual:**
- Files: `setup.sh`, `CLAUDE.md`
- Why fragile: The fix (`UnExpireUserPasswords("*")` in `%SYS`) must run on every fresh `external/dur`. It is not in `setup.sh`, so the default login fails for a new user until someone runs it by hand.
- Safe modification: Add an idempotent init step that runs once the CE container is healthy, using `docker exec` with the `iris session` pattern from `CLAUDE.md`.

**Dataset joins rely on mixed ID schemes:**
- Files: `dataset/BOM.csv`, `dataset/products.csv`, `dataset/productInventory.csv`, `dataset/inventoryThresholds.csv`
- Why fragile: BOM uses `ProductId` (`PROD###`) for finished baskets and `ItemId` (`PART###`) for components. Inventory and thresholds use `PART###` for components. `dataset/BOM.csv` header is `bomid,ProductId,ItemId,Parent Item Id,...`, and the `Parent Item Id` column is empty on all 39 data rows. The lot-to-basket link goes through BOM, so a wrong join silently gives zero packable baskets.
- Safe modification: Write a join check that counts components with no inventory row and baskets with no BOM row, and run it before the lot API work.
- Test coverage: None.

**Known data gaps block the humidity feature:**
- Files: `docs/contest-brief.md` (section 2), `dataset/`
- Why fragile: The dataset has no humidity data and no warehouse zones. Everything in the humidity pipeline depends on synthetic data (`data/zones.csv`, `data/sensor-readings.csv`) and on decisions that are still open (zone count and air-draft factors, decision 3).
- Safe modification: Keep the zone factors in one config file, not in code. Do not invent values (see `CLAUDE.md`).

## Data Quality Concerns

**Product master has a column shift signal:**
- Issue: Every row in `dataset/products.csv` has `USD` in `ImageUrl`. This looks like the currency column landed in the wrong place.
- Files: `dataset/products.csv`
- Impact: Any future use of `ImageUrl`, or of any column after `Family`, may be wrong. Confirm before trusting the file.

**Shipment rows in transit have no delivery date:**
- Issue: `dataset/supplyShipments.csv` has 110 rows with status `Shipped` (in transit) and an empty `DeliveryDate`. The on-time KPI must not count them as late or on time.
- Files: `dataset/supplyShipments.csv`, `dataset/salesShipments.csv`
- Impact: The supplier on-time KPI (`CONTEST_DESCRIPTION.md`, task 1) is wrong if these rows are counted. Decision 8 in the brief fixes the rule ("Fornecedor no prazo = contra a data comprometida") but the open-shipment case is not stated.
- Fix approach: Exclude `Shipped` rows from the delivered-on-time numerator and denominator, or report them as a separate "in transit" bucket. Record the choice in the README.

**Expired and near-expiry stock is already present on the snapshot date:**
- Issue: Of 120 lots in `dataset/productInventory.csv`, 8 expire before 2026-12-11 (confirmed in the brief). Some expiry dates are in November 2026 (earliest 2026-11-21).
- Files: `dataset/productInventory.csv`
- Impact: The next-lot API must skip expired lots and lots within 21 days (decision 7). Test against this data, not against an idealized set.

**Inventory is below minimum for a key component:**
- Issue: Candy canes (`PART001`) show 70 units against a lower threshold of 700 in `dataset/inventoryThresholds.csv`. `PeppermintLovers` (`PROD002`) uses 2 per basket, which caps the packable count at 35 baskets.
- Files: `dataset/inventoryThresholds.csv`, `dataset/BOM.csv`, `dataset/productInventory.csv`
- Impact: This is a demo finding, not a bug, but the packable endpoint must show the constraint clearly or judges will read it as a defect.

**Single-location dataset:**
- Issue: All 120 lots sit in `LOC-WARE-001`. The zone design (3 to 4 zones) has no source data, so every zone assignment is synthetic.
- Files: `dataset/productInventory.csv`, `docs/contest-brief.md` (decision 3)
- Impact: The zone-to-lot link is entirely synthetic. The README must declare this (the brief already requires synthetic data to be declared).

## Plan and Deadline Risks

**Phase 1 is scheduled before coding is allowed:**
- Issue: `docs/contest-brief.md` schedules "SCO spike" on 02 to 03/12, but `CLAUDE.md` says coding starts 2026-12-07. The brief also lists "pode programar antes de 07/12" as an open question.
- Files: `docs/contest-brief.md` (section 4 and section 7), `CLAUDE.md` (Deadlines)
- Impact: If the spike code counts as early development, the entry may be questioned. If it does not count, the schedule is already behind (today is 2026-11-30).
- Fix approach: Ask the contest organizers before 2026-12-07. Plan the spike as research (notes, not committed code) until then.

**Compressed build window:**
- Issue: Phases 2 to 5 (humidity pipeline, zones and impact, lot API, briefing) are planned between 04/12 and 13/12. Discuss and build for the humidity pipeline overlap. The MVP end-to-end date is 2026-12-13, and feature freeze is 2026-12-14.
- Files: `docs/contest-brief.md` (section 4), `CLAUDE.md` (Deadlines)
- Impact: High risk of scope cut at the end. The brief already lists the demo server as optional if it is not ready by 15/12.
- Fix approach: Freeze the MVP list now. Decide in advance which items are cut first (OPTIONAL list, then the packable discount for open orders, then the online demo).

**Embedded Python moved into the MVP on 2026-11-30:**
- Issue: `docs/contest-brief.md` says Embedded Python "subiu para o MVP em 30/11", which adds build and runtime risk (Python version inside the SCO image, IRIS Embedded Python setup) to the core feature with no spike done.
- Files: `docs/contest-brief.md` (sections 3 and 6), `CLAUDE.md` (Commands and conventions)
- Impact: If Embedded Python does not run in the CE image, the humidity index fails and the core feature has no fallback.
- Fix approach: Make the first task of phase 2 a one-line Embedded Python call inside the SCO container. If it fails, the fallback is ObjectScript for the index, which must be decided by the author (not invented here).

**Open questions block design:**
- Issue: `docs/contest-brief.md` section 7 lists unanswered questions: bonus points and the final list, whether the extended dataset is allowed, the weather source and replay acceptance, Workbench use, "today" as 11/12, and LLM use. Section 7 says "sem resposta até 30/11".
- Files: `docs/contest-brief.md` (section 7)
- Impact: Design choices (replay acceptance, extension of the dataset) cannot be finalized, and the author decisions in `CLAUDE.md` require asking, not guessing.
- Fix approach: Post the open questions on the contest announcement, or ask the organizers directly, before the 2026-12-07 start.

**Thresholds and zone factors are not decided:**
- Issue: The alert and critical thresholds (50% and 60% RH) and the 2-hour event duration are decided in the brief. The zone air-draft factors, the number of zones, and the "normalized" close time (decision 4) are still "a definir."
- Files: `docs/contest-brief.md` (section 5), `CLAUDE.md`
- Impact: Phase 3 (zones and impact) cannot be implemented as specified until these values exist. Inventing them would break the stated rule.
- Fix approach: Get values from the author before the phase 3 discuss on 09/12.

**Contest rules and bonus points are inconsistent across sources:**
- Issue: `docs/contest-brief.md` says bonus points come from 13 points on the Open Exchange against 4 points in `CONTEST_DESCRIPTION.md`. The rules in `CONTEST_DESCRIPTION.md` list four bonus types, but the brief says a Bonus Table is mandatory in the README.
- Files: `CONTEST_DESCRIPTION.md`, `docs/contest-brief.md` (sections 1 and 7), `CLAUDE.md`
- Impact: Effort may go to a bonus that is not worth what the team expects.
- Fix approach: Confirm the authoritative point table before planning the optional phase.

**Repo visibility and license:**
- Issue: The repo is private until the contest starts, but `LICENSE` is committed and `README.md` links to public sources. The brief says the repo is `AzizCotrim/sco-basket-risk-board`.
- Files: `LICENSE`, `README.md`, `docs/contest-brief.md`
- Impact: Low. Confirm the license choice is acceptable to the contest before the public release.

## Test Coverage Gaps

**No tests and no test harness exist:**
- What's not tested: Everything. There is no `src/`, no test directory, and no test runner config.
- Files: N/A
- Risk: The 10 humidity scenarios and 10 lot queries planned for the evaluation (`docs/contest-brief.md` section 3, item 7) do not exist yet. The "gabarito" (expected results) must be written before running the code, as the brief requires.
- Priority: High

**Remap and setup script have no checks:**
- What's not tested: `scripts/remap_dataset.py` output, `setup.sh` on a clean clone, and the `--dev` branch.
- Files: `scripts/remap_dataset.py`, `setup.sh`
- Risk: A broken install or silent data loss on the judges' machines, which the contest criteria ("Developer Experience", "Clarity of Instructions") punish directly.
- Priority: High

**Dataset joins and counts are not validated:**
- What's not tested: Row counts after load against the CSVs, BOM-to-inventory joins, and the 8 expired and 51 near-expiry lot counts stated in the brief.
- Files: `dataset/`
- Risk: Wrong numbers in the KPIs and the briefing. Judges may check the numbers against the dataset.
- Priority: Medium

---

*Concerns audit: 2026-11-30*
