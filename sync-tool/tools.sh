#!/bin/bash
set -euo pipefail

TAG="${IMAGE_SYNCER_TAG:-dev}"
ARCH="${IMAGE_SYNCER_ARCH:-linux-amd64}"
URL="https://github.com/chisaato/image-syncer/releases/download/${TAG}/image-syncer-${TAG}-${ARCH}.tar.gz"

curl -fsSL -o image-syncer.tar.gz "${URL}"
tar -xvzf image-syncer.tar.gz image-syncer
chmod +x ./image-syncer
