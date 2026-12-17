FROM ghcr.io/parkervcp/installers:debian

ENV STEAMCMD_DIR=/opt/steamcmd
ENV PATH="${STEAMCMD_DIR}:${PATH}"
ARG STEAMCMD_URL=https://media.st.dl.bscstorage.net/client/installer/steamcmd_linux.tar.gz
ARG STEAMCMD_VERSION=init
RUN set -eux; \
    mkdir -p "${STEAMCMD_DIR}" /tmp/steamcmd_dl /tmp/steamcmd_home; \
    curl -fsSL -k -o /tmp/steamcmd_dl/steamcmd.tar.gz "${STEAMCMD_URL}"; \
    tar -xzvf /tmp/steamcmd_dl/steamcmd.tar.gz -C "${STEAMCMD_DIR}"; \
    chown -R root:root "${STEAMCMD_DIR}"; \
    HOME=/tmp/steamcmd_home "${STEAMCMD_DIR}/steamcmd.sh" +quit; \
    test -f "${STEAMCMD_DIR}/linux32/steamclient.so"; \
    test -f "${STEAMCMD_DIR}/linux64/steamclient.so"; \
    rm -rf /tmp/steamcmd_dl /tmp/steamcmd_home /tmp/dumps
