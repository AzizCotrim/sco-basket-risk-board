---
phase: 04-lot-api
reviewed: 2026-12-05T20:49:22Z
depth: standard
files_reviewed: 1
files_reviewed_list:
  - README.md
findings:
  critical: 0
  warning: 1
  info: 1
  total: 2
  necessity: 0
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-12-05T20:49:22Z
**Depth:** standard
**Files Reviewed:** 1
**Status:** issues_found

## Summary

Since `a7478c0`, `README.md` changed in two places (plan 04-32): the new sub-bullet "A Service that is not running" (`README.md:172`) and the first sentences of the "Check" paragraph (`README.md:253`). The whole file was read. Both changes were compared with `Humidity.Service`, `Humidity.BoardState`, `Lot.Stock`, `Setup.Production`, `scripts/lot_oracle.py` and the git history.

**WR-12: closed.** The README now covers a pipeline that is not running. The statement that the board keeps its last saved value holds in the source: only the Service writes the board row (`Service.cls:294-303`), `src` has no `OnTearDown`, `Lot.Stock.Context` returns the saved row without looking at the host (`Stock.cls:37-40`), and the next start saves the board incomplete (`Service.cls:134`). The closing advice of the same sentence, "check `lastHour` to see how old it is", does not work in replay mode, which is the default. That is a separate new finding, WR-13.

**IN-21: closed.** The history supports each part of the new text:

- `4f1677a` is the first commit of `data/lot-expected.json`, with 13 cases and no board field. It is an ancestor of the lot code; `ed418ac` and `4bd97de` are the commits that first add `src/BasketRisk/Lot` and `src/BasketRisk/API`.
- `2d6ce3a` regenerated the file after both. The key at `HEAD` equals the `2d6ce3a` key, and equals the `4f1677a` key once `humidityBoard` is removed from the case bodies and `board` from the states. The expected lots and counts have not changed.
- "The same script" is `scripts/lot_oracle.py`, which `e48ca17` had edited just before. That edit adds the board fields and the incomplete-board summary text and changes no lot or count rule.
- `2d6ce3a` precedes `6eb2b74`. At `2d6ce3a` nothing under `src/BasketRisk/Lot` or `src/BasketRisk/API` mentions `humidityBoard`.

No blocker was found. Two findings follow: the new WR-13 and the carried IN-07. No necessity finding.

Known and still present, not counted again here:

- Phase 3 review WR-06, listed as deferred to "before packaging". The "Check" block (`README.md:104-109`) uses `--wait 1200` while "Start" leaves `CallInterval` at 30 s, and it clears `ReplayUntil` without restoring it, which leaves the board that "Try it" and `check_lots.sh` (`README.md:184`, `README.md:255`) do not expect.
- Clean-clone gaps owned by Phase 6: `README.md:11` names only Docker and git although the scripts also call `python3` on the host, and the file does not say how to load the CrunchCo data.
- `docs/openapi.json` does not mention a Service that is not running. The author chose no OpenAPI change for WR-12.

Open ledger items about files outside this scope were not re-reviewed and stay in the ledger.

Checks run: `git log`, ancestry and diff checks on the answer key, the oracle and the lot code; a read-only comparison of the three versions of the key; a search of `src` for `OnTearDown`. Nothing was run against IRIS, no test or check script was run, and no project file other than this report was changed.

## Narrative Findings (AI reviewer)

## Warnings

### WR-13: In replay mode `lastHour` cannot show how old the board is, so the advice for a stopped Service does not work

**File:** `README.md:172` (behaviour in `src/BasketRisk/Humidity/Service.cls:149-152`, `Service.cls:186-193`, `Service.cls:261-268`)

**Issue:** The new sub-bullet applies to both modes and ends with "check `lastHour` to see how old it is". `lastHour` is the hour of the weather sample, not the time the row was saved. In replay, the default, it is a replayed hour. Once the replay is complete, `OnProcessInput` returns at `Service.cls:152` in every cycle; only an owed save can still be written (`Service.cls:149`). A healthy running Service and a Service disabled afterwards therefore both answer `complete: true` with `lastHour: "2026-11-26T17:00"`, indefinitely. That is the demo board of "Try it" (`README.md:208`, `README.md:220`).

A reader who follows the advice learns nothing about whether the pipeline is running. Compared with `Today` (2026-12-11), the healthy demo board even looks two weeks old. The advice holds in live mode, where `lastHour` is the real UTC hour of the last evaluated sample. The sentence repeats the text proposed under WR-12, so the error comes from that proposal.

**Fix:** The wording is the author's choice. A text-only correction that limits the advice to live mode and names an existing check for the host:

```markdown
  - **A Service that is not running.** A disabled or stopped humidity Service saves nothing, so the board keeps its last saved value, `complete: true` included, until the next start. In live mode `lastHour` shows how old that value is. In replay `lastHour` is a replayed hour, and a finished replay shows the same value whether the Service runs or not, so check the host with `BasketRisk.Setup.Production.Status()` (the `@@JOB` and `@@RUNNING` lines).
```

## Info

### IN-07: In live mode the API date and the pipeline date differ, and the Service comment says otherwise

**File:** `README.md:164`, `src/BasketRisk/Humidity/Service.cls:8-9`, `Service.cls:209`

**Issue:** Carried, still present. `README.md:164` says that today is the `Today` setting, which holds for the Lot API. In live mode the pipeline takes the business date of each sample from the real UTC hour (`Service.cls:209`), so the issues and the lot answers can use different dates. The README does not say so, and the Service comment says "Today stays the business date of every sample either way".

**Fix:** With the author's agreement, add to the "Today" rule: "In live mode the humidity pipeline dates each sample by the real UTC hour, so set `Today` to the current date for both to agree." Limit the Service comment sentence to replay.

---

_Reviewed: 2026-12-05T20:49:22Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
