#!/usr/bin/env bash
# Removes Calamares from an installed KazeOS target system.
# Runs inside the target chroot: all paths are absolute, ${ROOT} is not used.
set -u

rc=0

if pacman -Q calamares >/dev/null 2>&1; then
    echo "clean-live: removing package calamares"
    if ! pacman_output="$(pacman -Rns --noconfirm calamares 2>&1)"; then
        echo "clean-live: pacman -Rns calamares failed"
        printf '%s\n' "${pacman_output}"
        rc=1
    else
        echo "clean-live: package calamares removed"
    fi
else
    echo "clean-live: package calamares already absent"
fi

if [ -d /etc/calamares ]; then
    echo "clean-live: removing /etc/calamares"
    if rm -rf /etc/calamares; then
        echo "clean-live: /etc/calamares removed"
    else
        echo "clean-live: failed to remove /etc/calamares"
        rc=1
    fi
else
    echo "clean-live: /etc/calamares already absent"
fi

exit "${rc}"
