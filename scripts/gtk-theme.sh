#!/bin/sh
# GTK apps (Thunar, file pickers, libadwaita apps) in SxMshell's theme.
# Run by core/CompositorSync.qml whenever the theme changes.
#   gtk-theme.sh CONFIG_HOME DARK CSS3 CSS4 SETTINGS3
#   DARK       1 dark, 0 light
#   CSS3/4     gtk-3.0 / gtk-4.0 sxmshell-colors.css (core/Gtk.js)
#   SETTINGS3  gtk-3.0/settings.ini with the dark preference set
# gtk.css only gains an @import of sxmshell-colors.css; the rest is yours.
ch=$1 dark=$2

put() {
    mkdir -p "${1%/*}" || return 1
    printf '%s' "$2" >"$1.tmp" || return 1
    if cmp -s "$1.tmp" "$1"; then rm -f "$1.tmp"; else mv "$1.tmp" "$1"; fi
}

link() {
    f=$1/gtk.css
    line='@import url("sxmshell-colors.css");'
    if [ ! -f "$f" ]; then
        printf '%s\n' "$line" >"$f"
    elif ! grep -qxF -e "$line" "$f"; then
        { printf '%s\n' "$line"; cat "$f"; } >"$f.tmp" && mv "$f.tmp" "$f"
    fi
}

put "$ch/gtk-3.0/sxmshell-colors.css" "$3" && link "$ch/gtk-3.0"
put "$ch/gtk-4.0/sxmshell-colors.css" "$4" && link "$ch/gtk-4.0"
# GTK 4 / libadwaita follow color-scheme; that key only makes them warn.
put "$ch/gtk-3.0/settings.ini" "$5"

if command -v gsettings >/dev/null 2>&1; then
    s=org.gnome.desktop.interface
    if [ "$dark" = 1 ]; then
        gsettings set $s color-scheme prefer-dark
    else
        gsettings set $s color-scheme default
    fi
    # Only Adwaita is switched between its light and dark sides; another
    # GTK theme the user picked stays.
    case $(gsettings get $s gtk-theme 2>/dev/null) in
    "'Adwaita'" | "'Adwaita-dark'" | "''" | "")
        if [ "$dark" = 1 ]; then gsettings set $s gtk-theme Adwaita-dark; else gsettings set $s gtk-theme Adwaita; fi ;;
    esac
fi 2>/dev/null
exit 0
