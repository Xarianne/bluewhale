#!/usr/bin/env bash
# Builds an install ISO of a bluewhale image with build-container-installer,
# including anaconda-storage.tmpl from this folder. Runs podman with sudo.
#
#   build-iso.sh [IMAGE] [OUT_DIR]
#     IMAGE    image name on ghcr.io/xarianne (default: bluewhale-hyprland)
#     OUT_DIR  where the ISO goes (default: /var/mnt/Data/ISOs)
#
# Writes OUT_DIR/IMAGE-45.iso and its -CHECKSUM, replacing an older build.
#
# Notes: docs/iso.md
set -euo pipefail

version=45
image=${1:-bluewhale-hyprland}
out=${2:-/var/mnt/Data/ISOs}
here=$(cd "$(dirname "$0")" && pwd)

mkdir -p "$out"
# The installer leaves root-owned, read-only files behind; clear the old build
# so it doesn't trip over them.
rm -f "$out/$image-$version.iso" "$out/$image-$version.iso-CHECKSUM"

sudo podman run --rm --privileged --security-opt label=disable \
  --volume "$out":/build-container-installer/build \
  --volume "$here":/bluewhale-iso:ro \
  ghcr.io/jasonn3/build-container-installer:v1.5.0 \
  VERSION=$version \
  IMAGE_REPO=ghcr.io/xarianne \
  IMAGE_NAME="$image" \
  IMAGE_TAG=latest \
  IMAGE_SIGNED=true \
  VARIANT=Server \
  ADDITIONAL_TEMPLATES=/bluewhale-iso/anaconda-storage.tmpl \
  ISO_NAME="build/$image-$version.iso"

echo "ISO: $out/$image-$version.iso"
