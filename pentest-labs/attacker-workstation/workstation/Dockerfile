FROM alpine:3.24

RUN apk add --no-cache \
      bash \
      bind-tools \
      ca-certificates \
      curl \
      jq \
      nmap \
      nmap-scripts \
      openssl \
      python3 \
      tcpdump \
    && addgroup -S analyst \
    && adduser -S -G analyst -h /home/analyst analyst \
    && mkdir -p /lab/evidence \
    && chown -R analyst:analyst /home/analyst /lab

USER analyst
WORKDIR /lab
ENV HOME=/tmp
CMD ["sleep", "infinity"]
