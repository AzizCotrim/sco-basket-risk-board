---
phase: "04"
slug: "lot-api"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-03"
---

# Phase 04 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| unit tests → live SC_Data in namespace SC | tests delete a real BasketRiskLotZone row inside a transaction on the shared database |
| test process → running humidity production | the running Process can read the uncommitted deletion |
| Service → Process → Operation (production) | the retry loop can call SCO repeatedly |
| test doubles → ZoneState and SC_Data.Issue | the doubles run real Process code in the test process |
| executor → running SCO production | install, host restart and the replay delete and recreate the humidity issues |
| author → executor | the approval and CallInterval arrive as free text |
| live SC_Data → host oracle | raw rows cross from IRIS into a host script through scripts/iris.sh |
| answer key → every later lot test | the key is the judge of the lot code |
| HTTP client → web gateway → IRIS web application | untrusted query text and path segments enter here |
| BasketRisk.API.Lots → BasketRisk.Lot services → SC_Data | input reaches SQL only as bound values |
| unit tests → SC_Data.Issue and BasketRiskLotZone | tests create test issues and delete a link inside a transaction |
| HTTP client → `/baskets/:id/packable` | the untrusted path segment enters here |
| BasketRisk.Lot.Packable → SC_Data.BOM, ProductInventory, BasketRiskLotZone, Issue | input reaches SQL only as bound values |
| unit tests → SC_Data.Issue and BasketRiskLotZone | test issues under test prefixes; a link deleted inside a rolled-back transaction |
| check_lots.sh → IRIS terminal | key values become ObjectScript string literals |
| check_lots.sh → web gateway | credentials sent over local HTTP |
| executor → running production | the optional CallInterval change restarts the replay |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation (evidence) | Status |
|---|---|---|---|---|---|---|
| T-04-01 | Tampering | ZoneTest / MissingReadingTest link deletion | high | mitigate | ZoneTest.cls and MissingReadingTest.cls: tstart/trollback and OnAfterOneTest guard; @@LINKCOUNT 120 after the run (04-01-SUMMARY) | closed |
| T-04-02 | Denial of Service | running Process reading the uncommitted deletion | low | mitigate | procedural: replay complete during the tests; production report unchanged afterwards (04-01-SUMMARY) | closed |
| T-04-03 | Tampering | soft-list query binding | low | mitigate | %INLIST ? in Humidity/Exposure.cls and Humidity/Impact.cls | closed |
| T-04-04 | Denial of Service | Service end-of-replay resend | low | accept | accepted (AR-04-01) | closed |
| T-04-05 | Tampering | RetryProcessProbe reset and answers | high | mitigate | RetryProcessProbe.ResetState deletes TESTZONE only and SendRequestSync is replaced; ReplayRetryTest compares its own Snapshot before and after | closed |
| T-04-06 | Denial of Service | production update during restart | high | mitigate | 04-NOTES.md: health gate, three @@APPLY-OK, VERIFIED-RESTART=1 | closed |
| T-04-07 | Tampering | other issues in SCO during the replay | high | mitigate | Operation UIDPREFIX BasketRisk-humidity-; @@OTHER 0 before and after (04-NOTES.md) | closed |
| T-04-08 | Repudiation | approval and evidence | medium | mitigate | 04-NOTES.md: reply recorded with APPROVED_RESTART=yes and CALL_INTERVAL_AFTER=keep-2 | closed |
| T-04-09 | Tampering | data/lot-expected.json | high | mitigate | stdlib oracle; key committed alone in 4f1677a before any file under src/BasketRisk/Lot or API | closed |
| T-04-10 | Information Disclosure | build/lot-dump.tsv | low | accept | accepted (AR-04-02) | closed |
| T-04-11 | Tampering | `item` query text into SQL | high | mitigate | bound ? parameters in Lot/Stock.cls; key case 6 over REST (check_lots.sh) | closed |
| T-04-12 | Denial of Service | over-long `item` | medium | mitigate | Lot/Stock.cls MAXIDLENGTH 128 checked before the query; 129-character test in LotServiceTest | closed |
| T-04-13 | Information Disclosure | error bodies | medium | mitigate | API/Lots.cls: try/catch per route, fixed 500 body, Record() to the application error log | closed |
| T-04-14 | Spoofing | anonymous access | high | mitigate | Setup/WebApp.cls AutheEnabled 32; 401 check in scripts/check_lots.sh | closed |
| T-04-15 | Elevation of Privilege | web application roles | high | mitigate | Setup/WebApp.cls: conditional MatchRoles only; Ensure refuses a differing application | closed |
| T-04-16 | Tampering | stock reported good when state is unknown | high | mitigate | CheckLinks 503, %Prepare and %SQLCODE checks in Lot/*.cls; TestLinkIncomplete, TestBadContext | closed |
| T-04-17 | Tampering | tests altering the demo board | medium | mitigate | BasketRisk-test-lots- prefixes in LotServiceTest/LotApiTest; link deletion in rolled-back transaction | closed |
| T-04-18 | Spoofing | dev default superuser/SYS in commands | medium | accept | accepted (AR-04-03) | closed |
| T-04-19 | Tampering | basket path segment into SQL | high | mitigate | Lot/Packable.cls: length check then bound ?; SQL-character id answers the 404 basket body (04-06-SUMMARY) | closed |
| T-04-20 | Tampering | basket count when state is unknown | high | mitigate | Lot/Packable.cls CheckLinks and %SQLCODE checks; TestPackableLinkIncomplete, TestPackableBadBom, TestPackableReplyMapping | closed |
| T-04-21 | Tampering | key values into ObjectScript lines | medium | mitigate | scripts/check_lots.sh: control characters refused, quoted literals, bound SQL values | closed |
| T-04-22 | Repudiation | a vacuous pass of the check | high | mitigate | CHECK-LOTS-OK cases=13 and the CHECK-LOTS-FAIL mutation run recorded in 04-NOTES.md | closed |
| T-04-23 | Denial of Service | account lockout and the demo board | medium | mitigate | wrong-credential check uses a nonexistent user; CallInterval unchanged (keep-2) | closed |
| T-04-24 | Information Disclosure | credentials in README and scripts | low | accept | accepted (AR-04-04) | closed |
| T-04-SC | Tampering | package installs | high | mitigate | no package installed in any plan; new Python scripts import only the standard library and repo scripts | closed |

*Verification depth: ASVS level 1 (grep of the code and the recorded plan evidence); no auditor agent was needed because the register was written at plan time and no threat is open.*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---|---|---|---|---|
| AR-04-01 | T-04-04 | At most one resend per CallInterval, only zones whose action is unapplied are re-emitted, and each send waits at most SYNCTIMEOUT 30 s; failures stay visible in the Event Log | plan disposition (accept) | 2026-12-03 |
| AR-04-02 | T-04-10 | Synthetic contest data only; build/ is gitignored | plan disposition (accept) | 2026-12-03 |
| AR-04-03 | T-04-18 | Documented local dev default only (CLAUDE.md); Phase 6 creates the read-only demo user (D-22, DEMO-01) | plan disposition (accept) | 2026-12-03 |
| AR-04-04 | T-04-24 | Only the documented local dev default superuser and SYS (CLAUDE.md); env variables override it; the password is never printed; Phase 6 adds the read-only demo user | plan disposition (accept) | 2026-12-03 |

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---|---|---|---|
| 2026-12-03 | 25 | 25 | 0 | execute-phase orchestrator (L1) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-03
