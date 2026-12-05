---
phase: 04-lot-api
reviewed: 2026-12-05T17:04:46Z
depth: standard
files_reviewed: 1
files_reviewed_list:
  - README.md
findings:
  critical: 0
  warning: 1
  info: 2
  total: 3
  necessity: 0
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-05T17:04:46Z
**Depth:** standard
**Files Reviewed:** 1
**Status:** issues_found

## Summary

The only change to `README.md` since `bb7bfe2` is one sentence of the "A clock set back" bullet (`README.md:172`, plan 04-31, gap G-04-38). The whole file was read, and its Lot API and humidity board statements were compared with the source they describe (`Humidity.Service`, `BoardState`, `Weather`, `Exposure`, `Impact`, `Issue.Operation`, `Lot.Stock`, `Lot.Next`, `Lot.Packable`, `API.Lots`, `Setup.Production`, `Setup.WebApp`, `scripts/check_lots.sh`).

**Verdict on IN-19, by reading: closed.** The new sentence is word for word the text proposed under IN-19. It no longer states a fixed order between the last sent hour and `lastHour`, and its example (later after an answered run whose next answer is lost or not evaluated) agrees with `Service.cls:234`, `Service.cls:242-252` and `Service.cls:261-268`. The rest of the bullet agrees with the clock guard at `Service.cls:156-161`. No blocker was found.

Three findings follow: one new warning about a board state the README rules do not cover (WR-12), one carried item (IN-07) and one new accuracy item about the answer key (IN-21). New findings take ids not yet used in the disposition ledger.

Known and still present, not counted again here:

- Phase 3 review WR-06, recorded as open in the Phase 3 ledger and listed under "Deferred Ideas" in `04-CONTEXT.md` ("before packaging"). The "Check" block (`README.md:104-109`) uses `--wait 1200` while "Start" leaves `CallInterval` at 30 s, and it clears `ReplayUntil` without restoring it. Anyone who runs it as written also leaves the demo board that "Try it" and `check_lots.sh` (`README.md:183`, `README.md:254`) need.
- Clean-clone gaps owned by Phase 6 (PKG-01 to PKG-04): `README.md:11` names only Docker and git although the scripts also call `python3` and `flock` on the host, and the file does not say how to load the CrunchCo data or handle a fresh container.

Open ledger items about files outside this scope (WR-11, IN-01 to IN-06, IN-10 to IN-14, IN-16 to IN-18, IN-20) were not re-reviewed and stay in the ledger.

Checks run: `scripts/check_openapi.py` (`OPENAPI-KEYS-OK cases=13`); the "Try it" outputs for PART004 and PROD002, the 13 / 11 / 2 case split and the demo peak figures of `README.md:37` were compared with `data/lot-expected.json` and `data/humidity-expected.json` and agree. Nothing was run against IRIS, `check_lots.sh` and the ObjectScript tests were not run, and no file other than this report was changed.

## Narrative Findings (AI reviewer)

## Warnings

### WR-12: A disabled or stopped humidity Service leaves the board `complete: true`, and the README rules do not say so

**File:** `README.md:167-175` (behaviour in `src/BasketRisk/Humidity/Service.cls:129-144`, `src/BasketRisk/Lot/Stock.cls:37`)

**Issue:** The board row is written only by the Service when it starts (`OnInit`) and during its cycles. The class has no `OnTearDown`, and `Stock.Context` returns the saved row without asking whether the host is enabled or running. So when a live board is complete and the Service is then disabled (`Setup.Production.Enable(0)`, `Setup/Production.cls:234`, or the Portal) or the production is stopped while IRIS keeps serving the API, both endpoints keep answering `complete: true` for as long as the host stays down. No weather is read in that time, so a zone that turns humid gets no issue and its soft lots read as good, with a `summary` that carries no warning.

The README lists the ways the board stays or turns incomplete, and says that a weather outage alone keeps the last saved value (`README.md:171`). It says nothing about a pipeline that is not running. A reader can take `complete: true` to mean that humidity is being watched. The only clue is an old `lastHour`. This was established by reading; no host was stopped to reproduce it.

**Fix:** The choice is the author's. The text-only option is one sentence under "Humidity board":

```markdown
  - **A Service that is not running.** A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, `complete: true` included, until the next start; check `lastHour` to see how old it is.
```

The code option is to save the board incomplete when the host stops. It would not cover a killed job, and it would also mark a finished replay board incomplete, so it may be limited to live mode:

```objectscript
Method OnTearDown() As %Status
{
    if ..WeatherMode()="live" do ..LogBoardError(..SaveBoard("",0))
    quit $$$OK
}
```

## Info

### IN-07: In live mode the API date and the pipeline date differ, and the Service comment says otherwise

**File:** `README.md:164`, `src/BasketRisk/Humidity/Service.cls:8-9`, `Service.cls:209`

**Issue:** Still present. `README.md:164` says that today is the `Today` setting, which holds for the Lot API. In live mode the pipeline takes the business date of each sample from the real UTC hour (`Service.cls:209`), so the issues and the lot answers can use different dates. The README does not say so, and the Service comment says "Today stays the business date of every sample either way".

**Fix:** With the author's agreement, add to the "Today" rule: "In live mode the humidity pipeline dates each sample by the real UTC hour, so set `Today` to the current date for both to agree." Limit the Service comment sentence to replay.

### IN-21: The README says the answer key was written before the lot code, but the committed file was regenerated after it

**File:** `README.md:252`

**Issue:** "The 13 lot queries and their expected answers are in `data/lot-expected.json`, written by `scripts/lot_oracle.py` from a raw table dump before the lot code existed." The first version (`4f1677a`) does precede the lot code. The file in the repository is the one of `2d6ce3a`, regenerated after the two lot endpoints were committed (`ed418ac`, `4bd97de`) to add `humidityBoard` to the bodies and the states, and before the answers exposed that field (`6eb2b74`). The regeneration diff adds the board fields only, so the independence of the expected lots and counts holds, but the sentence claims more than the history shows. It is evaluation evidence that judges can check against the log.

**Fix:** "... written by `scripts/lot_oracle.py` from a raw table dump. The expected lots and counts were first committed before the lot code existed; the `humidityBoard` fields were added later by regenerating the file with the same script, before the answers carried them."

---

_Reviewed: 2026-12-05T17:04:46Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
