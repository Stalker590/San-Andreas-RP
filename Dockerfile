# =============================================================================
#  SAN ANDREAS RP — Multi-Stage Dockerfile (open.mp v1.6.7+ Thin Game Node)
#  Stage 1 (builder): 1. Compiles C++20 components/sarp_bridge -> libsarp_bridge.so
#                        (32-bit i386 matching omp-server ELF, libcurl + nlohmann-json).
#                     2. Validates Windows-1251 (CP1251) encoding & compiles
#                        gamemodes/main.pwn -> gamemodes/main.amx (0 warnings).
#  Stage 2 (runtime): Minimal Debian Bookworm Slim runtime image with i386 libs,
#                     libsarp_bridge.so in /opt/omp-server/components/, and
#                     unprivileged user ompuser (UID/GID 1000).
# =============================================================================

# -----------------------------------------------------------------------------
#  STAGE 1: BUILDER (Compile libsarp_bridge.so + gamemodes/main.amx)
# -----------------------------------------------------------------------------
FROM debian:bookworm-slim AS builder

ENV DEBIAN_FRONTEND=noninteractive

RUN dpkg --add-architecture i386 \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        cmake \
        coreutils \
        findutils \
        g++ \
        g++-multilib \
        grep \
        libc-bin \
        libc6:i386 \
        libc6-dev:i386 \
        libcurl4-openssl-dev:i386 \
        libgcc-s1:i386 \
        libstdc++6:i386 \
        make \
        pkg-config \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

COPY components/sarp_bridge ./components/sarp_bridge

RUN rm -rf components/sarp_bridge/build \
    && PKG_CONFIG_PATH=/usr/lib/i386-linux-gnu/pkgconfig \
    cmake -S components/sarp_bridge -B components/sarp_bridge/build \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_CXX_FLAGS="-m32" \
        -DCMAKE_C_FLAGS="-m32" \
        -DCMAKE_SHARED_LINKER_FLAGS="-m32" \
        -DCURL_LIBRARY=/usr/lib/i386-linux-gnu/libcurl.so \
        -DCURL_INCLUDE_DIR=/usr/include/i386-linux-gnu \
    && cmake --build components/sarp_bridge/build -j4 \
    && test -s /build/components/sarp_bridge/build/libsarp_bridge.so

COPY build.sh ./build.sh
COPY qawno ./qawno
COPY gamemodes ./gamemodes

RUN chmod +x ./build.sh ./qawno/pawncc \
    && ./build.sh \
    && test -s /build/gamemodes/main.amx

# -----------------------------------------------------------------------------
#  STAGE 2: RUNTIME (Clean production image without .pwn/.cpp sources or pawncc)
# -----------------------------------------------------------------------------
FROM debian:bookworm-slim AS runtime

ENV DEBIAN_FRONTEND=noninteractive \
    SARP_APP_DIR=/opt/omp-server

RUN dpkg --add-architecture i386 \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        jq \
        tzdata \
        libc6:i386 \
        libcurl4:i386 \
        libgcc-s1:i386 \
        libstdc++6:i386 \
        libatomic1:i386 \
        libssl3:i386 \
        zlib1g:i386 \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --gid 1000 ompuser \
    && useradd --uid 1000 --gid 1000 --create-home --home-dir /opt/omp-server --shell /bin/bash ompuser

WORKDIR /opt/omp-server

COPY --chown=ompuser:ompuser omp-server ./omp-server
COPY --chown=ompuser:ompuser log-core.so ./log-core.so
COPY --chown=ompuser:ompuser components ./components
COPY --chown=ompuser:ompuser plugins ./plugins
COPY --chown=ompuser:ompuser models ./models
COPY --chown=ompuser:ompuser scriptfiles ./scriptfiles
COPY --chown=ompuser:ompuser filterscripts ./filterscripts
COPY --chown=ompuser:ompuser npcmodes ./npcmodes
COPY --chown=ompuser:ompuser bans.json ./bans.json
COPY --chown=ompuser:ompuser config.json ./config.json
COPY --chown=ompuser:ompuser config.json ./config.template.json
COPY --chown=ompuser:ompuser deploy ./deploy
COPY --chown=ompuser:ompuser docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

COPY --from=builder --chown=ompuser:ompuser /build/components/sarp_bridge/build/libsarp_bridge.so ./components/libsarp_bridge.so
COPY --from=builder --chown=ompuser:ompuser /build/gamemodes/main.amx ./gamemodes/main.amx

RUN rm -rf /opt/omp-server/components/sarp_bridge \
           /opt/omp-server/plugins/mysql.so \
    && ln -sf ../components/libsarp_bridge.so /opt/omp-server/plugins/sarp_bridge.so \
    && chmod +x /opt/omp-server/omp-server \
                /opt/omp-server/components/libsarp_bridge.so \
                /opt/omp-server/deploy/*.sh \
                /usr/local/bin/docker-entrypoint.sh \
    && mkdir -p /opt/omp-server/logs /opt/omp-server/scriptfiles/backups /backups \
    && chown -R ompuser:ompuser /opt/omp-server /backups

USER ompuser

EXPOSE 7777/udp 7777/tcp

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["./omp-server"]
