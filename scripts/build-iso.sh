#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

ISO_DIR="${REPO_ROOT}/iso"
WORK_DIR="${REPO_ROOT}/workdir"
OUT_DIR="${REPO_ROOT}/out"

if [[ ! -f "${ISO_DIR}/profiledef.sh" ]]; then
    echo "[ERROR] Профиль не найден в ${ISO_DIR}. Сначала запустите ./scripts/bootstrap-profile.sh"
    exit 1
fi

# Синхронизация backend-скриптов
if [ -d "${REPO_ROOT}/installer/scripts" ]; then
    mkdir -p "${REPO_ROOT}/iso/airootfs/usr/local/bin"
    cp -a "${REPO_ROOT}/installer/scripts/." "${REPO_ROOT}/iso/airootfs/usr/local/bin/"
    chmod +x "${REPO_ROOT}"/iso/airootfs/usr/local/bin/*.sh
    echo "==> backend scripts synced into airootfs"
fi

mkdir -p "${WORK_DIR}" "${OUT_DIR}"

HOST_UID="$(id -u)"
HOST_GID="$(id -g)"

echo "[INFO] Запускаем сборку KazeOS внутри изолированного контейнера..."
sudo podman run --rm --privileged \
    --network=host \
    --dns=77.88.8.8 \
    --dns=8.8.8.8 \
    -v "${ISO_DIR}:/iso:ro" \
    -v "${WORK_DIR}:/workdir" \
    -v "${OUT_DIR}:/out" \
    -v "${SCRIPT_DIR}/container-build.sh:/container-build.sh:ro" \
    archlinux:latest \
    bash /container-build.sh "${HOST_UID}" "${HOST_GID}"

echo "[OK] Сборка завершена! Образ в ${OUT_DIR}:"
ls -lh "${OUT_DIR}"/*.iso
