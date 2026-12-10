# installer/ — backend layer of KazeOS installation

Standalone shell scripts, frontend-agnostic. Calamares (current frontend)
and a future custom TUI (candidate for Phase 7) both call these scripts.

Scripts are synced into the ISO at build time by scripts/build-iso.sh
(destination: /usr/local/bin inside airootfs).
