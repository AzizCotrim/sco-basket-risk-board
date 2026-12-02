# Phase 3: Zones and Impact - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-02
**Phase:** 3-Zones and Impact
**Areas discussed:** Zones and lot->zone link; Synthetic sensor readings; Custom objects in the data model; Impact list in the issue (ISS-03); Final replay state of the demo (added during the discussion)

---

## Zones and lot -> zone link

| Question | Options | Selected |
|---|---|---|
| Are the 4 provisional zones final? | Keep the 4 / Adjust values / Reduce to 3 | Keep the 4 |
| Normal lot -> zone placement | Fixed item->zone table / Hash of lot uid / Everything in STORAGE | Fixed item->zone table |
| Overflow rule (decision 3) | Capacity per zone, newest lots overflow / N newest lots per soft item / Percentage of soft lots | Capacity, newest overflow |
| How to express capacity (units vary 70 to 28,294) | K lots per soft item / Percent of units / Units per item | K lots per soft item |
| Zone of the 11 non-soft items | Table by product type / All PICKING / All STORAGE | Table by product type (Claude drafts, author reviews) |
| Value of K | 5 / 4 / 6 | K = 5 (15 soft lots in DOCK) |
| Zero-quantity PART001 lot | Counts for link, not exposure / Ignore / Counts everywhere | Counts for link and K, not exposure |

**Notes:** Facts shown: soft units per item vary 400x, so a single unit capacity was rejected.

---

## Synthetic sensor readings

| Question | Options | Selected |
|---|---|---|
| What a reading is | Hourly zone temperature / Sensor RH shown only for comparison / Flat temperature equal to D-14 | Hourly zone temperature |
| Period and grain | Hourly 11-20 to 12-11 / Hourly to 2027-01-31 / 15 minutes in replay window | Hourly 11-20 to 12-11 |
| Variation | Daily cycle proportional to factor, max +/-2 C / Fixed +/-1 C / Seeded noise | Proportional to factor (2.5 C constant) |
| Noise | None, pure function of hour / Seeded noise | None |

**Notes:** Closes the Phase 2 gap "source of the zone temperature". Forces regeneration of the Phase 2 answer key.

---

## Custom objects in the data model

| Question | Options | Selected |
|---|---|---|
| Which objects | Zone + SensorReading + LotZone / Zone + SensorReading + zoneId on ProductInventory / One ZoneAssignment | Three objects, ProductInventory untouched |
| Naming | BasketRisk prefix / Short names | BasketRisk prefix |
| Creation path | Idempotent script via scmodelAPI.impl / Manual UI / Script plus manual fallback | Idempotent script |
| Link computation | ObjectScript at setup from SC_Data.ProductInventory / Python generator reading dataset CSVs | ObjectScript at setup |
| Versioned files | Config versioned, rest generated / Also version sensor CSV / Generate everything | Config versioned, sensor CSV generated |
| Loading | ObjectScript loader / Workbench load sample data | ObjectScript loader |
| Missing data | Fail loud / Fall back to D-14 constants | Fail loud |
| Setup rerun | Delete and reload BasketRisk* only / Skip if rows exist | Delete and reload |

**Notes:** scmodelAPI.impl methods (CreateCustomObject, AddAttribute, GetObjectDefinitionByName) confirmed present in the container.

---

## Impact list in the issue (ISS-03)

| Question | Options | Selected |
|---|---|---|
| Affected open order | BOM + requested date within 7 days / BOM + committed date within 7 days / BOM only | BOM + requested date within 7 days |
| Overdue orders (2 found, requested date before today) | Include (no lower bound) / Exclude | Include |
| Exposed lot | Soft, qty>0, not expired / Include expired / Also exclude expiring within 21 days | Soft, qty>0, not expired |
| Zone at risk with no exposed lot | Open anyway / Do not open | Open anyway |
| Recompute timing | Each level transition / Only at open / Every Service cycle | Each level transition |
| issueData format | Compact JSON with "more N" / Plain text | Compact JSON |
| description | Headline with zone, RH, level, impact / Unchanged | Headline with impact |
| Orders in issueData | Count per store + earliest date / First N uids / First N numeric IDs | Count per store |
| Full list location | On-demand service class / Snapshot in a 4th object | On-demand service class |

**Notes:** Facts shown: 346 of 400 open orders depend on soft baskets; 29 / 27 / 7 depending on window and date field. A first count of 29 omitted the lower bound and was corrected to 27 + 2 overdue before the last question.

---

## Final replay state of the demo (added)

| Question | Options | Selected |
|---|---|---|
| Open issues at the end of the demo | Separate "today" from "replay until" / Accept all closed / Re-record weather | Separate "today" from "replay until" |
| Weather file exception | Keep versioned / Generate in setup | Keep versioned |
| Default "replay until" hour | Oracle proposes, author confirms at plan / Fix 2026-11-26T18:00 now | Oracle proposes, author confirms |

**Notes:** Last humidity activity of the replay ends 2026-11-27T01:00; first open order is due 2026-12-10, so lowering "today" would empty the order list.

---

## Claude's Discretion

- Class and method names, loader layout, `issueData` key names, phase of the daily cycle, attribute lists (behind a checkpoint), task order, file layout of the item->zone table.

## Deferred Ideas

- Persisted impact snapshot; PARTIALSHIP as open; `packable` and the zone issue (Phase 4); replay pace and fast-forward (Phase 6); clean-clone bootstrap of the three objects (Phase 6).
