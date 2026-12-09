# syntax=docker/dockerfile:1

FROM lscr.io/linuxserver/chromium:latest

# set version label
ARG BUILD_DATE
ARG VERSION
LABEL build_version="Linuxserver.io version:- ${VERSION} Build-date:- ${BUILD_DATE}"
LABEL maintainer="misakacloud"

# app title and desktop/wayland defaults
ENV TITLE=BiglyBT \
    SELKIES_DESKTOP=true \
    PIXELFLUX_WAYLAND=true

ARG JDK_VERSION=21.0.10+10
ARG BBT_VERSION=v4.2.0.0

RUN \
    echo "**** install packages ****" && \
    apt-get update && \
    apt-get install --no-install-recommends -y \
    rsync \
    xz-utils && \
    echo "**** install java ****" && \
    mkdir -p /usr/share/man/man1 && \
    curl -fL -o /tmp/jdk.deb \
    "https://download.bell-sw.com/java/${JDK_VERSION}/bellsoft-jdk${JDK_VERSION}-linux-amd64-full.deb" && \
    apt-get install -y --no-install-recommends /tmp/jdk.deb && \
    echo "**** install biglybt seed distribution ****" && \
    mkdir -p /opt/biglybt-dist && \
    curl -fL -o /tmp/bbt.tar.gz \
    "https://github.com/BiglySoftware/BiglyBT/releases/download/${BBT_VERSION}/Github_BiglyBT_unix.tar.gz" && \
    tar -xf /tmp/bbt.tar.gz -C /opt/biglybt-dist/ && \
    printf '%s\n' "${BBT_VERSION}" > /opt/biglybt-dist/VERSION && \
    cp /opt/biglybt-dist/biglybt/biglybt.png /usr/share/selkies/www/icon.png && \
    printf "Linuxserver.io version: %s\nBuild-date: %s" "${VERSION}" "${BUILD_DATE}" > /build_version && \
    echo "**** cleanup ****" && \
    apt-get autoclean && \
    rm -rf \
    /tmp/* \
    /var/lib/apt/lists/* \
    /var/tmp/*

COPY /root /
RUN chmod +x \
    /defaults/autostart \
    /defaults/autostart_wayland \
    /usr/local/bin/bbt-launch && \
    ln -sf /usr/local/bin/bbt-launch /usr/bin/biglybt

EXPOSE 3000 3001

VOLUME /config
