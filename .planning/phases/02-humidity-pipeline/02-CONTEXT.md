# Phase 2: Humidity Pipeline - Context

**Gathered:** 2026-12-01
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver the humidity production: `BasketRisk.Humidity.Service` (HTTP weather read) -> `BasketRisk.Humidity.Process` (per-zone risk rule using the Embedded Python index `BasketRisk.Humidity.Risk`) -> `BasketRisk.Issue.Operation` (one SCO issue per zone: open, raise/lower severity, close). Replay is the default; an environment variable selects the live Open-Meteo. "Today" defaults to 2026-12-11 and is configurable.

Requirements: HUM-01, HUM-02, HUM-03, HUM-04, HUM-05, ISS-01, ISS-02, ISS-04.

Not in this phase: the real zone dataset and lot -> zone link (Phase 3), the lots -> baskets -> orders list in the issue (ISS-03, Phase 3), the Lot API (Phase 4), the briefing (Phase 5), the clean-clone bootstrap and the online demo (Phase 6).

</domain>

<decisions>
## Implementation Decisions

### Issue design (brief decision 4)
- **D-01:** Severity direction is decided by a Workbench check, not by documentation: the first task creates two throwaway issues (severity 1 and severity 5) and looks at which one the Workbench shows as High; the mapping alert/critical -> `severity` then uses two adjacent values in the direction that shows the worse state as higher priority to Sam. Record the result in the phase notes. `urgency` follows the level.
- **D-02:** Impacted object of the issue = the most exposed lot (a `SC_Data.ProductInventory` row) of the zone; the zone is carried in the text, `issueData` and `issueRegion` (<= 32 chars). Works without Phase 3's zone dataset.
- **D-03:** Zone identity = deterministic uid `BasketRisk-humidity-<zoneId>`. The Operation calls `GetIssueById(uid)` to know whether the issue exists; one uid per zone makes "one issue per zone" true by construction.
- **D-04:** A zone that normalised and becomes humid again reopens the same issue (`UpdateIssue(uid, {"status":"open"})`, same uid). On reopen, clear `resolutionNote` (and any stale close data the Operation set) so the issue does not look resolved.
- **D-05:** Close route = `SC.Core.API.KPI.IssueApiImpl.CloseIssue` with a short comment (< 200 chars), then read the issue back; if it is still `open` (silent failure above 512 chars), log an error in the production and retry on the next cycle.
- **D-06:** `SyncIssue` is never used. Only `CreateIssue` and `UpdateIssue` (partial).
- **D-07:** Fields filled: `uid`, `impactedObjectType`/`impactedObjectId`, `severity`, `urgency`, `description` (<= 128: zone, estimated RH, level), `issueData` (<= 512: short JSON with zone, RH, level, since when; Phase 3 adds the impact list), `source = BasketRisk-humidity`, `issueRegion` = zone id. `triggerType` only if the value is accepted. No untested fields.
- **D-08:** Close rule (ISS-04, author's answer 2026-12-01): the zone closes after **2 hours** below the limit, the same parameter as the event duration but its own setting ("hours to close"), adjustable.

### Risk index and event rule (brief decision 1)
- **D-09:** Model: `Td_zone = factor * Td_out + (1 - factor) * Td_base`; `RH = 100 * es(Td_zone) / es(T_zone)`, `es()` by the Magnus formula. Factor 0 = sealed zone, 1 = fully exposed. `Td_base` is a per-zone constant. `BasketRisk.Humidity.Risk` is a pure function (same inputs, same value), stdlib `math` only.
- **D-10:** Thresholds alert >= 50% RH, critical >= 60% RH (decided in the brief, unchanged). The "N consecutive hours" rule (default 2, adjustable) applies to **each level separately**: alert = N hours in a row >= 50%; critical = N hours in a row >= 60%.
- **D-11:** The level follows the current state in both directions: critical -> alert when RH falls back between 50% and 60% (same issue, `UpdateIssue`), and alert -> closed after "hours to close" below 50% (D-08).
- **D-12:** The Process evaluates one hourly sample per cycle in UTC. Replay time is simulated: the replay starts at 2026-11-20T00:00Z and advances one hour per cycle until the last hour of "today" (2026-12-11), then stops. Restarting the replay resets the state (D-21).
- **D-13:** All times (weather, "today") are UTC; no `timezone=` parameter on the Open-Meteo call.

### Zones (provisional, brief decision 3 comes in Phase 3)
- **D-14:** Four provisional zones, approved by the author as **provisional**, adjustable before the MVP, read through **one lookup** that Phase 3 will back with the real zone dataset:

| Zone | Zone temperature | Td_base | Draft factor |
|---|---|---|---|
| DOCK (most exposed) | 14 C | 5 C | 0.8 |
| RECEIVING | 16 C | 6 C | 0.5 |
| STORAGE | 18 C | 6 C | 0.25 |
| PICKING (most protected) | 20 C | 7 C | 0.1 |

  Sanity check done in the discussion: with an outside dew point of 5-8 C, DOCK sits near 54-62% RH and STORAGE near 47%, so only DOCK reaches alert and critical on humid days. These numbers are the author's to change; never invent others.

### Weather source (brief decision 5)
- **D-15:** The Service always calls HTTP. Environment variable `BASKETRISK_WEATHER_URL` sets the base URL; unset = the `weather-mock` container, set = point to the real Open-Meteo (no API key). Same code path for both.
- **D-16:** Latitude/longitude are read from the active warehouse in `SC_Data.Location` (`LOC-WARE-001`, Harrisburg PA, 40.264070, -76.795410) with bound SQL, not written in code.
- **D-17:** `weather-mock` lives in our own compose file at the repo root (never in `sco-ce-setup/`), on the same Docker network as the SCO container, a minimal static server (Python stdlib) returning the recorded JSON in the Open-Meteo hourly-arrays format. It returns the whole file; the Service filters by simulated time (no `start`/`end` handling in the mock).
- **D-18:** Recording: `scripts/record_weather.py` downloads the Open-Meteo **history** once and the JSON (about 500 hours) is committed under `data/`. Because 2026-12-02 to 2026-12-11 has not happened yet (today is 2026-12-01), the recording uses **2025-11-20 to 2025-12-11 and rewrites the dates to 2026** in the same API format. The README must declare that the replay is 2025 weather replayed as 2026.
- **D-19:** Live mode uses the real clock and the live forecast; "today" governs only the replay. The README says live is opt-in and not deterministic.
- **D-20:** If the HTTP call fails (mock down, timeout, Open-Meteo unavailable), the Service logs an error, does not advance the simulated hour, retries on the next cycle and changes no issue.

### Production wiring
- **D-21:** The Service runs every 30 s by default (adjustable `CallInterval`); each run advances one simulated hour. In live mode the interval must be 1 h (separate setting). On production start/restart the replay begins at 2026-11-20 and the reset deletes only issues whose uid starts with `BasketRisk-humidity-` (`DeleteIssue`) and clears the zone state. Never touches issues that are not ours.
- **D-22:** Zone state (consecutive hours above each limit, hours below, current level, issue uid) lives in a persistent class `BasketRisk.Humidity.ZoneState` (%Persistent, one row per zone, SQL queryable).
- **D-23:** Tunable parameters are production host settings, editable in the Portal without recompiling: "today" (default 2026-12-11), alert/critical thresholds, consecutive hours (2), hours to close (2), call interval.
- **D-24:** Service -> Process carries one hourly sample (hour, outside temperature, outside dew point). The Process loops the zones, calls `Risk`, and sends the Operation only state changes (open, raise, lower, close).

### Testing
- **D-25:** Fixed cases with an answer key written before running: a test class calls `Risk` with fixed inputs and hand-computed expected values (determinism, criterion 3), and a SQL check confirms exactly one issue per zone and the expected status after the replay (criterion 4). Feeds Phase 6's evaluation.
- **D-26:** First task of the phase: compile `BasketRisk.Humidity.Risk` as a `[Language = python]` class through `LoadDir`. If it fails, fall back to an ObjectScript class with `[Language = python]` only on the method (still Embedded Python, same scope), and report the failure and the fix.

### Claude's Discretion
- Exact message and class names beyond the ones in the brief, the Magnus constants (standard values), the layout of `data/` and the compose file name, the JSON shape of `issueData`, how the severity check (D-01) is scripted, and the order of tasks.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project scope and decisions
- `CLAUDE.md` - environment, commands, conventions; decisions belong to the author; never edit `sco-ce-setup/`, `sco-workbench/`, `dataset/`.
- `docs/contest-brief.md` sections 3 (MVP), 5 (decisions 1, 2, 4, 5, 6), 7 (InterSystems answers: weather source must be external to IRIS, mock accepted, 2026-12-11 is "today").
- `.planning/ROADMAP.md` - Phase 2 goal, success criteria and notes.
- `.planning/REQUIREMENTS.md` - HUM-01 to HUM-05, ISS-01, ISS-02, ISS-04.
- `.planning/PROJECT.md`, `.planning/STATE.md`.
- `CONTEST_DESCRIPTION.md` - official task 3 text.

### Phase 1 evidence (read before touching SCO issue APIs)
- `.planning/phases/01-sco-spike/SPK-handoff.md` - index and the 15 open questions; this CONTEXT answers 1, 7, 9, 10, 11, 14, 15.
- `.planning/phases/01-sco-spike/SPK-01-issue-lifecycle.md` - API calls, stubs, return shapes, close/reopen/delete behavior.
- `.planning/phases/01-sco-spike/SPK-01-issue-fields.md` - the 21 columns, field acceptance, severity/urgency bands.
- `.planning/phases/01-sco-spike/SPK-01-issue-payload.md` - 128/512/512 limits, over-limit refusals.
- `.planning/phases/01-sco-spike/SPK-spike-notes.md` - Embedded Python 3.12.3 works in the container.
- `.planning/phases/01-sco-spike/SPK-02-lots-bom.md` - lots read pattern (needed for D-02: the most exposed lot).

### SCO skills
- `sco-workbench/backend/.claude/skills/manage-production/SKILL.md` - production hosts and settings.
- `sco-workbench/backend/.claude/skills/kpi/SKILL.md` - severity convention (to be reconciled by D-01).
- `sco-workbench/backend/.claude/skills/compile-class/SKILL.md`.

### Data
- `dataset/locations.csv` - warehouse `LOC-WARE-001` and its coordinates (read-only).

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- Phase 1 call recipes (stubs `%request`/`%response`, `CreateIssue`/`UpdateIssue`/`CloseIssue`/`DeleteIssue`, bound SQL via `%SQL.Statement`) in `SPK-01-issue-lifecycle.md` and `SPK-02-lots-bom.md`.
- `scripts/remap_dataset.py`: pattern for stdlib Python scripts (reference for `scripts/record_weather.py`).

### Established Patterns
- Package `BasketRisk`, one `.cls` per class in `src/`, path mirrors package; `.Service/.Process/.Operation` naming; parameterized SQL only; business rules in Process/Service, not in REST.
- Phase 1 scripts stayed uncommitted until 2026-12-07 (D-09 of Phase 1); coding of this phase starts 2026-12-07.

### Integration Points
- `SC.Core.API.Data.IssueApiImpl` and `SC.Core.API.KPI.IssueApiImpl` (issue lifecycle).
- `SC_Data.Location` (warehouse coordinates), `SC_Data.ProductInventory` (most exposed lot, D-02).
- Docker network of `sco-ce-setup-sco-1` (reach `weather-mock` by service name).

</code_context>

<specifics>
## Specific Ideas

- The demo should show the escalation live: replay from 2026-11-20, DOCK going alert -> critical -> normalising in minutes at a 30 s cycle.
- The README must state: replay = 2025 weather replayed as 2026; zone values are synthetic and provisional; live mode is opt-in.

</specifics>

<deferred>
## Deferred Ideas

- Lots -> baskets -> orders in `issueData` (ISS-03): Phase 3, bound by the 512-character limit; not decided here.
- Real zone dataset and lot -> zone link, overflow rule for the dock: Phase 3 (brief decision 3).
- "Lots in a zone with an open issue leave the good stock" (`packable`): Phase 4.
- Exercising the load into an empty `SC_Data` and the Workbench compose override question (handoff 5, 6): Phase 6.
- `ImageUrl`/`Type` drops (handoff 2) and the remaining Phase 1 questions 3, 4, 8, 12, 13: not Phase 2 scope.

</deferred>

---

*Phase: 2-Humidity Pipeline*
*Context gathered: 2026-12-01*
