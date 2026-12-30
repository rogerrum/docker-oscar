# syntax=docker/dockerfile:1
FROM ghcr.io/linuxserver/baseimage-selkies:ubunturesolute

ARG TARGETPLATFORM
ARG TARGETARCH
ARG TARGETVARIANT

# SHA-256 of the .deb assets published for OSCAR_VERSION at
# https://www.sleepfiles.com/OSCAR/ -- update both together whenever
# OSCAR_VERSION is bumped (see AGENTS.md)
ARG OSCAR_VERSION=2.2.0
ARG OSCAR_SHA256_AMD64=49532db9a77b41c25c059b749f09cd91f3546f4bd51c6de93dd7d5123f61e38d
ARG OSCAR_SHA256_ARM64=860327ea8c98dda9a7fc1a9c130f7814d144fc09a86a239e9ad95bf07ed5d5a7

LABEL maintainer="rogerrum"

# title and default display backend (Selkies/WebRTC over Wayland)
ENV TITLE=OSCAR \
    PIXELFLUX_WAYLAND=true \
    RESTART_APP=true \
    DISABLE_WINDOW_BUTTONS=true \
    SELKIES_UI_SIDEBAR_SHOW_APPS=false \
    SELKIES_PRINTING_ENABLED=true

RUN printf '%s' "Building for TARGETPLATFORM=${TARGETPLATFORM}" \
    && printf '%s' ", TARGETARCH=${TARGETARCH}" \
    && printf '%s' ", TARGETVARIANT=${TARGETVARIANT} \n"

RUN apt-get update -y && \
    apt-get install -y --no-install-recommends \
        wget \
        cron \
        python3-xdg \
        libxcb-cursor0 \
        libxcb-keysyms1 \
        libxcb-shape0 \
        libxkbcommon-x11-0 \
        libqt6network6 \
        libqt6widgets6 \
        libqt6gui6 \
        libqt6core6t64

# OSCAR 2.x (binary "OSCAR20") ships Qt6 .deb packages; arm64 uses the Debian12 build.
# Verify the download against the published SHA-256 before installing it.
RUN set -e; \
    if [ "${TARGETARCH}" = "arm64" ]; then \
        OSCAR_URL="https://www.sleepfiles.com/OSCAR/${OSCAR_VERSION}/oscar20_${OSCAR_VERSION}-Debian12_arm64-Qt6.deb"; \
        OSCAR_SHA256="${OSCAR_SHA256_ARM64}"; \
    else \
        OSCAR_URL="https://www.sleepfiles.com/OSCAR/${OSCAR_VERSION}/oscar20_${OSCAR_VERSION}-Debian12_amd64-Qt6.deb"; \
        OSCAR_SHA256="${OSCAR_SHA256_AMD64}"; \
    fi; \
    wget -q -O /tmp/oscar.deb "${OSCAR_URL}"; \
    echo "${OSCAR_SHA256}  /tmp/oscar.deb" | sha256sum -c -

RUN apt install -y /tmp/oscar.deb && \
    rm /tmp/oscar.deb && \
    rm -rf /var/lib/apt/lists

COPY /root /

# ports and volumes
EXPOSE 3000
EXPOSE 3001
VOLUME /config
