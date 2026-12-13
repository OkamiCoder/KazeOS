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

## 2026-12-13 - Phase 2: Calamares removed from the installed system (Task 4a)

**Summary:** Task 4a: Calamares and `/etc/calamares` are removed from the installed system. Verified on one unencrypted install (erase disk, ext4). Commits `4c7af03`, `7745481` (not pushed at the time of writing).

### Done
- `installer/scripts/clean-live.sh`: runs in the target chroot, `set -u` without `set -e`; removes the package `calamares` with `pacman -Rns --noconfirm` if installed, removes `/etc/calamares`; collects failures in `rc` and exits with it at the end; touches nothing else (`detect-*.sh` are kept).
- `iso/airootfs/etc/calamares/modules/shellprocess_cleanlive.conf`: `timeout` 120, script `/usr/local/bin/clean-live.sh`, no `dontChroot` (runs in the target).
- `settings.conf`: instance `cleanlive`; `shellprocess@cleanlive` in `exec` after `bootloader` and before `umount` (`grubcfg` before `bootloader` is unchanged).
- `iso/profiledef.sh`: `file_permissions` entry `["/usr/local/bin/clean-live.sh"]="0:0:755"`. The script reaches the ISO because `scripts/build-iso.sh` copies the whole `installer/scripts/` directory (`cp -a`, line 19).
- Checked by the author on an installed unencrypted system: package `calamares` absent, `/etc/calamares` absent, `detect-gpu.sh` and `detect-microcode.sh` present, hostname `kazeos`, NetworkManager active, `awesome`, `firefox`, `grub`, `xorg-server` still installed.

### Broke / struggled with
1. The rebuilt live ISO failed to start Calamares: `error while loading shared libraries: libkpmcore.so.13: cannot open shared object file`. The live image had `libkpmcore.so.14` (-> `libkpmcore.so.26.12.0`).
   Cause found by `readelf` on the cached package: the `calamares` package in `workdir/localrepo` was built on 2026-12-02 against `libkpmcore.so.13` (the partition module has `NEEDED libkpmcore.so.13`); the live image has `kpmcore` with soname `.14`. Hypothesis: `mkarchiso` pulled a newer `kpmcore` from the mirrors after the package was built; the mirrors were not queried.
   Why it went unnoticed: `container-build.sh` (line 20) rebuilds `calamares` only if no `calamares-*.pkg.tar.zst` exists in `workdir/localrepo` (by file name, no version or soname check; the `-debug` package also matches the glob); `.PKGINFO` has `depend = kpmcore` with no version and no soname entry, so pacman considered the dependency satisfied.
   Fix: not a code change. The author deleted both `calamares-3.4.2-2-x86_64.pkg.tar.zst` and `calamares-debug-3.4.2-2-x86_64.pkg.tar.zst` from `workdir/localrepo` (the rest of the cache stayed), and the next build rebuilt `calamares` from AUR. After that Calamares started in live. The `workdir` cache is not in git, so this fix is not in any commit.

### Learned
- A cached AUR package with no soname dependencies can silently break when a library it links against gets a new soname in the repos.
- `calamares-debug` matches the same glob as the main package, so deleting only the main package would not trigger a rebuild.

### Observations and deviations
- The error message looked like a startup error (`calamares: error while loading shared libraries`), while the agent's `readelf` check found the `.so.13` requirement in the partition module; which exact library triggered it at startup was not established. The rebuild fixed it either way.
- In the new live image, `ldd $(which calamares)` was checked for missing libraries: the author reports an empty result (no `not found` lines); the output itself was not recorded.
- `clean-live` with LUKS: not tested (hypothesis: the step runs after `bootloader` and does not depend on encryption).
- What `pacman -Rns` removed together with the `calamares` dependencies: not reviewed beyond the four packages above staying installed.
- `clean-live.sh` itself stays in `/usr/local/bin/` of the installed system.
- Hypothesis: `container-build.sh` uses `pacman -Sy` without `-u` (line 18), a partial update, which may cause similar version mismatches.
- The AUR clone is not pinned (line 27), so a rebuild may pick a different `calamares` version.
- The agent's step-5 report of Task 4a (guesses, live artifacts left in place) was not reviewed.
- Not touched in 4a: branding slideshow, sidebar visibility, RU keyboard layout, pacman sync databases, Timeshift.

### Next
- Add a soname check to `container-build.sh`: rebuild `calamares` if the cached package links against a different `libkpmcore` than the repo provides.
- Task 4b: branding (slideshow, sidebar visibility).

---

## 2026-12-10 - Phase 2: Calamares MVP installer (Task 3)

**Summary:** Task 3 accepted with deviations (see "Observations and deviations" below). The MVP installer works end-to-end (Calamares: erase disk, ext4, LUKS); the installed system boots via GRUB to a TTY login.

### Done
- Live image: `xorg-server`, `xorg-xinit`, `awesome`, `calamares`, fonts, `xterm`, `squashfs-tools`, `e2fsprogs`, `dosfstools`, `parted`; ISO boot switched to `uefi.grub`; live menu entry `KazeOS live (風)`.
- `iso/airootfs/etc/calamares/`: `settings.conf` (instances `welcome`, `finished`, `shellprocess@kernel`, `shellprocess@cleanup`), branding `kazeos` (`branding.desc`, `show.qml`), 12 module configs; `/root/.xinitrc` + `/root/.zprofile` start X on tty1 and autostart Calamares.
- Backend layer `installer/scripts/detect-gpu.sh` and `detect-microcode.sh` (executable in the ISO via `file_permissions` in `iso/profiledef.sh`).
- `scripts/container-build.sh`: the in-container build step (mirrors, archiso + GRUB tooling, AUR `calamares` into `workdir/localrepo`, `mkarchiso`), `scripts/test-iso.sh` attaches `test-disk.qcow2`, new `scripts/test-installed.sh` boots the installed disk.
- Clean encrypted install verified: disk passphrase prompt at boot, then password login on tty; `/proc/cmdline` has `cryptdevice=UUID=...:luks-...` and `root=/dev/mapper/luks-...`; hostname `kazeos`, NetworkManager active, `firefox` and `grub` installed; `detect-gpu.sh` / `detect-microcode.sh` are 755 and run; installed GRUB menu shows `KazeOS`.
- `CONCEPT.md` §11 "Installer architecture (decision 2026-11)".

### Broke / struggled with (chronological)
1. `'overlay' is not supported over btrfs` (podman on CachyOS) -> reinstalled the packages from `cachyos-extra-v3`.
2. `Resolving timed out` in the container -> `--dns=77.88.8.8 --dns=8.8.8.8` + mirrors `mirror.yandex.ru` and `mirror.truenetwork.ru`.
3. `mkfs.fat: Label can be no longer than 11 characters` -> `iso_label=KAZEOS_YYMM`.
4. OVMF load failure -> `OVMF.4m.fd` (`OVMF_CODE.4m.fd` does not work with `-bios`).
5. `git push` rejected after editing DEVLOG in the browser -> `git pull --rebase origin main`; a stray `scripts/EOF` had been committed -> `git rm` + amend.
6. `mkarchiso: uefi.grub: grub-install is not available` -> `grub`, `efibootmgr`, `dosfstools`, `mtools` installed in the build container.
7. `target not found: calamares` (not in core/extra) -> built from AUR inside the container; the local repo `kazeos-local` is added only to the build pacman.conf, `iso/pacman.conf` stays free of third-party repos. `workdir/localrepo` must not be deleted.
8. Calamares FATAL `key not found: slideshow` -> `slideshowAPI: 2` and `slideshow: "show.qml"` in `branding.desc`, `show.qml` created.
9. `Calamares Initialization Failed: timezone@timezone` -> there is no `timezone` module in 3.4.2; removed from the sequence (the time zone is chosen inside `locale`, UI page "Location").
10. `Failed to find unsquashfs` -> `squashfs-tools` added to `packages.x86_64`; no terminal in Awesome -> `xterm` added.
11. mkinitcpio `/boot/vmlinuz-linux must be readable` (the kernel lives outside `airootfs.sfs`) -> `shellprocess@kernel` copies the kernel from `/run/archiso/bootmnt/` to `${ROOT}/boot`.
12. Calamares 3.4.2 silently ignores keys in a wrong shape: `users.conf` (hostname must be a `hostname:` block with `template`, not a string; the login comes from the Users page, there is no `username` key) -> took the reference from the package, `template: "kazeos"`, `shell: /bin/zsh`; `services-systemd.conf` (needs `units` with name/action/mandatory, not `targets`/`active`) -> NetworkManager is now enabled.
13. `detect-*.sh` had no x bit in the ISO -> entries in `file_permissions` in `iso/profiledef.sh` (`chmod` on the host before `mkarchiso` does not carry over; confirmed by test).
14. The installed system kept the live root autologin, `.zprofile` and `.xinitrc` (Awesome and Calamares started after reboot) -> `shellprocess@cleanup` removes them from the target (declared in both `instances` and `sequence`).
15. LUKS: the initramfs dropped to an emergency shell because `grub.cfg` had no `cryptdevice=` while `/etc/default/grub` did (grub.cfg had been generated earlier). Fix: `grubcfg` moved before `bootloader` in `exec`. Confirmed on a clean encrypted install; mechanism not verified in the bootloader module code. `grubcfg.conf` was reset to the package reference (diff is empty).
16. Temporary 404 (yandex) and TLS `wrong version number` (truenetwork) during `pacstrap` -> simply re-ran the build.

### Learned
- Calamares 3.4.2 validates nothing for many module keys: a key in the wrong shape is dropped without a message, so the only reliable source is the config shipped in the package.
- Job order in `settings.conf` matters (observed): with `bootloader` before `grubcfg`, `grub.cfg` had no `cryptdevice=`; after swapping them it did. Hypothesis: `bootloader` runs `grub-mkconfig` with `/etc/default/grub` as it is at that moment; not verified in the module code.
- File modes inside the ISO come from `file_permissions` in `profiledef.sh`, not from the host filesystem.

### Observations and deviations (not fixed in Task 3)
- The kanji 風 in the GRUB menu renders as a box (it is present in `grub.cfg`; hypothesis: the default GRUB font has no CJK glyphs). Deviation from the brief criterion "KazeOS live (風)"; decision: remove the kanji later.
- A second releng entry "Arch Linux install medium with speakup screen reader" remains in the live menu.
- zsh shows `zsh-newuser-install` on first login (no `~/.zshrc`).
- The installed system has no pacman sync databases (`database file for 'core' does not exist`).
- `NvVars` on the ESP is, by hypothesis, an OVMF artifact in QEMU, not a KazeOS bug.
- Minimum password length on the Users page is 6 (reference behavior, `allowWeakPasswords: false`).
- The login comes from the Users page; `kaze` from the brief is not a setting.
- Calamares binaries and live artifacts end up in the target; Task 4 (`clean-live.sh`) will remove them.
- No filesystem choice on the Partition page because `partition.conf` has only ext4.
- Inactive items in the Calamares sidebar are barely visible (dark on dark). Hypothesis: the style format in `branding.desc` does not match 3.4.2. Branding, Task 4.
- If QEMU boots the old installed system instead of the ISO, delete `test-disk.qcow2` before `test-iso.sh` (the script does not recreate an existing disk). Cause (hypothesis): OVMF prefers the disk over the CD.
- A cached build takes 30-40+ minutes; possible speedup: a persistent `/var/cache/pacman/pkg` cache (not done).
- The "~15 s" autostart target (X + Awesome + Calamares) was not measured; the autostart itself works.
- The LUKS run completed successfully.

### Next
- Task 4: `clean-live.sh`, branding slideshow, RU keyboard layout.
- Remove the 風 kanji from the live GRUB entry or ship a CJK-capable font.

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


