#!/usr/bin/env bash
# KazeOS backend: CPU microcode detection.
set -euo pipefail

VENDOR="$(grep -m1 'vendor_id' /proc/cpuinfo | awk '{print $3}')"

case "$VENDOR" in
    GenuineIntel)  echo "intel-ucode" ;;
    AuthenticAMD)  echo "amd-ucode"   ;;
    *)             echo ""            ;;
esac
