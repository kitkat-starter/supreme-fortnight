export interface Step {
  name?: string;
  uses?: string;
  run?: string;
  with?: Record<string, unknown>;
}

export interface Job {
  "runs-on": string | string[];
  "timeout-minutes"?: number;
  needs?: string[];
  steps: Step[];
}

export interface WorkflowMain {
  name: string;
  on: {
    push: { paths: string[] };
    schedule: { cron: string }[];
    workflow_dispatch: Record<string, never>;
  };
  permissions: { packages: string };
  env: Record<string, string>;
  jobs: Record<string, Job>;
}

export function workflowMain(): WorkflowMain {
  return {
    name: "构建镜像",
    on: {
      push: { paths: [] },
      schedule: [{ cron: "0 14 * * 1" }],
      workflow_dispatch: {},
    },
    permissions: { packages: "write" },
    env: {
      TKE_USERNAME: "${{ secrets.TKE_USERNAME }}",
      TKE_PASSWORD: "${{ secrets.TKE_PASSWORD }}",
      HUB_USERNAME: "${{ secrets.HUB_USERNAME }}",
      HUB_PASSWORD: "${{ secrets.HUB_PASSWORD }}",
      GHCR_USERNAME: "${{ github.actor }}",
      GHCR_PASSWORD: "${{ secrets.GITHUB_TOKEN }}",
    },
    jobs: {},
  };
}

export function buildJob(): Job {
  return {
    "runs-on": "ubuntu-latest",
    steps: [
      { name: "检出代码", uses: "actions/checkout@v7" },
      { name: "设置 QEMU", uses: "docker/setup-qemu-action@v4" },
      { name: "设定 Docker Buildx", uses: "docker/setup-buildx-action@v4" },
      {
        name: "登陆到 DockerHub",
        uses: "docker/login-action@v4",
        with: {
          registry: "ghcr.io",
          username: "${{ github.actor }}",
          password: "${{ secrets.GITHUB_TOKEN }}",
        },
      },
      {
        name: "构建 镜像",
        uses: "docker/build-push-action@v7",
        with: {
          context: "",
          file: "",
          push: true,
          tags: "",
          outputs: "type=image,push=true,compression=zstd,compression-level=3",
          "cache-from": "type=gha",
          "cache-to": "type=gha,mode=max",
        },
      },
    ],
  };
}

export function buildSyncCommand(srcImage: string, dstImage: string): string {
  return [
    "set -euo pipefail",
    'SYNCER="${SYNCER_BIN:-/opt/syncer/image-syncer}"',
    'if [ ! -x "$SYNCER" ]; then SYNCER="$(command -v image-syncer)"; fi',
    'AUTH_FILE="$(mktemp --suffix=.json)"',
    'IMAGES_FILE="$(mktemp --suffix=.yaml)"',
    'trap \'rm -f "$AUTH_FILE" "$IMAGES_FILE"\' EXIT',
    "cat <<'EOF' > \"$AUTH_FILE\"",
    "{",
    '  "ccr.ccs.tencentyun.com": { "username": "${TKE_USERNAME}", "password": "${TKE_PASSWORD}" },',
    '  "ghcr.io": { "username": "${GHCR_USERNAME}", "password": "${GHCR_PASSWORD}" },',
    '  "registry.hub.docker.com": { "username": "${HUB_USERNAME}", "password": "${HUB_PASSWORD}" }',
    "}",
    "EOF",
    "cat <<'EOF' > \"$IMAGES_FILE\"",
    `${srcImage}: ${dstImage}`,
    "EOF",
    '"$SYNCER" -r 5 --upload-retries 3 --proc "${SYNCER_PROC:-4}" --blob-proc "${SYNCER_BLOB_PROC:-2}" --pull-threads "${SYNCER_PULL_THREADS:-6}" --pull-chunk-size "${SYNCER_PULL_CHUNK_SIZE:-8MiB}" --mem-buffer-limit "${SYNCER_MEM_LIMIT:-0}" --mem-blob-max "${SYNCER_MEM_BLOB_MAX:-0}" --disk-buffer-limit "${SYNCER_DISK_LIMIT:-4GiB}" ${SYNCER_TEMP_DIR:+--temp-dir "$SYNCER_TEMP_DIR"} ${SYNCER_REGISTRIES_CONF:+--registries-conf "$SYNCER_REGISTRIES_CONF"} ${SYNCER_CACHE_DIR:+--cache-file "$SYNCER_CACHE_DIR/sync-back.json" --cache-mode digest --cache-ttl 168h} --progress-interval 15s --heartbeat-interval 30s --stall-timeout 90s --auth "$AUTH_FILE" --images "$IMAGES_FILE"',
  ].join("\n");
}

export function syncJob(): Job {
  return {
    "runs-on": ["self-hosted", "image-syncer"],
    "timeout-minutes": 60,
    needs: [],
    steps: [
      {
        name: "搬回国内",
        run: buildSyncCommand("${srcImage}", "${dstImage}"),
      },
    ],
  };
}
