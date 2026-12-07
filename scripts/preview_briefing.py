#!/usr/bin/env python3
"""Serve web/index.html with fixture data, one fixture per UI state of the Monday briefing (D-29).

For looking at every block state in a browser without waiting for or changing IRIS. The fixtures are
the data section of data/briefing-expected.json with fixed changes: they exercise the page, they do
not test the server rules. The server listens on the loopback address only, serves two paths and
never calls IRIS.

Usage:
  python3 -I scripts/preview_briefing.py [--port N] [--state NAME]
  python3 -I scripts/preview_briefing.py --print-fixture NAME

  then open http://127.0.0.1:8765/index.html

States: ok, unavailable (every block), nodata (cards, board of baskets and suppliers), incomplete
(humidity board), unreadable (humidity board), notoday (business today), empty (every filtered view),
http401 and fail (the data request itself is refused or fails). Stdlib only.
"""
import argparse
import copy
import json
import re
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]
PAGE = ROOT / "web" / "index.html"
KEY = ROOT / "data" / "briefing-expected.json"
HOST = "127.0.0.1"
PORT = 8765

# the states whose data request fails as a whole have no fixture, only an HTTP status
REFUSED = {"http401": 401, "fail": 500}
STATES = ("ok", "unavailable", "nodata", "incomplete", "unreadable", "notoday", "empty") + tuple(REFUSED)

# the fix lines of BasketRisk.Briefing.Data (UI-SPEC "Fix lines")
FIX_OTHER = "Run scripts/check_briefing.sh to find the failing query, then press Refresh briefing."
FIX_PRODUCTION = ("Check the production with do ##class(BasketRisk.Setup.Production).Status() in the SC namespace, "
                  "then press Refresh briefing.")
DEFAULT_UNAVAILABLE_LINE = "Default order unavailable: sorted by basket code."


def load_data(path=KEY):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)["data"]


def not_ok(block, state, fix=None):
    """A block that is not ok holds only its state and fix; a weekly sentence also keeps its theme."""
    out = {"theme": block["theme"]} if "theme" in block else {}
    out.update(state=state, fix=fix)
    return out


def every_block(node, change):
    """The tree with change applied to every object that has a state; a block is not searched further."""
    if isinstance(node, dict):
        if "state" in node:
            return change(node)
        return {name: every_block(value, change) for name, value in node.items()}
    if isinstance(node, list):
        return [every_block(value, change) for value in node]
    return node


def unavailable(data):
    return every_block(data, lambda block: not_ok(block, "unavailable", FIX_OTHER))


def nodata(data):
    def empty_block(block):
        return not_ok(block, "noData")

    for name in ("cards", "views", "suppliers", "thisWeek"):
        if name in data:
            data[name] = every_block(data[name], empty_block)
    data["baskets"] = []     # without a bill of materials there is no basket row
    return data


def incomplete(data):
    data["board"]["complete"] = False
    return data


def unreadable(data):
    """The humidity board cannot be read: the blocks that need it (D-39)."""
    def blocked(block):
        return not_ok(block, "unavailable", FIX_PRODUCTION)

    data["board"] = blocked(data["board"])
    data["cards"]["issues"] = blocked(data["cards"]["issues"])
    data["views"]["issues"] = blocked(data["views"]["issues"])
    data["views"]["default"].update(order=sorted(x["basket"] for x in data["baskets"]),
                                    line=DEFAULT_UNAVAILABLE_LINE)
    for basket in data["baskets"]:
        for name in ("packable", "held"):
            basket[name] = blocked(basket[name])
        for name in ("components", "heldLots"):
            basket["detail"][name] = blocked(basket["detail"][name])
    data["thisWeek"] = [blocked(x) if x["theme"] in ("packable", "issues") else x for x in data["thisWeek"]]
    return data


def notoday(data):
    """The business today cannot be read: everything but the on-time card, which does not need it (D-06)."""
    on_time = data["cards"]["onTime"]
    data = every_block(data, lambda block: not_ok(block, "unavailable", FIX_PRODUCTION))
    data["cards"]["onTime"] = on_time
    return data


def empty(data):
    for name in ("late", "expiring", "issues"):
        view = data["views"][name]
        view["order"] = []
        view["line"] = re.sub(r"^Showing \d+ of ", "Showing 0 of ", view["line"])
    return data


CHANGES = {"ok": lambda data: data, "unavailable": unavailable, "nodata": nodata, "incomplete": incomplete,
           "unreadable": unreadable, "notoday": notoday, "empty": empty}


def fixture(name, data=None):
    """The body of GET data for a state. data is the key data section; it is never changed."""
    return CHANGES[name](copy.deepcopy(load_data() if data is None else data))


def make_server(state, port):
    """A server on the loopback address for one state. port 0 takes any free port."""
    status = REFUSED.get(state, 200)
    body = b"" if state in REFUSED else json.dumps(fixture(state)).encode("utf-8")

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            path = urlsplit(self.path).path
            if path == "/index.html":
                self.reply(200, "text/html; charset=utf-8", PAGE.read_bytes())
            elif path == "/data":
                # a refused request has no body. Unlike the real one it has no WWW-Authenticate header, so
                # the browser shows the text of the page instead of its password dialog
                self.reply(status, "application/json; charset=utf-8", body)
            else:
                self.reply(404, "text/plain; charset=utf-8", b"not found")

        def reply(self, code, content_type, payload):
            self.send_response(code)
            self.send_header("Content-Type", content_type)
            self.send_header("Content-Length", str(len(payload)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(payload)

        def log_message(self, format, *args):  # noqa: A002 - no request log
            pass

    return ThreadingHTTPServer((HOST, port), Handler)


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--port", type=int, default=PORT)
    p.add_argument("--state", choices=STATES, default="ok")
    p.add_argument("--print-fixture", choices=tuple(CHANGES), metavar="NAME",
                   help="write the fixture JSON of a state and exit: %s" % ", ".join(CHANGES))
    a = p.parse_args(argv)
    if a.print_fixture:
        json.dump(fixture(a.print_fixture), sys.stdout)
        print()
        return 0
    try:
        server = make_server(a.state, a.port)
    except OSError as ex:
        print("preview_briefing: cannot listen on %s:%d: %s" % (HOST, a.port, ex), file=sys.stderr)
        return 1
    print("preview state=%s: open http://%s:%d/index.html (Ctrl+C stops)" % (a.state, HOST, server.server_address[1]),
          flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
