#!/usr/bin/env bash
set -euo pipefail

# 统一同步入口：优先使用容器共享卷注入的 image-syncer，回退到 PATH 或当前目录。
if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <images-config-file> [extra image-syncer args...]" >&2
  exit 1
fi

IMAGES_FILE="$1"
shift

AUTH_FILE="${SYNCER_AUTH_FILE:-./sync-tool/auth.json}"

SYNCER="${SYNCER_BIN:-/opt/syncer/image-syncer}"
if [ ! -x "$SYNCER" ]; then
  if command -v image-syncer >/dev/null 2>&1; then
    SYNCER="$(command -v image-syncer)"
  elif [ -x ./image-syncer ]; then
    SYNCER="./image-syncer"
  else
    echo "image-syncer binary not found (checked SYNCER_BIN, /opt/syncer/image-syncer, PATH, ./image-syncer)" >&2
    exit 1
  fi
fi

ARGS=(
  -r 5
  --upload-retries 3
  --proc "${SYNCER_PROC:-4}"
  --blob-proc "${SYNCER_BLOB_PROC:-2}"
  --pull-threads "${SYNCER_PULL_THREADS:-6}"
  --pull-chunk-size "${SYNCER_PULL_CHUNK_SIZE:-8MiB}"
  --mem-buffer-limit "${SYNCER_MEM_LIMIT:-0}"
  --mem-blob-max "${SYNCER_MEM_BLOB_MAX:-0}"
  --disk-buffer-limit "${SYNCER_DISK_LIMIT:-4GiB}"
  --progress-interval 15s
  --heartbeat-interval 30s
  --stall-timeout 90s
  --auth "$AUTH_FILE"
  --images "$IMAGES_FILE"
)

if [ -n "${SYNCER_TEMP_DIR:-}" ]; then
  ARGS+=(--temp-dir "$SYNCER_TEMP_DIR")
fi

if [ -n "${SYNCER_REGISTRIES_CONF:-}" ]; then
  ARGS+=(--registries-conf "$SYNCER_REGISTRIES_CONF")
fi

if [ -n "${SYNCER_CACHE_DIR:-}" ]; then
  ARGS+=(--cache-file "$SYNCER_CACHE_DIR/sync-back.json" --cache-mode digest --cache-ttl 168h)
fi

exec "$SYNCER" "${ARGS[@]}" "$@"
