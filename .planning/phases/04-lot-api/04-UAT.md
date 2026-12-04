---
status: diagnosed
phase: 04-lot-api
source: [04-VERIFICATION.md]
started: 2026-12-03T19:23:15Z
updated: 2026-12-04T00:42:51Z
---

## Current Test

[testing complete]

## Tests

### 1. Read the README 'Lot API' section as Sam on a December Monday: run the first curl command and confirm the answer names the lot to use, its zone and the humidity flag in a way you would act on; confirm the packable example and its summary sentence read clearly.
expected: The next-lot answer and the packable summary are clear enough to act on
result: pass

### 2. Decide on 04-REVIEW WR-01: while the humidity board is being rebuilt (after a Service restart) or was never evaluated, there is no issue row, so both endpoints answer 200 with soft lots counted as good and nothing says the board is incomplete
expected: The author picks one: document it in the README, expose the board state in the response, answer 503, or accept it as is; record the disposition in 04-REVIEW-DISPOSITION.md
result: issue
reported: "B"
severity: major

### 3. Judgment prohibition 04-04: 'No threshold, window or soft list is invented: the oracle reads the soft list from Exposure.cls, takes the window 21 and Today 2026-12-11 as recorded inputs, and stops to ask the author when a CONTEXT figure differs instead of adjusting a rule'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held
result: pass

### 4. Judgment prohibition 04-07: 'The key is never edited to make check_lots.sh pass; a difference is fixed in the code or reported to the author'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (data/lot-expected.json has one commit, 4f1677a, before any lot code)
result: pass

### 5. Judgment prohibition 04-07: 'check_lots.sh only reads: it creates, closes or deletes no issue, changes no setting and restarts no host'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (script read in full: PrintContext, Print, SELECT and GET only)
result: pass

### 6. Judgment prohibition 04-07: 'README outputs are copied from a run; no value is typed or adjusted by hand'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (5 of 5 README commands reproduce the printed output)
result: pass

### 7. Acknowledge the 12 test-tier prohibitions of plans 04-01 to 04-06 listed in the report section 'Prohibitions'
expected: Accept the verifier evidence per item, or ask for a wired enforcement check
result: pass

### 8. 04-02 behaviour without a test: Process.OnRequest answers Pending 1 when a zone's Step failed or MarkApplied failed (accept by override or add the test)
expected: Fed a sample in which Step returns an error, and one in which MarkApplied returns an error after an Ok answer of the Operation, both answers have Pending 1 (code at Process.cls lines 85 and 96; only line 102 is tested)
result: issue
reported: "teste"
severity: minor

### 9. Decide on 04-REVIEW CR-01: in live mode, every start of the humidity Service deletes the humidity issues and zone counters, the first sample cannot open any zone (ConsecutiveHours 2), and the board is still saved complete 1. Triage WR-03, WR-04 and WR-05 at the same time
expected: The author chooses: change D-41 (3) so a live board is complete only after enough answered samples (gap closure), or keep the rule and say so in README and openapi.json (accept, with override), and records dispositions in 04-REVIEW-DISPOSITION.md
result: [pending]

### 10. Live mode board transition (behavior-unverified truth 29): add a live cycle test or accept it by override
expected: The three live cases have behavioral evidence, or an accepted override is recorded
result: [pending]

### 11. 04-13-PLAN human-check: Read the new \"Humidity board\" rule and the Try it outputs as Sam on a December Monday: confirm you would understand from humidityBoard and the summary when the numbers are complete and when to check again before shipping.
expected: The rule and outputs are clear enough to act on
result: [pending]

### 12. 04-07-PLAN human-check: Read the README \"Lot API\" section as Sam on a December Monday: run the first curl command and confirm the answer names the lot to use, its zone and the humidity flag in a way you would act on; confirm the packable example and its summary sentence read clearly.
expected: Passed in UAT test 1 on 2026-12-03; the section changed since (board rule and outputs), so one confirmation closes both reads
result: [pending]

### 13. Judgment prohibition 04-10: 'The running production is not restarted by this plan; the restart is the author's decision in 04-11'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (Event Log at 00:09:30 UTC still reports the Service running the previous code; the restart is recorded at 00:14:30 UTC after the author's reply)
result: [pending]

### 14. Judgment prohibition 04-13: 'README outputs are copied from a run in this plan; no value is typed or adjusted by hand'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (5 of 5 README command blocks reproduce the printed output)
result: [pending]

### 15. Judgment prohibition 04-13: 'The key is never edited to make check_lots.sh pass; mutation runs use temporary copies'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (data/lot-expected.json has two commits, 4f1677a and 2d6ce3a; a fresh dump gives LOT-ORACLE-MATCH)
result: [pending]

### 16. Acknowledge the 6 test-tier prohibitions of plans 04-08, 04-09 (two), 04-10, 04-11 and 04-13 listed in the report section 'Prohibitions'
expected: Accept the verifier evidence per item, or ask for a wired enforcement check
result: [pending]

## Summary

total: 16
passed: 6
issues: 2
pending: 8
skipped: 0
blocked: 0

## Gaps

- gap_id: G-04-2
  truth: "Both lot endpoints expose the state of the humidity board (for example a humidityBoard field with the last evaluated hour and a complete flag), so an incomplete board is never read silently as free stock (04-REVIEW WR-01)"
  status: failed
  reason: "User reported: B (author's choice among the WR-01 options: expose the board state in both responses; code, tests, openapi.json and README, including a README rule about the rebuild window)"
  severity: major
  test: 2
  root_cause: "Lot.Stock.Holds reads the absence of an issue row as no hold, and nothing persists whether the board has been fully evaluated: Humidity.Service keeps NeedsReset, ReplayDone and Pending in memory only, and the first sample after a start deletes the humidity issues"
  artifacts:
    - path: "src/BasketRisk/Lot/Stock.cls"
      issue: "Holds cannot tell a dry zone from a board not yet evaluated"
    - path: "src/BasketRisk/Humidity/Service.cls"
      issue: "replay progress lives in memory only (OnInit, ReplayDone, Pending)"
    - path: "src/BasketRisk/Lot/Next.cls"
      issue: "response carries no board state"
    - path: "src/BasketRisk/Lot/Packable.cls"
      issue: "response carries no board state"
    - path: "docs/openapi.json"
      issue: "schema has no board state"
    - path: "README.md"
      issue: "Lot API rules do not mention the rebuild window"
  missing:
    - "Persist the board state and expose it in both lot responses (field name, shape and meaning of complete: author decision)"
    - "Update tests, scripts/lot_oracle.py, data/lot-expected.json (regenerated by the oracle), check_lots.sh, openapi.json and README"
  debug_session: ""

- gap_id: G-04-8
  truth: "Tests show that Process.OnRequest answers Pending 1 when a zone's Step fails and when MarkApplied fails after an Ok answer of the Operation"
  status: failed
  reason: "User reported: teste (author's choice: add the test instead of accepting by override)"
  severity: minor
  test: 8
  root_cause: "No test double makes Step or MarkApplied fail; only the refused or unanswered Operation call branch is exercised"
  artifacts:
    - path: "src/BasketRisk/Humidity/Process.cls"
      issue: "Pending assignments after a Step or MarkApplied error are untested"
    - path: "src/BasketRisk/TestSupport/RetryProcessProbe.cls"
      issue: "has no seam that fails Step or MarkApplied"
    - path: "src/BasketRisk/Test/ReplayRetryTest.cls"
      issue: "no case for either failure"
  missing:
    - "Two test cases: Step error, and MarkApplied error after an Ok Operation answer, each asserting Pending 1"
  debug_session: ""
