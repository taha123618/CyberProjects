FROM python:3.15-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends yara \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir pyyaml==6.0.2 \
    && useradd -u 10001 -m -s /bin/sh hunter

WORKDIR /lab
USER 10001:10001
