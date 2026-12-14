#!/usr/bin/env python3
"""Static checks of "Play the week", the Humidity history section of web/index.html (quick 261214-ont).

The rules are the ones of the task CONTEXT as the author changed them later on 2026-12-14: the button and its
note stand in the page header next to Refresh briefing, the section between This week and the KPI cards is
shown only after the click, and an alert bar is amber. As before, the page shows exactly the author's texts,
builds the DOM through nodes only, fetches the history on a click only, stays apart from Refresh briefing and
from the announced count of unavailable blocks, and has a phone rule. The playback lives in one marked region
of the script. Each check is a function of the page text, so that the
last tests can show it failing on a broken in-memory copy. The behaviour itself needs a browser.

Usage: python3 -I scripts/test_briefing_history.py
"""
import colorsys
import re
import unittest
from html.parser import HTMLParser
from pathlib import Path

PAGE = Path(__file__).resolve().parents[1] / "web" / "index.html"

START = "  /* ---------- humidity history (quick 261214-ont) ---------- */\n"
END = "  /* ---------- end of humidity history ---------- */\n"
PHONE = "@media (max-width: 639px)"

TITLE = "Humidity history"
PLAY = "Play the week"
STOP = "Stop"
AGAIN = "Play again"
NOTE = "Playback of recorded history, not a live calculation."
LOADING = "Loading history"             # followed by the ELLIPSIS constant of the page
STATES = ["Normal", "Alert", "Critical"]
ENDED = "End of history: "              # followed by the end hour and a period
EMPTY = "No humidity changes recorded since the last replay start."
ERROR = "The history could not be loaded. Press Play the week to try again."

# the words of the header controls and of the section as written in the HTML, in order
CONTROL_TEXTS = [PLAY, NOTE]
MARKUP_TEXTS = [TITLE] + STATES
HEADER = (r'<div class="header-actions">\s*<button type="button" id="refresh">Refresh briefing</button>\s*'
          r'<div class="history-controls">\s*<button type="button" id="history-play">Play the week</button>\s*'
          r'<p class="note" id="history-note">[^<]*</p>\s*</div>\s*</div>\s*</header>')
# the words the script writes
SCRIPT_TEXTS = [PLAY, STOP, AGAIN, LOADING, ENDED, EMPTY, ERROR] + STATES
# ids, classes, keys, options and event names
NAME = re.compile(r"^[a-z][a-z0-9 -]*$")
TECHNICAL = {"T"}                       # the T of an hour text
SHOWN_ATTRIBUTES = {"aria-label", "aria-description", "title", "placeholder", "alt", "value"}
SINKS = (r"\binnerHTML\b", r"\bouterHTML\b", r"\binsertAdjacentHTML\b", r"\bdocument\s*\.\s*write", r"\beval\s*\(",
         r"\bnew\s+Function\b", r"\bFunction\s*\(", r"\.on[a-z]+\s*=", r"setAttribute\(\s*\"on")
FOREIGN_CALLS = r"\b(announce|load|render\w*|setBusy)\s*\("
FOREIGN_NAMES = r"\b(live|inFlight|lastData|clearOldValues)\b"

TOKEN = re.compile(r'/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\\n])*"', re.S)


def one(page, pattern, what):
    found = re.findall(pattern, page, re.S)
    if len(found) != 1:
        raise AssertionError("expected one %s, found %d" % (what, len(found)))
    return found[0]


def script(page):
    return one(page, r"<script>(.*?)</script>", "script block")


def section(page):
    return one(page, r'( *<section class="block" id="sec-history".*?</section>\n)', "history section")


def controls(page):
    return one(page, r'( *<div class="history-controls">.*?</div>\n)', "history controls block")


def style(page):
    return one(page, r"<style>(.*?)</style>", "style block")


def region(page):
    body = script(page)
    if body.count(START) != 1 or body.count(END) != 1 or body.index(END) < body.index(START):
        raise AssertionError("expected one marked history region")
    return body[body.index(START):body.index(END) + len(END)]


def code(text):
    """The script text without comments, every string literal emptied."""
    return TOKEN.sub(lambda m: '""' if m.group().startswith('"') else " ", text)


def literals(text):
    """The string literals of the script text; comments are left out."""
    return [m.group()[1:-1] for m in TOKEN.finditer(text) if m.group().startswith('"')]


class Words(HTMLParser):
    def __init__(self):
        super().__init__()
        self.texts, self.attributes = [], []

    def handle_starttag(self, tag, attributes):
        self.attributes += [name for name, _ in attributes]

    def handle_data(self, data):
        if data.strip():
            self.texts.append(data.strip())


def words(markup):
    parser = Words()
    parser.feed(markup)
    parser.close()
    return parser


def check_place(page):
    if page.count('id="sec-history"') != 1:
        raise AssertionError("the history section must appear once")
    between = one(page, r'<section class="block" id="sec-week".*?</section>\n(.*?)'
                        r' *<section class="block" aria-labelledby="h-cards">', "This week and KPI cards pair")
    if between != section(page) or between.count("<section") != 1:
        raise AssertionError("the history section does not stand alone between This week and the KPI cards")
    for name in ("data-area", "data-unavailable"):
        if name in section(page) or name in controls(page) or name in region(page):
            raise AssertionError("%s is read by the announcement of the page" % name)


def check_header(page):
    header = one(page, r'<header class="top".*?</header>', "page header")
    if not re.search(HEADER, header, re.S):
        raise AssertionError("the button and its note do not stand next to Refresh briefing, the note below")
    if "hidden" in words(controls(page)).attributes:
        raise AssertionError("the button and the note are always visible")
    for name in ('id="history-play"', 'id="history-note"'):
        if page.count(name) != 1:
            raise AssertionError("%s must appear once" % name)


def check_shown_on_click(page):
    if "hidden" not in words(section(page).split(">", 1)[0] + ">").attributes:
        raise AssertionError("the section is not hidden when the page loads")
    body = code(region(page))
    inside = one(body, r"\n  function historyLoad\(\) \{(.*?)\n  \}", "historyLoad function")
    shown = r"\bhistorySection\s*\.\s*hidden\s*=\s*(\w+)"
    if re.findall(shown, body) != ["false"] or re.findall(shown, inside) != ["false"]:
        raise AssertionError("the section is not shown by the click alone")
    css = re.sub(r"/\*.*?\*/", "", style(page), flags=re.S)
    if "sec-history" in css:
        raise AssertionError("a style rule on the section could undo its hidden attribute")


def check_revealed(page):
    """The button is away from the section: what a click brings must come on screen, and only then."""
    body = region(page)
    inside = one(body, r"\n  function historyReveal\(\) \{(.*?)\n  \}", "historyReveal function")
    if 'historySection.scrollIntoView({ block: "start" })' not in inside or code(body).count("scrollIntoView") != 1:
        raise AssertionError("the section is not brought on screen")
    if not re.search(r"if \([^)]*\.top < 0 \|\| [^{]*\.bottom > window\.innerHeight\) \{", inside):
        raise AssertionError("a section that is on screen must not move")
    # the empty answer, the failed request and the start of a playback; never a step of the playback
    calls = len(re.findall(r"\bhistoryReveal\(\);", code(body)))
    step = one(body, r"\n    function historyStep\(\) \{(.*?)\n    \}", "historyStep function")
    if calls != 3 or "historyReveal" in step:
        raise AssertionError("expected three reveals outside the steps, found %d" % calls)


def luminance(colour):
    channels = [int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    linear = [c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def check_amber(page):
    css = style(page)
    name = one(css, r"\n\.history-alert \{[^}]*?background: var\((--[a-z-]+)\);", "alert bar colour")
    colour = one(css, r"\s%s: (#[0-9A-Fa-f]{6});" % name, "value of %s" % name)
    hue, light, _ = colorsys.rgb_to_hls(*(int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5)))
    if not (28 <= hue * 360 <= 50 and light >= 0.40):
        raise AssertionError("%s is not an amber" % colour)
    if 1.05 / (luminance(colour) + 0.05) < 3:
        raise AssertionError("%s has less than 3:1 contrast on the white card" % colour)
    critical = one(css, r"\n\.history-critical \{[^}]*?background: var\((--[a-z-]+)\);", "critical bar colour")
    if critical != "--high-ink" or name == critical:
        raise AssertionError("the critical bar keeps its colour, apart from the alert bar")
    if 'chip: "chip chip-mid"' not in region(page):
        raise AssertionError("the Alert label keeps the chip of the page")


def check_texts(page):
    for block, wanted in ((section(page), MARKUP_TEXTS), (controls(page), CONTROL_TEXTS)):
        markup = words(block)
        if markup.texts != wanted:
            raise AssertionError("the page shows %r instead of %r" % (markup.texts, wanted))
        if SHOWN_ATTRIBUTES & set(markup.attributes):
            raise AssertionError("a text attribute in %r" % wanted)
    body = region(page)
    written = literals(body)
    missing = [text for text in SCRIPT_TEXTS if text not in written]
    if missing:
        raise AssertionError("the region does not hold %r" % missing)
    if not re.search(r'"Loading history" \+ ELLIPSIS\b', body):
        raise AssertionError("the loading text does not end with the ELLIPSIS constant")
    name = one(body, r'var (\w+) = "End of history: ";', "end text constant")
    if not re.search(r'\b%s \+ hourText\([^;]*\) \+ "\."' % name, body):
        raise AssertionError("the end text is not followed by the end hour and a period")


def check_no_other_text(page):
    body = region(page)
    if "'" in code(body) or "`" in code(body):
        raise AssertionError("the region writes its strings in double quotes only")
    for text in literals(body):
        if "%" in text and text != "%":
            raise AssertionError("a percent sign in %r" % text)
        if not re.search("[A-Za-z]", text):
            continue
        if text not in SCRIPT_TEXTS and not NAME.match(text) and text not in TECHNICAL:
            raise AssertionError("another visible text: %r" % text)
    for text in SCRIPT_TEXTS + words(section(page)).texts + words(controls(page)).texts:
        if re.search(r"[0-9%]", text):
            raise AssertionError("a figure or a percent sign in %r" % text)


def check_dom(page):
    body = region(page)
    for sink in SINKS:
        if re.search(sink, body):
            raise AssertionError("the region matches %s" % sink)


def check_fetch(page):
    whole, body = script(page), region(page)
    call = 'fetch("history", { credentials: "same-origin", cache: "no-store" })'
    if len(re.findall(r'fetch\(\s*"history"', whole)) != 1 or body.count(call) != 1:
        raise AssertionError("expected one fetch of history, in the region: %s" % call)
    if len(re.findall(r"\bfetch\b", code(body))) != 1 or re.search(r"XMLHttpRequest|sendBeacon|\bmethod\b|POST", body):
        raise AssertionError("another request in the region")
    listeners = re.findall(r'(\w+)\s*\.\s*addEventListener\(\s*"([^"]*)"\s*,\s*(\w+)', body)
    if listeners != [("historyButton", "click", "historyClick")] or code(body).count("addEventListener") != 1:
        raise AssertionError("the region listens to %r" % listeners)
    bare = code(body)
    # the request is in historyLoad, which only the click handler calls; the handler is only registered
    inside = one(bare, r"\n  function historyLoad\(\) \{(.*?)\n  \}", "historyLoad function")
    click = one(bare, r"\n  function historyClick\(\) \{(.*?)\n  \}", "historyClick function")
    if "fetch(" not in inside or len(re.findall(r"\bhistoryLoad\b", code(whole))) != 2 or "historyLoad()" not in click:
        raise AssertionError("historyLoad is not called from the click handler alone")
    if len(re.findall(r"\bhistoryClick\b", code(whole))) != 2:
        raise AssertionError("historyClick is used beyond its click listener")


def check_independent(page):
    body = code(region(page))
    for pattern in (FOREIGN_CALLS, FOREIGN_NAMES):
        found = re.search(pattern, body)
        if found:
            raise AssertionError("the region uses %r of the rest of the page" % found.group())
    declared = re.findall(r"\b(?:var|let|const|function)\s+([A-Za-z_$][\w$]*)", body)
    foreign = [name for name in declared if not name.startswith("history")]
    if foreign or not declared:
        raise AssertionError("the region declares %r" % foreign)
    if re.search(r"\bvar\s+[^;(\n]*,\s*\w+\s*=", body):
        raise AssertionError("one name per var statement")
    outside = code(script(page).replace(region(page), ""))
    if re.search(r"\bhistory", outside):
        raise AssertionError("the rest of the script uses the history section")


def check_phone(page):
    css = style(page)
    blocks = []
    for start in re.finditer(re.escape(PHONE) + r"\s*\{", css):
        depth, end = 1, start.end()
        while depth and end < len(css):
            depth += {"{": 1, "}": -1}.get(css[end], 0)
            end += 1
        blocks.append(css[start.end():end - 1])
    if not any(re.search(r"\.history-[a-z-]+[^{}]*\{", block) for block in blocks):
        raise AssertionError("no history rule inside a phone media block")


CHECKS = (check_place, check_header, check_shown_on_click, check_revealed, check_amber, check_texts, check_no_other_text, check_dom,
          check_fetch, check_independent, check_phone)


class Loaded(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.page = PAGE.read_text(encoding="utf-8")


class History(Loaded):
    def test_place(self):
        check_place(self.page)

    def test_button_and_note_in_the_header(self):
        check_header(self.page)

    def test_section_shown_on_click_only(self):
        check_shown_on_click(self.page)

    def test_result_brought_on_screen(self):
        check_revealed(self.page)

    def test_alert_is_amber(self):
        check_amber(self.page)

    def test_texts(self):
        check_texts(self.page)

    def test_no_other_text(self):
        check_no_other_text(self.page)

    def test_dom_through_nodes(self):
        check_dom(self.page)

    def test_fetch_on_click_only(self):
        check_fetch(self.page)

    def test_independent_of_the_rest_of_the_page(self):
        check_independent(self.page)

    def test_phone_rule(self):
        check_phone(self.page)


class TestCheckersDiscriminate(Loaded):
    """Each check must fail on a deliberately broken in-memory copy (nothing broken is written to disk)."""

    def broken(self, check, old, new):
        self.assertIn(old, self.page)
        copy = self.page.replace(old, new, 1)
        with self.assertRaises(AssertionError):
            check(copy)

    def in_region(self, check, line):
        self.broken(check, END, "  %s\n%s" % (line, END))

    def test_the_page_passes_every_check(self):
        for check in CHECKS:
            check(self.page)

    def test_an_extra_visible_literal(self):
        self.in_region(check_no_other_text, 'historyStatus.textContent = "Replay running";')

    def test_an_extra_visible_word_in_the_markup(self):
        self.broken(check_texts, '<h2 id="h-history">Humidity history</h2>\n',
                    '<h2 id="h-history">Humidity history</h2>\n      <p>Threshold</p>\n')

    def test_a_percentage(self):
        self.in_region(check_no_other_text, 'historyStatus.textContent = "50%";')

    def test_a_sink(self):
        for line in ("historyChart.innerHTML = historyData;", "historyButton.onclick = historyClick;",
                     "eval(historyData);", "document.write(historyData);"):
            self.in_region(check_dom, line)

    def test_a_second_fetch(self):
        self.in_region(check_fetch, 'fetch("history", { method: "POST" });')

    def test_a_page_load_fetch(self):
        self.in_region(check_fetch, "historyLoad();")
        self.in_region(check_fetch, "historyClick();")
        self.in_region(check_fetch, 'document.addEventListener("DOMContentLoaded", historyClick);')

    def test_a_shadowing_name(self):
        self.in_region(check_independent, "var button = null;")
        self.in_region(check_independent, "function load() { }")

    def test_a_call_into_the_rest_of_the_page(self):
        self.in_region(check_independent, "announce();")
        self.in_region(check_independent, "live.textContent = historyData;")

    def test_the_section_moved(self):
        moved = section(self.page)
        copy = self.page.replace(moved, "").replace('    <section class="block" id="sec-chase"',
                                                    moved + '    <section class="block" id="sec-chase"')
        self.assertNotEqual(copy, self.page)
        with self.assertRaises(AssertionError):
            check_place(copy)

    def test_the_section_as_a_page_area(self):
        self.broken(check_place, 'id="sec-history"', 'id="sec-history" data-area="history"')

    def test_the_button_back_in_the_section(self):
        block = controls(self.page)
        copy = self.page.replace(block, "").replace('<h2 id="h-history">Humidity history</h2>\n',
                                                    '<h2 id="h-history">Humidity history</h2>\n' + block)
        self.assertNotEqual(copy, self.page)
        with self.assertRaises(AssertionError):
            check_header(copy)

    def test_a_hidden_note(self):
        self.broken(check_header, 'id="history-note"', 'id="history-note" hidden')

    def test_a_section_shown_before_the_click(self):
        self.broken(check_shown_on_click, 'aria-labelledby="h-history" hidden>', 'aria-labelledby="h-history">')
        self.in_region(check_shown_on_click, "historySection.hidden = false;")
        self.broken(check_shown_on_click, "    historySection.hidden = false;\n", "")

    def test_a_scroll_on_every_step(self):
        self.broken(check_revealed, "      historyNext += 1;\n", "      historyNext += 1;\n      historyReveal();\n")
        self.broken(check_revealed, 'block: "start"', 'block: "end"')
        self.broken(check_revealed, ".bottom > window.innerHeight", ".bottom > 0")

    def test_an_alert_colour_that_will_not_do(self):
        name = re.search(r"\n\.history-alert \{[^}]*?var\((--[a-z-]+)\)", self.page).group(1)
        value = re.search(r"\s%s: (#[0-9A-Fa-f]{6});" % name, self.page).group(1)
        for other in ("#78350F", "#991B1B", "#F59E0B"):
            self.broken(check_amber, "%s: %s;" % (name, value), "%s: %s;" % (name, other))

    def test_no_phone_rule(self):
        copy = re.sub(r"(@media \(max-width: 639px\) \{\n  \.detail-box.*?)(?=</style>)",
                      lambda m: m.group(1).replace(".history-", ".other-"), self.page, flags=re.S)
        self.assertNotEqual(copy, self.page)
        with self.assertRaises(AssertionError):
            check_phone(copy)


if __name__ == "__main__":
    unittest.main()
