#!/usr/bin/env python3
"""Generate RFC 3164 syslog events for testing OSSIM custom plugins & correlation directives."""
import datetime
import socket
import sys


def main() -> int:
    target_ip = sys.argv[1] if len(sys.argv) > 1 else "127.0.0.1"
    target_port = int(sys.argv[2]) if len(sys.argv) > 2 else 514
    dry_run = "--dry-run" in sys.argv

    now = datetime.datetime.now(datetime.timezone.utc).strftime("%b %d %H:%M:%S")
    messages = [
        f"<134>{now} lab-web-01 lab-app: AUTH_FAIL src=198.51.100.77 user=admin",
        f"<134>{now} lab-web-01 lab-app: AUTH_FAIL src=198.51.100.77 user=root",
        f"<134>{now} lab-web-01 lab-app: AUTH_FAIL src=198.51.100.77 user=labops",
    ]
    if dry_run:
        for m in messages:
            print(m)
        return 0

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        for m in messages:
            sock.sendto(m.encode("utf-8"), (target_ip, target_port))
            print(f"SENT -> {target_ip}:{target_port}: {m}")
    finally:
        sock.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
