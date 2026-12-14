#!/usr/bin/env bash
set -euo pipefail

IN="${1:-./lab-volumes-backup.tar.gz}"
[ -f "$IN" ] || { echo "Backup file not found: $IN"; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
tar xzf "$IN" -C "$tmp"

for vol_dir in "$tmp"/*; do
  [ -d "$vol_dir" ] || continue
  vol="$(basename "$vol_dir")"
  docker volume create "$vol" >/dev/null 2>&1 || true
  for archive in "$vol_dir"/*.tar.gz; do
    [ -f "$archive" ] || continue
    docker run --rm -v "$vol:/data" -v "$archive:/backup.tar.gz:ro" alpine tar xzf /backup.tar.gz -C /data
  done
done
echo "Restore complete."
