#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DISK="$REPO_ROOT/test-disk.qcow2"
OUT_DIR="$REPO_ROOT/out"

ISO="$(ls -t "$OUT_DIR"/kazeos-*.iso 2>/dev/null | head -n 1 || true)"
if [ -z "$ISO" ]; then
    echo "[ERROR] В out/ нет ISO. Сначала запусти scripts/build-iso.sh"
    exit 1
fi

if [ ! -f "$DISK" ]; then
    echo "==> Создаю тестовый диск test-disk.qcow2 (40G, sparse)..."
    qemu-img create -f qcow2 "$DISK" 40G
fi

OVMF_BIOS="/usr/share/ovmf/x64/OVMF.4m.fd"
if [ ! -f "$OVMF_BIOS" ]; then
    OVMF_BIOS="/usr/share/edk2/x64/OVMF.4m.fd"
fi

echo "==> Запуск $ISO в QEMU (UEFI, KVM, test-disk attached)..."
qemu-system-x86_64 \
    -enable-kvm \
    -m 4G \
    -smp "$(nproc)" \
    -bios "$OVMF_BIOS" \
    -cdrom "$ISO" \
    -drive file="$DISK",format=qcow2,if=virtio \
    -boot d
