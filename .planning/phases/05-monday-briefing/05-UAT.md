---
status: complete
phase: 05-monday-briefing
source: [05-VERIFICATION.md]
started: 2026-12-07T19:10:00Z
updated: 2026-12-07T21:19:23.126Z
---

## Current Test

[testing complete]

## Tests

### 1. Open the committed powerbi/basket-risk-board.pbit in Power BI Desktop, sign in, import, then click Cocoa Ridge Chocolatiers twice
expected: Four views import; one page titled Which supplier to chase with Business today Dec 11, 2026; the first click filters Late POs and Affected baskets, the second clears; status colours with no green
result: pass
note: Reported by the author on 2026-12-07 (opens, filters and clears).

### 2. Run python3 -I scripts/preview_briefing.py --state STATE and open http://127.0.0.1:8765/index.html for unavailable, incomplete, unreadable, notoday, empty, nodata, http401 and fail (plans 05-07, 05-08, 05-09, 05-11)
expected: A failed block reads Unavailable with its fix line and no number; the supplier column is never 0 percent; notoday keeps card 1; empty shows No baskets affected under card 4; incomplete shows the banner
result: pass
note: empty checked from the author's browser screenshot; the author reported the screenshots of the other states pass ("as imagens passaram"), 2026-12-07.

### 3. Narrow the browser window below 1024px and below 640px (plan 05-04)
expected: Cards reflow to 2x2 and then 1 column; tables scroll inside their own box; the board stays readable
result: pass
note: Accepted as a known limitation: below 640px the board is cramped and the detail summary sentence is cut off, so "stays readable" is only partly met. Improvement deferred to Phase 6. The author accepted the recommendation ("aceito todas", 2026-12-07).

### 4. Open Peppermint Lovers Basket and a second basket, then press Refresh briefing (plan 05-10)
expected: 0 today with No lot to use, held lots in STORAGE and DOCK, late POs with tags, suppliers and stores; both rows stay open after Refresh
result: pass
note: Reported by the author on 2026-12-07.

### 5. Use the page with the keyboard only and with a screen reader
expected: Tab order follows reading order, focus ring visible, the live region announces the view line and unavailable blocks
result: skipped
reason: "Deferred follow-up: 1 P"
note: Author reported keyboard use works ("funciona muito bem", 2026-12-07); screen reader not tested. On 2026-12-07 the author chose to defer it to Phase 6 and to promote it to the backlog.

### 6. Judgment prohibition 05-01: the answer key was never edited or regenerated to match IRIS output
expected: Author confirms. Non-authoritative verdict: held (two key commits only, each before the code it covers; part 1 sections equal to commit 7ee79f2)
result: pass
note: Confirmed by the author. The author accepted the recommendation ("aceito todas", 2026-12-07).

### 7. Judgment prohibition 05-02: no switch to %DB_SC, %All or a login form without asking
expected: Author confirms. Non-authoritative verdict: held (live role holds %DB_SC:R only; the later sign-in change is recorded as author-approved plan B)
result: pass
note: Confirmed by the author. The author accepted the recommendation ("aceito todas", 2026-12-07).

### 8. Judgment prohibition 05-05: This week recommends no action and applies no undecided rule
expected: Author confirms. Non-authoritative verdict: held (sentences equal the key and state figures only; TestNoAdvice passed)
result: pass
note: Confirmed by the author. The author accepted the recommendation ("aceito todas", 2026-12-07).

### 9. Judgment prohibition 05-07: the check sends no wrong password for an existing user and changes nothing
expected: Author confirms. Non-authoritative verdict: held (script read: anonymous and random non-existent user only; GET, SELECT and print calls)
result: pass
note: Confirmed by the author. The author accepted the recommendation ("aceito todas", 2026-12-07).

### 10. Judgment prohibition 05-08: the page never sorts or filters baskets itself
expected: Author confirms. Non-authoritative verdict: held (no sort, filter or reverse call in web/index.html; viewRows prints view.order)
result: pass
note: Confirmed by the author. The author accepted the recommendation ("aceito todas", 2026-12-07).

### 11. Judgment prohibition 05-13: no measure or column in the report recomputes a rule of the views
expected: Author confirms. Non-authoritative verdict: held (only the two colour measures, mapping status to colour)
result: pass
note: Confirmed by the author. The author accepted the recommendation ("aceito todas", 2026-12-07).

### 12. Test-tier prohibitions with no complete wired enforcement: 05-04 (tests never change the real KPI), 05-10 (no link leaves the row detail), 05-12 (views and procedures only read), 05-13 (no data inside the .pbit)
expected: Author accepts the one-off inspection of each, or asks for a repository check (Phase 6). Inspection result in this pass: all four held
result: pass
note: The one-off inspection is accepted; a repository check may be added in Phase 6. The author accepted the recommendation ("aceito todas", 2026-12-07).

## Summary

total: 12
passed: 11
issues: 0
pending: 0
skipped: 1
blocked: 0

## Gaps

## Deferred Follow-Ups

- test: 5
  idea: "1 P - test the briefing page with a screen reader in Phase 6 (view line and unavailable blocks announced)"
  deferred_at: 2026-12-07
