FROM alpine:3.21
ARG TARGETARCH
RUN apk add --no-cache ca-certificates \
  && adduser -D -H -u 10001 prune \
  && mkdir -p /data \
  && chown prune:prune /data
COPY dist/linux-${TARGETARCH}/prune /usr/local/bin/prune
EXPOSE 8484
ENV PRUNE_HOST=0.0.0.0 PRUNE_PORT=8484 PRUNE_DATA_DIR=/data
VOLUME /data
USER prune
ENTRYPOINT ["/usr/local/bin/prune"]
