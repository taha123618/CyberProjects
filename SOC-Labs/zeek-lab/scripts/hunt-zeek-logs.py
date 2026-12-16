#!/usr/bin/env python3
"""Parse Zeek JSON logs (conn.log, http.log, notice.log) for SOC threat hunting."""
import collections
import json
import pathlib
import sys

LOG_DIR = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path("logs")


def load_jsonl(path: pathlib.Path):
    if not path.exists():
        return []
    rows = []
    for line in path.read_text(encoding="utf-8", errors="ignore").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        try:
            rows.append(json.loads(line))
        except json.JSONDecodeError:
            continue
    return rows


def main() -> int:
    notices = load_jsonl(LOG_DIR / "notice.log")
    http_rows = load_jsonl(LOG_DIR / "http.log")
    conn_rows = load_jsonl(LOG_DIR / "conn.log")

    print(f"Connections: {len(conn_rows)} | HTTP requests: {len(http_rows)} | Notices: {len(notices)}")
    if notices:
        print("\n=== Zeek Behavioral Notices ===")
        for n in notices[-15:]:
            print(f"- [{n.get('note')}] {n.get('msg')}")

    ua_counts = collections.Counter(r.get("user_agent", "<none>") for r in http_rows)
    if ua_counts:
        print("\n=== Top HTTP User-Agents ===")
        for ua, cnt in ua_counts.most_common(5):
            print(f"- {cnt}x {ua}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
