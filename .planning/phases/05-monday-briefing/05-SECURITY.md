---
phase: "05"
slug: "monday-briefing"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-07"
---

# Phase 05 — Security

> Threat register from the 13 PLAN files, verified against the implementation on 2026-12-07.

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan | Status |
|---|---|---|---|---|---|---|
| T-05-01 | Tampering | answer key bent to match IRIS output | high | mitigate | Key committed alone before any briefing class (git gate in Task 2); oracle shares no code with IRIS; --check on a fresh dump | closed |
| T-05-02 | Tampering | untrustworthy rows counted as zero | high | mitigate | Oracle stops on missing dates, lines, PO ids, unknown suppliers and humidity issues that differ from state A (Task 1 and 2 behavior tests) | closed |
| T-05-03 | Information Disclosure | dump files with CrunchCo data | low | accept | Dumps live in build/, which .gitignore excludes; the dataset is the contest's public sample | closed (accepted, see Accepted Risks Log) |
| T-05-04 | Spoofing | anonymous access to page or data | high | mitigate | AutheEnabled 32 only; check that both routes answer 401 with the Basic challenge and an empty body (Task 1 verify) | closed |
| T-05-05 | Elevation of Privilege | unconditional application role | high | mitigate | Role holds %DB_SC:R only (D-47), not %DB_SC; EnsureRole refuses a role whose resources differ; GET routes only | closed |
| T-05-06 | Information Disclosure | static file served without security | high | mitigate | ServeFiles 0; the page is streamed by a dispatched route after authentication; anonymous GET checked | closed |
| T-05-07 | Information Disclosure | path traversal on the page route | medium | mitigate | PageFile() is a constant; no request value reaches a file name | closed |
| T-05-08 | Information Disclosure | internal status text in replies | medium | mitigate | 500 body is the fixed internal body; status text only to the application error log (Record) | closed |
| T-05-09 | Tampering | KPI definition rewritten or deleted by setup | medium | mitigate | EnsureKpi creates only when absent and reports differences; no update or delete call (acceptance gate) | closed |
| T-05-10 | Denial of Service | failed logins disable the account | medium | mitigate | Checks send no credentials or the correct ones; never a wrong password for an existing user | closed |
| T-05-11 | Spoofing | default superuser/SYS in commands | medium | accept | Local development default (CLAUDE.md); Phase 6 creates the read-only demo user | closed (accepted, see Accepted Risks Log) |
| T-05-12 | Spoofing | superserver 1972 with the default password | medium | accept | Local machine only in this phase; Phase 6 demo must not publish 1972 with defaults (research Known Threat Patterns) | closed (accepted, see Accepted Risks Log) |
| T-05-13 | Information Disclosure | a saved report with CrunchCo data in the repo | medium | mitigate | No .pbix in the repo (acceptance gates); the author saves nothing inside the repository folder | closed |
| T-05-14 | Tampering | driver from an unofficial source | medium | mitigate | README names the WRC distribution first and labels the GitHub copy as the intersystems-community courtesy copy | closed |
| T-05-15 | Tampering | a wrong KPI member key or stale cube shown as good (0% late) | high | mitigate | Stored-definition guard, row and sum guards, delivered-count guard (D-49); TestGuards; key comparison of every count | closed |
| T-05-16 | Tampering | request parameters filtering the engine | medium | mitigate | Engine runs in a fresh %request and %response; TestRequestIsolated; REST check with ?supplier=x | closed |
| T-05-17 | Tampering / XSS | supplier names rendered as HTML | high | mitigate | textContent and created nodes only; negative gate on HTML-string APIs | closed |
| T-05-18 | Information Disclosure | internal error text in /data | medium | mitigate | Blocks carry fixed fix lines only; status text to the application error log (Record) | closed |
| T-05-19 | Tampering | failure shown as zero | high | mitigate | Block states unavailable and noData carry no figures; TestSettingsError, TestMissingKpi | closed |
| T-05-20 | Tampering | key bent to match IRIS output | high | mitigate | Part 2 committed alone before board and sentence code; part 1 sections compared equal; --check on a fresh dump | closed |
| T-05-21 | Tampering | basket packable figures drifting from the Phase 4 lot key | medium | mitigate | packable_result reused from lot_oracle; verify compares PROD002 and PROD008 with the lot key figures | closed |
| T-05-22 | Tampering / XSS | issue descriptions and item names in the panels | high | mitigate | textContent and created nodes only; negative gate on HTML-string APIs | closed |
| T-05-23 | Tampering | board read between holds shown complete when it changed | high | mitigate | Combine over first, 8 packable and final reads; TestCombine pins each case | closed |
| T-05-24 | Tampering | unreadable board or bad expiry date shown as zero or good | high | mitigate | board, card 4 unavailable with PRODUCTION (D-39); bad date makes card 3 unavailable; TestUnreadableBoard, TestExpiryBadDate | closed |
| T-05-25 | Tampering | Stock refactor changing Lot API answers | medium | mitigate | Context signature gate; LotServiceTest and LotApiTest in the verify | closed |
| T-05-26 | Denial of Service | auth check locking the account | medium | mitigate | Only no credentials and a non-existent user are tried; no wrong password for an existing user | closed |
| T-05-27 | Information Disclosure | password printed in check output | medium | mitigate | Login from the environment, never echoed; curl -u read from variables | closed |
| T-05-28 | Information Disclosure | preview server reachable from the network | medium | mitigate | Bind 127.0.0.1 only (gate); serves only the page and the fixture; no IRIS call | closed |
| T-05-29 | Tampering | a check that passes on a missing section | high | mitigate | SECTIONS absent from the live body are DIFF lines; precondition exit 2 never prints OK | closed |
| T-05-30 | Tampering | a second store-order rule drifting from the humidity issue | medium | mitigate | Impact.Orders public and reused; SalesOrder gate in Briefing; TestOrdersEqualChain; ImpactTest and IssueTest in the verify | closed |
| T-05-31 | Tampering | failed column shown as 0 or None, or default order silently wrong | high | mitigate | Per-column state; D-46 (b) fallback with its line; TestDefaultFallback, TestRowsUnreadableBoard | closed |
| T-05-32 | Tampering / XSS | basket and zone names in table cells | high | mitigate | textContent and created nodes only (05-02 negative gate still applies) | closed |
| T-05-33 | Tampering | KPI failure shown as a supplier at 0% or good | high | mitigate | Suppliers blocks and views.onTime unavailable with the KPI fix line; TestSuppliersKpiFails; no SQL fallback gate | closed |
| T-05-34 | Tampering | units double counted for a line both overdue and promised late | medium | mitigate | One units sum per line; TestBasketLate; key comparison | closed |
| T-05-35 | Tampering / XSS | customer, item and supplier names in detail rows | high | mitigate | textContent and created nodes only; no href in the page (gate) | closed |
| T-05-36 | Tampering | conflicting PO rows merged into one false row | medium | mitigate | Conflict makes latePos unavailable; TestLatePosConflict | closed |
| T-05-37 | Tampering / XSS | names inside sentences | high | mitigate | Sentences printed with textContent; the server never builds HTML | closed |
| T-05-38 | Tampering | a failed theme printed as a reassuring sentence | high | mitigate | Each theme in its own try; failed source gives {Theme}: unavailable. {fix}; TestThemeFails, TestUnreadableBoard | closed |
| T-05-39 | Tampering | NULL today making overdue zero in Power BI | high | mitigate | BusinessToday throws on failure; TestBusinessToday; views compared with the key | closed |
| T-05-40 | Tampering | Power BI status differing from the page at 40.0 | medium | mitigate | BriefingStatus calls OnTime.Status (one rule); TestStatusBoundary | closed |
| T-05-41 | Elevation of Privilege | SqlProc or view writing data | medium | mitigate | Read-only DDL text; write gate; no input enters the DDL | closed |
| T-05-42 | Information Disclosure | CrunchCo data inside the committed template | medium | mitigate | Selections cleared before export; zip search for supplier names and PO ids in UTF-8 and UTF-16LE; no DataModel entry; *.pbix ignored and gated | closed |
| T-05-43 | Tampering | malicious content in the archive processed on the host | low | mitigate | Read with python3 -I zipfile only; never extracted or executed | closed |
| T-05-44 | Spoofing | superserver 1972 with the default password | medium | accept | Local machine only; same acceptance as T-05-12 (05-03); Phase 6 handles the demo user | closed (accepted, see Accepted Risks Log) |
| T-05-45 | Repudiation | a D-37 cut applied, or a plan skipped, without the author's word | medium | mitigate | Task 3 gate blocking-human with no auto_select; the reply is recorded verbatim as "D-37 decision: <option id>"; 05-10, 05-11 and 05-12 act only on that line through their preconditions | closed |
| T-05-SC | Tampering | package installs | high | mitigate | Stdlib only, no install of any kind (acceptance gate on imports) | closed |

46 closed, 0 open. Four of them are closed by the author's acceptance (none at or above `high`).

## Accepted items

- **T-05-03**: dump files with CrunchCo data stay in the gitignored `build/` (no tracked file).
- **T-05-11**: local development login `superuser`/`SYS` in commands, and typed by the reader into the browser dialog. A read-only demo user is planned for Phase 6.
- **T-05-12, T-05-44**: ports 1972 and 52773 are published on `0.0.0.0` and `[::]`; being local-only rests on WSL2 NAT, not on the bind address. A public Phase 6 demo must not publish 1972 with default passwords.

## Not covered by a registered threat

- `BasketRiskFront` is mapped from `SC` into the system database `IRISLOCALDATA` (sign-in fix).
- Anonymous `OPTIONS` answers 200 with an empty body on both routes; anonymous GET, HEAD and POST answer 401.
- The browser sends the password as Basic over plain HTTP. A public demo needs HTTPS (Phase 6).
- The Power BI template was edited by script outside Power BI; the committed file has not been opened since.
- Summaries 05-07 to 05-13 have no `## Threat Flags` section.
- Residual, outside the declared mitigations: review WR-02 and WR-05 (deferred); the BI views have no untrusted-row rule (`deferred-items.md`); the no-`innerHTML` gate is not part of a repo check.

## Accepted Risks Log

| Threat | Conditions | Accepted by | Date |
|---|---|---|---|
| T-05-03 | Local development only. A public demo must not use the default password, must not expose 1972 and must use HTTPS. | Aziz Cotrim | 2026-12-07 |
| T-05-11 | Local development only. A public demo must not use the default password, must not expose 1972 and must use HTTPS. | Aziz Cotrim | 2026-12-07 |
| T-05-12 | Local development only. A public demo must not use the default password, must not expose 1972 and must use HTTPS. | Aziz Cotrim | 2026-12-07 |
| T-05-44 | Local development only. A public demo must not use the default password, must not expose 1972 and must use HTTPS. | Aziz Cotrim | 2026-12-07 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---|---|---|---|
| 2026-12-07 | 46 | 42 | 4 | gsd-security-auditor |

The auditor did not run the IRIS tests or signed-in requests; the full suite and `check_briefing.sh` passed earlier the same day (05-VALIDATION.md).

**Approval:** accepted risks recorded by the author on 2026-12-07
