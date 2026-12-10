#!/usr/bin/env python3
"""Enterprise mutual-TLS SOAR webhook receiver with rate limiting and rotation."""
from collections import defaultdict, deque
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, HTTPServer, ThreadingHTTPServer
import hmac
import json
import os
from pathlib import Path
import ssl
import threading
import time

LOG_PATH = Path(os.environ.get("SOAR_LOG_FILE", "/data/webhooks.jsonl"))
TOKEN_FILE = os.environ.get("SOAR_TOKEN_FILE", "")
MAX_BYTES = 1024 * 1024
MAX_LOG_BYTES = int(os.environ.get("SOAR_MAX_LOG_BYTES", str(5 * 1024 * 1024)))
MAX_LOG_BACKUPS = int(os.environ.get("SOAR_MAX_LOG_BACKUPS", "3"))
RATE_LIMIT_MAX_REQ = int(os.environ.get("SOAR_RATE_LIMIT_REQ", "120"))
RATE_LIMIT_WINDOW_SEC = int(os.environ.get("SOAR_RATE_LIMIT_WINDOW", "60"))
MAX_CONCURRENT_REQUESTS = int(os.environ.get("SOAR_MAX_CONCURRENT", "32"))

_LOG_LOCK = threading.Lock()
_RATE_LOCK = threading.Lock()
_REQUEST_LOG = defaultdict(deque)
_CONN_SEMAPHORE = threading.BoundedSemaphore(MAX_CONCURRENT_REQUESTS)


def load_token(token_file=None, env_token=None):
    """Load SOAR bearer token from mounted secret file first, then env var."""
    tf = TOKEN_FILE if token_file is None else token_file
    if tf and Path(tf).is_file():
        secret = Path(tf).read_text(encoding="utf-8").strip()
        if secret:
            return secret
    return (os.environ.get("SOAR_WEBHOOK_TOKEN", "") if env_token is None else env_token).strip()


TOKEN = load_token()


def check_rate_limit(bucket_key, now=None, max_req=None):
    """Sliding-window rate limiter keyed by client IP or (client IP, agent ID)."""
    ts = time.monotonic() if now is None else now
    limit = RATE_LIMIT_MAX_REQ if max_req is None else max_req
    cutoff = ts - RATE_LIMIT_WINDOW_SEC
    with _RATE_LOCK:
        if len(_REQUEST_LOG) > 1024:
            stale = [k for k, q in _REQUEST_LOG.items() if not q or q[-1] < cutoff]
            for k in stale:
                del _REQUEST_LOG[k]
        bucket = _REQUEST_LOG[bucket_key]
        while bucket and bucket[0] < cutoff:
            bucket.popleft()
        if len(bucket) >= limit:
            return False
        bucket.append(ts)
        return True


def write_record(record, log_path=None, max_log_bytes=None, max_backups=None):
    """Append JSONL record atomically under lock with bounded multi-generation rotation."""
    target = LOG_PATH if log_path is None else log_path
    limit = MAX_LOG_BYTES if max_log_bytes is None else max_log_bytes
    backups = MAX_LOG_BACKUPS if max_backups is None else max_backups
    line = json.dumps(record) + "\n"
    encoded_len = len(line.encode("utf-8"))
    with _LOG_LOCK:
        target.parent.mkdir(parents=True, exist_ok=True)
        if target.exists() and target.stat().st_size + encoded_len > limit:
            for idx in range(backups, 0, -1):
                src = target if idx == 1 else Path(f"{target}.{idx - 1}")
                dst = Path(f"{target}.{idx}")
                if src.exists():
                    src.replace(dst)
        with target.open("a", encoding="utf-8") as fh:
            fh.write(line)


class _LoopbackHealthHandler(BaseHTTPRequestHandler):
    timeout = 5

    def do_GET(self):
        if self.path == "/healthz":
            body = b'{"status":"ok"}'
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("X-Content-Type-Options", "nosniff")
            self.end_headers()
            self.wfile.write(body)
            return
        self.send_response(404)
        self.end_headers()

    def log_message(self, fmt, *args):
        return


class Handler(BaseHTTPRequestHandler):
    timeout = 10

    def _respond(self, status, body):
        payload = json.dumps(body).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.send_header("Strict-Transport-Security", "max-age=31536000; includeSubDomains")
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
            outer_ip_cap = max(RATE_LIMIT_MAX_REQ * 5, 600)
            if not check_rate_limit(("ip_cap", client_ip), max_req=outer_ip_cap):
                self._respond(429, {"error": "rate limit exceeded"})
                return
            active_token = TOKEN or load_token()
            if not active_token:
                self._respond(503, {"error": "token not configured"})
                return
            auth = self.headers.get("Authorization", "")
            if not hmac.compare_digest(auth, f"Bearer {active_token}"):
                check_rate_limit((client_ip, "_unscoped"))
                self._respond(401, {"error": "unauthorized"})
                return
            ctype = (self.headers.get("Content-Type") or "").split(";")[0].strip().lower()
            if ctype != "application/json":
                check_rate_limit((client_ip, "_unscoped"))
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
            agent_id = None
            if isinstance(alert.get("agent"), dict) and alert["agent"].get("id"):
                agent_id = str(alert["agent"]["id"])
            bucket_key = (client_ip, f"agent:{agent_id}") if agent_id else (client_ip, "_unscoped")
            if not check_rate_limit(bucket_key):
                self._respond(429, {"error": "rate limit exceeded"})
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


def create_mtls_context(cert_path, key_path, ca_path):
    """Build TLS >=1.2 server context enforcing client certificate verification."""
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.minimum_version = ssl.TLSVersion.TLSv1_2
    ctx.load_cert_chain(certfile=cert_path, keyfile=key_path)
    ctx.load_verify_locations(cafile=ca_path)
    ctx.verify_mode = ssl.CERT_REQUIRED
    return ctx


if __name__ == "__main__":
    if not TOKEN:
        raise SystemExit("SOAR token missing: configure SOAR_TOKEN_FILE or SOAR_WEBHOOK_TOKEN.")
    cert = os.environ.get("SOAR_TLS_CERT", "")
    key = os.environ.get("SOAR_TLS_KEY", "")
    ca = os.environ.get("SOAR_TLS_CA", "")
    if not (cert and key and ca):
        raise SystemExit("mTLS requires SOAR_TLS_CERT, SOAR_TLS_KEY, and SOAR_TLS_CA.")

    port = int(os.environ.get("SOAR_LISTEN_PORT", "8443"))
    server = ThreadingHTTPServer(("0.0.0.0", port), Handler)
    server.timeout = 10
    server.socket = create_mtls_context(cert, key, ca).wrap_socket(server.socket, server_side=True)

    health_port = int(os.environ.get("SOAR_HEALTH_PORT", "8081"))
    health_server = HTTPServer(("127.0.0.1", health_port), _LoopbackHealthHandler)
    health_server.timeout = 5
    threading.Thread(target=health_server.serve_forever, daemon=True).start()

    server.serve_forever()
