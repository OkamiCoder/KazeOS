# KazeOS live: автозапуск X-сессии на tty1 (для Calamares)
if [ -z "$DISPLAY" ] && [ "$(fgconsole 2>/dev/null || echo 1)" = "1" ]; then
    exec startx -- -keeptty
fi
