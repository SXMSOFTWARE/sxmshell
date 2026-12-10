#!/bin/sh
# Set the wallpaper for SxMshell: swww when installed, else a running hyprpaper.
#   wallpaper.sh FILE [TRANSITION] [POS]
#   TRANSITION  swww transition type (grow, fade, wipe, none, ...)
#   POS         swww --transition-pos, "x,y" fractions from the bottom left
#   OUTPUTS     screens to set, comma separated (default: every screen)
# Exit: 0 ok, 2 bad screen names, 3 no wallpaper daemon, 4 file unreadable
#       or the daemon failed.
file=$1 type=${2:-grow} pos=${3:-0.5,0.5} outputs=$4

case $outputs in *[!A-Za-z0-9_.,-]*) echo "bad screen names: $outputs" >&2; exit 2 ;; esac

[ -r "$file" ] || { echo "cannot read $file" >&2; exit 4; }

if command -v swww >/dev/null; then
    if ! swww query >/dev/null 2>&1; then
        setsid -f swww-daemon >/dev/null 2>&1
        i=0
        until swww query >/dev/null 2>&1; do
            i=$((i + 1))
            [ "$i" -gt 30 ] && { echo "swww-daemon did not start" >&2; exit 4; }
            sleep 0.1
        done
    fi
    swww img ${outputs:+-o "$outputs"} "$file" --transition-type "$type" --transition-pos "$pos" \
        --transition-duration 1.2 --transition-fps 60 || exit 4
elif pgrep -x hyprpaper >/dev/null; then
    hyprctl hyprpaper preload "$file" >/dev/null || exit 4
    if [ -n "$outputs" ]; then
        for o in $(printf '%s' "$outputs" | tr ',' ' '); do
            hyprctl hyprpaper wallpaper "$o,$file" >/dev/null || exit 4
        done
    else
        hyprctl hyprpaper wallpaper ",$file" >/dev/null || exit 4
    fi
    hyprctl hyprpaper unload unused >/dev/null 2>&1
else
    echo "no wallpaper daemon: install swww (or run hyprpaper)" >&2
    exit 3
fi
