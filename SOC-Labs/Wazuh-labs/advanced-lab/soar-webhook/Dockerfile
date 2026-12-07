FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends python3 openssh-client curl \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /data

COPY server.py /usr/local/bin/soar-webhook.py
RUN chmod 755 /usr/local/bin/soar-webhook.py

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python3 -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/health')"

CMD ["python3", "/usr/local/bin/soar-webhook.py"]
