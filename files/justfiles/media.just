# Check that VA-API exposes H.264/HEVC/AV1 through the freeworld driver
[group('media')]
verify-rpm-fusion:
    #!/usr/bin/bash
    set -euo pipefail

    OUT="$(vainfo 2>&1 || true)"
    if grep -q dri-freeworld <<<"$OUT"; then
        echo "Freeworld VA-API driver is active ✓"
    else
        echo "WARNING: freeworld driver NOT active — still on Fedora's stripped Mesa."
    fi
    echo "$OUT"

    echo
    if rpm -q mesa-vulkan-drivers-freeworld >/dev/null 2>&1; then
        echo "Freeworld Vulkan driver is installed ✓"
    else
        echo "WARNING: freeworld Vulkan driver NOT installed — Vulkan Video has no H.264/HEVC."
    fi
    if command -v vulkaninfo >/dev/null; then
        vulkaninfo 2>/dev/null | grep -oE 'VK_KHR_video_(de|en)code_(h264|h265|av1|vp9)' | sort -u || true
    fi
