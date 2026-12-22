#!/bin/sh
# Render entrypoint: render config templates from env, then start
# core (tunnel engine), refresh (pool refresher) and edge (HTTP front).
set -eu

: "${APP_UUID:?APP_UUID env var is required}"
: "${FEED_TOKEN:?FEED_TOKEN env var is required}"
export PORT="${PORT:-8080}"

mkdir -p /tmp/lists /etc/app/feed
for f in /etc/app/seeds/*.yaml; do
  b=$(basename "$f")
  [ -f "/tmp/lists/$b" ] || cp "$f" "/tmp/lists/$b"
done
cp /etc/app/seeds/countries.txt /tmp/lists/countries.txt 2>/dev/null || true

envsubst '${APP_UUID}' < /etc/app/core.yaml.tmpl > /etc/app/core.yaml
envsubst '${FEED_TOKEN}' < /etc/app/edge.conf.tmpl > /etc/app/edge.conf

GOMEMLIMIT=280MiB /usr/local/bin/core -d /tmp -f /etc/app/core.yaml &
GOMEMLIMIT=48MiB /usr/local/bin/refresh &
exec env GOMEMLIMIT=64MiB /usr/local/bin/edge run --config /etc/app/edge.conf --adapter caddyfile
