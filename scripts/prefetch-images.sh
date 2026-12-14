#!/usr/bin/env bash
set -euo pipefail

images=(
  "alpine:3.21"
  "ubuntu:22.04"
  "nginx:1.27-alpine"
  "python:3.12-slim"
  "coredns/coredns:1.11.3"
  "curlimages/curl:8.11.1"
  "nicolaka/netshoot:v0.13"
)

for img in "${images[@]}"; do
  echo "Pulling $img"
  docker pull "$img" || true
done
echo "Prefetch complete (${#images[@]} base images)."
