#!/bin/sh
# Build feed packages inside the OpenWrt SDK container (custom entrypoint baked in).
set -eu

ARCH="${ARCH:?Set ARCH to the OpenWrt SDK image tag, e.g. ramips-mt7621-24.10.2}"
FEEDNAME="${FEEDNAME:-witswitch}"
PACKAGES="${PACKAGES:-luci-app-managed-switch}"
CONTAINER="${CONTAINER:-ghcr.io/openwrt/sdk}"
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
IMAGE="witswitch-sdk:ci"

# SDK container runs as uid 1000 (same as upstream gh-action-sdk).
sudo chown -R 1000:1000 "$ROOT"

# COPY beats bind-mounting entrypoint.sh (avoids Docker file-mount pitfalls on CI).
docker build -t "$IMAGE" -f - "$ROOT" <<EOF
FROM ${CONTAINER}:${ARCH}
COPY scripts/sdk-entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
EOF

docker run --rm \
	-v "$ROOT:/feed" \
	-v "$ROOT:/artifacts" \
	-e FEEDNAME="$FEEDNAME" \
	-e PACKAGES="$PACKAGES" \
	-e V="${V:-}" \
	-e BUILD_LOG="${BUILD_LOG:-1}" \
	"$IMAGE"

sudo chown -R "$(id -u):$(id -g)" "$ROOT"

if ! find "$ROOT/bin/packages" -name 'luci-app-managed-switch*.ipk' 2>/dev/null | grep -q .; then
	echo "SDK build finished but no luci-app-managed-switch IPK was produced"
	exit 1
fi
