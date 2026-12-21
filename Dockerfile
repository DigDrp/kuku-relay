FROM rust:1-bookworm AS builder
WORKDIR /src
ARG KUKU_RELAY_BUILD_VERSION=""
ENV KUKU_RELAY_BUILD_VERSION=${KUKU_RELAY_BUILD_VERSION}
COPY Cargo.toml Cargo.lock build.rs VERSION* ./
COPY src ./src
RUN cargo build --release --locked

FROM debian:bookworm-slim AS runtime
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --home /app --create-home kuku \
    && mkdir -p /data /certs /opt/kuku-relay/bin \
    && chown -R kuku:kuku /data /certs /opt/kuku-relay/bin \
    && chmod 0750 /data /certs /opt/kuku-relay/bin

WORKDIR /app
COPY --from=builder --chown=kuku:kuku /src/target/release/kuku-relay /opt/kuku-relay/bin/kuku-relay
RUN chmod 0755 /opt/kuku-relay/bin/kuku-relay \
    && ln -sfn /opt/kuku-relay/bin/kuku-relay /usr/local/bin/kuku-relay
USER kuku

# Private Edition: self-hosted only; no community enrollment, cloud control plane, or auto-updater.
# Supply KUKU_RELAY_KEY (>= 8 characters) at runtime.
ENV RELAY_HOST=0.0.0.0 \
    RELAY_PORT=17690 \
    RELAY_PUBLIC_IP= \
    RELAY_MODE=self-hosted \
    RELAY_AUTO_UPDATE=false \
    KUKU_RELAY_KEY= \
    KUKU_RELAY_PUBKEY= \
    RELAY_TLS_CERT_DIR= \
    RELAY_TLS_CERT= \
    RELAY_TLS_KEY=

EXPOSE 17690/tcp 17690/udp
HEALTHCHECK --interval=15s --timeout=5s --start-period=5s --retries=3 \
    CMD curl -fsS "http://127.0.0.1:${RELAY_PORT:-17690}/healthz" || exit 1

ENTRYPOINT ["/opt/kuku-relay/bin/kuku-relay"]
