---
status: testing
phase: 04-lot-api
source: [04-VERIFICATION.md]
started: 2026-12-03T19:23:15Z
updated: 2026-12-03T19:23:15Z
---

## Current Test

number: 1
name: Read the README 'Lot API' section as Sam on a December Monday: run the first curl command and confirm the answer names the lot to use, its zone and the humidity flag in a way you would act on; confirm the packable example and its summary sentence read clearly.
expected: |
  The next-lot answer and the packable summary are clear enough to act on
awaiting: user response

## Tests

### 1. Read the README 'Lot API' section as Sam on a December Monday: run the first curl command and confirm the answer names the lot to use, its zone and the humidity flag in a way you would act on; confirm the packable example and its summary sentence read clearly.
expected: The next-lot answer and the packable summary are clear enough to act on
result: [pending]

### 2. Decide on 04-REVIEW WR-01: while the humidity board is being rebuilt (after a Service restart) or was never evaluated, there is no issue row, so both endpoints answer 200 with soft lots counted as good and nothing says the board is incomplete
expected: The author picks one: document it in the README, expose the board state in the response, answer 503, or accept it as is; record the disposition in 04-REVIEW-DISPOSITION.md
result: [pending]

### 3. Judgment prohibition 04-04: 'No threshold, window or soft list is invented: the oracle reads the soft list from Exposure.cls, takes the window 21 and Today 2026-12-11 as recorded inputs, and stops to ask the author when a CONTEXT figure differs instead of adjusting a rule'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held
result: [pending]

### 4. Judgment prohibition 04-07: 'The key is never edited to make check_lots.sh pass; a difference is fixed in the code or reported to the author'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (data/lot-expected.json has one commit, 4f1677a, before any lot code)
result: [pending]

### 5. Judgment prohibition 04-07: 'check_lots.sh only reads: it creates, closes or deletes no issue, changes no setting and restarts no host'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (script read in full: PrintContext, Print, SELECT and GET only)
result: [pending]

### 6. Judgment prohibition 04-07: 'README outputs are copied from a run; no value is typed or adjusted by hand'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (5 of 5 README commands reproduce the printed output)
result: [pending]

### 7. Acknowledge the 12 test-tier prohibitions of plans 04-01 to 04-06 listed in the report section 'Prohibitions'
expected: Accept the verifier evidence per item, or ask for a wired enforcement check
result: [pending]

### 8. 04-02 behaviour without a test (accept by override or add the test): Feed a Process double one sample in which Step returns an error, and one in which MarkApplied returns an error after an Ok answer of the Operation"
    expected: "Both answers have Pending 1, so the Service does not declare the replay complete and resends the last hour"
    why_human: "The two assignments are present (Process.cls lines 85 and 96) and the third (line 102) is tested, but no test makes Step or MarkApplied fail"
human_verification:
  - test: "Read the README 'Lot API' section as Sam on a December Monday: run the first curl command and confirm the answer names the lot to use, its zone and the humidity flag in a way you would act on; confirm the packable example and its summary sentence read clearly."
    expected: "The next-lot answer and the packable summary are clear enough to act on"
    why_human: "04-07-PLAN.md Task 2 human-check. The five README commands were re-run by the verifier and print exactly the shown output; whether the answers are actionable is the author's judgment"
  - test: "Decide on 04-REVIEW WR-01: while the humidity board is being rebuilt (after a Service restart) or was never evaluated, there is no issue row, so both endpoints answer 200 with soft lots counted as good and nothing says the board is incomplete"
    expected: "The author picks one: document it in the README, expose the board state in the response, answer 503, or accept it as is; record the disposition in 04-REVIEW-DISPOSITION.md"
    why_human: "Changes API behaviour or what Sam is told; D-07 makes the SCO issue the source of truth and decisions belong to the author"
  - test: "Judgment prohibition 04-04: 'No threshold, window or soft list is invented: the oracle reads the soft list from Exposure.cls, takes the window 21 and Today 2026-12-11 as recorded inputs, and stops to ask the author when a CONTEXT figure differs instead of adjusting a rule'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-07: 'The key is never edited to make check_lots.sh pass; a difference is fixed in the code or reported to the author'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (data/lot-expected.json has one commit, 4f1677a, before any lot code)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-07: 'check_lots.sh only reads: it creates, closes or deletes no issue, changes no setting and restarts no host'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (script read in full: PrintContext, Print, SELECT and GET only)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Judgment prohibition 04-07: 'README outputs are copied from a run; no value is typed or adjusted by hand'"
    expected: "Resolve as held or violated. Non-authoritative verifier verdict: held (5 of 5 README commands reproduce the printed output)"
    why_human: "unverified-prohibition: judgment tier, human review recommended"
  - test: "Acknowledge the 12 test-tier prohibitions of plans 04-01 to 04-06 listed in the report section 'Prohibitions'
expected: Accept the verifier evidence per item, or ask for a wired enforcement check"
    why_human: "unverified-prohibition: none carries a wired check descriptor (check_kind/check_target), so each is flagged fail-closed even where tests and checks passed
result: [pending]

## Summary

total: 8
passed: 0
issues: 0
pending: 8
skipped: 0
blocked: 0

## Gaps
