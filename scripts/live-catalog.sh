#!/bin/sh
# Live wallpapers for the picker.
#   live-catalog.sh VIDEO_DIR WORKSHOP_DIR
# Prints "#have <player>" for each installed player, "#video <path>" for
# each video (two levels deep), and "#we <dir>" followed by the item's
# project.json on one line for each Wallpaper Engine item.
# Besides VIDEO_DIR it reads the videos folder by its own name (Videolar…,
# from ~/.config/user-dirs.dirs; the shell's Recordings are left out), and
# besides WORKSHOP_DIR the Wallpaper Engine workshop folder (app 431960) of
# every Steam library: native, ~/.steam and Flatpak Steam, and the other
# libraries each one lists in libraryfolders.vdf.
for p in mpvpaper linux-wallpaperengine; do
    command -v "$p" >/dev/null 2>&1 && echo "#have $p"
done

real() { (cd -P "$1" 2>/dev/null && pwd); }
nl='
'
seen="$nl"
# once DIR: true the first time a directory (by its real path) comes up.
once() {
    r=$(real "$1") || return 1
    case "$seen" in *"$nl$r$nl"*) return 1 ;; esac
    seen="$seen$r$nl"
}

videos=$HOME/Videos
dirs=${XDG_CONFIG_HOME:-$HOME/.config}/user-dirs.dirs
if [ -f "$dirs" ]; then
    v=$(sed -n 's/^[[:space:]]*XDG_VIDEOS_DIR[[:space:]]*=[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$dirs" | head -n 1)
    # shellcheck disable=SC2016 # the file holds a literal $HOME
    case "$v" in
        '$HOME'*) videos=$HOME${v#\$HOME} ;;
        /*) videos=$v ;;
    esac
fi
for d in "$1" "$videos"; do
    if [ ! -d "$d" ] || ! once "$d"; then
        continue
    fi
    find "$d" -maxdepth 2 -type f \( -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' \
        -o -iname '*.mov' -o -iname '*.m4v' \) -not -path '*/Recordings/*' -printf '#video %p\n' 2>/dev/null | sort
done

# Steam libraries: each root, then the paths its libraryfolders.vdf lists.
libs=""
for root in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$HOME/.steam/root" \
    "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam" \
    "$HOME/.var/app/com.valvesoftware.Steam/data/Steam"; do
    [ -d "$root/steamapps" ] || continue
    libs="$libs$root$nl"
    vdf=$root/steamapps/libraryfolders.vdf
    [ -f "$vdf" ] || continue
    libs="$libs$(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$vdf" | sed 's/\\\\/\\/g')$nl"
done
items="$nl"
emit() {
    if [ ! -d "$1" ] || ! once "$1"; then
        return 0
    fi
    for f in "$1"/*/project.json; do
        [ -f "$f" ] || continue
        item=${f%/project.json}
        r=$(real "$item") || continue
        case "$items" in *"$nl$r$nl"*) continue ;; esac
        items="$items$r$nl"
        printf '#we %s\n' "$item"
        head -c 65536 "$f" | tr '\r\n' '  '
        echo
    done
}
emit "$2"
printf '%s' "$libs" | while IFS= read -r lib; do
    [ -n "$lib" ] && emit "$lib/steamapps/workshop/content/431960"
done
exit 0
