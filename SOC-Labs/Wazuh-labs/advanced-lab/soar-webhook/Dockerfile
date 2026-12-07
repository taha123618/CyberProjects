FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends python3 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 10001 soar \
    && useradd --uid 10001 --gid soar --no-create-home --shell /usr/sbin/nologin soar \
    && mkdir -p /data \
    && chown -R 10001:10001 /data

COPY server.py /usr/local/bin/soar-webhook.py
RUN chmod 755 /usr/local/bin/soar-webhook.py

USER 10001:10001
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python3 -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/health')"

CMD ["python3", "/usr/local/bin/soar-webhook.py"]
