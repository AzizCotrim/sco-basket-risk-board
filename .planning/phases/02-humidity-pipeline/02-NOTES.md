# Phase 2 notes

Facts and decisions that plans 02-04, 02-05 and 02-08 read. Written by plan 02-03.

## Severity direction (D-01)

Run date: 2026-12-01. Command: `bash scripts/check_severity_bands.sh` (creates four throwaway issues `BasketRisk-check-sev-{1,2,3,5}` through `SC.Core.API.Data.IssueApiImpl.CreateIssue`, reads each from the Workbench read model `GET http://localhost:3000/api/issues/<uid>`, deletes them by exact uid, counts what is left). Exit code 0. Output:

```
@@CREATED BasketRisk-check-sev-1 isobject=0 status=201
@@CREATED BasketRisk-check-sev-2 isobject=0 status=201
@@CREATED BasketRisk-check-sev-3 isobject=0 status=201
@@CREATED BasketRisk-check-sev-5 isobject=0 status=201
@@BAND uid=BasketRisk-check-sev-1 severity=Low urgency=Low
@@BAND uid=BasketRisk-check-sev-2 severity=Medium urgency=Medium
@@BAND uid=BasketRisk-check-sev-3 severity=High urgency=High
@@BAND uid=BasketRisk-check-sev-5 severity=High urgency=High
@@LEFT 0
@@SEVERITY-MAP direction=higher-is-worse alert=2 critical=3 urgency-alert=2 urgency-critical=3
```

`SC_Data.Issue` held 0 rows before the first run and 0 rows after the last one; no issue outside the `BasketRisk-check-` prefix was touched.

Resulting mapping for the humidity issues:

| Level | severity | urgency | Workbench shows |
|---|---|---|---|
| alert (RH >= 50%) | 2 | 2 | Medium |
| critical (RH >= 60%) | 3 | 3 | High |

A higher number is worse in the Workbench (1 Low, 2 Medium, 3 High, 5 High), so the KPI skill wording "1 = most critical" does not match what the Workbench shows.

```
SEVERITY_ALERT=2
SEVERITY_CRITICAL=3
URGENCY_ALERT=2
URGENCY_CRITICAL=3
```
