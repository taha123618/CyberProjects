#!/usr/bin/env python3
"""Purple-Team Bridge: convert API security lab evidence into Elastic Common Schema (ECS) NDJSON."""
from __future__ import annotations

import argparse
import datetime
import json
import pathlib
import sys

SYNTHETIC_API_EVENTS = [
    {"action": "login_failed", "user": "alice", "source_ip": "198.51.100.55", "path": "/login", "status": 401},
    {"action": "login_failed", "user": "alice", "source_ip": "198.51.100.55", "path": "/login", "status": 401},
    {"action": "idor_read", "user": "alice", "tenant": "alpha", "target_tenant": "beta", "source_ip": "198.51.100.55", "path": "/api/users/202", "status": 200},
]


def to_ecs(records: list[dict]) -> list[dict]:
    now = datetime.datetime.now(datetime.timezone.utc)
    ecs_rows = []
    for idx, rec in enumerate(records):
        ts = (now + datetime.timedelta(seconds=idx)).isoformat().replace("+00:00", "Z")
        status = int(rec.get("status", 200))
        action = str(rec.get("action", "api_request"))
        outcome = "failure" if status >= 400 else "success"
        category = ["authentication"] if "login" in action else ["web"]
        ecs_rows.append({
            "@timestamp": ts,
            "ecs": {"version": "8.11.0"},
            "event": {"category": category, "action": action, "outcome": outcome},
            "service": {"name": "pentest-api-lab"},
            "source": {"ip": str(rec.get("source_ip", "127.0.0.1"))},
            "user": {"name": str(rec.get("user", "anonymous"))},
            "url": {"path": str(rec.get("path", "/"))},
            "http": {"response": {"status_code": status}},
            "labels": {
                "actor_tenant": str(rec.get("tenant", "unknown")),
                "target_tenant": str(rec.get("target_tenant", rec.get("tenant", "unknown"))),
            },
        })
    return ecs_rows


def main() -> int:
    parser = argparse.ArgumentParser(description="Convert API lab audit logs into ECS NDJSON for Elastic Security.")
    parser.add_argument("--input", type=pathlib.Path, help="Input JSON array or NDJSON file")
    parser.add_argument("--sample", action="store_true", help="Use built-in synthetic API abuse events")
    parser.add_argument("--output", type=pathlib.Path, required=True, help="Output ECS .jsonl path")
    args = parser.parse_args()

    if args.sample:
        records = SYNTHETIC_API_EVENTS
    elif args.input:
        raw = args.input.read_text(encoding="utf-8").strip()
        if raw.startswith("["):
            records = json.loads(raw)
        else:
            records = [json.loads(line) for line in raw.splitlines() if line.strip()]
    else:
        print("Provide either --input <file> or --sample", file=sys.stderr)
        return 2

    ecs_rows = to_ecs(records)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text("\n".join(json.dumps(r) for r in ecs_rows) + "\n", encoding="utf-8")
    print(f"Wrote {len(ecs_rows)} ECS event(s) to {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
