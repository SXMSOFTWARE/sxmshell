#!/usr/bin/env bash
# Starts SxMshell with what a login from a plain shell often lacks:
#  - Flatpak's exported .desktop files in XDG_DATA_DIRS, so flatpak apps
#    show up in the launcher and dock;
#  - an icon theme for Quickshell (it reads only QS_ICON_THEME), so apps get
#    their icons instead of a magenta "missing" square.
# Hyprland's autostart and scripts/install.sh run this instead of `qs -c sxmshell`.

data_dirs=${XDG_DATA_DIRS:-/usr/local/share:/usr/share}
for dir in "$HOME/.local/share/flatpak/exports/share" /var/lib/flatpak/exports/share; do
    case ":$data_dirs:" in
        *":$dir:"*) ;;
        *) data_dirs="$dir:$data_dirs" ;;
    esac
done
export XDG_DATA_DIRS="$data_dirs"

icon_dirs=${SXM_ICON_DIRS:-"$HOME/.local/share/icons $HOME/.icons /usr/share/icons /usr/local/share/icons"}

has_theme() {
    local d
    for d in $icon_dirs; do
        [ -f "$d/$1/index.theme" ] && return 0
    done
    return 1
}

desktop_theme() {
    if [ -n "${SXM_GSETTINGS_ICON+x}" ]; then
        printf '%s' "$SXM_GSETTINGS_ICON"
    elif command -v gsettings >/dev/null; then
        gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'"
    fi
}

if [ -z "${QS_ICON_THEME:-}" ]; then
    theme=$(desktop_theme)
    case "$theme" in
        "" | hicolor | Adwaita | default) theme= ;;
    esac
    if [ -n "$theme" ] && has_theme "$theme"; then
        QS_ICON_THEME=$theme
    else
        QS_ICON_THEME=hicolor
        for candidate in Papirus-Dark Papirus breeze-dark breeze Adwaita; do
            if has_theme "$candidate"; then
                QS_ICON_THEME=$candidate
                break
            fi
        done
    fi
fi
export QS_ICON_THEME

# Settings -> Displays keeps the screens from before a change on trial as
# sxmshell-monitors.lua.revert until the change is kept. Still there now:
# the shell stopped before that (a crash, a reboot), so it goes back.
monitors="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/sxmshell-monitors.lua"
if [ -f "$monitors.revert" ]; then
    if [ -s "$monitors.revert" ]; then
        mv -f "$monitors.revert" "$monitors"
    else
        rm -f "$monitors" "$monitors.revert"
    fi
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null; then
        hyprctl reload >/dev/null 2>&1
    fi
fi

if [ -n "${SXM_START_PRINT:-}" ]; then
    printf 'XDG_DATA_DIRS=%s\nQS_ICON_THEME=%s\n' "$XDG_DATA_DIRS" "$QS_ICON_THEME"
    exit 0
fi

exec qs -c sxmshell "$@"
