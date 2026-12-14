#!/usr/bin/env bash
set -euo pipefail

OUT="${1:-./lab-volumes-backup.tar.gz}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

docker volume ls -q | while read -r vol; do
  [ -z "$vol" ] && continue
  mkdir -p "$tmp/$vol"
  docker run --rm -v "$vol:/data" -v "$tmp/$vol:/backup" alpine tar czf "/backup/$vol.tar.gz" -C /data . || true
done

tar czf "$OUT" -C "$tmp" .
echo "Backup written to $OUT"
