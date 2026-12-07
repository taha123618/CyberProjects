FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl openssh-client \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 10002 redteam \
    && useradd --uid 10002 --gid redteam --create-home --shell /bin/bash redteam

USER 10002:10002
WORKDIR /home/redteam

CMD ["sleep", "infinity"]
