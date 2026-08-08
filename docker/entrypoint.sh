#!/bin/sh
set -e

# Threads: THREADS=auto -> all logical cores, else the given number
THREADS="${THREADS:-auto}"
if [ "$THREADS" = "auto" ]; then
    THREADS="$(nproc)"
fi

WALLET="${WALLET_ADDRESS:?WALLET_ADDRESS environment variable is required}"
WORKER="${WORKER_NAME:-worker1}"
POOL_URL="${POOL_URL:-pool.supportxmr.com:3333}"

echo "[entrypoint] pool=${POOL_URL} worker=${WORKER} threads=${THREADS}"

exec /usr/local/bin/xmrig \
    --url="${POOL_URL}" \
    --user="${WALLET}.${WORKER}" \
    --pass=x \
    --threads="${THREADS}" \
    --keepalive \
    --print-time=30 \
    "$@"
