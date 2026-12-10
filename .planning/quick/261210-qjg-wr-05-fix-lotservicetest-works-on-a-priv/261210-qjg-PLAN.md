---
phase: quick-261210-qjg
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - src/BasketRisk/Test/LotServiceTest.cls
  - .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md
autonomous: true
requirements: [LOT-01, LOT-02, LOT-03]

estimate:
  tokens: 35000
  raw_tokens: 35000
  tasks: 2
  confidence: low

must_haves:
  truths:
    - "When BasketRisk.Humidity.Service is enabled in the running SCO production and its humidity board is not complete, LotServiceTest fails the whole class in OnBeforeAllTests, before Clean and before any live row is changed. The message names review WR-05 and the cause, and gives the two ways forward: wait for the board to be complete, or disable the Service (review WR-05 fallback, author option (c))"
    - "The guard only reads. It never stops, enables, disables, updates or saves the production or the board: LotServiceTest gains no director call, no production-changing call and no new %Save"
    - "A refusal is never a silent skip: the error status reaches %UnitTest LogStateStatus, the output shows FAILED and the message, and run_tests.sh exits 1. A failed read of the production or the board also refuses (fail closed)"
    - "When the Service is disabled, the production is not running, or the board is complete, the class runs as before: no existing line of LotServiceTest other than the two header comment lines is removed or changed, the 210 existing $$$Assert calls remain, and LotServiceTest, LotApiTest, LotRuleTest and ZoneTest pass"
    - "TestReplayGuard checks the pure decision ReplayGuard(serviceOn, complete) for both outcomes and for the fail-closed inputs, without touching the production"
    - "No production code changes: in src/ only src/BasketRisk/Test/LotServiceTest.cls changes. README.md and docs/ are not touched. scripts/check_lots.sh prints CHECK-LOTS-OK cases=13 before and after"
    - "04-REVIEW-DISPOSITION.md records WR-05 as fixed in the frontmatter list, sets open to the count of open entries (21 -> 20) and fills the table row. The row names quick task 261210-qjg and says the finding is mitigated by a refuse-to-run guard, not a private copy. Nothing else in the file changes"
  artifacts:
    - path: src/BasketRisk/Test/LotServiceTest.cls
      provides: "ReplayState (read-only state reader), ReplayGuard (pure decision), the OnBeforeAllTests refusal, TestReplayGuard"
      contains: "ClassMethod ReplayGuard("
    - path: .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md
      provides: "WR-05 disposition fixed"
      contains: "261210-qjg"
  key_links:
    - from: src/BasketRisk/Test/LotServiceTest.cls
      to: src/BasketRisk/Humidity/BoardState.cls
      via: "ReplayState -> BoardState.Read(##class(BasketRisk.Lot.Stock).#SERVICE, .complete, .lastHour), the same board row the Lot API reads"
    - from: src/BasketRisk/Test/LotServiceTest.cls
      to: src/BasketRisk/Setup/Production.cls
      via: "ReplayState -> Setup.Production.IsRunning() and #PRODUCTION for the read-only Ens.Config.Production item lookup (the same read Setup.Production.Status uses)"
    - from: src/BasketRisk/Test/LotServiceTest.cls
      to: scripts/run_tests.sh
      via: "OnBeforeAllTests error status -> %UnitTest.Manager LogStateStatus(sc,\"OnBeforeAllTests\") -> FAILED in the output -> run_tests.sh exit 1"
---

<objective>
Close review finding WR-05 (`.planning/phases/04-lot-api/04-REVIEW.md`) using the fallback the author chose, option (c): a guard in the TEST ONLY.

Today `BasketRisk.Test.LotServiceTest` changes live `SC_Data.BasketRiskLotZone`, `SC_Data.ProductInventory` and `SC_Data.BOM` rows inside transactions that are later rolled back. These are lines ~211, 246, 302, 345, 546 and 574, through `AssertBadBom`. IRIS reads at READ UNCOMMITTED by default, so a running humidity Process can see those rows and write issue text built from them into SCO. The class header only asks the operator not to run the tests while the replay advances. Nothing enforces that.

After this plan, `OnBeforeAllTests` refuses to run the class "when the Service is enabled and the board is not complete" (the review's fallback text). The refusal is an explicit, readable failure that says why and how to proceed: wait for the board to be complete, or disable the Service. It never stops or reconfigures the production.

Locked by the author (do not revisit):
- No hooks in the Lot code and no private copy of the tables. A previous planning pass confirmed that the Lot code names the live tables in fixed SQL, so a copy would need production changes, which the author declined.
- No new thresholds, durations or state definitions. The guard reuses `BasketRisk.Humidity.BoardState.Read`, `BasketRisk.Setup.Production.IsRunning()` / `#PRODUCTION`, and `BasketRisk.Lot.Stock.#SERVICE`.
- What the existing tests assert does not change.
- No change to `src/BasketRisk/Lot/*`, `src/BasketRisk/API/Lots.cls`, `src/BasketRiskFront/*`, `src/BasketRisk/Humidity/*` or `src/BasketRisk/Issue/*`. `README.md` and `docs/` are not touched.

Purpose: the lot tests can no longer change rows that a moving replay reads, so a temporarily wrong lot or unit count is never written into an SCO humidity issue.

Output: the guard and its test in `src/BasketRisk/Test/LotServiceTest.cls` (one `test(04)` commit), and WR-05 marked `fixed` in `.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md` (one `docs(04)` commit that mirrors 842ddcd).
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@.planning/STATE.md
@CLAUDE.md
@.planning/phases/04-lot-api/04-REVIEW.md
@src/BasketRisk/Test/LotServiceTest.cls
@src/BasketRisk/Humidity/BoardState.cls

<interfaces>
<!-- Read on 2026-12-10 at HEAD 260bff1. Use these directly; no codebase exploration is needed. -->

The fallback under WR-05 in 04-REVIEW.md, verbatim: "make `OnBeforeAllTests` fail fast when the Service is enabled and the board is not complete". The snippet that follows it uses `##class(BasketRisk.Setup.Production).IsRunning()`.

BasketRisk.Humidity.BoardState (src/BasketRisk/Humidity/BoardState.cls):
- ClassMethod Read(configName As %String, Output complete As %Boolean, Output lastHour As %String) As %Status
  - No row: complete=0, lastHour="", status OK.
  - Blank config name or a row that cannot be opened: error status, and both outputs "".

BasketRisk.Lot.Stock (src/BasketRisk/Lot/Stock.cls:17):
- Parameter SERVICE = "BasketRisk.Humidity.Service". This is the config name whose board the Lot API reads. Reference it as ##class(BasketRisk.Lot.Stock).#SERVICE and never retype the string.

BasketRisk.Setup.Production (src/BasketRisk/Setup/Production.cls):
- Parameter PRODUCTION = "SC.Core.BP.SCDefaultProduction"
- ClassMethod IsRunning() As %Boolean: 1 when SCO's production is the running one. Read only.
- Status() (line ~297-323) shows the read-only way to get a host's saved Enabled flag:
  ##class(Ens.Config.Production).%OpenId(..#PRODUCTION), then the item, then +item.Enabled.
- src/BasketRisk/TestSupport/EvalService.cls:125-126 uses prod.FindItemByConfigName(name). It returns an
  Ens.Config.Item, or "" when there is no such item.

%UnitTest.Manager.RunOneTestCase. This was read in the container's class source on 2026-12-10:
- An error status (or exception) from OnBeforeAllTests is logged with LogStateStatus(sc,"OnBeforeAllTests"),
  which is a failed state, and no test method of the class runs. OnAfterAllTests still runs.
- OnAfterAllTests is unchanged. On a refusal it calls Clean, which only resets issues under the test prefix
  BasketRisk-test-lots- (Issue.Operation reset). The refused run never created any, so this is harmless.
- %UnitTest runs every method whose name starts with "Test" as a test. Helper ClassMethods must NOT start with "Test".

Live state read on 2026-12-10 (read only): IsRunning()=1, BasketRisk.Humidity.Service Enabled=1,
BoardState complete=1 lastHour=2026-11-26T17:00. The guard is therefore expected to ALLOW the run now.

Existing patterns in this repo:
- OnBeforeAllTests returns $$$ERROR($$$GeneralError,"...") on failure (DatasetTest.cls:12).
- Error text checks use $$$AssertTrue($system.Status.GetErrorText(sc)["fragment","what") (DemoUserTest.cls:67).
- $$$AssertStatusOK / $$$AssertStatusNotOK are used widely.
</interfaces>
</context>

<tasks>

<task type="tracer">
  <name>Task 1: End-to-end refuse-to-run guard in LotServiceTest (state reader -> decision -> OnBeforeAllTests -> %UnitTest failure), with its test</name>
  <files>src/BasketRisk/Test/LotServiceTest.cls</files>
  <action>
Implements review WR-05's fallback, author option (c). Test-only change, one file.

Step 0, baseline (before any edit). Run `bash scripts/check_lots.sh 2>&1 | tail -1` and record the line as CHECK-LOTS BEFORE for the SUMMARY. Expected: `CHECK-LOTS-OK cases=13`. If it prints something else, do NOT try to fix the board, the issues or the production. Record it, continue, and report the mismatch in the SUMMARY.

Step 1. Add `ClassMethod ReplayGuard(serviceOn As %Boolean, complete As %Boolean) As %Status`. It is pure: no reads, no writes.
- Decision: it refuses when serviceOn is not exactly 0 AND complete is not exactly 1. Otherwise it returns $$$OK.
- This is fail-closed. A blank or unknown input counts as "Service on" or "board not complete", so only a Service known to be off, or a board known to be complete, lets the class run. This is Claude's discretion on input handling only. The condition itself is the review's ("Service enabled and board not complete").
- The refusal is $$$ERROR($$$GeneralError, text), with one line of English text. Build the config name from ##class(BasketRisk.Lot.Stock).#SERVICE. The text must contain these exact fragments, in this order:
  - "LotServiceTest refused to run (review WR-05): the humidity Service "
  - the config name, followed by " is enabled in the running SCO production and its humidity board is not complete"
  - a clause saying the replay is still advancing, so the humidity Process could read the live SC_Data.BasketRiskLotZone, SC_Data.ProductInventory and SC_Data.BOM rows that these tests change inside their transactions
  - "Wait until the humidity board is complete (Event Log line 'BasketRisk replay complete', BasketRisk_Humidity.BoardState Complete=1) or disable the Service, then run the class again."
  - "Nothing was changed: the guard only reads the production and the board."
- Doc comment (///, English, repo style): the decision, the fail-closed rule, and WR-05.

Step 2. Add `ClassMethod ReplayState(Output serviceOn As %Boolean, Output complete As %Boolean) As %Status`. It is read only.
- Set both outputs to "" first.
- serviceOn is 1 only when ##class(BasketRisk.Setup.Production).IsRunning() is 1 AND the saved Enabled flag of the production item named ##class(BasketRisk.Lot.Stock).#SERVICE is 1. Otherwise it is 0. A missing item means 0: there is no Service to advance the replay.
  - Get the item by opening ##class(Ens.Config.Production).%OpenId(##class(BasketRisk.Setup.Production).#PRODUCTION,,.sc) and calling FindItemByConfigName. This is the same read that Setup.Production.Status and TestSupport.EvalService use.
  - Only open the production when IsRunning() is 1.
  - If the production object cannot be opened, return $$$ERROR($$$GeneralError,"LotServiceTest cannot check the humidity Service (review WR-05): production "_name_" cannot be opened: "_error text) and stop.
  - Combining IsRunning with the item flag is Claude's discretion. It joins the review snippet (IsRunning) with the review text ("the Service is enabled"). A disabled Service, or a stopped production, cannot advance the replay.
- complete comes from ##class(BasketRisk.Humidity.BoardState).Read(##class(BasketRisk.Lot.Stock).#SERVICE,.complete,.lastHour). If that read fails, return an error whose text starts "LotServiceTest cannot check the humidity board (review WR-05): " followed by the read's error text.
- Fail closed: any read error is returned as an error, never as OK.
- No save, no setting change, no enable or disable, no update, no stop. Call nothing on the Ensemble director class directly; IsRunning already wraps it.
- Doc comment: read only; names the two reads.

Step 3. Change OnBeforeAllTests so the guard runs FIRST, before `do ..Clean()`:
- call ..ReplayState(.on,.complete) and quit its status on error;
- then call ..ReplayGuard(on,complete) and quit its status on error;
- then keep the existing `do ..Clean()` and `quit $$$OK` exactly as they are.
Place the two new ClassMethods directly after OnAfterOneTest (before TestKeyCasesStateA). Leave OnAfterAllTests, OnBeforeOneTest and OnAfterOneTest unchanged.

Step 4. Replace header lines 7-8 of the class comment. The current text is "Tests that change a live table do it inside a transaction that is rolled back; run them while no check script runs and the replay is not advancing." The new comment must say all of the following:
- tests that change a live table do it inside a transaction that is rolled back;
- OnBeforeAllTests refuses to run the class while the humidity Service is enabled in the running SCO production and its board is not complete (review WR-05), and does so with a failure that says why and how to proceed;
- the guard only reads the production and the board;
- run the class while no check script runs.
Keep every other header line unchanged.

Step 5. Add `Method TestReplayGuard()` after TestBadSecondBoard (the last test method, before the PackableFrom helper). It must not touch the production or any table. Assertions:
- ReplayGuard(1,0) is $$$AssertStatusNotOK, and its GetErrorText contains each of:
  - "LotServiceTest refused to run"
  - "WR-05"
  - ##class(BasketRisk.Lot.Stock).#SERVICE_" is enabled"
  - "board is not complete"
  - "Wait until the humidity board is complete"
  - "disable the Service"
  - "Nothing was changed"
  Use one $$$AssertTrue(text[fragment,"...") per fragment.
- ReplayGuard(1,"") is NotOK (unknown completeness refuses).
- ReplayGuard("",0) is NotOK (unknown Service flag refuses).
- ReplayGuard(1,1), ReplayGuard(0,0) and ReplayGuard(0,1) are each $$$AssertStatusOK.
- ReplayState(.on,.complete) is $$$AssertStatusOK, and on and complete are each 0 or 1. Do NOT assert their live values: the state may change during the run.

Do not change any other line. Do not touch any other file.

Step 6, compile and run.
- `bash scripts/compile.sh BasketRisk/Test/LotServiceTest.cls`, then the whole tree with `bash scripts/compile.sh`. Read the output; it must end with `@@COMPILE-ERRORS=0`.
- `bash scripts/run_tests.sh LotServiceTest LotApiTest LotRuleTest ZoneTest`. Expect exit 0, "All PASSED" and all four classes named.
- If the run FAILS because the guard refused (the output shows the "LotServiceTest refused to run" message), the board is advancing right now. Do NOT bypass, weaken or comment out the guard. Do NOT disable the Service, stop the production or change the board. Record the refusal lines verbatim and report them in the SUMMARY. Do not wait a long time for the replay; report it to the author.
- Then run the read-only probe in the verify block and record its two @@GUARD lines.
- Finally record CHECK-LOTS AFTER with `bash scripts/check_lots.sh 2>&1 | tail -1`. It must equal the BEFORE line.

Step 7, commit. Run the gates in the verify block.
- `git add src/BasketRisk/Test/LotServiceTest.cls` only, by path, because another session may be committing docs on this branch.
- Check that `git diff --cached --name-only` prints exactly that one path.
- Commit with the message "test(04): WR-05 LotServiceTest refuses to run while the humidity replay advances", ending with the attribution line from the session's system reminder.
  </action>
  <verify>
    <automated>out=$(bash scripts/compile.sh 2>&1); rc=$?; printf '%s\n' "$out" | tail -3; echo "COMPILE_EXIT=$rc"   # EXPECT COMPILE_EXIT=0 and @@COMPILE-ERRORS=0</automated>
    <automated>bash scripts/run_tests.sh LotServiceTest LotApiTest LotRuleTest ZoneTest; echo "RUN_TESTS_EXIT=$?"   # EXPECT RUN_TESTS_EXIT=0, "All PASSED", the 4 classes named; a guard refusal is reported, never bypassed</automated>
    <automated>out=$(bash scripts/iris.sh 'set sc=##class(BasketRisk.Test.LotServiceTest).ReplayState(.on,.c) write !,"@@GUARD-STATE ok=",$system.Status.IsOK(sc)," serviceOn=",$get(on)," complete=",$get(c),!' 'write !,"@@GUARD-REFUSAL ",$system.Status.GetErrorText(##class(BasketRisk.Test.LotServiceTest).ReplayGuard(1,0)),!'); rc=$?; printf '%s\n' "$out" | grep '@@GUARD'; echo "IRIS_EXIT=$rc"   # read-only; EXPECT IRIS_EXIT=0, today ok=1 serviceOn=1 complete=1, and the full refusal text</automated>
    <automated>out=$(bash scripts/check_lots.sh 2>&1); rc=$?; printf '%s\n' "$out" | tail -1; echo "CHECK_LOTS_EXIT=$rc"   # EXPECT CHECK-LOTS-OK cases=13 (identical to the BEFORE line) and CHECK_LOTS_EXIT=0</automated>
    <automated>grep -v '^ *///' src/BasketRisk/Test/LotServiceTest.cls | grep -cF 'ClassMethod ReplayGuard('   # [HEAD=0 EXPECT==1]</automated>
    <automated>grep -v '^ *///' src/BasketRisk/Test/LotServiceTest.cls | grep -cF 'ClassMethod ReplayState('   # [HEAD=0 EXPECT==1]</automated>
    <automated>grep -v '^ *///' src/BasketRisk/Test/LotServiceTest.cls | grep -cF 'Method TestReplayGuard()'   # [HEAD=0 EXPECT==1]</automated>
    <automated>awk '/^Method OnBeforeAllTests/,/^}/' src/BasketRisk/Test/LotServiceTest.cls | grep -m1 -oE 'ReplayState|ReplayGuard|Clean' | grep -c '^Replay'   # the first of these calls in OnBeforeAllTests is the guard, not Clean [HEAD=0 EXPECT==1]</automated>
    <automated>grep -v '^ *///' src/BasketRisk/Test/LotServiceTest.cls | grep -cE 'EnableConfigItem|StopProduction|UpdateProduction|RestartProduction|SetSetting|ApplyWith|Ens\.Director'   # invariant [HEAD=0 EXPECT==0 GUARD MUTATION: a director or production-changing call added to the guard]</automated>
    <automated>grep -v '^ *///' src/BasketRisk/Test/LotServiceTest.cls | grep -cF '%Save('   # invariant [HEAD=1 EXPECT==1 GUARD MUTATION: a save added to ReplayState or OnBeforeAllTests]</automated>
    <automated>awk '/^Method TestReplayGuard\(\)/{skip=1} skip&&/^}/{skip=0;next} !skip' src/BasketRisk/Test/LotServiceTest.cls | grep -v '^ *///' | grep -cF '$$$Assert'   # invariant [HEAD=210 EXPECT==210 GUARD MUTATION: an existing assertion removed or moved]</automated>
    <automated>d=$(git diff -U0 260bff1 -- src/BasketRisk/Test/LotServiceTest.cls) && printf '%s\n' "$d" | grep '^-[^-]' | grep -vc '^-///'   # only comment lines removed [HEAD=0 EXPECT==0 GUARD MUTATION: an existing code line of LotServiceTest edited or deleted]</automated>
    <automated>n=$(git show --name-only --format= HEAD) && printf '%s\n' "$n"   # run right after the commit; EXPECT exactly src/BasketRisk/Test/LotServiceTest.cls</automated>
  </verify>
  <done>
- scripts/compile.sh ends with `@@COMPILE-ERRORS=0`.
- run_tests.sh for LotServiceTest LotApiTest LotRuleTest ZoneTest exits 0 with "All PASSED" and the four classes named. If the guard refused because the board is advancing, the refusal lines are reported verbatim, nothing was bypassed, and the production and the board were left alone.
- The read-only probe prints @@GUARD-STATE ok=1 with 0/1 values, and @@GUARD-REFUSAL with the full message (cause plus both ways forward).
- check_lots.sh prints `CHECK-LOTS-OK cases=13` before and after.
- All grep gates meet their EXPECT values.
- One `test(04)` commit containing only src/BasketRisk/Test/LotServiceTest.cls.
  </done>
</task>

<task type="auto">
  <name>Task 2: Mark WR-05 fixed in the Phase 4 review disposition (mirror 842ddcd)</name>
  <files>.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md</files>
  <action>
Mirror commit 842ddcd (run `git show 842ddcd` for the shape). Make exactly three line changes, all with Edit (scoped), never Write.

(1) Frontmatter list, the WR-05 entry (id WR-05, title "Tests change live tables inside transactions that other processes can read, while the production may be running"): change its `    disposition: open` line to `    disposition: fixed`. Change only that entry's line, not another finding's.

(2) The frontmatter `open:` line: expected 21 -> 20.
- Another session may have changed this file since planning. In that case set `open:` to the number of frontmatter entries still `disposition: open` after change (1), and report the value you found.
- `total: 37` and `recorded:` stay unchanged.

(3) Table row: replace `| WR-05 | warning | open | - |` with the row below, as one line, with no pipe character inside the Source cell:

| WR-05 | warning | fixed | Mitigated on 2026-12-10 by quick task 261210-qjg with a refuse-to-run guard, not a private copy (author's option (c): the Lot code names the live tables in fixed SQL, so a copy would need production changes). `LotServiceTest.OnBeforeAllTests` fails the class before any live row is changed while `BasketRisk.Humidity.Service` is enabled in the running SCO production and its humidity board is not complete, the review's fallback. The message names the cause and the two ways forward (wait for the board to be complete or disable the Service). The guard only reads the production and the board and never stops or reconfigures them. `TestReplayGuard` covers both outcomes and the fail-closed inputs. No production code, README or docs changed. |

Before committing, inspect `git diff -U0 -- .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md`. It must show exactly the three -/+ pairs above. Then:
- `git add .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md` only, by path;
- check that `git diff --cached --name-only` prints only that path;
- commit with the message "docs(04): mark WR-05 fixed in the review disposition", ending with the attribution line from the session's system reminder.

README.md, docs/ and every other .planning file are not touched by this task.
  </action>
  <verify>
    <automated>s=$(git diff --numstat -- .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md) && printf '%s\n' "$s" | awk 'NF{s+=$1+$2} END{print s+0}'   # before commit: 3 insertions + 3 deletions, the shape of 842ddcd [HEAD=0 EXPECT==6]</automated>
    <automated>awk '/- id: WR-05/{getline; getline; print; exit}' .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md | grep -c 'disposition: fixed'   # [HEAD=0 EXPECT==1]</automated>
    <automated>grep -c '^open: 20$' .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md   # [HEAD=0 EXPECT==1] (if another session changed the count first, expect the found value minus one)</automated>
    <automated>f=.planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md; n=$(awk 'NR==1{next} /^---$/{exit} /disposition: open/{c++} END{print c+0}' $f); grep -c "^open: $n$" $f   # open equals the number of open entries [HEAD=1 EXPECT==1 GUARD MUTATION: open not decremented, or another entry flipped]</automated>
    <automated>grep -c '^| WR-05 | warning | fixed | .*261210-qjg.*refuse-to-run guard, not a private copy' .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md   # [HEAD=0 EXPECT==1]</automated>
    <automated>grep -c '^| WR-05 | warning | open | - |$' .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md   # [HEAD=1 EXPECT==0]</automated>
    <automated>grep -c '^total: 37$' .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md   # invariant [HEAD=1 EXPECT==1 GUARD MUTATION: total edited]</automated>
    <automated>n=$(git show --name-only --format= HEAD) && printf '%s\n' "$n"   # right after the commit: EXPECT exactly .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md</automated>
  </verify>
  <done>
- WR-05 is `fixed` in the frontmatter list, and `open:` equals the number of open entries (20 when nothing else changed).
- The table row names 261210-qjg and the refuse-to-run guard, not a private copy.
- The diff is exactly 3 insertions and 3 deletions.
- One `docs(04)` commit containing only this file.
  </done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| Test process -> live SC_Data tables | LotServiceTest changes live rows inside transactions. Other processes read at READ UNCOMMITTED, among them the humidity Process and Operation, the REST Lot API, and check scripts |
| Test process -> production configuration and board row | The guard reads Ens.Config.Production and BasketRisk_Humidity.BoardState. It must never write either |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-qjg-01 | Tampering | LotServiceTest transactions under a moving replay (WR-05) | medium | mitigate | OnBeforeAllTests runs ReplayState then ReplayGuard before Clean and before any test method. It refuses while BasketRisk.Humidity.Service is enabled in the running production and its board is not complete, so no live row changes while the replay can send hours to the Process and Operation |
| T-qjg-02 | Denial of Service | the guard itself | high | mitigate | Read-only accessors only (IsRunning, %OpenId + FindItemByConfigName + Enabled, BoardState.Read). Gates: no director or production-changing call in non-comment lines [EXPECT=0], %Save count unchanged [EXPECT=1]. The plan forbids stopping, disabling or reconfiguring anything, even when the guard refuses |
| T-qjg-03 | Repudiation | a refusal that hides that the tests did not run | medium | mitigate | The refusal is an error status. %UnitTest logs it as a failed OnBeforeAllTests state, the output shows FAILED and the message, and run_tests.sh exits 1. Read errors and unknown inputs refuse (fail closed). TestReplayGuard asserts every outcome |
| T-qjg-04 | Tampering | readers outside the review's condition: a live-mode sample on a complete board, run_eval.sh's EvalTest items, check scripts, the REST Lot API | low | accept | The author chose the review's fallback condition (option (c)). Widening it would invent a state definition (CLAUDE.md). In the default replay mode a complete board sends nothing more. The class header keeps the "no check script runs" instruction for the rest |
| T-qjg-SC | Tampering | npm/pip/cargo installs | high | accept | No package is installed by this plan |
</threat_model>

<verification>
- Recorded before the edit and after the run: `bash scripts/check_lots.sh` last line, both `CHECK-LOTS-OK cases=13`.
- `bash scripts/compile.sh` ends `@@COMPILE-ERRORS=0`.
- `bash scripts/run_tests.sh LotServiceTest LotApiTest LotRuleTest ZoneTest`: exit 0, All PASSED, four classes named. If the guard refuses because the board is advancing, the refusal is reported verbatim and nothing is bypassed or reconfigured.
- The read-only probe shows the live state the guard reads, and the full refusal message.
- `git show --name-only` of the two commits lists only src/BasketRisk/Test/LotServiceTest.cls and .planning/phases/04-lot-api/04-REVIEW-DISPOSITION.md. No file under src/BasketRisk/Lot, src/BasketRisk/API, src/BasketRiskFront, src/BasketRisk/Humidity or src/BasketRisk/Issue changes, and README.md and docs/ are untouched.
</verification>

<success_criteria>
- WR-05 is mitigated in the test only, by the review's fallback: LotServiceTest refuses to run, with a readable message, while the humidity Service is enabled and its board is not complete. It never stops or reconfigures the production.
- The existing assertions and every existing test outcome are unchanged. TestReplayGuard covers the decision.
- The Lot API answers are unchanged (check_lots before = after = `CHECK-LOTS-OK cases=13`).
- The review disposition shows WR-05 fixed by 261210-qjg. Two commits, each with only its named file.
</success_criteria>

<output>
Create `.planning/quick/261210-qjg-wr-05-fix-lotservicetest-works-on-a-priv/261210-qjg-SUMMARY.md` when done. Include:
- the CHECK-LOTS BEFORE and AFTER lines;
- the final `@@COMPILE-ERRORS=` line;
- the run_tests.sh result lines and exit code for the four classes;
- the two @@GUARD probe lines;
- the two commit hashes;
- the `open:` value found before the edit, if it was not 21.
State plainly whether the guard allowed or refused the run. If it refused, include the refusal text and say that the board was advancing.
</output>
