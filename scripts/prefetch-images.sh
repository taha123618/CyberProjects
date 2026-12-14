#!/usr/bin/env bash
set -euo pipefail

images=(
  "alpine:3.21"
  "ubuntu:22.04"
)
for img in "${images[@]}"; do
  echo "Pulling $img"
  docker pull "$img" || true
done
echo "Prefetch complete."
