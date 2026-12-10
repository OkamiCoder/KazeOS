#!/usr/bin/env bash
# KazeOS backend: GPU driver detection via lspci.
# Phase 4 will wire this into the install flow. Now: standalone smoke-test.
set -euo pipefail

VGA="$(lspci -nn 2>/dev/null | grep -iE 'vga|3d|display' || true)"

case "$VGA" in
    *NVIDIA*|*\[10de:\]*)
        echo "nvidia-open"
        ;;
    *AMD*|*ATI*|*\[1002:\]*)
        echo "xf86-video-amdgpu"
        ;;
    *Intel*|*\[8086:\]*)
        echo "xf86-video-intel"
        ;;
    *)
        echo "mesa"
        ;;
esac
