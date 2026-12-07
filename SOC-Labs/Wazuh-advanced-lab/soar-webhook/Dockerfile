FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends python3 openssh-client curl \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /data

COPY server.py /usr/local/bin/soar-webhook.py
RUN chmod 755 /usr/local/bin/soar-webhook.py

EXPOSE 8080
CMD ["python3", "/usr/local/bin/soar-webhook.py"]
