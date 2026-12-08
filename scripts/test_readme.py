#!/usr/bin/env python3
"""Checks of the judge-facing README: section order, install commands, IPM path, links, data names.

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

TITLE = "# Basket Risk Board"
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


if __name__ == "__main__":
    unittest.main()
