# Volatility 3 memory-forensics workstation.
# Intentionally has no published ports: this is a CLI/analysis container that
# runs on an isolated internal network only.
FROM python:3.15-slim

LABEL org.opencontainers.image.title="memory-forensics-lab" \
      org.opencontainers.image.description="Volatility 3 memory analysis workstation"

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        curl \
        file \
        unzip \
        xz-utils \
    && rm -rf /var/lib/apt/lists/*

# Volatility 3 (pinned) + common forensic helpers.
RUN pip install --no-cache-dir \
        "volatility3==2.28.0" \
        "yara-python==4.5.1" \
        "pefile==2024.8.26"

WORKDIR /forensics
ENV VOLATILITY_SYMBOLS_PATH=/forensics/symbols

# Keep the container alive so `docker compose exec` can be used for analysis.
CMD ["tail", "-f", "/dev/null"]
