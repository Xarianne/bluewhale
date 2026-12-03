#!/usr/bin/env bash
# Builds the Claude Desktop RPM from Anthropic's official apt repository:
# verifies the repo's signature, downloads the newest .deb, checks its SHA256
# and rebuilds it with claude-desktop.spec. Installs nothing.
#
#   build.sh --latest        print the newest verified version and exit
#   build.sh [--out DIR]     build the newest version into DIR (default: ./out)
#   --uncompressed           skip payload compression (faster, ~3x larger RPM),
#                            for an RPM that is installed right away
#
# The package has no Fedora release in its name (dist is empty): it is the
# same prebuilt app for any release. rpmbuild runs on the host if it is
# installed, otherwise in a Fedora container with podman ($FEDORA_IMAGE).
set -euo pipefail

REPO=https://downloads.claude.ai/claude-desktop/apt/stable
INDEX=main/binary-amd64/Packages
# Anthropic Claude Code Release Signing <security@anthropic.com>, the key the
# official .deb installs for its own apt source
FINGERPRINT=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE
HERE=$(cd "$(dirname "$0")" && pwd)
SPEC=$HERE/claude-desktop.spec
KEY=$HERE/claude-desktop-archive-keyring.asc
FEDORA_IMAGE=${FEDORA_IMAGE:-registry.fedoraproject.org/fedora:latest}

mode=build
out=$HERE/out
payload=
while [ $# -gt 0 ]; do
  case $1 in
    --latest) mode=latest ;;
    --out) out=${2:?--out needs a directory}; shift ;;
    --uncompressed) payload=w.ufdio ;; # rpm's "no compression" payload
    *) echo "usage: ${0##*/} [--latest] [--out DIR] [--uncompressed]" >&2; exit 2 ;;
  esac
  shift
done

say() { printf '%s\n' "$*" >&2; }
die() { printf 'build.sh: %s\n' "$*" >&2; exit 1; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# 1. Signed repository index, checked against Anthropic's key. Like apt, use
# InRelease (inline signature) if the repository has one, otherwise Release
# with its detached Release.gpg (all the repository publishes now).
gpg --dearmor <"$KEY" >"$tmp/key.gpg"
if curl -fsSL --retry 2 "$REPO/dists/stable/InRelease" -o "$tmp/InRelease" 2>/dev/null; then
  gpgv --keyring "$tmp/key.gpg" --status-fd 3 --output "$tmp/Release" "$tmp/InRelease" \
    3>"$tmp/status" 2>/dev/null || die "InRelease signature check failed"
else
  curl -fsSL --retry 2 "$REPO/dists/stable/Release" -o "$tmp/Release"
  curl -fsSL --retry 2 "$REPO/dists/stable/Release.gpg" -o "$tmp/Release.gpg"
  gpgv --keyring "$tmp/key.gpg" --status-fd 3 "$tmp/Release.gpg" "$tmp/Release" \
    3>"$tmp/status" 2>/dev/null || die "Release signature check failed"
fi
grep -q "^\[GNUPG:\] VALIDSIG $FINGERPRINT " "$tmp/status" \
  || die "repository index is not signed by $FINGERPRINT"

# Refuse an expired index, as apt does, so an old signed copy can't hold back updates
valid_until=$(sed -n 's/^Valid-Until: //p' "$tmp/Release")
[ -n "$valid_until" ] || die "InRelease has no Valid-Until"
[ "$(date -d "$valid_until" +%s)" -gt "$(date +%s)" ] || die "InRelease expired on $valid_until"

# 2. Package list, checked against the hash in the signed index
index_sha=$(awk -v f="$INDEX" '/^SHA256:/ {s=1; next} /^[^ ]/ {s=0} s && $3 == f {print $1}' "$tmp/Release")
[ -n "$index_sha" ] || die "no SHA256 for $INDEX in InRelease"
curl -fsSL --retry 2 "$REPO/dists/stable/$INDEX" -o "$tmp/Packages"
echo "$index_sha  $tmp/Packages" | sha256sum -c --quiet - || die "Packages file hash mismatch"

# 3. Newest claude-desktop in that list
read -r version filename deb_sha < <(
  awk '/^Package: / {p = ($2 == "claude-desktop")}
       p && /^Version: /  {v = $2}
       p && /^Filename: / {f = $2}
       p && /^SHA256: /   {h = $2}
       /^$/ {if (p && v && f && h) print v, f, h; p = 0; v = f = h = ""}
       END  {if (p && v && f && h) print v, f, h}' "$tmp/Packages" | sort -V | tail -n1
) || true
[ -n "${version:-}" ] || die "claude-desktop not found in the package list"
case "$version" in *[!0-9.]*) die "unexpected version format: $version" ;; esac

if [ "$mode" = latest ]; then
  echo "$version"
  exit 0
fi

# 4. The .deb itself, checked against the hash in the verified package list
work=$tmp/work
mkdir -p "$work" "$out"
deb=$work/claude-desktop_${version}_amd64.deb
say "Downloading Claude Desktop $version..."
curl -fsSL --retry 2 "$REPO/$filename" -o "$deb"
echo "$deb_sha  $deb" | sha256sum -c --quiet - || die ".deb hash mismatch"
cp "$SPEC" "$work/"

# 5. Build the RPM
rpmbuild_cmd='rpmbuild -bb --clean ${PAYLOAD:+--define "_binary_payload $PAYLOAD"} --define "_topdir $W/rpmbuild" --define "_sourcedir $W" --define "upstream_version $V" --define "dist %{nil}" "$W/claude-desktop.spec"'
say "Building the RPM..."
if command -v rpmbuild >/dev/null && command -v ar >/dev/null; then
  W=$work V=$version PAYLOAD=$payload sh -c "$rpmbuild_cmd" >"$work/build.log" 2>&1 \
    || { tail -n 25 "$work/build.log" >&2; die "rpmbuild failed"; }
else
  command -v podman >/dev/null || die "need rpmbuild and ar, or podman to build in a container"
  podman run --rm --pull=newer --security-opt label=disable \
    -v "$work:/work" -e W=/work -e V="$version" -e PAYLOAD="$payload" "$FEDORA_IMAGE" \
    sh -c "dnf -yq install rpm-build binutils tar xz zstd >/dev/null && $rpmbuild_cmd" \
    >"$work/build.log" 2>&1 || { tail -n 25 "$work/build.log" >&2; die "rpmbuild failed"; }
fi

rpm_file=$(find "$work/rpmbuild/RPMS" -name "claude-desktop-$version-*.rpm" | head -n1)
[ -n "$rpm_file" ] || die "rpmbuild produced no package"
mv "$rpm_file" "$out/"
echo "$out/${rpm_file##*/}"
