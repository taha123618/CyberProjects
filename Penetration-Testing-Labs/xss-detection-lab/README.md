# XSS Detection Lab

Offline detection of cross-site scripting payloads in HTTP request logs.

## Architecture

- `samples/` clean and malicious HTTP logs.
- `scripts/scan.py` offline payload detector.

## Prerequisites

- Python 3.10+

## Troubleshooting

- If no hits appear, check the log format and pattern list.

## References

- OWASP XSS Prevention Cheat Sheet
- MITRE ATT&CK T1059.007 (JavaScript)
