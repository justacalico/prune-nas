FROM debian:bookworm-slim
ARG TARGETARCH
RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates \
  && rm -rf /var/lib/apt/lists/* \
  && groupadd --system --gid 10001 prune \
  && useradd --system --uid 10001 --gid prune --home-dir /data --shell /usr/sbin/nologin prune \
  && mkdir -p /data \
  && chown prune:prune /data
COPY dist/linux-${TARGETARCH}/prune /usr/local/bin/prune
EXPOSE 8484
ENV PRUNE_HOST=0.0.0.0 PRUNE_PORT=8484 PRUNE_DATA_DIR=/data
VOLUME /data
USER prune
ENTRYPOINT ["/usr/local/bin/prune"]
