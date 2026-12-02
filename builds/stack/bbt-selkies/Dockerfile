# syntax=docker/dockerfile:1

FROM ghcr.io/linuxserver/baseimage-selkies:ubuntunoble

# set version label
ARG BUILD_DATE
ARG VERSION
LABEL build_version="Linuxserver.io version:- ${VERSION} Build-date:- ${BUILD_DATE}"
LABEL maintainer="misakacloud"

# app title
ENV TITLE=BiglyBT

ARG JDK_VERSION=21.0.10+10
ARG BBT_VERSION=v4.2.0.0

RUN \
    echo "**** add icon ****" && \
    curl -fL -o \
    /usr/share/selkies/www/icon.png \
    https://raw.githubusercontent.com/linuxserver/docker-templates/master/linuxserver.io/img/biglybt-icon.png && \
    echo "**** install packages ****" && \
    apt-get update && \
    apt-get install --no-install-recommends -y \
    wget \
    xz-utils && \
    echo "**** install java ****" && \
    wget -q "https://download.bell-sw.com/java/${JDK_VERSION}/bellsoft-jdk${JDK_VERSION}-linux-amd64-full.deb" -O /tmp/jdk.deb && \
    apt-get install -y --no-install-recommends /tmp/jdk.deb && \
    echo "**** install biglybt ****" && \
    mkdir -p /usr/local && \
    curl -fL -o /tmp/bbt.tar.gz \
    "https://github.com/BiglySoftware/BiglyBT/releases/download/${BBT_VERSION}/Github_BiglyBT_unix.tar.gz" && \
    tar -xf /tmp/bbt.tar.gz -C /usr/local/ && \
    ln -sf /usr/local/biglybt/biglybt /usr/bin/biglybt && \
    printf "Linuxserver.io version: %s\nBuild-date: %s" "${VERSION}" "${BUILD_DATE}" > /build_version && \
    echo "**** cleanup ****" && \
    apt-get autoclean && \
    rm -rf \
    /tmp/* \
    /var/lib/apt/lists/* \
    /var/tmp/*

COPY /root /
RUN chmod +x /defaults/autostart

EXPOSE 3000 3001

VOLUME /config