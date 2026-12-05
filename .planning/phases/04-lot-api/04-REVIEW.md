---
phase: 04-lot-api
reviewed: 2026-12-05T21:27:45Z
depth: standard
files_reviewed: 1
files_reviewed_list:
  - README.md
findings:
  critical: 0
  warning: 0
  info: 3
  total: 3
  necessity: 0
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-05T21:27:45Z
**Depth:** standard
**Files Reviewed:** 1
**Status:** issues_found

## Summary

Since the previous review, `README.md` changed in one line (plan 04-33, commit `56f152c`): the sub-bullet "A Service that is not running" (`README.md:172`). The whole file was read again, and its statements about the Lot API, the humidity board, the settings and the checks were compared with `Humidity.Service`, `Humidity.BoardState`, `Lot.Stock`, `Lot.Next`, `Lot.Packable`, `API.Lots`, `Setup.WebApp`, `Setup.Production`, `Issue.Operation`, the scripts, the answer keys and the BOM CSV.

**WR-13: closed.** The new text matches the source:

- Only the Service writes the board row (`Service.cls:296`, `Service.cls:302`), so a Service that does not run leaves the last saved value.
- In replay, a finished run returns at `Service.cls:152` in every cycle (an owed save apart, `Service.cls:149`), so `lastHour` is the same with or without a running Service.
- `Production.Status()` prints the `@@JOB` lines, with `enabled=` and `jobs=` for each of the three hosts (`Production.cls:312-313`), and `@@RUNNING` (`Production.cls:318`). A disabled host or a stopped production is visible there.
- In live mode `lastHour` is the UTC hour of the last evaluated sample (`Service.cls:155`, `Service.cls:268`). The text does not say that it is UTC, see IN-22.

The demo values in "Try it" (lot, skipped lots, packable summary, counts, board) match `data/lot-expected.json`. The peaks in "Humidity pipeline" match `data/humidity-expected.json`. "13 cases, 11 over REST" matches the key, and "PART016 is a component of all 8 baskets" matches `dataset/BOM.csv`.

No blocker and no warning was found. Three info items follow: the carried IN-07 and two new text items, IN-22 and IN-23. No necessity finding.

Known and still present, not counted again here:

- Phase 3 review WR-06, listed as deferred to "before packaging". The "Check" block (`README.md:104-109`) uses `--wait 1200` while "Start" leaves `CallInterval` at 30 s, and it clears `ReplayUntil` without restoring it, which leaves a board that "Try it" and `check_lots.sh` (`README.md:184`, `README.md:255`) do not expect.
- Clean-clone gaps owned by Phase 6: `README.md:11` names only Docker and git although the scripts also need `python3` on the host (and `scripts/compile.sh` and `scripts/setup_zones.sh` need `flock`), and the file does not say how to load the CrunchCo data. The opening that `CLAUDE.md` requires (tagline, TL;DR, "For judges: two minutes", criteria table, Bonus Table) is a Phase 6 success criterion.
- `docs/openapi.json` does not mention a Service that is not running. The author chose no OpenAPI change for WR-12.

Open ledger items about files outside this scope were not re-reviewed and stay in the ledger.

Checks run: `git diff` and `git log` from the diff base; a read-only comparison of the README values with the answer keys and the BOM CSV. Nothing was run against IRIS, no test or check script was run, and no project file other than this report was changed.

## Narrative Findings (AI reviewer)

## Info

### IN-07: In live mode the API date and the pipeline date differ, and the Service comment says otherwise

**File:** `README.md:164`, `src/BasketRisk/Humidity/Service.cls:8-9`, `Service.cls:209`

**Issue:** Carried, still present. `README.md:164` says that today is the `Today` setting, which holds for the Lot API. In live mode the pipeline takes the business date of each sample from the real UTC hour (`Service.cls:209`), so the issues and the lot answers can use different dates. The README does not say so. The Service comment "Today stays the business date of every sample either way" sits in the replay paragraph, but it can be read as covering both modes.

**Fix:** With the author's agreement, add to the "Today" rule: "In live mode the humidity pipeline dates each sample by the real UTC hour, so set `Today` to the current date for both to agree." Say "every replay sample" in the Service comment.

### IN-22: The README does not say that `lastHour` is UTC, although it now tells the reader to judge the age of the board by it

**File:** `README.md:167`, `README.md:172`

**Issue:** `humidityBoard.lastHour` is printed without a zone suffix (`"2026-11-26T17:00"`, `README.md:207`), and neither its definition (`README.md:167`) nor the "A Service that is not running" sub-bullet says that it is UTC. In live mode it comes from `Weather.CurrentHourUtc()`. `docs/openapi.json` says UTC, and the README says UTC for `ReplayUntil` and for the poll hours, but not for this field. A reader who compares it with a local clock misjudges the age by the UTC offset. West of Greenwich, a stopped Service then looks more recent than it is.

**Fix:** Text only, at `README.md:167`: "... and `lastHour`, the last hour the humidity pipeline evaluated (UTC, written without a zone suffix; `null` when it never ran)."

### IN-23: The README suggests that `issueData` lists the affected orders of each basket, but it holds only their number

**File:** `README.md:133` (behaviour in `src/BasketRisk/Issue/Operation.cls:181`, `Operation.cls:193-208`)

**Issue:** The sentence says that `issueData` holds "each basket with its affected orders and each store with its order count and earliest requested date". Each basket row is `[id, orders]`, where `orders` is a number (`Pairs` pushes it with type `number`). No order id is stored in the issue. The full order list comes only from `BasketRisk.Humidity.Impact.Chain`.

**Fix:** Text only: "each basket with its number of affected orders".

---

_Reviewed: 2026-12-05T21:27:45Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
