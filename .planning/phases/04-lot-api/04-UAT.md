---
status: complete
phase: 04-lot-api
source: [04-VERIFICATION.md]
started: 2026-12-03T19:23:15Z
updated: 2026-12-05T21:35:36.651Z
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
result: issue
reported: "A, corrigir WR-03, WR-04 e WR-05"
severity: major

### 10. Live mode board transition (behavior-unverified truth 29): add a live cycle test or accept it by override
expected: The three live cases have behavioral evidence, or an accepted override is recorded
result: issue
reported: "teste"
severity: minor

### 11. 04-13-PLAN human-check: Read the new \"Humidity board\" rule and the Try it outputs as Sam on a December Monday: confirm you would understand from humidityBoard and the summary when the numbers are complete and when to check again before shipping.
expected: The rule and outputs are clear enough to act on
result: pass

### 12. 04-07-PLAN human-check: Read the README \"Lot API\" section as Sam on a December Monday: run the first curl command and confirm the answer names the lot to use, its zone and the humidity flag in a way you would act on; confirm the packable example and its summary sentence read clearly.
expected: Passed in UAT test 1 on 2026-12-03; the section changed since (board rule and outputs), so one confirmation closes both reads
result: pass

### 13. Judgment prohibition 04-10: 'The running production is not restarted by this plan; the restart is the author's decision in 04-11'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (Event Log at 00:09:30 UTC still reports the Service running the previous code; the restart is recorded at 00:14:30 UTC after the author's reply)
result: pass

### 14. Judgment prohibition 04-13: 'README outputs are copied from a run in this plan; no value is typed or adjusted by hand'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (5 of 5 README command blocks reproduce the printed output)
result: pass

### 15. Judgment prohibition 04-13: 'The key is never edited to make check_lots.sh pass; mutation runs use temporary copies'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (data/lot-expected.json has two commits, 4f1677a and 2d6ce3a; a fresh dump gives LOT-ORACLE-MATCH)
result: pass

### 16. Acknowledge the 6 test-tier prohibitions of plans 04-08, 04-09 (two), 04-10, 04-11 and 04-13 listed in the report section 'Prohibitions'
expected: Accept the verifier evidence per item, or ask for a wired enforcement check
result: pass

### 17. Triage the open review warnings WR-06, WR-07 and WR-02 and record a disposition for each in 04-REVIEW-DISPOSITION.md
expected: Fix, defer or accept per finding. WR-07 needs an author decision on the live poll rule (D-19, D-21); WR-06 needs a reading of D-43 (6) against D-41 (2)
result: issue
reported: "corrigir os três, opção A no WR-07"
severity: major

### 18. Judgment prohibition, stated in 04-14, 04-15 and 04-19: 'The running production is not restarted by this plan; the restart is the author's decision in 04-17'
expected: Resolve as held or violated, per plan. Non-authoritative verifier verdict: held (the Event Log of the Service shows start lines at 2026-12-04 23:22:41 and 2026-12-05 01:21:33 UTC only; the second is the approved restart of 04-17)
result: pass

### 19. Judgment prohibition 04-18: 'README outputs are copied from a run in this plan; no value is typed or adjusted by hand'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (5 of 5 README command blocks in Try it reproduce the printed output today)
result: pass

### 20. Judgment prohibition 04-18: 'No new threshold, duration, poll interval or KPI figure appears in the README or openapi text: only the settings and decisions already recorded and measured times'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (the figures are ConsecutiveHours 2, LivePollSeconds 3600, CallInterval 2 and 30, and measured or derived rebuild times; the 81 minute sentence predates this round)
result: pass

### 21. Acknowledge the 6 test-tier prohibitions of plans 04-14, 04-15, 04-16 (two), 04-17 and 04-19 listed in the report section 'Prohibitions'
expected: Accept the verifier evidence per item, or ask for a wired enforcement check
result: pass

### 22. Decide WR-08. In live mode, answer hour H right after a start, set the clock back to H-1, then forward to H again
expected: The author states the rule for a live hour earlier than the last answered one. Today: board complete 1 after H-1 although the zones evaluated one hour only, and H is counted a second time. Verifier recommendation: fix with a test before feature freeze (12-14), for example by neither sending nor counting an earlier hour (the review's proposal, no new number), because the error is on the unsafe side (soft lots can read as good with complete true). WR-09 sits on the same line
result: issue
reported: "A"
severity: major

### 23. 04-22: a Service start drops any owed board value (present, behavior not exercised by a repository test)
expected: Add one test, or accept by override. Verifier recommendation: add the test (the author chose a test over an override in UAT tests 8 and 10); a rolled-back probe run today showed owed 0, board 0, lastHour kept
result: issue
reported: "teste"
severity: minor

### 24. 04-24 human-check: Read the new live poll paragraph in "Replay and live" and the Live and "A live hour with no sample" bullets of the Humidity board rule as Sam on a December Monday: confirm you understand when a live board turns complete after a start and what the Event Log warning tells you.
expected: The new text is clear enough to act on. Note while reading: the two named causes of a skipped hour leave out a weather answer without the current hour (review IN-15)
result: pass
note: "Author: pass, incluindo a correção do IN-15 (added to the fix round of G-04-22)"

### 25. 04-13 and 04-18 human-check (UAT test 11): read the "Humidity board" rule and the Try it outputs as Sam on a December Monday and confirm you would understand from humidityBoard and the summary when the numbers are complete and when to check again before shipping, in replay and in live mode
expected: Passed in UAT test 11 on 2026-12-04. Two bullets changed since (04-24), so it can be confirmed together with the 04-24 read
result: pass

### 26. 04-07 and 04-18 human-check (UAT test 12): read the README "Lot API" section as Sam, run the first curl command and confirm the answer names the lot to use, its zone and the humidity flag in a way you would act on; confirm the packable example and its summary sentence read clearly
expected: Passed in UAT test 12 on 2026-12-04. The Try it outputs are unchanged and 5 of 5 command blocks reproduce today
result: pass

### 27. Judgment prohibition 04-20: 'No row of SC_Data.BasketRiskLotZone stays changed: the second link row lives only inside a rolled-back transaction'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (120 rows, 120 distinct lots, 0 rows with a BasketRisk-test uid, before and after the verifier's own run of LotServiceTest)
result: pass

### 28. Judgment prohibition, stated in 04-20, 04-21 and 04-22: 'The running production is not restarted by this plan; a restart is the author's decision in 04-23'
expected: Resolve as held or violated, per plan. Non-authoritative verifier verdict: held (Service start lines in the Event Log at 10:54:49 UTC, the container start before 04-20 began at 10:57:09, and at 11:15:30, the approved restart of 04-23; none in between)
result: pass

### 29. Judgment prohibition 04-24: 'No README Try it output block is edited and no value is typed or adjusted by hand'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (the diff since 25c290e touches no Try it block; 5 of 5 command blocks reproduce the printed output today)
result: pass

### 30. Judgment prohibition 04-24: 'No new threshold, duration, poll interval or KPI figure appears in the README; nothing about LivePollSeconds above 3600 is added (not decided)'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (the new sentences use only ConsecutiveHours, its default 2 and LivePollSeconds by name)
result: pass

### 31. Acknowledge the 4 test-tier prohibitions of plans 04-20, 04-21, 04-22 and 04-23 listed in the report section 'Prohibitions'
expected: Accept the verifier evidence per item, or ask for a wired enforcement check
result: pass

### 32. Decide WR-10. Live mode: hour 14 answered and complete; nothing sent at 15; the send at 16 gets no answer but the Process evaluates it; the clock is set back to 15 and then reaches 16 again
expected: The author states whether the clock rule must compare with the last hour sent (review proposal, no new number), or accepts the residual path. Today: board complete 1 at 16 after the zones evaluated one hour since the gap; on a forward clock the same weather leaves it incomplete and opens the zone one hour later. Verifier recommendation: fix with a test before feature freeze (12-14), because the error is on the unsafe side and it is the failure the author already chose to fix in WR-08; accepting it with one README sentence is defensible given the three coinciding conditions
result: issue
reported: "A"
severity: major

### 33. 04-27 human-check: read the new 'A clock set back' bullet and the 'A live hour with no sample' parenthesis of the Humidity board rule as Sam on a December Monday
expected: You understand what a clock set back does to the live board, what the Event Log warning tells you and when the board turns complete again. Note while reading: the README says 'last evaluated hour', the Event Log message says 'last answered hour'. Verifier recommendation: pass, the bullet matches the code for D-47; if WR-10 is fixed, this bullet changes with it
result: pass
note: "Presented with test 33: Claude recommended that README and warning use the same term (last sent hour) after the WR-10 fix, and offered to include review IN-16 in the same fix (example reply: pass, incluir IN-16). Author replied: pass. IN-16 was not requested; the same term was not separately asked for by the author."

### 34. Judgment prohibition 04-25: 'The running production is not restarted by this plan; a restart is the author's decision in 04-26'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (Service start lines in the Event Log at 11:15:30 and 12:19:37 UTC only; 04-25 ran from 12:11 to 12:15). Recommendation: held
result: pass

### 35. Judgment prohibition 04-27: 'No README Try it output block is edited and no value is typed or adjusted by hand'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (the diff since 977b34b touches no Try it block). Recommendation: held
result: pass

### 36. Judgment prohibition 04-27: 'No new threshold, duration, poll interval or KPI figure appears in the README or openapi text'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (the added sentences carry no number). Recommendation: held
result: pass

### 37. Acknowledge the test-tier prohibitions of plans 04-25 (no setting added or changed) and 04-26 (only the three BasketRisk hosts restarted; no container, SCO host, setting or foreign issue changed)
expected: Accept the verifier evidence per item, or ask for a wired enforcement check. Recommendation: accept; the 'no SCO host touched' part rests on the 04-NOTES record
result: pass

### 38. 04-30 human-check: read the changed 'A clock set back' bullet of the README Humidity board rule as Sam on a December Monday
expected: You understand what the last sent hour is, why it can differ from lastHour, what the Event Log warning tells you and when the board turns complete again. Note while reading (review IN-19, reproduced by the verifier): the sentence 'The last sent hour is later than `lastHour` when its answer was lost or said a zone could not be evaluated' is not always true. After a Service restart in the same UTC hour with the first sample lost the two are equal; after a restart with the clock behind the stored hour the last sent hour is earlier. Verifier recommendation: correct that one sentence (the review proposes: 'The last sent hour can differ from `lastHour`, for example it is later when an answered run goes on and the next answer is lost or says a zone could not be evaluated.') and pass the rest, which matches the code; it is a text change with no new number and no restart, and judges read this README. Passing it as it is can be defended: the rule on what is sent and on complete is stated correctly, only the comparison with lastHour is too strong
result: issue
reported: "corrigir a frase"
severity: minor
note: "Presented with test 38: Claude recommended correcting only the IN-19 sentence with the review text."

### 39. Judgment prohibition 04-28: 'The running production is not restarted by this plan; a restart is the author's decision in 04-29'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (Service start lines in the Event Log at 15:15:15 and 16:26:12 UTC; 04-28 ran from 16:18:39 to 16:20:39, and at 16:19:24 the running job logged that it continued with the previous code). Recommendation: held
result: pass

### 40. Judgment prohibition 04-30: 'No README Try it output block is edited and no value is typed or adjusted by hand'
expected: Resolve as held or violated. Non-authoritative verifier verdict: held (the README diff since de7848a is the single 'A clock set back' line). Recommendation: held
result: pass

### 41. Acknowledge the test-tier prohibitions of plans 04-28 (no setting added or changed; review IN-16 and IN-17 not applied), 04-29 (only the three BasketRisk hosts disabled and enabled; no container, SCO host, setting or foreign issue changed) and 04-30 (no new figure in the README; openapi.json unchanged)
expected: Accept the verifier evidence per item, or ask for a wired enforcement check. Recommendation: accept; the 'only the three hosts' and 'no SCO host touched' parts of 04-29 rest on the 04-NOTES record
result: pass

### 42. 04-30 human-check, on the corrected bullet: Read the changed 'A clock set back' bullet of the Humidity board rule as Sam on a December Monday: confirm you understand what the last sent hour is, why it can be later than lastHour, what the Event Log warning tells you, and when the board turns complete again. Ask it in Portuguese (Brazil) with a recommendation and its reason.
expected: The bullet is clear enough to act on. UAT test 38 answered this read with 'corrigir a frase', so there is no pass yet on the corrected text. Recommendation: pass. The only change since that read is the exact sentence the author chose, the README equals the 866c7cc README with only that sentence replaced, and the sentence agrees with Service.cls
result: pass
note: "Asked in Portuguese (Brazil); Claude recommended pass."

### 43. Decide review WR-12: a disabled or stopped humidity Service saves nothing, so a complete live board keeps answering complete true while no weather is read
expected: The author chooses: add one README sentence under 'Humidity board' (review text: 'A Service that is not running. A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, complete: true included, until the next start; check lastHour to see how old it is.'), change the code (save the board incomplete when the host stops), or accept as is; record the disposition. Recommendation: add the sentence. It is true to the code (no OnTearDown, Stock.Context only reads the saved row), needs no restart, number or new rule, and judges read this section. The code option changes when a board turns incomplete, needs a decision, a test and a restart, and still does not cover a killed job. Accepting as is can be defended for the default replay board, whose finished value stays right with the host stopped, but not as clearly for live mode
result: issue
reported: "A"
severity: minor
note: "Presented in Portuguese (Brazil) with options A (README sentence), B (save the board incomplete on stop) and C (accept); Claude recommended A."

### 44. Decide review IN-21: README line 252 says the lot answer key was written before the lot code existed, but the committed file was regenerated after the two endpoints were committed
expected: The author chooses: correct the sentence (review text: '... written by scripts/lot_oracle.py from a raw table dump. The expected lots and counts were first committed before the lot code existed; the humidityBoard fields were added later by regenerating the file with the same script, before the answers carried them.') or accept as is; record the disposition. Recommendation: correct it. The verifier confirmed the history (4f1677a before ed418ac and 4bd97de; 2d6ce3a after them and before 6eb2b74) and that the two key versions are equal once the board fields are removed, so the corrected sentence loses nothing and a judge who reads git log finds no overclaim
result: issue
reported: "A"
severity: minor
note: "Presented in Portuguese (Brazil) with options A (correct the sentence) and B (accept); Claude recommended A."

### 45. Acknowledge the two test-tier prohibitions of plan 04-31: the README changes only in the IN-19 sentence; no file under src, scripts, data, web or docs changes
expected: Accept the verifier evidence, or ask for a wired enforcement check. Recommendation: accept. Run today: the exact-text gate prints README-ONLY-IN19, git diff 866c7cc..HEAD is empty for src, scripts, data, web and docs, and docs/openapi.json keeps sha256 c5a3760e...847feb
result: pass
note: "Presented in Portuguese (Brazil); Claude recommended accepting the verifier evidence."

### 46. Decide review WR-13: the new sub-bullet 'A Service that is not running' ends with 'check lastHour to see how old it is', which does not tell a stopped Service from a running one in replay mode, the default
expected: The author chooses: replace the sub-bullet with the review text ('A Service that is not running. A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, complete: true included, until the next start. In live mode lastHour shows how old that value is. In replay lastHour is a replayed hour, and a finished replay shows the same value whether the Service runs or not, so check the host with BasketRisk.Setup.Production.Status() (the @@JOB and @@RUNNING lines).') or accept the current sentence; record the disposition. Recommendation: replace it. Judges run replay, the change is text only (no number, code or restart), the Service source supports each statement, and Status() was run by the verifier and prints both line types. Accepting can be defended because the first half of the current sentence is true and a finished replay board stays right with the host stopped
result: issue
reported: "A"
severity: minor
note: "Presented in Portuguese (Brazil) with options A (replace the sub-bullet with the review text) and B (accept); Claude recommended A."

### 47. Acknowledge the two test-tier prohibitions of plan 04-32: the README changes only by the WR-12 sub-bullet and the IN-21 sentence; no file under src, scripts, data, web or docs changes
expected: Accept the verifier evidence, or ask for a wired enforcement check. Recommendation: accept. Run by the verifier: the exact-text gate against 5fc77ce prints README-ONLY-WR12-IN21, git diff 5fc77ce is empty for src, scripts, data, web and docs, docs/openapi.json keeps sha256 c5a3760e...847feb, data/lot-expected.json keeps sha256 fd868970...951d7b and src has no OnTearDown
result: pass
note: "Presented in Portuguese (Brazil) with options A (accept) and B (ask for a wired check); Claude recommended A. Author replied: A."

### 48. Acknowledge the two test-tier prohibitions of plan 04-33: the README changes only by the WR-13 sub-bullet line; no file under src, scripts, data, web or docs changes and nothing is run against IRIS
expected: Accept the verifier evidence, or ask for a wired enforcement check. Recommendation: accept. Run by the verifier: the exact-text gate against 3934396 prints README-ONLY-WR13, git diff 3934396 HEAD is empty for src, scripts, data, web and docs, docs/openapi.json keeps sha256 c5a3760e...847feb, no class was compiled after 17:07:45 UTC and the humidity Service start is still the one of 16:26:12 UTC (the plan ran at about 21:22 UTC). Timestamps cannot show that no read-only command ran during the plan
result: pass
note: "Presented in Portuguese (Brazil) with options A (accept) and B (ask for a wired check); Claude recommended A. Author replied: A."

## Summary

total: 48
passed: 36
issues: 12
pending: 0
skipped: 0
blocked: 0

## Gaps

- gap_id: G-04-2
  truth: "Both lot endpoints expose the state of the humidity board (for example a humidityBoard field with the last evaluated hour and a complete flag), so an incomplete board is never read silently as free stock (04-REVIEW WR-01)"
  status: resolved
  resolved_by: 04-13-PLAN.md
  resolved_at: 2026-12-04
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
  status: resolved
  resolved_by: 04-08-PLAN.md
  resolved_at: 2026-12-04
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

- gap_id: G-04-9
  truth: "The Lot API never answers humidityBoard complete true while the humidity holds may be missing: a live board is complete only after at least ConsecutiveHours answered samples since the last reset, with nothing pending (04-REVIEW CR-01), and a board read around a reset, a failed board save or a failed Step does not leave it reading complete (WR-03, WR-04, WR-05)"
  status: resolved
  resolved_by: 04-18-PLAN.md
  resolved_at: 2026-12-04
  reason: "User reported: A, corrigir WR-03, WR-04 e WR-05 (author's choice: change D-41 (3) as in CR-01 option A, reusing ConsecutiveHours with no new number, and fix the three warnings)"
  severity: major
  test: 9
  root_cause: "CompleteAfter takes only mode and pending, so the first live sample after a reset saves complete 1 (CR-01); Stock.Context reads the board once, before the holds (WR-03); a failed board save is only logged (WR-04); a zone hour lost to a failed Step is forgotten by the next answer (WR-05)"
  artifacts:
    - path: "src/BasketRisk/Humidity/Service.cls"
      issue: "CompleteAfter ignores how many samples were answered since the reset; board save errors are only logged; a failed Step is forgotten"
    - path: "src/BasketRisk/Humidity/Process.cls"
      issue: "the answer does not carry ConsecutiveHours and forgets a zone hour lost to a failed Step"
    - path: "src/BasketRisk/Lot/Stock.cls"
      issue: "board read once, before the issues"
    - path: "README.md"
      issue: "Humidity board rule and rebuild window do not hold in live mode"
    - path: "docs/openapi.json"
      issue: "humidityBoard description implies the same"
  missing:
    - "Record the new D-41 (3) in 04-CONTEXT.md and change the live completeness rule"
    - "Fix WR-03, WR-04 and WR-05, each with a test"
    - "Update README, openapi.json and the Service class comment"
  debug_session: ""

- gap_id: G-04-10
  truth: "Tests run a live mode Service cycle and show the board state after an answered sample with nothing pending, after one with an action pending and after a failed send, under the completeness rule decided in G-04-9"
  status: resolved
  resolved_by: 04-18-PLAN.md
  resolved_at: 2026-12-04
  reason: "User reported: teste (author's choice: add the live cycle test instead of accepting by override)"
  severity: minor
  test: 10
  root_cause: "OnProcessInput calls Weather.Mode() directly, so no test double can run a live cycle; only the pure CompleteAfter is tested (04-REVIEW IN-09)"
  artifacts:
    - path: "src/BasketRisk/Humidity/Service.cls"
      issue: "no seam for the mode and the current hour"
    - path: "src/BasketRisk/TestSupport/RetryServiceProbe.cls"
      issue: "cannot run a live cycle"
    - path: "src/BasketRisk/Test/ReplayRetryTest.cls"
      issue: "no live mode case"
  missing:
    - "A Mode() seam and live cycle tests: first sample after a start, nothing pending, action pending, failed send"
  debug_session: ""

- gap_id: G-04-17
  truth: "The open review warnings are fixed: a lot with a second zone link row is refused with an error instead of double counted (WR-02); a failed send does not discard an owed evaluated lastHour (WR-06); in live mode a poll happens as soon as the clock hour differs from the last live hour, with LivePollSeconds only spacing repeated polls of the same hour (WR-07 option A)"
  status: resolved
  resolved_by: 04-24-PLAN.md
  resolved_at: 2026-12-05
  reason: "User reported: corrigir os três, opção A no WR-07 (author's triage of WR-02, WR-06 and WR-07; option A changes the live poll rule of D-19 and D-21)"
  severity: major
  test: 17
  root_cause: "ItemLots joins ProductInventory to BasketRiskLotZone and pushes one lot per joined row (WR-02); SaveBoard replaces the owed value even when the newer call carries no hour (WR-06); the live gate is timed from the end of the previous send (WR-07)"
  artifacts:
    - path: "src/BasketRisk/Lot/Stock.cls"
      issue: "ItemLots does not refuse a lot with more than one zone link"
    - path: "src/BasketRisk/Humidity/Service.cls"
      issue: "SaveBoard drops an owed hour; the live poll gate uses elapsed seconds since the previous send"
    - path: "README.md"
      issue: "live poll rule and skipped hour text follow the old gate"
  missing:
    - "Refuse the duplicate zone link, with a rolled back test"
    - "Carry the owed hour into a newer not complete board value, with a test (reading of D-43 (6) against D-41 (2) as proposed in the review)"
    - "Record the new live poll rule in 04-CONTEXT.md, implement it with a test, update README and the Service comment"
    - "Log one Event Log line each time the live answered sample count restarts, with a test (author, UAT 2026-12-04)"
    - "Record the dispositions in 04-REVIEW-DISPOSITION.md"
  debug_session: ""

- gap_id: G-04-22
  truth: "In live mode an hour earlier than the last answered one is neither sent nor counted: the Service writes a warning and saves the board incomplete, so a clock set back never turns the board complete or counts an hour twice (04-REVIEW WR-08)"
  status: resolved
  resolved_by: 04-27-PLAN.md
  resolved_at: 2026-12-05
  reason: "User reported: A (author's choice: fix with a test; recommended together with it: remove the redundant LastLiveCall condition of WR-09 on the same line)"
  severity: major
  test: 22
  root_cause: "The live poll gate and the repeated hour check test only equality with LastLiveHour, so an earlier clock hour passes, is sent and is counted"
  artifacts:
    - path: "src/BasketRisk/Humidity/Service.cls"
      issue: "no rule for a clock hour before LastLiveHour (WR-08); LastLiveCall'=\"\" in the gate cannot differ (WR-09)"
    - path: "src/BasketRisk/Test/ReplayRetryTest.cls"
      issue: "no live case with a clock that moves back"
    - path: "README.md"
      issue: "Humidity board rule says nothing about a clock set back"
  missing:
    - "Record the rule in 04-CONTEXT.md and implement it with a live test (LiveAt(2) then LiveAt(1): one send, SamplesSinceReset 1, board not complete with lastHour LiveAt(2))"
    - "Remove the redundant gate condition (WR-09)"
    - "Update README and the Service comment; record WR-08 and WR-09 dispositions in 04-REVIEW-DISPOSITION.md"
    - "IN-15 (author, UAT test 24): add 'or the weather answer did not contain it' to the causes of a skipped live hour in README.md and docs/openapi.json"
  debug_session: ""

- gap_id: G-04-23
  truth: "A test shows that a Service start drops any owed board value: after OnInit nothing is owed, the board is incomplete with its stored lastHour unchanged and the old owed hour is never written"
  status: resolved
  resolved_by: 04-27-PLAN.md
  resolved_at: 2026-12-05
  reason: "User reported: teste (author's choice: add the test instead of accepting by override)"
  severity: minor
  test: 23
  root_cause: "No test sets an owed board value before OnInit; only the assignment in OnInit exists"
  artifacts:
    - path: "src/BasketRisk/Test/ReplayRetryTest.cls"
      issue: "no case for OnInit with an owed board value"
    - path: "src/BasketRisk/Humidity/Service.cls"
      issue: "OnInit cleanup of BoardOwed, OwedHour and OwedComplete is untested"
  missing:
    - "A test: owed value on a Service probe, call OnInit, assert BoardOwed 0 and the board row complete 0 with lastHour unchanged"
  debug_session: ""

- gap_id: G-04-32
  truth: "In live mode a clock hour earlier than the last hour sent, answered or not, is neither sent nor counted: the Service writes a warning and saves the board incomplete, so a lost send followed by a clock set back never turns the board complete on samples that evaluate nothing new (04-REVIEW WR-10)"
  status: resolved
  resolved_by: 04-30-PLAN.md
  resolved_at: 2026-12-05
  reason: "User reported: A (author's choice: fix with a test, comparing with the last hour sent; changes the rule of D-47)"
  severity: major
  test: 32
  root_cause: "The clock set back guard compares with LastLiveHour, the last hour answered, while the Process may already have evaluated a later hour that was sent and not answered (LastSentLiveHour)"
  artifacts:
    - path: "src/BasketRisk/Humidity/Service.cls"
      issue: "guard at the live clock hour compares with LastLiveHour; class comment describes the same rule"
    - path: "src/BasketRisk/Test/ReplayRetryTest.cls"
      issue: "no live case with a lost send followed by a clock set back; two WR-08 tests assert the current warning text"
    - path: "README.md"
      issue: "'A clock set back' bullet names the last evaluated hour"
  missing:
    - "Record the new rule (last hour sent) in 04-CONTEXT.md as a change to D-47 and implement it"
    - "Live test: two answered hours, LiveCycle(LiveAt(4)) answered lost, then LiveCycle(LiveAt(3)): three sends, SamplesSinceReset 0, board not complete"
    - "Update the warning text, the two WR-08 tests, the Service class comment and the README bullet; record the WR-10 disposition in 04-REVIEW-DISPOSITION.md"
  debug_session: ""

- gap_id: G-04-38
  truth: "The README 'A clock set back' bullet compares the last sent hour with lastHour only in a way that is always true (04-REVIEW IN-19)"
  status: resolved
  resolved_by: 04-31-PLAN.md
  resolved_at: 2026-12-05
  reason: "User reported: corrigir a frase"
  severity: minor
  test: 38
  root_cause: "The sentence says the last sent hour is later than lastHour after a lost or not evaluated answer; after a Service restart it can be equal or earlier"
  artifacts:
    - path: "README.md"
      issue: "line 172, the 'is later than lastHour' sentence is too strong"
  missing:
    - "Replace it with the review text: 'The last sent hour can differ from `lastHour`, for example it is later when an answered run goes on and the next answer is lost or says a zone could not be evaluated.'"
    - "Record the IN-19 disposition in 04-REVIEW-DISPOSITION.md"
  debug_session: ""

- gap_id: G-04-43
  truth: "The README 'Humidity board' rule says that a disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, complete true included, until the next start (04-REVIEW WR-12)"
  status: resolved
  resolved_by: 04-32-PLAN.md
  resolved_at: 2026-12-05
  reason: "User reported: A (author's choice: add the one README sentence; no code change)"
  severity: minor
  test: 43
  root_cause: "The Service has no OnTearDown and Stock.Context returns the saved row; the README rules say nothing about a pipeline that is not running"
  artifacts:
    - path: "README.md"
      issue: "Humidity board rule does not cover a disabled or stopped Service"
  missing:
    - "Add the sub-bullet under 'Humidity board': '**A Service that is not running.** A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, `complete: true` included, until the next start; check `lastHour` to see how old it is.'"
    - "Record the WR-12 disposition in 04-REVIEW-DISPOSITION.md"
  debug_session: ""

- gap_id: G-04-44
  truth: "The README sentence about data/lot-expected.json claims no more than the git history shows: the expected lots and counts were first committed before the lot code existed, and the humidityBoard fields were added later (04-REVIEW IN-21)"
  status: resolved
  resolved_by: 04-32-PLAN.md
  resolved_at: 2026-12-05
  reason: "User reported: A (author's choice: correct the sentence with the review text)"
  severity: minor
  test: 44
  root_cause: "The sentence says the committed key was written before the lot code existed, but the file was regenerated in 2d6ce3a, after the two endpoints were committed"
  artifacts:
    - path: "README.md"
      issue: "line 252, 'before the lot code existed' overclaims"
  missing:
    - "Replace the first sentence with: 'The 13 lot queries and their expected answers are in `data/lot-expected.json`, written by `scripts/lot_oracle.py` from a raw table dump. The expected lots and counts were first committed before the lot code existed; the `humidityBoard` fields were added later by regenerating the file with the same script, before the answers carried them.'"
    - "Record the IN-21 disposition in 04-REVIEW-DISPOSITION.md"
  debug_session: ""

- gap_id: G-04-46
  truth: "The README 'A Service that is not running' sub-bullet tells the reader how to detect a stopped humidity Service in both modes: lastHour shows the age of the board in live mode, and in replay the host is checked with BasketRisk.Setup.Production.Status() (04-REVIEW WR-13)"
  status: resolved
  resolved_by: 04-33-PLAN.md
  resolved_at: 2026-12-05
  reason: "User reported: A (author's choice: replace the sub-bullet with the review text; text only)"
  severity: minor
  test: 46
  root_cause: "The sentence says to check lastHour to see how old the board is, but in replay lastHour is a replayed hour and a finished replay shows the same value whether the Service runs or not"
  artifacts:
    - path: "README.md"
      issue: "line 172, the lastHour advice does not work in replay mode, the default"
  missing:
    - "Replace the sub-bullet with: '**A Service that is not running.** A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, `complete: true` included, until the next start. In live mode `lastHour` shows how old that value is. In replay `lastHour` is a replayed hour, and a finished replay shows the same value whether the Service runs or not, so check the host with `BasketRisk.Setup.Production.Status()` (the `@@JOB` and `@@RUNNING` lines).'"
    - "Record the WR-13 disposition in 04-REVIEW-DISPOSITION.md"
  debug_session: ""
