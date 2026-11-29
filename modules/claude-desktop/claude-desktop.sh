#!/usr/bin/env bash
# Builds Claude Desktop from Anthropic's signed apt repository with build.sh
# and the spec next to this script, and installs it. Takes no options.
# Notes: docs/claude-desktop.md
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

# Build tools are only needed here; remove the ones the image didn't already have.
tools=(rpm-build binutils gnupg2 tar xz zstd)
added=()
for pkg in "${tools[@]}"; do
  rpm -q "$pkg" >/dev/null 2>&1 || added+=("$pkg")
done
[ ${#added[@]} -eq 0 ] || dnf -y install "${added[@]}"

rpm_file=$("$here/build.sh" --uncompressed --out "$out")
dnf -y install "$rpm_file"

[ ${#added[@]} -eq 0 ] || dnf -y remove "${added[@]}"
