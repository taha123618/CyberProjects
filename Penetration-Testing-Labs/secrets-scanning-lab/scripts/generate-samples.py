#!/usr/bin/env python3
"""Generate synthetic 'leaky' sample files for the secrets-scanning lab.

Run via ``scripts/setup.sh`` or ``scripts/validate.sh``. Secrets are assembled
at runtime from split fragments so that no complete secret is stored in the
repository (avoids secret-scanning push protection).
"""
from __future__ import annotations

import os
from pathlib import Path

LAB_DIR = Path(__file__).resolve().parent.parent
LEAKY = LAB_DIR / "samples" / "leaky"


def main() -> int:
    LEAKY.mkdir(parents=True, exist_ok=True)

    # Fragments are split so no contiguous secret appears in source.
    aws_key = "AKIA" + "IOSFODNN7EXAMPLE"
    aws_secret = "wJalrXUtnFEMI" + "/K7MDENG/bPxRfiCYEXAMPLEKEY"
    gh_token = "ghp_" + "a" * 36
    slack_token = "xox" + "b-123456789012-123456789012-abcdefghijklmnop"
    jwt = (
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9"
        + "."
        + "eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ"
        + "."
        + "SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c"
    )

    (LEAKY / "aws_keys.py").write_text(
        "# Example configuration leaking a (synthetic) AWS access key.\n"
        f'AWS_ACCESS_KEY_ID = "{aws_key}"\n'
        f'AWS_SECRET_ACCESS_KEY = "{aws_secret}"\n'
        'AWS_DEFAULT_REGION = "us-east-1"\n',
        encoding="utf-8",
    )

    (LEAKY / "github.env").write_text(
        "# Leaked personal access token (synthetic).\n"
        f"GITHUB_TOKEN={gh_token}\n"
        "GITHUB_USER=lab-user\n",
        encoding="utf-8",
    )

    (LEAKY / "slack.txt").write_text(
        f"Slack bot token (synthetic): {slack_token}\n",
        encoding="utf-8",
    )

    (LEAKY / "jwt.txt").write_text(
        f"Authorization: Bearer {jwt}\n",
        encoding="utf-8",
    )

    (LEAKY / "config.py").write_text(
        "# Application config with hard-coded credentials (synthetic).\n"
        'DB_HOST = "localhost"\n'
        'DB_USER = "app"\n'
        'password = "hunter2abc"\n'
        'api_key = "abcd1234' + 'efgh5678ijkl"\n'
        "DEBUG = True\n",
        encoding="utf-8",
    )

    print(f"Generated leaky samples in {LEAKY}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
