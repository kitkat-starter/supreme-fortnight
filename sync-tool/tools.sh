#!/bin/bash
set -euo pipefail

TAG="${IMAGE_SYNCER_TAG:-dev}"
ARCH="${IMAGE_SYNCER_ARCH:-linux-amd64}"
BASE_URL="${IMAGE_SYNCER_RELEASE_BASE:-https://github.com/chisaato/image-syncer/releases/download}"
URL="${BASE_URL}/${TAG}/image-syncer-${TAG}-${ARCH}.tar.gz"
BIN_CACHE_TTL="${IMAGE_SYNCER_BIN_TTL:-21600}" # 6 hours

CACHE_BIN=""
if [[ -n "${SYNCER_CACHE_DIR:-}" ]]; then
  mkdir -p "${SYNCER_CACHE_DIR}/bin"
  CACHE_BIN="${SYNCER_CACHE_DIR}/bin/image-syncer-${TAG}-${ARCH}"
  if [[ -x "${CACHE_BIN}" ]]; then
    NOW="$(date +%s)"
    MTIME="$(stat -c %Y "${CACHE_BIN}" 2>/dev/null || echo 0)"
    if (( NOW - MTIME < BIN_CACHE_TTL )); then
      echo "Using cached image-syncer binary: ${CACHE_BIN}"
      cp -f "${CACHE_BIN}" ./image-syncer
      chmod +x ./image-syncer
      exit 0
    fi
  fi
fi

if curl -fsSL --retry 3 --connect-timeout 15 -o image-syncer.tar.gz "${URL}"; then
  tar -xvzf image-syncer.tar.gz image-syncer
  chmod +x ./image-syncer
  if [[ -n "${CACHE_BIN}" ]]; then
    cp -f ./image-syncer "${CACHE_BIN}.tmp" && mv -f "${CACHE_BIN}.tmp" "${CACHE_BIN}"
  fi
elif [[ -n "${CACHE_BIN}" && -x "${CACHE_BIN}" ]]; then
  echo "Download failed, falling back to cached image-syncer binary: ${CACHE_BIN}"
  cp -f "${CACHE_BIN}" ./image-syncer
  chmod +x ./image-syncer
else
  echo "Failed to download image-syncer from ${URL}" >&2
  exit 1
fi
