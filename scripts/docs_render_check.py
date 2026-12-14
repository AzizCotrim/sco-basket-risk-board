#!/usr/bin/env python3
"""Load the Swagger UI page of the Lot API in a headless browser and count the operations it renders.

The page sits behind the login of the API, which a browser cannot be given on the command line. So this
script starts a small server on the loopback address (127.0.0.1, a free port, alive only for the run). It
passes every GET below the path of --base on to --base, adding an Authorization: Basic header built from
BASKETRISK_API_USER / BASKETRISK_API_PASSWORD (default: the documented login of the local development
container), and answers 404 to anything else. Status, content type, body and the three security headers of
the documentation (Content-Security-Policy, X-Content-Type-Options, Cache-Control) are passed on as they
are, so the browser enforces the same policy as in real use. The password is never printed.

Usage:
  python3 -I scripts/docs_render_check.py --base http://localhost:52773/api/SC/basketrisk/v1

Output: DOCS-RENDER-OK operations=2 (exit 0); DOCS-RENDER-FAIL <reason> (exit 1);
DOCS-RENDER-SKIP no browser (exit 2). A usage error is also exit 2.
The browser is found as in scripts/briefing_layout_check.py (BASKETRISK_CHROME, Chrome on the Windows side
of WSL, chromium or google-chrome on PATH). Stdlib only.
"""
import argparse
import base64
import importlib.util
import os
import re
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from html.parser import HTMLParser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

HERE = Path(__file__).resolve().parent
HOST = "127.0.0.1"
EXPECTED = ["/baskets/{id}/packable", "/lots/next"]
METHODS = ("get", "put", "post", "delete", "options", "head", "patch", "trace")
PASSED_HEADERS = ("Content-Security-Policy", "X-Content-Type-Options", "Cache-Control")
URL_PATTERN = re.compile(r"^https?://[^\s]+$")


def load_layout():
    """scripts/briefing_layout_check.py, loaded from this directory (its browser lookup is reused, not copied)."""
    spec = importlib.util.spec_from_file_location("briefing_layout_check", HERE / "briefing_layout_check.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


LAYOUT = load_layout()


def find_browser():
    return LAYOUT.find_browser()


def free_port():
    return LAYOUT.free_port()


class OperationParser(HTMLParser):
    """Collects (method, path) of the operation blocks of a Swagger UI DOM: a div with the class "opblock"
    and "opblock-<method>", whose first span of class "opblock-summary-path" carries data-path."""

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.operations = []
        self.current = None

    def handle_starttag(self, tag, attrs):
        values = dict(attrs)
        tokens = (values.get("class") or "").split()
        if tag == "div":
            if self.current is not None:
                self.current["depth"] += 1
            elif "opblock" in tokens:
                methods = [t[len("opblock-"):] for t in tokens if t.startswith("opblock-")]
                methods = [m for m in methods if m in METHODS]
                if methods:
                    self.current = {"method": methods[0], "path": None, "depth": 1}
        elif tag == "span" and self.current is not None and self.current["path"] is None:
            if "opblock-summary-path" in tokens and values.get("data-path"):
                self.current["path"] = values["data-path"]

    def handle_endtag(self, tag):
        if tag == "div" and self.current is not None:
            self.current["depth"] -= 1
            if self.current["depth"] == 0:
                if self.current["path"]:
                    self.operations.append((self.current["method"], self.current["path"]))
                self.current = None


def parse_operations(dom):
    """The (method, path) of every operation block of the DOM dump, in document order, once each."""
    parser = OperationParser()
    parser.feed(dom or "")
    parser.close()
    seen = []
    for one in parser.operations:
        if one not in seen:
            seen.append(one)
    return seen


def count_operations(dom):
    """The number of distinct get operation blocks of a Swagger UI DOM dump, and their paths."""
    paths = [path for method, path in parse_operations(dom) if method == "get"]
    return len(paths), paths


def under_base(path, base_path):
    """True when path is base_path or below it, with no parent-directory step."""
    if ".." in path.split("/"):
        return False
    return path == base_path or path.startswith(base_path + "/")


def make_front(base, login):
    """The loopback server: every GET below the base path goes on to base with the login added."""
    parts = urlsplit(base)
    origin = "%s://%s" % (parts.scheme, parts.netloc)
    base_path = parts.path.rstrip("/")
    authorization = "Basic " + base64.b64encode(login.encode("utf-8")).decode("ascii")
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))   # never through a system proxy

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            path = urlsplit(self.path).path
            if not under_base(path, base_path):
                self.reply(404, "text/plain", b"", {})
                return
            request = urllib.request.Request(origin + self.path, headers={"Authorization": authorization})
            try:
                with opener.open(request, timeout=30) as answer:
                    self.reply(answer.status, answer.headers.get("Content-Type"), answer.read(), answer.headers)
            except urllib.error.HTTPError as ex:      # a refused or failed request, passed on as it is
                self.reply(ex.code, ex.headers.get("Content-Type"), ex.read(), ex.headers)
            except (urllib.error.URLError, OSError):
                self.reply(502, "text/plain", b"", {})

        def reply(self, code, content_type, payload, headers):
            self.send_response(code)
            if content_type:
                self.send_header("Content-Type", content_type)
            for name in PASSED_HEADERS:
                value = headers.get(name) if headers else None
                if value:
                    self.send_header(name, value)
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)

        def log_message(self, format, *args):  # noqa: A002 - no request log
            pass

    return ThreadingHTTPServer((HOST, 0), Handler), base_path


def run_browser(browser, url):
    """The DOM the browser prints for url.

    A browser on the Windows side of WSL reaches a port opened a moment ago only after WSL has forwarded
    it, so the first load can be refused; it then prints nothing and is started again.
    """
    command = [browser, "--headless=new", "--disable-gpu", "--virtual-time-budget=%d" % LAYOUT.VIRTUAL_TIME_MS,
               "--dump-dom", url]
    done = None
    for _ in range(LAYOUT.LOAD_ATTEMPTS):
        done = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                              timeout=LAYOUT.BROWSER_TIMEOUT_S)
        if done.stdout:
            break
        time.sleep(LAYOUT.LOAD_PAUSE_S)
    return done.stdout.decode("utf-8", "replace") if done else ""


def base_url(text):
    if not URL_PATTERN.match(text):
        raise argparse.ArgumentTypeError("not an http(s) URL: %r" % text)
    return text.rstrip("/")


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--base", required=True, type=base_url,
                   help="base URL of the API, e.g. http://localhost:52773/api/SC/basketrisk/v1")
    a = p.parse_args(argv)

    browser = find_browser()
    if browser is None:
        print("DOCS-RENDER-SKIP no browser")
        return 2

    login = "%s:%s" % (os.environ.get("BASKETRISK_API_USER", "superuser"),
                       os.environ.get("BASKETRISK_API_PASSWORD", "SYS"))
    front, base_path = make_front(a.base, login)
    thread = threading.Thread(target=front.serve_forever, daemon=True)
    thread.start()
    try:
        url = "http://%s:%d%s/docs" % (HOST, front.server_address[1], base_path)
        try:
            dom = run_browser(browser, url)
        except (OSError, subprocess.SubprocessError) as ex:
            print("DOCS-RENDER-FAIL the browser did not run: %s" % type(ex).__name__)
            return 1
    finally:
        front.shutdown()
        front.server_close()

    if not dom:
        print("DOCS-RENDER-FAIL the browser printed no page")
        return 1
    count, paths = count_operations(dom)
    others = [one for one in parse_operations(dom) if one[0] != "get"]
    if sorted(paths) != EXPECTED or others:
        print("DOCS-RENDER-FAIL get operations=%d paths=%s other=%s" % (count, sorted(paths), others))
        return 1
    print("DOCS-RENDER-OK operations=%d" % count)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
