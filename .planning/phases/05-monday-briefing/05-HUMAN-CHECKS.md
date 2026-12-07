# Phase 5 human checks: Monday briefing in a real browser

Results reported by the author on 2026-12-07. Only what the author said is recorded here.

## Confirmed by the author

These were reported on the page as it was before the card 3 fix (`6c9377d`).

| Check | Result |
|---|---|
| The browser password dialog appeared and the signed-in page loaded ("caixa de senha ok"); closes WINDOWS entry 7 | OK |
| The Basket Risk Board table fits the screen | OK |
| Each of the 4 cards filters or orders the board and shows its line | OK |
| A basket row expands and collapses | OK |
| `Refresh briefing` reloads without error | OK |

## Defect reported by the author

"corrigir o card": in a 1920px wide window, with the four cards side by side, the top-items table of the
`Expiring stock` card did not fit. It had a horizontal scrollbar, the second column header was cut and the unit
numbers were not visible.

Fixed in `6c9377d` (`web/index.html`, layout only): inside the card each item has its own full-width row, with its
units and earliest expiry date under it. Headings, values and the detail panel table are unchanged.

The author confirmed the fixed card on the live page on 2026-12-07 ("card ok").

Machine evidence (2026-12-07, not a human check): the Chrome already installed on the Windows host, headless, with
the page fed from `data/briefing-expected.json` instead of the server.

- Before the fix, viewport 1920: card 288px, table area 252px, table 488px (the reported defect reproduced).
- After the fix, viewports 1920, 1280, 1024, 1023, 800, 640, 639, 360 and 320: the card table is as wide as its
  area, no text outside it, no word split; the page has no horizontal scroll.
- Screenshots at 1920 and 1024 show names, codes, units and dates inside the card.
- `setup_briefing.sh`: `SETUP-BRIEFING-OK ... page=70043`; `check_briefing.sh`: `CHECK-BRIEFING-OK`, nine checks;
  `test_preview_briefing.py`: 14 tests OK; `node --check` on the inline script passed.

## Still unchecked by a human

- The error states of the preview (`scripts/preview_briefing.py`).
- The reflow in a narrow window.
- A screen reader.
- Open the committed `powerbi/basket-risk-board.pbit` (commit `da26595`) once in Power BI Desktop. The cached
  visual queries and `SecurityBindings` were removed from the author's export after the author last opened a
  template, so this exact file has not been opened (05-13-SUMMARY.md).

## Reported by the author on 2026-12-07, after verification

- The committed `powerbi/basket-risk-board.pbit` opens in Power BI Desktop; clicking a supplier filters and clicking again clears.
- Two basket rows, including `Peppermint Lovers Basket`, with `Refresh briefing`: works.
- Keyboard use: works. A screen reader was not tested.
- Narrow window: screenshots sent; cards reflow to 2 columns and to 1; below 640px the board is cramped and the detail summary sentence is cut off. No decision yet on whether to accept this.
