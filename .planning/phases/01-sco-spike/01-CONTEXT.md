# Phase 1: SCO Spike - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning

<domain>
## Phase Boundary

Prove, from ObjectScript, that later phases can build on verified SCO APIs: create, update and close an SCO issue; read lots (`SC_Data.ProductInventory`) and BOM (`SC_Data.BOM`); and confirm the remapped dataset loads into `SC_Data` with no silent column loss. Output is evidence and written notes for Phase 2 to design from. It is not the humidity pipeline, the zones or the API.

Requirements: SPK-01, SPK-02, SPK-03.

Current state found while scouting (2026-11-30, local SCO container up and healthy): `SC_Data` is already loaded and row counts equal CSV line count minus 1 for every populated table (for example ProductInventory 120, BOM 39, SalesOrder 3620, SupplyShipment 1777). `SC_Data.Issue` exists with 21 columns and 0 rows. Tables with no CSV (Issue, MfgOrder, Milestone and others) are empty.

</domain>

<decisions>
## Implementation Decisions

### Issue lifecycle (SPK-01)
- **D-01:** Use SCO's own API first for create / update / close. Candidates found in namespace `SC`: `SC.Core.Util.IssueUtil`, `SC.Core.API.KPI.IssueApiImpl`, `SC.Core.Util.KpiIssueUtil`, data class `SC.Data.Issue`. Fall back to writing `SC.Data.Issue` directly only if the official API does not cover an operation, and record that gap and why. Reason: issues created through the official path carry SCO side effects (Issue cube, UI), which the Monday briefing's "open issues" KPI depends on.
- **D-02:** Every spike issue carries a fixed marker (for example `processName` or `source` = `BasketRisk-spike`; planner picks the field after reading the class). The spike ends with `SC_Data.Issue` back at 0 rows (delete the test issues), so Phase 2 starts clean and the open-issues KPI does not begin polluted. If the official API cannot delete, leave them closed, filter by the marker, and record it.
- **D-03:** The test issue carries a realistic impact payload (lots → baskets → open orders, dozens of entries) in `issueData` / `description`, to learn the maximum size, accepted format and how the SCO UI shows it. This de-risks ISS-03 (Phase 3). Record the findings.
- **D-04:** Record all 21 columns of `SC_Data.Issue` in a table in the phase directory: who fills it (SCO or us), value used, accepted values (for example `status`, `severity` 1-5 where 1 is most critical, `urgency`) and what SCO does with it. The mapping of humidity alert / critical to `severity`, and which field identifies the zone, are NOT decided here. They belong to Phase 2's discuss (brief decision 4).

### Remap verification (SPK-03)
- **D-05:** Verify, fix the map, then re-verify. Write a verifier that compares CSV headers, remapped headers and the real `SC_Data` columns (read from `%Dictionary` / `INFORMATION_SCHEMA` in the container), and fix `HEADER_MAP` in `scripts/remap_dataset.py` when the error is clear. This does not decide the bootstrap (that stays pending the author's community question).
- **D-06:** "No column lost" means: every CSV column either maps to a real `SC_Data` column or is in an explicit list of drops with a reason (for example `ImageUrl`, which holds `USD` in all 24 product rows, a likely column shift). Any header that is neither mapped nor listed makes the verifier fail. The drops list feeds the README's dataset-quality note.
- **D-07:** Depth of comparison: row count per table, column names, and per-column non-empty counts between CSV and table. This catches columns that loaded entirely empty or shifted. No row-by-row sampling.
- **D-08:** Local dev data may be wiped and reloaded if a corrected map requires it. The remap output goes to a repo-owned, gitignored directory (for example `build/sco-data/`; `build/` is already in `.gitignore`), never into `sco-workbench/` (CLAUDE.md rule: never edit it). How to load from there without editing the clone is for research to find; if there is no way, ask the author again.

### Working before 2026-12-07
- **D-09:** The coding-before-12-07 question is still unanswered by the organizers. Work happens on disk and spike results go into notes under `.planning/phases/01-sco-spike/`. Scripts and code (the verifier, the `remap_dataset.py` fix, any ObjectScript) are NOT committed until 2026-12-07, or earlier if the organizers answer that it is allowed. Planning documents under `.planning/` can be committed as usual.

### Extra probes
- **D-10:** Embedded Python: prove only that it runs. One minimal call inside the container (Python version, one stdlib import, a value returned to ObjectScript). No `BasketRisk.Humidity.Risk` and no stub class. If it fails, record the exact error and stop: the fallback (index in ObjectScript) is the author's decision before Phase 2.
- **D-11:** BOM ↔ inventory join: an integrity report by SQL only. How many BOM components have no `ProductInventory` row, how many baskets have no BOM rows, whether the IDs match (`PROD###` baskets, `PART###` components; `Parent Item Id` is empty in all 39 rows), and confirm 39 BOM rows = 8 baskets × 16 components. It reports facts only. The `packable` rule belongs to Phase 4.

### Claude's Discretion
- Which exact `SC.Data.Issue` field carries the spike marker (D-02), after reading the classes.
- Format of the verifier (ObjectScript, SQL or Python outside the container) and of the notes files, as long as D-04 to D-07 hold.
- How ObjectScript snippets are run (reusable script file vs ad-hoc terminal), with commands kept reproducible in the notes.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project scope and decisions
- `CLAUDE.md` — environment, commands, gotchas, conventions; "Decisions belong to the human author"; never edit `sco-ce-setup/`, `sco-workbench/`, `dataset/`.
- `docs/contest-brief.md` §4 (phase table), §5 (decisions 1-9), §7 (open contest questions) — author's decisions; decision 4 (issue design) is carried to Phase 2.
- `.planning/PROJECT.md` — core value, constraints, key decisions.
- `.planning/REQUIREMENTS.md` — SPK-01, SPK-02, SPK-03 (and ISS-01 to ISS-04 which consume this spike).
- `.planning/ROADMAP.md` — Phase 1 goal, success criteria and notes.
- `.planning/STATE.md` — blockers (coding before 12-07, Embedded Python unverified).
- `CONTEST_DESCRIPTION.md` — official tasks and rules.

### SCO APIs (read before touching them; do not guess)
- `sco-workbench/backend/.claude/skills/kpi/SKILL.md` and `kpi/references/kpi-definition.md` — issueKpi, defaultIssueSeverity (1 most critical to 5 least). Covers KPI-raised issues only, not direct creation from code.
- `sco-workbench/backend/.claude/skills/manage-production/SKILL.md` — production hosts (Ens.* APIs), for later phases and for understanding issue-related services.
- `sco-workbench/backend/.claude/skills/data-model/SKILL.md` — custom objects (scmodel API, create-only); background for Phase 3.
- `sco-workbench/backend/.claude/skills/data-integration/SKILL.md` — ingestion pipelines and dataset loading; relevant to D-08.
- `sco-workbench/backend/.claude/skills/compile-class/SKILL.md` — Atelier REST compile.
- Classes in the container (read via `%Dictionary` or the Portal; they are not in the repo): `SC.Data.Issue`, `SC.Core.Util.IssueUtil`, `SC.Core.API.KPI.IssueApiImpl`, `SC.Core.Util.KpiIssueUtil`, `SC.Core.Data.Internal.Issue`, `SC.Core.Tasks.CleanUpIssues`, `SC.Core.Tasks.SynchIssueCube`, `SC.Core.Analytics.Cube.IssueCube`.

### Dataset and remap
- `scripts/remap_dataset.py` — `HEADER_MAP`, `VALUE_FIXES`; output path currently inside `sco-workbench/` (to change, D-08).
- `dataset/*.csv` — read-only source (17 CSVs).
- `.planning/codebase/CONCERNS.md` — remap unverified, `ImageUrl` shift, BOM ID schemes, shipments in transit with no delivery date.
- `.planning/codebase/STACK.md`, `ARCHITECTURE.md`, `INTEGRATIONS.md` — environment and planned layers.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/remap_dataset.py`: header and value remapper; becomes the base of the verifier's expected-headers logic.
- Container commands in `CLAUDE.md` (`iris session iris -U SC`, `%SQL.Statement`, `$system.OBJ.LoadDir`): the pattern for running every probe.
- `SC_Data.*` tables already populated and matching CSV row counts: baseline for SPK-02 and SPK-03.

### Established Patterns
- Parameterized SQL only, no string concatenation with input (CLAUDE.md). Applies to any SQL in probes.
- ObjectScript package `BasketRisk`, sources in `src/`; nothing exists yet and the spike should not create `src/` code before 12-07 (D-09).
- Never edit `dataset/`, `sco-ce-setup/`, `sco-workbench/`.

### Integration Points
- `SC.Data.Issue` / SCO issue API: what Phase 2's `BasketRisk.Issue.Operation` will call.
- `SC_Data.ProductInventory` and `SC_Data.BOM`: what Phases 3 and 4 will query.
- `build/` (gitignored): output of the remap and verifier.

</code_context>

<specifics>
## Specific Ideas

- Test issue payload should look like the real thing: a list of exposed soft-product lots (PART001, PART003, PART004, PART005, PART006), the baskets that use them and open sales orders, with dozens of entries.
- Known demo finding to keep in mind, not to implement here: Candy Canes (PART001) have 70 units vs a minimum of 700, and the Peppermint Lovers Basket uses 2 each.

</specifics>

<deferred>
## Deferred Ideas

- Mapping alert / critical to SCO `severity`/`urgency`, the zone identifier field and the "time below limit" that closes an issue: Phase 2 discuss (brief decision 4, ISS-04, still pending from the author).
- Counting the 8 expired and 51 expiring-within-21-days lots: left out of the spike by the author; belongs to the lot API checks in Phase 4.
- `packable` rule and the Candy Canes 35-basket check: Phase 4.
- Clean-clone bootstrap (password expiry, `external/` ownership, remap and load wiring): Phase 6, pending the author's community question.
- Whether `BasketRisk.Humidity.Risk` can be compiled as a `[Language = python]` class via `LoadDir`: left to Phase 2's first task.

</deferred>

---

*Phase: 1-SCO Spike*
*Context gathered: 2026-11-30*
