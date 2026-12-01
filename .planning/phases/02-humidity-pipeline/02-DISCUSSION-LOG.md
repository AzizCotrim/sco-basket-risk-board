# Phase 2: Humidity Pipeline - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-01
**Phase:** 2-Humidity Pipeline
**Areas discussed:** Issue design, Provisional zones, Risk index and event rule, Weather source, Production wiring, Testing and cleanup

---

## Issue design

| Question | Options | Selected |
|----------|---------|----------|
| Severity direction | Validate in Workbench first / 1 = most critical / higher = worse | Validate in Workbench first |
| Impacted object | Most exposed lot / Location row / Soft product | Most exposed lot |
| Zone identity | Deterministic uid / `source` + search / Own state table | Deterministic uid |
| Re-alert after close | Reopen same / New issue / Reopen and clear all | Reopen same |
| Close route | CloseIssue + verify / UpdateIssue status=closed | CloseIssue + verify |
| SyncIssue | Never / May use | Never |
| Time below limit (ISS-04) | 2 h / 4 h / Other | 2 h, same as the event |
| Issue text before Phase 3 | Summary + minimal JSON / Summary only | Summary + minimal JSON |
| Extra fields | source, issueRegion, urgency / Minimum | source, issueRegion, urgency |

**Notes:** ISS-04 value came from the author; nothing invented.

---

## Provisional zones

| Question | Options | Selected |
|----------|---------|----------|
| Which zones | 4 zones / 3 zones / Other | 4 zones |
| Who supplies values | Author now / TBD placeholders / Pull decision 3 forward | Asked for a recommendation |

**Notes:** Recommendation given: decide values after the formula. A draft table was proposed at the end and the author approved it as provisional.

---

## Risk index and event rule

| Question | Options | Selected |
|----------|---------|----------|
| Formula | Td_zone mix + Magnus / simpler multiplier / other | Td_zone mix + Magnus |
| Td_base | Per-zone constant / global constant | Per-zone constant |
| N consecutive hours | Separate per level / critical without N / same sequence | Separate per level |
| Level going down | Goes down / only up | Goes down |
| Evaluated window | Hour-by-hour replay / snapshot at today / last 24 h | Hour-by-hour replay |
| Time zone | UTC / warehouse local | UTC |

---

## Weather source

| Question | Options | Selected |
|----------|---------|----------|
| Coordinates | Read SC_Data.Location / fixed config | Read SC_Data.Location |
| Env var | BASKETRISK_WEATHER_URL / BASKETRISK_WEATHER_MODE | BASKETRISK_WEATHER_URL |
| Mock location | Own compose at repo root / inside SCO compose | Own compose at repo root |
| Replay delivery | Mock returns whole file / mock honors start-end | Mock returns whole file |
| Recording | Script + versioned JSON / download at setup | Script + versioned JSON |
| Live mode and "today" | Live uses real clock / today also applies | Live uses real clock |
| Dates not yet happened | 2025 dates remapped / record after 12-12 / mix | 2025 dates remapped |

**Notes:** Raised by Claude: today is 2026-12-01, so history for 12-02 to 12-11 does not exist yet.

---

## Production wiring

| Question | Options | Selected |
|----------|---------|----------|
| Cycle | 30 s adjustable / 5 s / manual | 30 s adjustable |
| Zone state | Own persistent class / global / only in issue | Own persistent class |
| Parameters | Production host settings / config table | Production host settings |
| Replay start | From 11-20 / continue where stopped / today - 24 h | From 11-20 |
| Message | Hourly sample / one per zone | Hourly sample |
| HTTP failure | Log and do not advance / skip hour | Log and do not advance |

---

## Testing and cleanup

| Question | Options | Selected |
|----------|---------|----------|
| Proof | Fixed cases with answer key + SQL / manual only | Fixed cases + SQL |
| Python class fails | Method-level Python fallback / stop and ask | Method-level fallback |
| Old issues on reset | Delete BasketRisk-humidity-* / close / reuse | Delete our own only |

---

## Claude's Discretion

Message/class names beyond the brief, Magnus constants, `data/` layout, compose file name, `issueData` JSON shape, how the severity check is scripted, task order.

## Deferred Ideas

- ISS-03 impact list in the issue (Phase 3); real zones and dock overflow rule (Phase 3); `packable` with zone issues (Phase 4); load into empty SC_Data and Workbench override (Phase 6).
