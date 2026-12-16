#!/usr/bin/env python3
"""Benign isolated Red-Team / Purple-Team detection telemetry emitter (zero malware)."""
from __future__ import annotations

import json
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, HTTPServer

BEACON_PROFILES = [
    {
        "profile": "periodic-http-checkin",
        "mitre_technique": "T1071.001",
        "interval_sec": 60,
        "jitter_pct": 10,
        "sample_uri": "/api/v1/status/heartbeat",
        "soc_detection_hint": "Hunt fixed-interval HTTP beacons in Zeek http.log / Elastic ECS.",
    },
    {
        "profile": "dns-txt-telemetry",
        "mitre_technique": "T1071.004",
        "interval_sec": 120,
        "jitter_pct": 15,
        "sample_query": "checkin.lab.test",
        "soc_detection_hint": "Alert on anomalous TXT query entropy and beacon regularity in Zeek dns.log.",
    },
]


class TelemetryHandler(BaseHTTPRequestHandler):
    def do_GET(self) -> None:
        if self.path == "/healthz":
            payload = {"status": "ok", "service": "purple-team-telemetry-sandbox"}
        elif self.path == "/profiles":
            payload = {
                "timestamp": datetime.now(timezone.utc).isoformat(),
                "notice": "Benign synthetic telemetry profiles for SOC detection validation only.",
                "profiles": BEACON_PROFILES,
            }
        else:
            self.send_response(404)
            self.end_headers()
            return
        body = json.dumps(payload).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt: str, *args: object) -> None:
        return


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8443), TelemetryHandler).serve_forever()
