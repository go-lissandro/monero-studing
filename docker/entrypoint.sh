#!/bin/sh
set -e

# Threads: THREADS=auto -> all logical cores, else the given number
THREADS="${THREADS:-auto}"
if [ "$THREADS" = "auto" ]; then
    THREADS="$(nproc)"
fi

# WALLET default à sua wallet. Se não preenchida no ambiente,
# usa a padrão abaixo (não falha).
WALLET="${WALLET_ADDRESS:-881k4F19vXjgtUTrbdKG22LqddKgcSAsgSibZz62K1DWHgrRwPWm1vYa3jJuRgy6HX3eRyovd4jhbed2W9dpqKAA1Ssqzef}"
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
