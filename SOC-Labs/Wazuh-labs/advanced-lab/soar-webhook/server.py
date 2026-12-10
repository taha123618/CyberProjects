#!/usr/bin/env python3
"""Hardened local SOAR webhook receiver for Wazuh advanced lab alerts."""
from collections import defaultdict, deque
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import hmac
import json
import os
from pathlib import Path
import threading
import time

LOG_PATH = Path(os.environ.get("SOAR_LOG_FILE", "/data/webhooks.jsonl"))
TOKEN_FILE = os.environ.get("SOAR_TOKEN_FILE", "")
TOKEN = os.environ.get("SOAR_WEBHOOK_TOKEN", "")
MAX_BYTES = 1024 * 1024
MAX_LOG_BYTES = int(os.environ.get("SOAR_MAX_LOG_BYTES", str(5 * 1024 * 1024)))
RATE_LIMIT_MAX_REQ = int(os.environ.get("SOAR_RATE_LIMIT_REQ", "240"))
RATE_LIMIT_WINDOW_SEC = int(os.environ.get("SOAR_RATE_LIMIT_WINDOW", "60"))
MAX_CONCURRENT_REQUESTS = int(os.environ.get("SOAR_MAX_CONCURRENT", "32"))
_LOG_LOCK = threading.Lock()
_RATE_LOCK = threading.Lock()
_REQUEST_LOG = defaultdict(deque)
_CONN_SEMAPHORE = threading.BoundedSemaphore(MAX_CONCURRENT_REQUESTS)


def load_token(token_file=None, env_token=None):
    """Resolve active bearer token from mounted file or environment."""
    tf = TOKEN_FILE if token_file is None else token_file
    if tf and Path(tf).is_file():
        secret = Path(tf).read_text(encoding="utf-8").strip()
        if secret:
            return secret
    if env_token is not None:
        return env_token.strip()
    return (TOKEN or os.environ.get("SOAR_WEBHOOK_TOKEN", "")).strip()


def check_rate_limit(client_ip, now=None):
    """Sliding-window per-IP rate limiter with stale bucket cleanup."""
    ts = time.monotonic() if now is None else now
    cutoff = ts - RATE_LIMIT_WINDOW_SEC
    with _RATE_LOCK:
        if len(_REQUEST_LOG) > 1024:
            stale = [k for k, q in _REQUEST_LOG.items() if not q or q[-1] < cutoff]
            for k in stale:
                del _REQUEST_LOG[k]
        bucket = _REQUEST_LOG[client_ip]
        while bucket and bucket[0] < cutoff:
            bucket.popleft()
        if len(bucket) >= RATE_LIMIT_MAX_REQ:
            return False
        bucket.append(ts)
        return True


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
    timeout = 10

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
        if not _CONN_SEMAPHORE.acquire(blocking=False):
            self._respond(503, {"error": "server busy"})
            return
        try:
            if self.path != "/alerts":
                self._respond(404, {"error": "not found"})
                return
            client_ip = self.client_address[0] if self.client_address else "unknown"
            if not check_rate_limit(client_ip):
                self._respond(429, {"error": "rate limit exceeded"})
                return
            active_token = load_token()
            if not active_token:
                self._respond(503, {"error": "token not configured"})
                return
            auth = self.headers.get("Authorization", "")
            expected = f"Bearer {active_token}"
            if not hmac.compare_digest(auth, expected):
                self._respond(401, {"error": "unauthorized"})
                return
            ctype = (self.headers.get("Content-Type") or "").split(";")[0].strip().lower()
            if ctype and ctype != "application/json":
                self._respond(415, {"error": "unsupported media type"})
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
            if not isinstance(alert, dict):
                self._respond(400, {"error": "alert payload must be a JSON object"})
                return
            record = {
                "received_at": datetime.now(timezone.utc).isoformat(),
                "alert": alert,
            }
            write_record(record)
            self._respond(202, {"status": "accepted"})
        finally:
            _CONN_SEMAPHORE.release()

    def log_message(self, fmt, *args):
        return


if __name__ == "__main__":
    if not load_token():
        raise SystemExit("Refusing to start adv-soar without SOAR_WEBHOOK_TOKEN or SOAR_TOKEN_FILE.")
    server = ThreadingHTTPServer(("0.0.0.0", 8080), Handler)
    server.timeout = 10
    server.serve_forever()
