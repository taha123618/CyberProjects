#!/usr/bin/env bash
set -euo pipefail

IN="${1:-./lab-volumes-backup.tar.gz}"
ALPINE_IMAGE="alpine:3.21"
[[ -f "$IN" ]] || { echo "Backup file not found: $IN" >&2; exit 1; }

# Reject archives containing absolute paths or parent-directory traversal.
validate_tar_paths() {
  local archive="$1"
  while IFS= read -r entry; do
    case "$entry" in
      /*|*/..|*/../*|..|../*)
        echo "Refusing unsafe archive entry in $archive: $entry" >&2
        return 1
        ;;
    esac
  done < <(tar tzf "$archive")
}

validate_tar_paths "$IN"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
tar xzf "$IN" -C "$tmp"

for vol_dir in "$tmp"/*; do
  [[ -d "$vol_dir" ]] || continue
  vol="$(basename "$vol_dir")"
  if [[ ! "$vol" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]]; then
    echo "Refusing unsafe volume name: $vol" >&2
    exit 1
  fi
  docker volume create "$vol" >/dev/null 2>&1 || true
  for archive in "$vol_dir"/*.tar.gz; do
    [[ -f "$archive" ]] || continue
    validate_tar_paths "$archive"
    docker run --rm -v "$vol:/data" -v "$archive:/backup.tar.gz:ro" "$ALPINE_IMAGE" \
      tar xzf /backup.tar.gz -C /data
  done
done
echo "Restore complete."
