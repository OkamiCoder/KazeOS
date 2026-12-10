#!/bin/sh
# KazeOS live session: AwesomeWM + autostart Calamares
(sleep 3 && calamares -d) &
exec awesome
