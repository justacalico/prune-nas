FROM alpine:3.21
ARG TARGETARCH
RUN apk add --no-cache ca-certificates
COPY dist/linux-${TARGETARCH}/prune /usr/local/bin/prune
EXPOSE 8484
ENV PRUNE_HOST=0.0.0.0 PRUNE_PORT=8484 PRUNE_DATA_DIR=/data
VOLUME /data
ENTRYPOINT ["/usr/local/bin/prune"]
