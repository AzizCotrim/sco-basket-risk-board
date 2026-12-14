"""Unit tests of the DOM counting and the no-browser exit of scripts/docs_render_check.py. Stdlib only; no
browser, no server: the DOM fixtures are small pieces of what Swagger UI 5 renders.

Run: python3 -I -m unittest discover -s scripts -p 'test_docs_render_check.py'
"""
import contextlib
import importlib.util
import io
import unittest
from pathlib import Path
from unittest import mock

SCRIPT = Path(__file__).resolve().parent / "docs_render_check.py"


def load():
    spec = importlib.util.spec_from_file_location("docs_render_check", SCRIPT)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def block(method, path, extra_class=""):
    """One operation block as Swagger UI renders it."""
    return (
        '<div class="opblock opblock-%s%s" id="operations-default-%s">'
        '<div class="opblock-summary opblock-summary-%s"><button class="opblock-summary-control">'
        '<span class="opblock-summary-method">%s</span>'
        '<div class="opblock-summary-path-description-wrapper">'
        '<span class="opblock-summary-path" data-path="%s"><a class="nostyle" href="#x"><span>%s</span></a></span>'
        '<div class="opblock-summary-description">a summary</div></div></button></div></div>'
        % (method, extra_class, method, method, method.upper(), path, path)
    )


def page(*blocks):
    return ('<html><body><div id="swagger-ui"><div class="swagger-ui"><div class="wrapper">'
            '<div class="opblock-tag-section"><h3 class="opblock-tag">default</h3>'
            '<div class="no-margin"><div>%s</div></div></div></div></div></div></body></html>' % "".join(blocks))


class CountOperationsTest(unittest.TestCase):
    def setUp(self):
        self.module = load()

    def test_two_get_blocks(self):
        dom = page(block("get", "/lots/next"), block("get", "/baskets/{id}/packable"))
        count, paths = self.module.count_operations(dom)
        self.assertEqual(count, 2)
        self.assertEqual(sorted(paths), ["/baskets/{id}/packable", "/lots/next"])

    def test_no_blocks(self):
        count, paths = self.module.count_operations(page())
        self.assertEqual(count, 0)
        self.assertEqual(paths, [])

    def test_empty_dom(self):
        self.assertEqual(self.module.count_operations(""), (0, []))

    def test_post_block_is_not_a_get(self):
        dom = page(block("get", "/lots/next"), block("post", "/lots/next"))
        count, paths = self.module.count_operations(dom)
        self.assertEqual((count, paths), (1, ["/lots/next"]))
        self.assertEqual(self.module.parse_operations(dom), [("get", "/lots/next"), ("post", "/lots/next")])

    def test_same_operation_twice_counts_once(self):
        dom = page(block("get", "/lots/next"), block("get", "/lots/next", " is-open"))
        self.assertEqual(self.module.count_operations(dom), (1, ["/lots/next"]))

    def test_tag_section_and_summary_are_not_operations(self):
        dom = ('<div class="opblock-tag-section"><div class="opblock-summary opblock-summary-get">'
               '<span class="opblock-summary-path" data-path="/x"></span></div></div>')
        self.assertEqual(self.module.count_operations(dom), (0, []))

    def test_open_block_with_nested_divs_keeps_its_path(self):
        inner = ('<div class="opblock opblock-get is-open"><div class="opblock-summary opblock-summary-get">'
                 '<span class="opblock-summary-path" data-path="/lots/next"></span></div>'
                 '<div class="no-margin"><div><div class="parameters-container"></div></div></div></div>')
        self.assertEqual(self.module.count_operations(page(inner, block("get", "/other"))),
                         (2, ["/lots/next", "/other"]))


class MainTest(unittest.TestCase):
    def test_no_browser_exits_2_with_a_skip_line(self):
        module = load()
        out = io.StringIO()
        with mock.patch.object(module, "find_browser", return_value=None), contextlib.redirect_stdout(out):
            code = module.main(["--base", "http://localhost:9/api/SC/basketrisk/v1"])
        self.assertEqual(code, 2)
        self.assertEqual(out.getvalue().strip(), "DOCS-RENDER-SKIP no browser")

    def test_bad_base_is_a_usage_error(self):
        module = load()
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as raised:
            module.main(["--base", "not a url"])
        self.assertEqual(raised.exception.code, 2)


class PathTest(unittest.TestCase):
    def test_pass_through_only_below_the_base_path(self):
        module = load()
        self.assertTrue(module.under_base("/api/SC/basketrisk/v1/docs", "/api/SC/basketrisk/v1"))
        self.assertTrue(module.under_base("/api/SC/basketrisk/v1", "/api/SC/basketrisk/v1"))
        self.assertFalse(module.under_base("/api/SC/basketrisk/v10/docs", "/api/SC/basketrisk/v1"))
        self.assertFalse(module.under_base("/other", "/api/SC/basketrisk/v1"))
        self.assertFalse(module.under_base("/api/SC/basketrisk/v1/../x", "/api/SC/basketrisk/v1"))


if __name__ == "__main__":
    unittest.main()
