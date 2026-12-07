# Phase 5 — UI Review

**Audited:** 2026-12-07
**Baseline:** 05-UI-SPEC.md (approved)
**Screenshots:** captured. Source: `web/index.html` with the fixtures of `scripts/preview_briefing.py` (answer key, not live IRIS), headless Chrome on the Windows host. Widths 1440, 768 and 375 (768 and 375 inside an iframe). Stored in the session scratchpad only, so they are temporary. The Power BI page was judged from the two committed screenshots.
**Interaction captures:** off (`interaction_capture: false`). Separately from that feature, a temporary scratchpad harness injected scripted clicks to capture card selection and row expansion. Hover, real keyboard tabbing and screen reader behaviour were not tested.

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 3/4 | Page copy follows the contract; Power BI shows raw values, mixed date formats and Portuguese UI chrome |
| 2. Visuals | 2/4 | Board starts at y=1167 at 1440 wide; tall, mostly empty cards; unusable board layout at 375 |
| 3. Color | 3/4 | Tokens match and there is no green; red is repeated so often that it stops ranking anything |
| 4. Typography | 3/4 | Nested table headers render at 400 instead of 600; some `strong` text renders at 700 |
| 5. Spacing | 3/4 | Default paragraph margins leak outside cards and row detail |
| 6. Experience Design | 3/4 | State handling is strong; narrow-width reading and card-to-board feedback are weak |

**Overall: 17/24**

No BLOCKER was found on desktop. All findings below are WARNING. In the preview states captured (`unavailable`, `nodata`, `unreadable`, `incomplete`, `fail`), no failure was shown as zero or as good. Under D-38, none of these findings is a code error on the unsafe side, so they are candidates for Phase 6 polish. That is the author's call.

---

## Top 3 Priority Fixes

1. **Board and row detail below 640px** (`web/index.html:196`, `:208`). The sticky basket column takes about 240 of 325px, so other columns scroll through a strip of about 85px. The expanded detail is as wide as the whole table, and its summary sentence is cut off. Fix: below 640px, limit the first column (for example `width: 40vw; white-space: normal` on `th:first-child`), and make `.detail-box` sticky at `left: 0` with the width of the visible wrapper.
2. **The board is far from the cards that control it.** At 1440 wide the board heading is at y=1167. The Expiring card's mini table makes all four cards about 700px tall, and selecting card 3 or 4 inserts a panel before the board. Fix: stop stretching the cards (`align-items: start` on `.cards`) or tighten the mini table, and consider moving focus or scroll to the board's view line on selection. A layout change here is a choice for the author; D-23 fixes the block order.
3. **Nested table headers lose their weight** (`web/index.html:192`). `tbody th { font-weight: 400 }` also matches the `thead th` of every table inside a detail row, because that row is in the board's `tbody`. Fix: use `tbody > tr > th`.

---

## Detailed Findings

### Pillar 1: Copywriting (3/4)

Checked against the contract and matching: the header lines, card titles, definitions, button labels, view lines, footnotes, banner texts, fix lines and the empty-view copy.

- WARNING: Power BI `status` shows `below`, `watching`, `warning`. The page says `Below watching`, `Watching`, `Warning`.
- WARNING: Power BI `% on time` has no `%` sign. `overdue` and `promised late` show 1/0. Units show two decimals (`430.00`).
- WARNING: Power BI dates differ between visuals: `2026-12-12` in Affected baskets, `Dec 7, 2026` in Late POs.
- WARNING: both committed screenshots show `Filtrar (0)` buttons, in Portuguese, plus editing chrome (selection handles). Retake them in English reading view before submission.
- WARNING: with no data, This week reads `Packable: unavailable. Load the CrunchCo dataset...` (`index.html:436-437`), while every other block says `No data loaded`.
- Minor: the packable sentence is one long run that repeats "if lots held in ... are cleared" five times. The zone order also varies (`STORAGE/DOCK`, `DOCK/STORAGE`). The wording follows the contract and comes from the server.
- Known and already deferred: `within 1 days` (IN-04).

### Pillar 2: Visuals (2/4)

- WARNING: the first screen at 1440 shows the header, This week and the cards, but no basket row. The "Packable today" column, third in the contract's hierarchy, needs a long scroll.
- WARNING: three of the four cards are mostly blank space at 1440, because the Expiring card sets the height.
- WARNING: at 375 the board and row detail are very hard to read (fix 1). The contract's sticky first column is implemented, but with names on one line it crowds out the data.
- WARNING: in the `unreadable` state, every Packable and Held cell of all 8 rows repeats the whole production command. Rows become very tall and the command breaks mid-word. One fix line above the table plus a short `Unavailable` per cell would read better, but the contract asks for the fix line, so changing it needs the author.
- WARNING: with the window at 1040 (content 959px), the board table is 983px wide and scrolls. The contract says tables fit the container from 1024px up.
- WARNING: Power BI Late POs is sorted by full PO UUID, which gives no useful order. Supplier ranking shows a sort arrow on `supplier` although the rows are not alphabetical.
- Minor: an open row is very long (page height goes from 3043 to 5911px). The 7 identical "No lot to use" cells add noise, and `Hide details` is only at the top.
- Good: This week is a clear focal point, KPI values are the only 32px text, and there are no icon-only controls.

### Pillar 3: Color (3/4)

- The tokens at `index.html:11-23` match the contract hex values. The only literal outside them is `#FFFFFF` on button text (`:62`). No green.
- Accent use stays within the reserved list: Refresh fill, selected card, secondary button text and borders, focus ring.
- WARNING: in the default view the same `Warning · 44.4% late` chip (North Pole Confections) repeats in each visible row, next to `Cannot pack today` in the same red. The more urgent packing signal does not stand out. Both uses follow the contract.
- WARNING: disabled buttons use only `opacity: 0.7` (`:68`) and still look blue and clickable in the `unavailable`, `nodata` and `fail` captures. Use a neutral border and text for `:disabled`.

### Pillar 4: Typography (3/4)

- Sizes in use are 14, 16, 20 and 32px, as declared.
- WARNING: headers of the row detail tables render at 400 (`:192`, fix 3). The contract says 600. Visible in the expanded row capture.
- WARNING: `strong` in `noDataNode` (`:385`) and the empty view (`:1628`) has no weight rule, so it uses the browser's bolder weight (700). The contract allows only 400 and 600. Add `strong { font-weight: 600; }`.
- Minor: the units lines on the Late POs card are 14px (`:546`), while the contract gives card supporting lines 16px.
- Minor: `h1` is 20px, the same as block and card titles. This follows the contract.

### Pillar 5: Spacing (3/4)

- The `--xs` to `--xl` tokens match the scale. Buttons are min-height 48px, scroll boxes 384px, radii 8px and 4px.
- WARNING: paragraphs keep browser default margins outside `.card-body`, `.detail-box` and `.message`. This affects the basket lists in the Open issues panel (`:906`), the `No data loaded` blocks under Board and Who to chase, and the empty-view text. The same component is spaced differently inside and outside cards. Add `p { margin: 0 }` with explicit token gaps.
- Minor: the gap from the header to This week is 16px (`:50`); the contract's gap between page blocks is 32px.
- Minor: the This week box has 16px padding (`:146`); the contract lists 24px for block padding.
- Minor: a partial border line stays under the last row of the detail tables, because only `td` borders are removed (`:194`) and the row's `th` keeps its own.
- Minor: `48px` is written literally (`:35`), and `calc(var(--md) - 1px)` (`:129`) compensates for the selected border.

### Pillar 6: Experience Design (3/4)

- Good: loading, unavailable, no data, incomplete, unreadable and whole-request failure states are implemented and render distinctly. Card buttons are disabled when their data is unusable. Row buttons have `aria-expanded`, `aria-controls` and a basket name. Server text is inserted with `textContent`.
- WARNING: selecting a card changes a board that is usually off screen. The only visible response may be the card highlight (or a panel starting below the fold). The live region announces the change, which does not help sighted users.
- WARNING: narrow-width reading (fix 1).
- WARNING (code-derived, already deferred as IN-03): `fetch` has no timeout (`:1855`), so a hung request leaves `Loading…` and a disabled Refresh button.
- Minor (code-derived): the stretched card hit area (`:130`) covers the card text, so figures on an enabled card cannot be selected or copied. The contract asks for the stretched area.
- No destructive actions exist, so no confirmation is needed.

### Not verified

- The live IRIS-served page and real sign-in (the author's confirmation is in 05-HUMAN-CHECKS.md).
- Screen reader behaviour, tab order and focus after Refresh.
- The `notoday`, `empty` and `http401` preview states (not captured).
- The committed `.pbit`, which has not been opened in Power BI Desktop (already listed in 05-HUMAN-CHECKS.md).

Registry audit: skipped, shadcn is not initialized.

---

## Files Audited

- `web/index.html`
- `scripts/preview_briefing.py`
- `powerbi/screenshots/supplier-ranking.png`, `powerbi/screenshots/supplier-selected.png`
- `README.md` (Monday briefing section)
- Phase documents: `05-UI-SPEC.md`, `05-CONTEXT.md`, `05-HUMAN-CHECKS.md`, `05-FIX-signin.md`, `05-REVIEW-DISPOSITION.md`, `deferred-items.md`
- The 13 plans were read by their objective blocks only, and the 13 summaries by filtered excerpts (UI, Power BI and deviation passages), not in full.

## Author disposition

The author accepted the recommendation ("aceito todas", 2026-12-07). No gap round: all findings are deferred to Phase 6.
First in line: retake the Power BI screenshots without `Filtrar (0)`, fix the nested detail table header weight,
and reconsider the distance between cards and board (the block order of D-23 stays unless the author changes it).
