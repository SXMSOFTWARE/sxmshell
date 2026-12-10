#!/bin/sh
# Live wallpapers for the picker.
#   live-catalog.sh VIDEO_DIR WORKSHOP_DIR
# Prints "#have <player>" for each installed player, "#video <path>" for
# each video (two levels deep), and "#we <dir>" followed by the item's
# project.json on one line for each Wallpaper Engine item.
for p in mpvpaper linux-wallpaperengine; do
    command -v "$p" >/dev/null 2>&1 && echo "#have $p"
done
if [ -d "$1" ]; then
    find "$1" -maxdepth 2 -type f \( -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' \
        -o -iname '*.mov' -o -iname '*.m4v' \) -printf '#video %p\n' 2>/dev/null | sort
fi
if [ -d "$2" ]; then
    for f in "$2"/*/project.json; do
        [ -f "$f" ] || continue
        printf '#we %s\n' "${f%/project.json}"
        head -c 65536 "$f" | tr '\r\n' '  '
        echo
    done
fi
exit 0
