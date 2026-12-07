#!/usr/bin/env python3
"""Hardened local SOAR webhook receiver for Wazuh advanced lab alerts."""
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import hmac
import json
import os
from pathlib import Path
import threading

LOG_PATH = Path(os.environ.get("SOAR_LOG_FILE", "/data/webhooks.jsonl"))
TOKEN = os.environ.get("SOAR_WEBHOOK_TOKEN", "")
MAX_BYTES = 1024 * 1024
MAX_LOG_BYTES = int(os.environ.get("SOAR_MAX_LOG_BYTES", str(5 * 1024 * 1024)))
_LOG_LOCK = threading.Lock()


def write_record(record, log_path=None, max_log_bytes=None):
    """Append an alert record to JSONL with thread locking and size rotation."""
    target = LOG_PATH if log_path is None else log_path
    limit = MAX_LOG_BYTES if max_log_bytes is None else max_log_bytes
    line = json.dumps(record) + "\n"
    with _LOG_LOCK:
        target.parent.mkdir(parents=True, exist_ok=True)
        if target.exists() and target.stat().st_size + len(line.encode("utf-8")) > limit:
            rotated = Path(f"{target}.1")
            target.replace(rotated)
        with target.open("a", encoding="utf-8") as fh:
            fh.write(line)


class Handler(BaseHTTPRequestHandler):
    def _respond(self, status, body):
        payload = json.dumps(body).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Cache-Control", "no-store")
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
        try:
            length = int(self.headers.get("Content-Length", "0") or 0)
        except ValueError:
            self._respond(400, {"error": "invalid content length"})
            return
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
        write_record(record)
        self._respond(202, {"status": "accepted"})

    def log_message(self, fmt, *args):
        return


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", 8080), Handler)
    server.serve_forever()
