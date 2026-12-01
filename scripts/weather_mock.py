#!/usr/bin/env python3
"""Serve the recorded Open-Meteo JSON for ANY GET path (the `weather-mock` container).

`python -m http.server` answers 404 for /v1/forecast, so this is a tiny stdlib handler that
returns the whole recorded file for every path and query. It never filters by start/end: the
Business Service filters by simulated time (D-17).

Environment:
    WEATHER_FILE  recorded JSON to serve (default /data/weather-replay.json)
    WEATHER_PORT  listen port (default 8080)

Run by docker-compose.basketrisk.yml; also runnable on the host for a quick look:
    WEATHER_FILE=data/weather-replay.json python3 scripts/weather_mock.py
"""
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


def make_handler(data: bytes) -> type[BaseHTTPRequestHandler]:
    """Return a handler class that answers every GET with `data` as application/json."""

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def log_message(self, format: str, *args) -> None:  # noqa: A002 - silence request log
            pass

    return Handler


def main() -> None:
    data = Path(os.environ.get("WEATHER_FILE", "/data/weather-replay.json")).read_bytes()
    port = int(os.environ.get("WEATHER_PORT", "8080"))
    ThreadingHTTPServer(("0.0.0.0", port), make_handler(data)).serve_forever()


if __name__ == "__main__":
    main()
