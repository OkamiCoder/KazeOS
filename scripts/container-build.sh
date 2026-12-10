#!/usr/bin/env bash
# Выполняется ВНУТРИ контейнера archlinux:latest (вызывается из scripts/build-iso.sh).
set -euo pipefail

HOST_UID="${1:?usage: container-build.sh <uid> <gid>}"
HOST_GID="${2:?usage: container-build.sh <uid> <gid>}"

LOCAL_REPO="/workdir/localrepo"
BUILD_PACMAN_CONF="/tmp/kazeos-build-pacman.conf"

echo '==> Настройка зеркал Arch Linux (РФ)...'
cat > /etc/pacman.d/mirrorlist <<'EOF'
Server = https://mirror.yandex.ru/archlinux/$repo/os/$arch
Server = https://mirror.truenetwork.ru/archlinux/$repo/os/$arch
EOF

echo '==> Установка инструментов сборки...'
pacman -Sy --noconfirm --needed archiso grub efibootmgr dosfstools mtools base-devel git sudo

if ! ls "${LOCAL_REPO}"/calamares-*.pkg.tar.zst >/dev/null 2>&1; then
    echo '==> Пакета calamares в кэше нет — собираем из AUR (один раз)...'
    id -u builder >/dev/null 2>&1 || useradd -m builder
    echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder
    chmod 440 /etc/sudoers.d/builder

    rm -rf /home/builder/calamares
    su builder -c 'git clone --depth 1 https://aur.archlinux.org/calamares.git /home/builder/calamares'
    su builder -c 'cd /home/builder/calamares && makepkg -s --noconfirm --needed'

    rm -f /etc/sudoers.d/builder
    mkdir -p "${LOCAL_REPO}"
    cp /home/builder/calamares/*.pkg.tar.zst "${LOCAL_REPO}/"
fi

echo '==> Индекс локального репозитория kazeos-local...'
repo-add --quiet "${LOCAL_REPO}/kazeos-local.db.tar.gz" "${LOCAL_REPO}"/*.pkg.tar.zst

echo '==> Сборочный pacman.conf = iso/pacman.conf + kazeos-local...'
cp /iso/pacman.conf "${BUILD_PACMAN_CONF}"
cat >> "${BUILD_PACMAN_CONF}" <<'EOF'

[kazeos-local]
SigLevel = Optional TrustAll
Server = file:///workdir/localrepo
EOF

echo '==> Очистка рабочей директории (кроме кэша localrepo)...'
find /workdir -mindepth 1 -maxdepth 1 ! -name localrepo -exec rm -rf {} +

echo '==> Запуск mkarchiso...'
mkarchiso -v -w /workdir -o /out -C "${BUILD_PACMAN_CONF}" /iso

echo '==> Передача прав на ISO пользователю хоста...'
chown -R "${HOST_UID}:${HOST_GID}" /out
