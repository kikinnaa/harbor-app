# Harbor service image: core + edge + refresh (neutral names).
# Binaries are fetched from official releases at build time and checksum-verified;
# no credentials are baked into the image (APP_UUID / FEED_TOKEN come from env).

FROM golang:1.22-alpine AS refresh-build
WORKDIR /src
COPY refresh/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags="-s -w" -o /refresh .

FROM alpine:3.20 AS fetch
RUN apk add --no-cache ca-certificates curl
ARG CORE_URL=https://github.com/MetaCubeX/mihomo/releases/download/v1.19.35/mihomo-linux-amd64-compatible-v1.19.35.gz
ARG CORE_SHA256=798912cbd19709af3851cfa774870c60750f6475d78dbf3379b56c68cd81ed6f
ARG EDGE_URL=https://github.com/caddyserver/caddy/releases/download/v2.11.9/caddy_2.11.9_linux_amd64.tar.gz
ARG EDGE_SHA256=5b8cb7faf8726a2028ad96a66e54e6e81e8f361bc6175e5d22bbd997cc5177fb
RUN curl -fsSL -o /tmp/core.gz "$CORE_URL" \
 && echo "$CORE_SHA256  /tmp/core.gz" | sha256sum -c - \
 && gunzip -c /tmp/core.gz > /core && chmod +x /core
RUN curl -fsSL -o /tmp/edge.tar.gz "$EDGE_URL" \
 && echo "$EDGE_SHA256  /tmp/edge.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/edge.tar.gz -C /tmp caddy && mv /tmp/caddy /edge && chmod +x /edge

FROM alpine:3.20
RUN apk add --no-cache ca-certificates gettext python3
COPY --from=fetch /core /usr/local/bin/core
COPY --from=fetch /edge /usr/local/bin/edge
COPY --from=refresh-build /refresh /usr/local/bin/refresh
COPY app/ /etc/app/
COPY scripts/ /etc/app/scripts/
COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh /usr/local/bin/core /usr/local/bin/edge /usr/local/bin/refresh
EXPOSE 8080
CMD ["/bin/sh", "/usr/local/bin/start.sh"]
