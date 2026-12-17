#!/usr/bin/env python3
"""Checks of the judge-facing README: section order, install commands, IPM path, links, data names and
their nature, the title and TL;DR shared with Open Exchange, the Open Exchange link, the Bonus Table and the
local demo command.

Each check is a function over text, so it is also run on deliberately broken in-memory copies, where it
must fail. Stdlib only; the list of data files comes from git.

    python3 -I -m unittest discover -s scripts -p 'test_readme.py' -v
"""
import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
README = ROOT / "README.md"
OPEN_EXCHANGE = ROOT / "docs" / "openexchange.md"
RECORDED = "weather-replay.json"
DEMO_COMMAND = "bash scripts/demo_up.sh --local"
# an environment assignment in front of the demo script, with or without "bash"
PREFIXED_DEMO = re.compile(r"\b[A-Za-z_]\w*=\S*\s+(?:(?:bash|sh|env)\s+)*(?:\./)?scripts/demo_up\.sh")

TITLE = "# Basket Radar"
OPEN_EXCHANGE_URL = "https://openexchange.intersystems.com/package/sco-basket-risk-board"
SECTIONS = [
    "TL;DR",
    "For judges: two minutes",
    "Install",
    "Demo script",
    "Evaluation results",
    "Criteria and evidence",
    "Bonus Table",
    "Data",
    "Platform and prerequisites",
    "Known limitations",
    "More documentation",
]
# in the order the reader meets them in "### Install with IPM"
IPM_STEPS = [
    "zpm",
    "check_ipm.sh",
    "fetch_dataset.sh",
    "Dataset.Load",
    "gen_sensor_readings.py",
    "Install.AfterData",
    "CallInterval",
    "Enable(1)",
    "bootstrap.sh",
]

FENCE = re.compile(r"^```[^\n]*\n(.*?)^```[ \t]*$", re.M | re.S)
LINK = re.compile(r"!?\[(?:[^\[\]]|\[[^\]]*\])*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")


def read(path):
    return path.read_text(encoding="utf-8")


def prose(text):
    """The text without its fenced code blocks."""
    return FENCE.sub("", text)


def section(text, heading):
    """The body under the heading line, up to the next heading of the same or a higher level."""
    level = len(heading) - len(heading.lstrip("#"))
    body, inside, fenced = [], False, False
    for line in text.split("\n"):
        if line.startswith("```"):
            fenced = not fenced
        elif not fenced:
            if line == heading:
                inside = True
                continue
            if inside and re.match(r"#{1,%d} " % level, line):
                break
        if inside:
            body.append(line)
    assert inside, "no heading %r" % heading
    return "\n".join(body)


def check_order(text):
    blocks = [b for b in re.split(r"\n\s*\n", text.strip()) if b]
    assert blocks[0] == TITLE, "the first line is not %r" % TITLE
    assert not blocks[1].startswith("#"), "no tagline line under the title"
    found = re.findall(r"^## (.+)$", prose(text), re.M)
    assert found == SECTIONS, "sections are %r" % found


def check_install_commands(text):
    for block in FENCE.findall(section(text, "## Install")):
        lines = [line for line in block.split("\n") if line.strip()]
        if (len(lines) == 3 and lines[0].startswith("git clone ")
                and lines[1:] == ["docker compose up -d --wait", "bash scripts/bootstrap.sh"]):
            return
    raise AssertionError("no code block holds exactly the three install commands in order")


def check_links(text, base):
    """Every relative link target of the Markdown text exists, seen from the directory base."""
    for target in LINK.findall(prose(text)):
        if re.match(r"[a-z][a-z0-9+.-]*:", target) or target.startswith("#"):
            continue
        path = target.split("#", 1)[0]
        assert (base / path).exists(), "dead link %r in %s" % (target, base)


def tracked_data_files():
    out = subprocess.run(["git", "ls-files", "data"], cwd=ROOT, check=True, capture_output=True, text=True)
    return [Path(line).name for line in out.stdout.splitlines()]


def check_data_named(text, names):
    assert names, "git lists no file under data/"
    body = section(text, "## Data")
    missing = [n for n in names if not re.search(r"(?<![\w.-])%s(?![\w-])" % re.escape(n), body)]
    assert not missing, "not named under Data: %s" % ", ".join(missing)


def check_ipm(text):
    body = section(text, "### Install with IPM")
    at = 0
    for step in IPM_STEPS:
        found = body.find(step, at)
        assert found >= 0, "the IPM path lacks %r, or has it out of order" % step
        at = found + len(step)
    sentences = [s for s in re.split(r"(?<=\.)\s+|\n\s*\n", prose(body)) if "bootstrap.sh" in s]
    assert sentences, "no sentence says what bootstrap.sh does for the IPM path"
    for sentence in sentences:
        assert "compose.yaml" in sentence, "bootstrap.sh is claimed without its limit: %r" % sentence
    for script in re.findall(r"scripts/[\w.-]+\.(?:sh|py)", body):
        assert (ROOT / script).is_file(), "no such script: %s" % script


def check_tldr(readme, open_exchange):
    mine = section(readme, "## TL;DR").strip()
    theirs = section(open_exchange, "## TL;DR").strip()
    assert mine, "the TL;DR is empty"
    assert mine == theirs, "the TL;DR differs between the README and docs/openexchange.md"


def check_open_exchange_title(text):
    first = text.split("\n", 1)[0]
    assert first == TITLE, "docs/openexchange.md starts with %r, not %r" % (first, TITLE)


def check_open_exchange_link(text):
    assert OPEN_EXCHANGE_URL in prose(text), "no link to %s outside code blocks" % OPEN_EXCHANGE_URL


def check_data_nature(text, names):
    """weather-replay.json is the one recorded file; every other one is synthetic or derived."""
    assert RECORDED in names, "git does not list %s" % RECORDED
    body = section(text, "## Data")
    assert "non-commercial" in body, "the Open-Meteo terms are not cited"
    for name in names:
        named = re.compile(r"(?<![\w.-])%s(?![\w-])" % re.escape(name))
        lines = [line for line in body.split("\n") if named.search(line)]
        assert lines, "not named under Data: %s" % name
        said = " ".join(lines).lower()
        if name == RECORDED:
            for word in ("recorded", "open-meteo", "shifted", "2025", "2026"):
                assert word in said, "%s is not described with %r" % (name, word)
        else:
            assert re.search(r"synthetic|derived", said), "%s is not called synthetic or derived" % name
            assert not re.search(r"\b(recorded|measured|observed)\b", said), "%s is presented as measured" % name


def bonus_rows(text):
    """The rows of the Bonus Table as lists of cells, without the header and its rule."""
    rows = [line for line in section(text, "## Bonus Table").split("\n") if line.startswith("|")]
    return [[cell.strip() for cell in line.strip("|").split("|")] for line in rows[2:]]


def check_bonus(text, base):
    rows = bonus_rows(text)
    assert rows, "the Bonus Table has no row"
    claimed = 0
    for cells in rows:
        name, status, evidence = cells[0], cells[2], cells[3]
        if status.startswith("Not claimed"):
            continue
        assert status.startswith("Claimed"), "%s has no readable status: %r" % (name, status)
        claimed += 1
        targets = LINK.findall(evidence)
        assert targets, "%s is claimed without a link" % name
        for target in targets:
            path = target.split("#", 1)[0]
            assert target.startswith(("https://", "#")) or (base / path).exists(), \
                "%s links to %r, which does not resolve" % (name, target)
    assert claimed, "no bonus is claimed"


def check_local_demo(text):
    body = section(section(text, "## Install"), "### Local demo mode")
    lines = [line for block in FENCE.findall(body) for line in block.split("\n")]
    assert lines.count(DEMO_COMMAND) == 1, "the code line %r is not there exactly once" % DEMO_COMMAND
    for line in text.split("\n"):
        assert not PREFIXED_DEMO.search(line), "an environment prefix before the demo script: %r" % line
    for word in ("separate demo instance", "basket-risk-demo", "basket-risk-board"):
        assert word in body, "the local demo mode does not announce %r" % word


class TestReadme(unittest.TestCase):
    def setUp(self):
        self.text = read(README)

    def test_section_order(self):
        check_order(self.text)

    def test_install_commands(self):
        check_install_commands(self.text)

    def test_links_resolve(self):
        pages = [README] + sorted((ROOT / "docs").glob("*.md"))
        for page in pages:
            with self.subTest(page=page.name):
                check_links(read(page), page.parent)

    def test_data_files_named(self):
        check_data_named(self.text, tracked_data_files())

    def test_ipm_path(self):
        check_ipm(self.text)

    def test_tldr_is_the_open_exchange_one(self):
        check_tldr(self.text, read(OPEN_EXCHANGE))

    def test_open_exchange_title(self):
        check_open_exchange_title(read(OPEN_EXCHANGE))

    def test_open_exchange_link(self):
        for page in (README, OPEN_EXCHANGE):
            with self.subTest(page=page.name):
                check_open_exchange_link(read(page))

    def test_data_nature(self):
        check_data_nature(self.text, tracked_data_files())

    def test_claimed_bonuses_have_evidence(self):
        check_bonus(self.text, ROOT)

    def test_local_demo_mode(self):
        check_local_demo(self.text)


class TestCheckersDiscriminate(unittest.TestCase):
    """Each check must fail on a broken in-memory copy; nothing broken is written to disk."""

    def setUp(self):
        self.text = read(README)

    def broken(self, old, new):
        self.assertIn(old, self.text)
        return self.text.replace(old, new)

    def test_order_fails_on_swapped_headings(self):
        copy = self.broken("\n## Demo script\n", "\n## @@\n")
        copy = copy.replace("\n## Evaluation results\n", "\n## Demo script\n")
        copy = copy.replace("\n## @@\n", "\n## Evaluation results\n")
        with self.assertRaises(AssertionError):
            check_order(copy)

    def test_commands_fail_on_a_changed_command(self):
        copy = self.broken("\ndocker compose up -d --wait\nbash scripts/bootstrap.sh\n```",
                           "\ndocker compose up -d\nbash scripts/bootstrap.sh\n```")
        with self.assertRaises(AssertionError):
            check_install_commands(copy)

    def test_links_fail_on_a_dead_link(self):
        copy = self.broken("](docs/guide.md)", "](docs/no-such-page.md)")
        with self.assertRaises(AssertionError):
            check_links(copy, ROOT)

    def test_data_fails_on_a_removed_name(self):
        body = section(self.text, "## Data")
        self.assertIn("zones.csv", body)
        copy = self.text.replace(body, re.sub(r"(?<![\w.-])zones\.csv", "some file", body))
        with self.assertRaises(AssertionError):
            check_data_named(copy, tracked_data_files())

    def test_ipm_fails_without_after_data(self):
        body = section(self.text, "### Install with IPM")
        copy = self.text.replace(body, body.replace("Install.AfterData", "").replace("Install).AfterData", ""))
        with self.assertRaises(AssertionError):
            check_ipm(copy)

    def test_ipm_fails_when_the_bootstrap_claim_loses_its_limit(self):
        body = section(self.text, "### Install with IPM")
        sentence = next(s for s in re.split(r"(?<=\.)\s+|\n\s*\n", prose(body)) if "bootstrap.sh" in s)
        self.assertIn("compose.yaml", sentence)
        copy = self.broken(sentence, sentence.replace("compose.yaml", "setup"))
        with self.assertRaises(AssertionError):
            check_ipm(copy)


    def test_tldr_fails_on_a_different_copy(self):
        other = read(OPEN_EXCHANGE)
        self.assertIn("four KPIs", other)
        with self.assertRaises(AssertionError):
            check_tldr(self.text, other.replace("four KPIs", "five KPIs"))

    def test_open_exchange_title_fails_on_another_title(self):
        other = read(OPEN_EXCHANGE)
        self.assertIn(TITLE, other)
        with self.assertRaises(AssertionError):
            check_open_exchange_title(other.replace(TITLE, "# Another name", 1))

    def test_open_exchange_link_fails_without_the_url(self):
        for page in (README, OPEN_EXCHANGE):
            with self.subTest(page=page.name):
                text = read(page)
                self.assertIn(OPEN_EXCHANGE_URL, text)
                with self.assertRaises(AssertionError):
                    check_open_exchange_link(text.replace(OPEN_EXCHANGE_URL, "https://example.invalid/"))

    def test_data_nature_fails_when_a_synthetic_file_reads_as_measured(self):
        copy = self.broken("| `zones.csv` | Synthetic |", "| `zones.csv` | Synthetic, measured |")
        with self.assertRaises(AssertionError):
            check_data_nature(copy, tracked_data_files())

    def test_data_nature_fails_when_the_replay_is_not_called_recorded(self):
        copy = self.broken("| `weather-replay.json` | Recorded |", "| `weather-replay.json` | Synthetic |")
        with self.assertRaises(AssertionError):
            check_data_nature(copy, tracked_data_files())

    def test_bonus_fails_without_a_link(self):
        copy = self.broken("[`BasketRisk.Humidity.Risk`](src/BasketRisk/Humidity/Risk.cls)",
                           "`BasketRisk.Humidity.Risk`")
        with self.assertRaises(AssertionError):
            check_bonus(copy, ROOT)

    def test_bonus_fails_on_a_claim_with_a_dead_link(self):
        row = next(line for line in section(self.text, "## Bonus Table").split("\n")
                   if line.startswith("| Survey |"))
        self.assertIn("Not claimed", row)
        copy = self.broken(row, "| Survey | 1 | Claimed | [survey](docs/no-such-page.md) |")
        with self.assertRaises(AssertionError):
            check_bonus(copy, ROOT)

    def test_demo_fails_on_a_prefixed_command(self):
        copy = self.broken("\n%s\n" % DEMO_COMMAND, "\nSCO_CONTAINER=other-sco-1 %s\n" % DEMO_COMMAND)
        with self.assertRaises(AssertionError):
            check_local_demo(copy)

    def test_demo_fails_without_the_announcement(self):
        body = section(self.text, "### Local demo mode")
        announcement = next(p for p in body.split("\n\n") if "separate demo instance" in p)
        copy = self.broken(announcement, "")
        with self.assertRaises(AssertionError):
            check_local_demo(copy)


if __name__ == "__main__":
    unittest.main()
