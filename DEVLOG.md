# KazeOS - Devlog

> A log of development progress, failures, and lessons learned.
> Newest entries on top.

---

## Template (copy for each new entry)

### YYYY-MM-DD - Phase N: Short title

**Done:**
- What actually works now.

**Broke / struggled with:**
- What didn't work, error messages, dead ends.

**Learned:**
- What I now understand that I didn't before.

**Next:**
- The immediate next step (one or two items).

---

## 2026-11-28 - Phase 1: Project scaffolding

**Done:**
- Finalized `CONCEPT.md`.
- Created monorepo structure: `iso/`, `installer/`, `dotfiles/`, `scripts/`.
- Started `DEVLOG.md`.

**Broke / struggled with:**
- Nothing yet - just planning.

**Learned:**
- That devlog ≠ changelog: one is for me, one is for users.

**Next:**
- Copy archiso `releng` profile into `iso/`.
- Build the first bare ISO and boot it in QEMU.

## Phase 1 — Isolated Build Environment and Basic UEFI ISO

### Done
- Set up an isolated build environment within a `podman` container based on the official `archlinux:latest` image (ensuring the CachyOS host does not influence the package base of the distribution being built).
- Created an idempotent script, `scripts/bootstrap-profile.sh`, which copies the reference `releng` profile from a fresh `archiso` package inside the container and adjusts ownership (`chown`) back to the host user.
- Configured `iso/profiledef.sh` for KazeOS branding (`iso_name="kazeos"`, `iso_label="KAZEOS_YYMM"`, `iso_version="linux-YYYY.MM"`).
- Developed a build script, `scripts/build-iso.sh` (utilizing `podman run --rm --privileged` and `mkarchiso`), with the profile mounted in `:ro` (read-only) mode.
- Created a test script, `scripts/test-iso.sh`, to launch the ISO in `qemu-system-x86_64` (configured with KVM, 4GB of RAM, and UEFI OVMF).
- Configured `.gitignore` to exclude `out/`, `workdir/`, `*.iso`, `*.qcow2`, and `*.img`.
- Successfully built the initial vanilla image, `kazeos-linux-2026.11-x86_64.iso` (1.3 GB), and verified that it boots via UEFI into a root shell (confirmed by the presence of `/sys/firmware/efi/efivars`).

## 2026-11-29 - Phase 2: KazeOS package base, releng cleanup

### Done
- `packages.x86_64` = CONCEPT.md §5 base + live minimum (`zsh` trio) + archiso boot infrastructure (`mkinitcpio-archiso`, `mkinitcpio-nfs-utils`, `nbd`, `syslinux`, `edk2-shell`).
- Removed rescue/filesystem tools (`btrfs-progs`, `xfsprogs`, `f2fs-tools`, `mdadm`, `lvm2`, `archinstall`, `cloud-init`, VM guest agents).
- `airootfs`: hostname set to `kazeos`, custom KazeOS `motd`, `en_US.UTF-8` + `ru_RU.UTF-8` locales enabled and generated via build hook, `KEYMAP=us`, releng `Installation_guide` removed.
- ISO boots in QEMU (UEFI) to the root zsh prompt; network OK (`ping archlinux.org`); `archinstall` and `btrfs-progs` absent; `firefox`, `timeshift`, `btop`, `nvidia-open`, `networkmanager` installed.

### Broke / struggled with
- **Infrastructure dependencies `archiso`:**Complete removal of all packages outside `CONCEPT.md §5` would break the generation of initramfs (`mkinitcpio.conf.d/archiso.conf` requires hooks from `mkinitcpio-archiso`, `mkinitcpio-nfs-utils`, `nbd`) and the packaging of the hybrid bootloader (`syslinux`). These 5 packages are deliberately left in the `Live ISO boot infrastructure` section.
- **Rights to the deleted `Installation_guide`:**In `iso/profiledef.sh`, the `file_permissions` array contained a reference to `/usr/local/bin/Installation_guide`, which would have caused `mkarchiso` to crash when setting permissions (`chmod`). The line was removed along with the script itself.
- **Locale generation (`locale-gen`) in `airootfs`:** The `/etc/locale` file itself.`gen` in `airootfs` does not compile locales during `pacstrap` (plus, the lines were duplicated twice in the host template). A clean `locale.gen` consisting of two lines and a self‑removing pacman hook `40-locale-gen.hook` (`# remove from airootfs!`) that calls `locale-gen` after installing `glibc` have been added.

### Learned
- How does the combination of custom build hooks in `airootfs/etc/pacman.d/hooks/` and the `zzzz99-remove-custom-hooks-from-airootfs.hook` mechanism work, allowing configuration commands (`locale-gen`) to be executed during `pacstrap` without leaving any junk hooks in the final system.
- Which packages in the `releng` profile are responsible for the application rescue functionality (they can be safely removed), and which are responsible for the SquashFS (`airootfs`) mounting mechanism itself in RAM during Live system boot.

### Next
- Calamares integration: `settings.conf`, branding, backend scripts (Task 3).

---

## 2026-11-29 - Phase 2: KazeOS package base, releng cleanup

### Done
- `packages.x86_64` = CONCEPT.md §5 base + live minimum (`zsh` trio) + archiso boot infrastructure (`mkinitcpio-archiso`, `mkinitcpio-nfs-utils`, `nbd`, `syslinux`, `edk2-shell`).
- Removed rescue/filesystem tools (`btrfs-progs`, `xfsprogs`, `f2fs-tools`, `mdadm`, `lvm2`, `archinstall`, `cloud-init`, VM guest agents).
- `airootfs`: hostname set to `kazeos`, custom KazeOS `motd`, `en_US.UTF-8` + `ru_RU.UTF-8` locales enabled and generated via build hook, `KEYMAP=us`, releng `Installation_guide` removed.
- ISO boots in QEMU (UEFI) to the root zsh prompt; network OK (`ping archlinux.org`); `archinstall` and `btrfs-progs` absent; `firefox`, `timeshift`, `btop`, `nvidia-open`, `networkmanager` installed.

### Broke / struggled with
- **Infrastructure dependencies `archiso`:**Complete removal of all packages outside `CONCEPT.md §5` would break the generation of initramfs (`mkinitcpio.conf.d/archiso.conf` requires hooks from `mkinitcpio-archiso`, `mkinitcpio-nfs-utils`, `nbd`) and the packaging of the hybrid bootloader (`syslinux`). These 5 packages are deliberately left in the `Live ISO boot infrastructure` section.
- **Rights to the deleted `Installation_guide`:**In `iso/profiledef.sh`, the `file_permissions` array contained a reference to `/usr/local/bin/Installation_guide`, which would have caused `mkarchiso` to crash when setting permissions (`chmod`). The line was removed along with the script itself.
- **Locale generation (`locale-gen`) in `airootfs`:** The `/etc/locale` file itself.`gen` in `airootfs` does not compile locales during `pacstrap` (plus, the lines were duplicated twice in the host template). A clean `locale.gen` consisting of two lines and a self‑removing pacman hook `40-locale-gen.hook` (`# remove from airootfs!`) that calls `locale-gen` after installing `glibc` have been added.

### Learned
- How does the combination of custom build hooks in `airootfs/etc/pacman.d/hooks/` and the `zzzz99-remove-custom-hooks-from-airootfs.hook` mechanism work, allowing configuration commands (`locale-gen`) to be executed during `pacstrap` without leaving any junk hooks in the final system.
- Which packages in the `releng` profile are responsible for the application rescue functionality (they can be safely removed), and which are responsible for the SquashFS (`airootfs`) mounting mechanism itself in RAM during Live system boot.

### Next
- Calamares integration: `settings.conf`, branding, backend scripts (Task 3).

---

!First distro ISO realese only in 2027 year (around the beginning)!


