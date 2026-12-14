#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-./lab-results.tar.gz}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

find "$ROOT" -type d -name evidence -print0 | while IFS= read -r -d '' dir; do
  rel="${dir#$ROOT/}"
  mkdir -p "$tmp/$(dirname "$rel")"
  cp -R "$dir" "$tmp/$rel" 2>/dev/null || true
done

tar czf "$OUT" -C "$tmp" .
echo "Results exported to $OUT"
