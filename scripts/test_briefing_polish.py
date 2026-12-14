#!/usr/bin/env python3
"""Static checks of the briefing polish (06-UI-SPEC.md, rules R1 to R17) on web/index.html.

The polish is CSS plus one class name added by the script: no word, figure, order, filter, request or
aria attribute of the page changes. The script and the markup are compared with the page of commit
ee47da6, the last one before the polish. The measured criteria are in scripts/briefing_layout_check.py.
The author changed the display name on 2026-12-14, so the markup may differ by the three headings of RENAMED.
The author's exception of 2026-12-14 (quick 261214-ont) adds "Play the week": the markup may also differ by the
header actions of HEADER_ACTIONS and the history section of HISTORY_MARKUP, and the script by one marked region.
scripts/test_briefing_history.py holds the rules of all three.

Usage: python3 -I scripts/test_briefing_polish.py
"""
import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PAGE = ROOT / "web" / "index.html"
BASE_COMMIT = "ee47da6"

WIDE = "(min-width: 1200px)"
MIDDLE = "(min-width: 640px) and (max-width: 1199px)"
PHONE = "(max-width: 639px)"

SIDES = {"padding-left": "var(--sm)", "padding-right": "var(--sm)"}

# rule id -> (media query or None, selector, declarations)
RULES = {
    # R1 as the author changed it on 2026-12-08: the cards of one row have the same height
    "R1": [(None, ".cards", {"align-items": "stretch"})],
    "R2": [(WIDE, ".cards", {"grid-template-columns": "minmax(0,1fr) minmax(0,1fr) minmax(0,1.5fr) minmax(0,1fr)"})],
    "R3": [(None, ".card-table th, .card-table td", {"padding": "var(--xs) var(--sm)"}),
           (None, ".card-table th .code", {"display": "inline", "margin-left": "var(--xs)"}),
           (None, ".card-table tr:first-child > th", {"padding-bottom": "0", "border-bottom": "0"}),
           (None, ".card-table tr + tr > th, .card-table tr + tr > td", {"padding-top": "0"})],
    "R4": [(None, "tbody > tr > th", {"font-weight": "400"})],
    "R5": [(None, "strong", {"font-weight": "600"})],
    "R6": [(None, "button:disabled, .card button.card-button:disabled",
            {"color": "var(--text-muted)", "background": "var(--neutral-bg)", "border-color": "var(--border)",
             "opacity": "1", "cursor": "default"})],
    "R7": [(None, "p", {"margin": "0"}),
           (None, "td p + p", {"margin-top": "var(--xs)"}),
           (None, ".table-wrap + .blocked", {"margin-top": "var(--sm)"})],
    "R8": [(None, ":root", {"--2xl": "48px"}),
           (None, "body", {"padding": "0 var(--lg) var(--2xl) var(--lg)"}),
           (None, "header.top", {"padding": "var(--lg) 0 var(--xl) 0"}),
           (None, ".week", {"padding": "var(--lg)"})],
    "R9": [(PHONE, ".detail-box table.components", {"min-width": "720px"})],
    "R10": [(None, "tbody > tr:last-child > th, tbody > tr:last-child > td", {"border-bottom": "0"})],
    "R11": [(MIDDLE, "#board th, #board td", SIDES)],
    "R12": [(PHONE, "body", {"padding-left": "var(--md)", "padding-right": "var(--md)"})],
    "R13": [(PHONE, "table:not(.card-table) th, table:not(.card-table) td", SIDES)],
    "R14": [(PHONE, "table:not(.card-table) tr > th:first-child",
             {"width": "128px", "min-width": "128px", "max-width": "128px", "white-space": "normal",
              "overflow-wrap": "anywhere"})],
    "R15": [(PHONE, "#board button.detail-button", {"width": "100%", "padding": "0 var(--xs)"})],
    "R16": [(PHONE, "#board > .table-wrap > table", {"min-width": "960px"})],
    "R17": [(PHONE, "#board > .table-wrap", {"container-type": "inline-size"}),
            (PHONE, "#board tr.detail-row > td", SIDES),
            (PHONE, ".detail-box", {"position": "sticky", "left": "var(--sm)",
                                    "width": "calc(100cqw - 2 * var(--sm))", "min-width": "0"})],
}

# the one script change (R9): the table of "Components and lots to use" gets the class components
COMPONENTS_TABLE = ('detailTable([["Item", ""], ["Per basket", "num"], ["Good stock", "num"], ["Held", "num"], '
                    '["Max baskets", "num"], ["Lots to use", ""]], rows, false);\n')
BEFORE = "    return " + COMPONENTS_TABLE
AFTER = ("    var wrap = " + COMPONENTS_TABLE +
         '    wrap.firstChild.classList.add("components");\n'
         "    return wrap;\n")


# the display name in the markup, as ee47da6 has it and as the page has it
RENAMED = (
    ("<title>Basket Risk Board</title>", "<title>Basket Radar</title>"),
    ("<h1>Basket Risk Board</h1>", "<h1>Basket Radar</h1>"),
    ('<h2 id="h-board">Basket Risk Board</h2>', '<h2 id="h-board">Basket Radar</h2>'),
)

# "Play the week" (quick 261214-ont): the marked script region and the line it stands before; the header line of
# the Refresh button and what takes its place; the section of the markup and the line that section stands before
HISTORY_START = "  /* ---------- humidity history (quick 261214-ont) ---------- */\n"
HISTORY_END = "  /* ---------- end of humidity history ---------- */\n"
REFRESH_LISTENER = '  button.addEventListener("click", load);\n'
CARDS_SECTION = '    <section class="block" aria-labelledby="h-cards">\n'
REFRESH_BUTTON = '    <button type="button" id="refresh">Refresh briefing</button>\n'
HEADER_ACTIONS = """    <div class="header-actions">
      <button type="button" id="refresh">Refresh briefing</button>
      <div class="history-controls">
        <button type="button" id="history-play">Play the week</button>
        <p class="note" id="history-note">Playback of recorded history, not a live calculation.</p>
      </div>
    </div>
"""
HISTORY_MARKUP = """    <section class="block" id="sec-history" aria-labelledby="h-history" hidden>
      <h2 id="h-history">Humidity history</h2>
      <p id="history-status" class="history-status" role="status" hidden></p>
      <div id="history-view" class="history-view" hidden>
        <p id="history-readout" class="history-readout"></p>
        <div id="history-chart"></div>
        <ul class="history-legend">
          <li><span class="history-swatch history-normal" aria-hidden="true"></span>Normal</li>
          <li><span class="history-swatch history-alert" aria-hidden="true"></span>Alert</li>
          <li><span class="history-swatch history-critical" aria-hidden="true"></span>Critical</li>
        </ul>
      </div>
    </section>
"""


def base_page():
    return subprocess.run(["git", "-C", str(ROOT), "show", "%s:web/index.html" % BASE_COMMIT],
                          check=True, capture_output=True).stdout.decode("ascii")


def block(page, tag):
    found = re.findall(r"<%s>(.*?)</%s>" % (tag, tag), page, re.S)
    if len(found) != 1:
        raise AssertionError("expected one <%s> block, found %d" % (tag, len(found)))
    return found[0]


def markup(page):
    """The page without its style and script blocks: the words and attributes written in the HTML."""
    return re.sub(r"<(style|script)>.*?</\1>", r"<\1></\1>", page, flags=re.S)


def squash(text):
    return " ".join(text.split())


def declarations(body):
    out = {}
    for part in body.split(";"):
        if ":" in part:
            name, value = part.split(":", 1)
            out[squash(name)] = re.sub(r"\s*,\s*", ",", squash(value))
    return out


def parse(css):
    """The rules of a style block in source order: (media query or None, number of its block, selector,
    declarations). Enough for this page: no at-rule but @media, no brace inside a string except "". """
    css = re.sub(r"/\*.*?\*/", "", css, flags=re.S)
    rules = []
    media, media_number, head = None, 0, ""
    position = 0
    for match in re.finditer(r"[{}]", css):
        text = css[position:match.start()]
        position = match.end()
        if match.group() == "{":
            head = squash(text)
            if head.startswith("@media"):
                media, media_number, head = head[len("@media"):].strip(), media_number + 1, ""
        elif head:
            rules.append((media, media_number if media else 0, head, declarations(text)))
            head = ""
        else:
            media = None
    return rules


def find(rules, media, selector):
    """The index of every rule with that media query and selector."""
    return [i for i, rule in enumerate(rules) if rule[0] == media and rule[2] == selector]


def check_rule(css, name):
    rules = parse(css)
    for media, selector, wanted in RULES[name]:
        found = [rules[i][3] for i in find(rules, media, selector)]
        wanted = {key: re.sub(r"\s*,\s*", ",", value) for key, value in wanted.items()}
        if not any(all(have.get(key) == value for key, value in wanted.items()) for have in found):
            raise AssertionError("%s: no rule %r in %s with %r; found %r" % (name, selector, media, wanted, found))


def check_script(base, script):
    if base.count(BEFORE) != 1:
        raise AssertionError("the base script does not hold the components table line once")
    expected = base.replace(BEFORE, AFTER)
    if script != expected:
        lines = zip(expected.splitlines(), script.splitlines())
        first = next(((want, have) for want, have in lines if want != have), ("(length)", "(length)"))
        raise AssertionError("the script differs from %s beyond the components class: expected %r, got %r"
                             % (BASE_COMMIT, first[0], first[1]))


def strip_history(script):
    """The script without the one history region, which stands directly before the Refresh click listener."""
    if script.count(HISTORY_START) != 1 or script.count(HISTORY_END) != 1:
        raise AssertionError("expected one marked history region")
    start = script.index(HISTORY_START)
    end = script.index(HISTORY_END) + len(HISTORY_END)
    if end <= start:
        raise AssertionError("the history region ends before it starts")
    if not script[end:].startswith(REFRESH_LISTENER):
        raise AssertionError("the history region does not stand directly before the Refresh click listener")
    return script[:start] + script[end:]


def expected_markup(base):
    """The markup the page must have: the one of the base page, renamed, with the history additions."""
    expected = markup(base)
    for old, new in RENAMED + ((REFRESH_BUTTON, HEADER_ACTIONS), (CARDS_SECTION, HISTORY_MARKUP + CARDS_SECTION)):
        if expected.count(old) != 1:
            raise AssertionError("the base markup does not hold %r once" % old)
        expected = expected.replace(old, new)
    return expected


class Loaded(unittest.TestCase):
    """The page, its parsed style rules and the page before the polish; no test of its own."""

    @classmethod
    def setUpClass(cls):
        cls.page = PAGE.read_text(encoding="utf-8")
        cls.css = block(cls.page, "style")
        cls.rules = parse(cls.css)
        cls.base = base_page()


class Rules(Loaded):
    """One test per rule of 06-UI-SPEC.md, added below."""


def rule_test(name):
    def test(self):
        check_rule(self.css, name)
    return test


for _name in RULES:
    setattr(Rules, "test_rule_%s" % _name.lower(), rule_test(_name))


class Order(Loaded):
    """Where a rule stands matters when two rules have the same specificity."""

    def test_p_margin_comes_before_the_class_rules_that_set_their_own(self):
        p = find(self.rules, None, "p")
        subtitle = find(self.rules, None, ".subtitle")
        self.assertTrue(p and subtitle and p[0] < subtitle[0], (p, subtitle))

    def test_phone_rules_are_one_block_after_the_base_rules(self):
        phone = [find(self.rules, PHONE, selector) for name in ("R9", "R12", "R13", "R14", "R15", "R16", "R17")
                 for _, selector, _ in RULES[name]]
        self.assertTrue(all(len(found) == 1 for found in phone), phone)
        self.assertEqual(len({self.rules[found[0]][1] for found in phone}), 1, "not one @media block")
        base_box = find(self.rules, None, ".detail-box")
        self.assertTrue(base_box and base_box[0] < min(found[0] for found in phone), "the base rule would win")


class Unchanged(Loaded):
    def test_script_changes_only_by_the_components_class(self):
        check_script(block(self.base, "script"), strip_history(block(self.page, "script")))

    def test_markup_is_unchanged(self):
        self.assertEqual(markup(self.page), expected_markup(self.base))

    def test_replaced_rules_are_gone(self):
        self.assertEqual(find(self.rules, None, "button:disabled"), [])
        self.assertEqual(find(self.rules, None, "tbody th"), [])
        self.assertEqual(find(self.rules, None, "tbody tr:last-child > td"), [])
        self.assertNotIn("0.7", [rule[3].get("opacity") for rule in self.rules])

    def test_card_body_does_not_grow(self):
        # author, 2026-12-08: in a stretched card the button stays directly below the card text
        found = [self.rules[i][3] for i in find(self.rules, None, ".card-body")]
        self.assertTrue(found, "no .card-body rule")
        self.assertEqual([d for d in found if "flex" in d or "flex-grow" in d], [])

    def test_page_stays_printable_ascii(self):
        odd = sorted({b for b in PAGE.read_bytes() if not (b in (9, 10) or 32 <= b <= 126)})
        self.assertEqual(odd, [])


class TestCheckersDiscriminate(Loaded):
    """Each check must fail on a deliberately broken in-memory copy (nothing broken is written to disk)."""

    def good_css(self):
        return "strong { font-weight: 600; }\n@media (max-width: 639px) {\n  body { padding-left: var(--md); " \
               "padding-right: var(--md); }\n}\n"

    def test_a_good_copy_passes(self):
        check_rule(self.good_css(), "R5")
        check_rule(self.good_css(), "R12")
        base = block(self.base, "script")
        check_script(base, base.replace(BEFORE, AFTER))

    def test_rule_check_fails_when_the_rule_is_removed(self):
        with self.assertRaises(AssertionError):
            check_rule(self.good_css().replace("strong { font-weight: 600; }", ""), "R5")

    def test_rule_check_fails_on_another_value(self):
        with self.assertRaises(AssertionError):
            check_rule(self.good_css().replace("600", "700"), "R5")

    def test_rule_check_fails_outside_its_media_query(self):
        with self.assertRaises(AssertionError):
            check_rule("body { padding-left: var(--md); padding-right: var(--md); }", "R12")

    def test_script_check_fails_on_one_changed_word(self):
        base = block(self.base, "script")
        broken = base.replace(BEFORE, AFTER).replace("No basket uses a component", "No basket uses an item")
        self.assertNotEqual(broken, base.replace(BEFORE, AFTER))
        with self.assertRaises(AssertionError):
            check_script(base, broken)

    def test_script_check_fails_without_the_class(self):
        base = block(self.base, "script")
        with self.assertRaises(AssertionError):
            check_script(base, base)

    def test_strip_history_removes_the_region_only(self):
        script = "a\n" + HISTORY_START + "  var historyX;\n" + HISTORY_END + REFRESH_LISTENER
        self.assertEqual(strip_history(script), "a\n" + REFRESH_LISTENER)

    def test_strip_history_fails_without_one_region_before_the_listener(self):
        region = HISTORY_START + HISTORY_END
        for broken in (REFRESH_LISTENER,
                       region + region + REFRESH_LISTENER,
                       HISTORY_END + HISTORY_START + REFRESH_LISTENER,
                       region + "  other();\n" + REFRESH_LISTENER,
                       REFRESH_LISTENER + region):
            with self.assertRaises(AssertionError, msg=broken):
                strip_history(broken)

    def test_markup_check_fails_on_the_section_elsewhere(self):
        renamed = markup(self.base)
        for old, new in RENAMED:
            renamed = renamed.replace(old, new)
        self.assertNotEqual(renamed.replace("  </main>\n", HISTORY_MARKUP + "  </main>\n"), expected_markup(self.base))
        self.assertNotEqual(renamed, expected_markup(self.base))


if __name__ == "__main__":
    unittest.main()
