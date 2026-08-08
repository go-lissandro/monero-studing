# ---------- Stage 1: build XMRig from source ----------
FROM alpine:3.20 AS builder

# Build toolchain + XMRig deps
RUN apk add --no-cache \
        build-base \
        cmake \
        git \
        linux-headers \
        libuv-dev \
        openssl-dev \
        hwloc-dev

WORKDIR /build

# Pinned version + verified checksum (computed from the real 6.21.0 tarball)
ARG XMRIG_VERSION=6.21.0
ARG XMRIG_SHA256=4b197c71fa06030216b641b4ea57f7a3d977a17df1b55bd13759d4705dbf5941

RUN wget -q "https://github.com/xmrig/xmrig/archive/refs/tags/v${XMRIG_VERSION}.tar.gz" -O xmrig.tar.gz \
    && echo "${XMRIG_SHA256}  xmrig.tar.gz" | sha256sum -c - \
    && tar xzf xmrig.tar.gz \
    && mv "xmrig-${XMRIG_VERSION}" src

WORKDIR /build/src
# CPU-only build: disable GPU backends, keep pool HTTP/API + hwloc
RUN cmake -B build -DCMAKE_BUILD_TYPE=Release \
        -DWITH_HWLOC=ON \
        -DWITH_TLS=ON \
        -DWITH_HTTP=ON \
        -DWITH_OPENCL=OFF \
        -DWITH_CUDA=OFF \
        -DWITH_NVML=OFF \
        -DWITH_ADL=OFF \
        -DWITH_BENCHMARK=OFF \
    && cmake --build build -j "$(nproc)" \
    && cp build/xmrig /build/xmrig

# ---------- Stage 2: minimal runtime, non-root ----------
FROM alpine:3.20

RUN apk add --no-cache \
        libuv \
        hwloc \
        openssl \
        ca-certificates \
        tini \
    && adduser -D -h /home/xmrig -s /sbin/nologin xmrig

COPY --from=builder /build/xmrig /usr/local/bin/xmrig
COPY docker/entrypoint.sh /entrypoint.sh

USER xmrig
WORKDIR /home/xmrig

ENTRYPOINT ["/sbin/tini", "--", "/entrypoint.sh"]
