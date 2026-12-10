#!/bin/sh
# The mouse cursor everywhere, for services/Cursors.qml:
#   cursor.sh THEME SIZE
# Hyprland (and the apps it starts from now on), GTK through gsettings, and
# X11 apps through ~/.icons/default/index.theme (only when that file is
# ours or missing: a user's own default theme stays).
theme=$1 size=$2
[ -n "$theme" ] || exit 0
command -v hyprctl >/dev/null 2>&1 && hyprctl setcursor "$theme" "$size" >/dev/null 2>&1
if command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.interface cursor-theme "$theme" 2>/dev/null
    gsettings set org.gnome.desktop.interface cursor-size "$size" 2>/dev/null
fi
f="$HOME/.icons/default/index.theme"
if [ ! -f "$f" ] || grep -q '^# sxmshell' "$f"; then
    mkdir -p "${f%/*}" && printf '# sxmshell\n[Icon Theme]\nInherits=%s\n' "$theme" >"$f"
fi
exit 0
