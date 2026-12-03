---
phase: "3"
slug: "zones-and-impact"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-03"
---

# Phase 3 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.
> Register authored at plan time. Verification depth: ASVS L1 (grep and recorded test evidence); no scan for new threats.

---

## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| author → executor | decisions arrive as free text in the checkpoint reply and are transcribed |
| data files → generator, oracle, IRIS loader | committed CSV and JSON parsed as data by several consumers |
| Management Portal → Service setting | ReplayUntil is free text typed by an operator into a host setting |
| Service → Process | the replay cut decides which hours reach the humidity rule |
| setup script → SCO data model | create-only API calls change the SCO schema permanently |
| repo CSV files → SC_Data tables | file content is written into database rows |
| test → SCO issues | a test creates and deletes a real issue |
| SCO container → host dump file | raw table rows written to build/zone-dump.tsv and parsed by Python |
| answer keys → every later test | the keys define what "correct" means for IRIS code |
| SC_Data tables → Impact | database rows feed the chain that ends in issue text |
| zone and date inputs → SQL | zone id, today and window come from the Operation and tests |
| SC_Data BasketRisk tables → Process | zone rows and readings drive the issue decisions |
| Service → Process | each sample's hour and mode select the inputs |
| Process request → Operation → SCO issue API | zone id, level, RH and today become issue fields |
| stored issueData → MergedData | issue content written earlier is read back and merged |
| executor → running SCO production | install, host restart and setting changes on the production that holds Sam's issues |
| author → executor | the hour and the approval arrive as free text |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation evidence | Status |
|---|---|---|---|---|---|---|
| T-03-01 | Repudiation | author decisions F1, D-13, D-02 | medium | mitigate | 03-NOTES.md "Author decisions (F1, D-13, D-02)" section, recorded before 03-03 | closed |
| T-03-02 | Tampering | generator output drifting between machines | medium | mitigate | gen_sensor_readings.py writes with .2f; test_sensor_readings.py:91 asserts byte-identical output | closed |
| T-03-03 | Tampering | CSV parsing of zones.csv and item-zones.csv | low | mitigate | gen_sensor_readings.py:51-98 exits on bad header, field count or non-finite number | closed |
| T-03-04 | Tampering | ReplayUntil setting value | medium | mitigate | Weather.ValidHour / Weather.ReplayStop; Service.OnInit logs the error and ReplayIndex sends nothing | closed |
| T-03-05 | Repudiation | which clock produced the issues | low | mitigate | Production.cls:426 prints @@SOURCE with today= and until= | closed |
| T-03-06 | Tampering | scmodel create of a wrong object or attribute | high | mitigate | DataModel.Install: CheckDescriptions before any call, Ensure stops on first error, Verify reads back; ZoneDataTest#TestModelReadBack | closed |
| T-03-07 | Tampering | CSV values into SQL | medium | mitigate | ZoneData.cls:72,105 and LotZone.cls:142 use ? placeholders | closed |
| T-03-08 | Denial of Service | reload deleting the wrong data | high | mitigate | ZoneData.cls:51-53 fixed DELETEs on the three BasketRisk tables; ZoneDataTest#TestReloadIsIdempotent | closed |
| T-03-09 | Information Disclosure | Workbench bearer token in the REST fallback | medium | mitigate | No REST fallback token in 03 code; check_severity_bands.sh keeps the token in a variable and never prints it | closed |
| T-03-10 | Repudiation | leftover test issue in SCO | low | mitigate | ZoneDataTest#TestZoneCanBeImpactedObject; production check 2026-12-03 reports other=0 | closed |
| T-03-11 | Tampering | answer key edited to match the code under test | high | mitigate | Zone key commit fb729cc precedes IRIS code 77fa4eb; ZONE-ORACLE-MATCH and ORACLE-MATCH in 03-VERIFICATION.md | closed |
| T-03-12 | Tampering | dump parsing | low | mitigate | zone_oracle.py:49-54 constant SELECTs, field-count check at :123; build/ in .gitignore | closed |
| T-03-13 | Repudiation | which readings produced the humidity key | medium | mitigate | data/humidity-expected.json records sha256 of the input files | closed |
| T-03-14 | Tampering | zone id, today, windowDays reaching SQL | high | mitigate | Impact.cls:29-30 validates today and window, :74 checks the zone; Impact/Exposure SQL uses ? placeholders | closed |
| T-03-15 | Tampering | lot link rebuild deleting other data | medium | mitigate | LotZone.cls:139 single fixed DELETE on BasketRiskLotZone; ZoneDataTest count assertions | closed |
| T-03-16 | Repudiation | wrong order totals shown to Sam | medium | mitigate | ImpactTest#TestDockChainMatchesKey, #TestOrderCountIndependentSql, #TestTotalIsDistinct | closed |
| T-03-17 | Denial of Service | missing or emptied zone data during a replay | medium | mitigate | Process.OnRequest preflight; ZoneTest#TestMissingReadingFailsLoud, #TestNoZonesFailsLoud; MissingReadingTest (c29bfbf) | closed |
| T-03-18 | Tampering | zone id and hour reaching SQL | medium | mitigate | Zones.cls:33,47 parameterized reads | closed |
| T-03-19 | Denial of Service | issueData over 512 rejected by SCO, close left open | high | mitigate | Operation.Fit and CloseAndConfirm; IssueTest#TestFitStaysUnder512, #TestCloseWithLongIssueData | closed |
| T-03-20 | Tampering | stored issueData parsed on close | medium | mitigate | Operation.cls:248-263 %FromJSON inside try/catch, replaced when not an object; window validated at :110 | closed |
| T-03-21 | Denial of Service | production restart deadlock or stuck update | high | mitigate | 03-NOTES.md health gate and baseline records (2026-12-03T11:29Z, 11:43Z) | closed |
| T-03-22 | Tampering | other issues in SCO during the replays | high | mitigate | Operation.ValidPrefix (cls:120); check_humidity.sh --other 0 passed 2026-12-03 | closed |
| T-03-23 | Repudiation | author approval and verification evidence | medium | mitigate | 03-NOTES.md: REPLAY_UNTIL, APPROVED_PRODUCTION_RUN=yes, VERIFIED-PHASE-3=1 | closed |
| T-03-SC | Tampering | package installs | high | mitigate | No pip, npm or zpm install in scripts/ or src/; Python stdlib and ObjectScript only | closed |

---

## Accepted Risks Log

No accepted risks.

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---|---|---|---|
| 2026-12-03 | 24 | 24 | 0 | gsd-secure-phase (inline, L1) |

---

## Sign-Off

- [x] All threats have a disposition
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-03
