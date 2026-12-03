# Phase 4: Lot API - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md; this log preserves the alternatives considered.

**Date:** 2026-12-03
**Phase:** 4-Lot API
**Areas discussed:** Zone with open issue, Good lot definition, Packable computation, /lots/next response, REST access, Answer key, Phase 3 findings, Developer and judge experience

All eight areas were selected. Every first option was the recommended one.

## Zone with open issue
| Question | Options | Selected |
|---|---|---|
| Which lots leave good stock | Soft only, any level / Soft only, critical / All lots, any level | Soft only, any level |
| Basket at 0 | Second number plus held lots / Reasons only / Number only | Second number plus held lots |
| /lots/next and held lots | Return and flag / Skip / Skip and show held | Return and flag |
| Source of open issue | SCO issue / Process ZoneState / Either | SCO issue |
| zoneIssue on non-soft items | No / Yes, informative | No |

## Good lot definition
| Question | Options | Selected |
|---|---|---|
| Day 21 | Good (51 expiring) / Skipped (54) | Good |
| Quantity | quantity > 0, no reservation / minus reserved | quantity > 0 |
| Source of today | Production setting / plus ?today= / own API setting | Production setting |
| 21-day window | Setting, default 21 / Constant | Setting |

## Packable computation
| Question | Options | Selected |
|---|---|---|
| Lots per component | Several in FEFO / First lot only / FEFO plus all good lots | Several in FEFO |
| Detail | Per component plus limiter / Lots and total | Per component plus limiter |
| Excluded lots | Each with a reason / Totals per reason | Each with a reason |
| Shared components | Independent / plus sharedWith | Independent |
| Tied limiters | All / First by code | All |

## /lots/next response
| Question | Options | Selected |
|---|---|---|
| No good lot | 200 with null / 404 / 204 | 200 with null |
| Content | Skipped lots with reason / Lot only / Skipped plus queue | Skipped lots with reason |
| Errors | 400 and 404 JSON / Any product valid / Always 200 | 400 and 404 JSON |
| Missing zone link | 503 / Warn / Hold the lot | 503 |

## REST access
| Question | Options | Selected |
|---|---|---|
| Base URL | /api/SC/basketrisk/v1 / /api/basketrisk / /csp/sc/basketrisk | /api/SC/basketrisk/v1 |
| Authentication | User and password / Anonymous GET | User and password |
| Demo user | Phase 6 / Now | Phase 6 |
| Web app creation | Idempotent setup class / Manual steps | Setup class |

## Answer key
| Question | Options | Selected |
|---|---|---|
| States | Two states / Demo board only / No issues only | Two states |
| Method | Python oracle plus check / Hand SQL / Fixed values in UnitTest | Python oracle |
| Cases | 13 cases / 10 main | 13 cases |
| Results | JSON plus README now / README in Phase 6 | JSON plus README now |

## Phase 3 findings
| Question | Options | Selected |
|---|---|---|
| WR-03 | Fix in pipeline too / API only | Fix in pipeline too |
| WR-01 | Fix now / Defer to Phase 6 | Fix now |
| Other warnings | WR-05 / WR-02 and WR-04 / WR-06 and WR-07 / None | WR-05 only |
| Order | Before the API / After | Before the API |

## Developer and judge experience
| Question | Options | Selected |
|---|---|---|
| OpenAPI | %CSP.REST plus openapi.json / Spec-first / None | %CSP.REST plus openapi.json |
| Sentence | summary field / Data only | summary field |
| Demo tooling | curl and scripts / plus Postman | curl and scripts |
| Cuts | openapi.json then summary / WR fixes first / Decide later | openapi.json then summary |

## Notes
- One option text shown in the first area used the other day-21 boundary: with day 21 good, the "soft only, critical" variant gives PROD004 = 40, not 0. Corrected to the user; the selected option is unaffected.
- The session was interrupted once after the third area; a checkpoint was written on resume.

## Claude's Discretion
JSON layout details, class names, location of the window setting, id case handling, how state B is produced in tests.

## Deferred Ideas
OPT-05, read-only demo user (Phase 6), WR-02, WR-04, WR-06, WR-07, IN-01 to IN-08.
