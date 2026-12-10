#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DISK="$REPO_ROOT/test-disk.qcow2"

if [ ! -f "$DISK" ]; then
    echo "[ERROR] test-disk.qcow2 не найден. Сначала установите систему через test-iso.sh"
    exit 1
fi

OVMF_BIOS="/usr/share/ovmf/x64/OVMF.4m.fd"
if [ ! -f "$OVMF_BIOS" ]; then
    OVMF_BIOS="/usr/share/edk2/x64/OVMF.4m.fd"
fi

echo "==> Загрузка установленной системы с test-disk.qcow2..."
qemu-system-x86_64 \
    -enable-kvm \
    -m 4G \
    -smp "$(nproc)" \
    -bios "$OVMF_BIOS" \
    -drive file="$DISK",format=qcow2,if=virtio \
    -boot c
