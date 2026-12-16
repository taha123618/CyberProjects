#!/usr/bin/env python3
"""Isolated RFC 5737 mock MISP/Cortex/TheHive enrichment responder for SOAR lab testing."""
from __future__ import annotations

import json
from http.server import BaseHTTPRequestHandler, HTTPServer

KNOWN_IOCS = {
    "198.51.100.42": {
        "threat_level": "high",
        "source": "MISP-Synthetic-Feed",
        "tags": ["tlp:amber", "misp-galaxy:mitre-attack-pattern=\"T1071\""],
        "cortex_verdict": "malicious",
    },
    "203.0.113.77": {
        "threat_level": "medium",
        "source": "MISP-Synthetic-Feed",
        "tags": ["tlp:green", "misp-galaxy:mitre-attack-pattern=\"T1110\""],
        "cortex_verdict": "suspicious",
    },
}


class Handler(BaseHTTPRequestHandler):
    def _send(self, code: int, payload: dict) -> None:
        body = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        if self.path == "/healthz":
            self._send(200, {"status": "ok", "service": "soar-enrichment-relay"})
            return
        self._send(404, {"error": "not_found"})

    def do_POST(self) -> None:
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(min(length, 65536))
        try:
            req = json.loads(raw.decode("utf-8") or "{}")
        except json.JSONDecodeError:
            self._send(400, {"error": "invalid_json"})
            return

        if self.path == "/enrich":
            ip = str(req.get("src_ip", ""))
            hit = KNOWN_IOCS.get(ip)
            self._send(200, {
                "observable": ip,
                "matched": hit is not None,
                "enrichment": hit or {"threat_level": "info", "cortex_verdict": "benign"},
                "thehive_action": "create_case" if hit else "log_only",
            })
            return

        if self.path == "/thehive/case":
            self._send(201, {
                "case_id": "CASE-SIM-001",
                "status": "Open",
                "title": req.get("title", "SOAR Automated Triage Case"),
            })
            return

        self._send(404, {"error": "unknown_route"})

    def log_message(self, fmt: str, *args: object) -> None:
        return


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8088), Handler).serve_forever()
