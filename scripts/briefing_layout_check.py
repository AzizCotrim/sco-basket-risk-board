#!/usr/bin/env python3
"""Measure the layout criteria of the briefing polish (06-UI-SPEC.md) in a headless Chromium browser.

For each preview state it starts scripts/preview_briefing.py on a free port, then its own server on the
loopback address that serves the page under test as /index.html and a harness page as /layout-check.html,
and passes every other GET on to the preview server. The harness (scripts/briefing_layout_check.js) loads
the page in one iframe per viewport, measures it and writes the results into its own DOM, which the
browser prints with --dump-dom. Nothing here reaches IRIS.

Usage:
  python3 -I scripts/briefing_layout_check.py [--state NAME ...] [--only AC-n ...]
                                              [--page FILE] [--compare-text BASE_FILE]

  --state         a preview state, repeatable (default: every state)
  --only          a criterion, repeatable (default: every criterion)
  --page          the page under test (default: web/index.html)
  --compare-text  AC-20: also render BASE_FILE and compare the words of both pages in every state

Output: one line per measurement, "LAYOUT <AC-n> <state> <viewport> pass|fail <measured>", then
LAYOUT-CHECK-OK criteria=<n> states=<n> (exit 0) or LAYOUT-CHECK-FAIL <first failing criterion> (exit 1).
The browser is BASKETRISK_CHROME, else Chrome on the Windows side of WSL, else chromium or google-chrome
on PATH; with none it prints LAYOUT-CHECK-SKIP no browser (exit 2). Stdlib only.
"""
import argparse
import html
import importlib.util
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]
PREVIEW = ROOT / "scripts" / "preview_briefing.py"
HARNESS_JS = ROOT / "scripts" / "briefing_layout_check.js"
PAGE = ROOT / "web" / "index.html"
HOST = "127.0.0.1"
WINDOWS_CHROME = "/mnt/c/Program Files/Google/Chrome/Application/chrome.exe"
VIRTUAL_TIME_MS = 20000
BROWSER_TIMEOUT_S = 120
LOAD_ATTEMPTS = 10
LOAD_PAUSE_S = 1

# criterion -> the states it is measured in; None means every state
ALL_STATES = None
CRITERIA = {"AC-%d" % n: ("ok",) for n in range(1, 21)}
CRITERIA.update({"AC-4": ALL_STATES, "AC-8": ("nodata",), "AC-9": ("unavailable",), "AC-10": ALL_STATES,
                 "AC-13": ALL_STATES, "AC-20": ALL_STATES, "AC-23": ALL_STATES})
COMPARE = "AC-20"       # measured only with --compare-text

HARNESS_HTML = """<!DOCTYPE html>
<html lang="en">
<head><meta charset="utf-8"><title>layout check</title>
<style>html, body { margin: 0; padding: 0; } iframe { display: block; border: 0; }</style></head>
<body>
<pre id="result"></pre>
<script>window.LAYOUT_CONFIG = %s;</script>
<script>%s</script>
</body>
</html>
"""


def preview_states():
    spec = importlib.util.spec_from_file_location("preview_briefing", PREVIEW)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.STATES


def find_browser():
    named = os.environ.get("BASKETRISK_CHROME")
    if named:
        return named if Path(named).is_file() else shutil.which(named)
    if Path(WINDOWS_CHROME).is_file():
        return WINDOWS_CHROME
    for name in ("chromium", "chromium-browser", "google-chrome"):
        found = shutil.which(name)
        if found:
            return found
    return None


def free_port():
    with socket.socket() as sock:
        sock.bind((HOST, 0))
        return sock.getsockname()[1]


def start_preview(state):
    """The preview server of one state as a subprocess, once it says it is listening."""
    port = free_port()
    process = subprocess.Popen([sys.executable, "-I", str(PREVIEW), "--port", str(port), "--state", state],
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    first = process.stdout.readline()
    if not first.startswith("preview state="):
        process.kill()
        _, error = process.communicate()
        raise RuntimeError("preview server did not start: %s" % error.strip())
    return process, port


def stop_preview(process):
    process.terminate()
    try:
        process.communicate(timeout=10)
    except subprocess.TimeoutExpired:
        process.kill()
        process.communicate()


def make_front(preview_port, files):
    """The server the browser talks to: the fixed files, then every other GET from the preview server."""
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))   # never through a system proxy

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            path = urlsplit(self.path).path
            if path in files:
                self.reply(200, "text/html; charset=utf-8", files[path])
                return
            try:
                with opener.open("http://%s:%d%s" % (HOST, preview_port, self.path), timeout=10) as answer:
                    self.reply(answer.status, answer.headers.get("Content-Type"), answer.read())
            except urllib.error.HTTPError as ex:      # a refused or failed data request, passed on as it is
                self.reply(ex.code, ex.headers.get("Content-Type"), ex.read())

        def reply(self, code, content_type, payload):
            self.send_response(code)
            if content_type:
                self.send_header("Content-Type", content_type)
            self.send_header("Content-Length", str(len(payload)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(payload)

        def log_message(self, format, *args):  # noqa: A002 - no request log
            pass

    return ThreadingHTTPServer((HOST, 0), Handler)


def run_browser(browser, url):
    """The result of the harness at url.

    A browser on the Windows side of WSL reaches a port opened a moment ago only after WSL has forwarded
    it, so the first load can be refused; the browser then prints nothing and is started again.
    """
    command = [browser, "--headless=new", "--disable-gpu", "--virtual-time-budget=%d" % VIRTUAL_TIME_MS,
               "--dump-dom", url]
    for attempt in range(LOAD_ATTEMPTS):
        done = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=BROWSER_TIMEOUT_S)
        if done.stdout:
            break
        time.sleep(LOAD_PAUSE_S)
    found = re.search(r'<pre id="result">(.*?)</pre>', done.stdout.decode("utf-8", "replace"), re.S)
    if not found or not found.group(1):
        raise RuntimeError("the harness wrote no result (browser exit %d)" % done.returncode)
    result = json.loads(html.unescape(found.group(1)))
    if not result.get("done"):
        raise RuntimeError("the harness did not finish; last measurement: %s" % result.get("results", [])[-1:])
    return result


def measure_state(browser, state, wanted, page, base):
    """The measurements of one state: a list of {ac, viewport, pass, measured}. base is the page that
    AC-20 compares with, or None."""
    config = {"state": state, "criteria": wanted}
    harness = HARNESS_HTML % (json.dumps(config), HARNESS_JS.read_text(encoding="utf-8"))
    files = {"/index.html": Path(page).read_bytes(), "/layout-check.html": harness.encode("utf-8")}
    if base is not None:
        files["/base.html"] = Path(base).read_bytes()
    preview, preview_port = start_preview(state)
    try:
        front = make_front(preview_port, files)
        thread = threading.Thread(target=front.serve_forever, daemon=True)
        thread.start()
        try:
            url = "http://%s:%d/layout-check.html" % (HOST, front.server_address[1])
            return run_browser(browser, url)["results"]
        finally:
            front.shutdown()
            front.server_close()
    finally:
        stop_preview(preview)


def number(criterion):
    return int(criterion.split("-")[1])


def main(argv):
    states = preview_states()
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--state", action="append", choices=states)
    p.add_argument("--only", action="append", choices=sorted(CRITERIA, key=number), metavar="AC-n")
    p.add_argument("--page", default=str(PAGE))
    p.add_argument("--compare-text", metavar="BASE_FILE")
    a = p.parse_args(argv)
    chosen = a.state or list(states)
    criteria = sorted(set(a.only or CRITERIA), key=number)
    if a.compare_text is None:
        if a.only and COMPARE in a.only:
            p.error("%s needs --compare-text BASE_FILE" % COMPARE)
        criteria = [c for c in criteria if c != COMPARE]

    browser = find_browser()
    if browser is None:
        print("LAYOUT-CHECK-SKIP no browser")
        return 2

    measured = set()
    failed = []
    for state in chosen:
        wanted = [c for c in criteria if CRITERIA[c] is ALL_STATES or state in CRITERIA[c]]
        if not wanted:
            continue
        try:
            results = measure_state(browser, state, wanted, a.page, a.compare_text)
        except (RuntimeError, OSError, ValueError, subprocess.SubprocessError) as ex:
            print("LAYOUT harness %s - fail %s" % (state, ex))
            failed.append("harness %s" % state)
            continue
        for one in results:
            verdict = "pass" if one["pass"] else "fail"
            print("LAYOUT %s %s %s %s %s" % (one["ac"], state, one["viewport"], verdict, one["measured"]), flush=True)
            measured.add(one["ac"])
            if not one["pass"]:
                failed.append("%s %s %s" % (one["ac"], state, one["viewport"]))

    # a criterion that was asked for and never measured is a failure, never a silent pass
    for criterion in criteria:
        if criterion not in measured:
            failed.append("%s not measured" % criterion)
    if failed:
        print("LAYOUT-CHECK-FAIL %s" % failed[0])
        return 1
    print("LAYOUT-CHECK-OK criteria=%d states=%d" % (len(measured), len(chosen)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
