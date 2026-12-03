---
status: complete
phase: 04-lot-api
source: [04-VERIFICATION.md]
started: 2026-12-03T19:23:15Z
updated: 2026-12-03T23:25:00.333Z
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

## Summary

total: 8
passed: 6
issues: 2
pending: 0
skipped: 0
blocked: 0

## Gaps

- gap_id: G-04-2
  truth: "Both lot endpoints expose the state of the humidity board (for example a humidityBoard field with the last evaluated hour and a complete flag), so an incomplete board is never read silently as free stock (04-REVIEW WR-01)"
  status: failed
  reason: "User reported: B (author's choice among the WR-01 options: expose the board state in both responses; code, tests, openapi.json and README, including a README rule about the rebuild window)"
  severity: major
  test: 2
  artifacts: []
  missing: []

- gap_id: G-04-8
  truth: "Tests show that Process.OnRequest answers Pending 1 when a zone's Step fails and when MarkApplied fails after an Ok answer of the Operation"
  status: failed
  reason: "User reported: teste (author's choice: add the test instead of accepting by override)"
  severity: minor
  test: 8
  artifacts: []
  missing: []
