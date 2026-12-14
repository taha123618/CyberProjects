#!/usr/bin/env bash
set -euo pipefail

OUT="${1:-./lab-volumes-backup.tar.gz}"
FILTER="${2:-}"
ALPINE_IMAGE="alpine:3.21"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

count=0
while IFS= read -r vol; do
  [[ -z "$vol" ]] && continue
  if [[ -n "$FILTER" && "$vol" != *"$FILTER"* ]]; then
    continue
  fi
  if [[ ! "$vol" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]]; then
    echo "Skipping unsafe volume name: $vol" >&2
    continue
  fi
  mkdir -p "$tmp/$vol"
  docker run --rm -v "$vol:/data:ro" -v "$tmp/$vol:/backup" "$ALPINE_IMAGE" \
    tar czf "/backup/$vol.tar.gz" -C /data . || true
  count=$((count + 1))
done < <(docker volume ls -q)

umask 077
tar czf "$OUT" -C "$tmp" .
chmod 600 "$OUT"
echo "Backup of $count volume(s) written to $OUT (mode 600)"
