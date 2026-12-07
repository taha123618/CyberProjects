#!/usr/bin/env python3
"""Minimal local SOAR webhook receiver for Wazuh advanced lab alerts."""
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import hmac
import json
import os
from pathlib import Path

LOG_PATH = Path(os.environ.get("SOAR_LOG_FILE", "/data/webhooks.jsonl"))
TOKEN = os.environ.get("SOAR_WEBHOOK_TOKEN", "")
MAX_BYTES = 1024 * 1024


class Handler(BaseHTTPRequestHandler):
    def _respond(self, status, body):
        payload = json.dumps(body).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def do_GET(self):
        if self.path == "/health":
            self._respond(200, {"status": "ok"})
            return
        self._respond(404, {"error": "not found"})

    def do_POST(self):
        if self.path != "/alerts":
            self._respond(404, {"error": "not found"})
            return
        if TOKEN:
            auth = self.headers.get("Authorization", "")
            expected = f"Bearer {TOKEN}"
            if not hmac.compare_digest(auth, expected):
                self._respond(401, {"error": "unauthorized"})
                return
        length = int(self.headers.get("Content-Length", "0") or 0)
        if length <= 0 or length > MAX_BYTES:
            self._respond(400, {"error": "invalid content length"})
            return
        raw = self.rfile.read(length)
        try:
            alert = json.loads(raw.decode("utf-8"))
        except (UnicodeDecodeError, ValueError):
            self._respond(400, {"error": "invalid json"})
            return
        record = {
            "received_at": datetime.now(timezone.utc).isoformat(),
            "alert": alert,
        }
        LOG_PATH.parent.mkdir(parents=True, exist_ok=True)
        with LOG_PATH.open("a", encoding="utf-8") as fh:
            fh.write(json.dumps(record) + "\n")
        self._respond(202, {"status": "accepted"})

    def log_message(self, fmt, *args):
        return


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", 8080), Handler)
    server.serve_forever()
