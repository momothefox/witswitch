#!/bin/sh
# Run OpenWrt SDK build with witswitch entrypoint (config enable + compile).
set -eu

ARCH="${ARCH:?Set ARCH to the OpenWrt SDK image tag, e.g. ramips-mt7621-24.10.2}"
FEEDNAME="${FEEDNAME:-witswitch}"
PACKAGES="${PACKAGES:-luci-app-managed-switch}"
CONTAINER="${CONTAINER:-ghcr.io/openwrt/sdk}"
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)

docker run --rm \
	-v "$ROOT:/feed" \
	-v "$ROOT:/artifacts" \
	-v "$ROOT/scripts/sdk-entrypoint.sh:/entrypoint.sh:ro" \
	-e FEEDNAME="$FEEDNAME" \
	-e PACKAGES="$PACKAGES" \
	-e V="${V:-}" \
	-e BUILD_LOG="${BUILD_LOG:-1}" \
	"$CONTAINER:$ARCH"
