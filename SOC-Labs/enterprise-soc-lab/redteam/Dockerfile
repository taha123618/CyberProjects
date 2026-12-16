FROM ubuntu:22.04@sha256:b000e69a50ff940390233025e7a337fb8469b509e2334fa4d018ac30f3e18cdb

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl openssh-client \
    && rm -rf /var/lib/apt/lists/* \
    && (find / -xdev \( -perm -4000 -o -perm -2000 \) -exec chmod ug-s {} + || true) \
    && groupadd --gid 10002 redteam \
    && useradd --uid 10002 --gid redteam --create-home --shell /bin/bash redteam

USER 10002:10002
WORKDIR /home/redteam

CMD ["sleep", "infinity"]
