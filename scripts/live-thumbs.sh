#!/bin/sh
# Thumbnails for live wallpaper videos.
#   live-thumbs.sh SRC DEST [SRC DEST]...
# Makes each DEST (a JPEG, 480 px wide) that does not exist yet, with
# ffmpegthumbnailer or else ffmpeg. Prints "#thumb DEST" for each one made
# or already there, and "#fail SRC" for each video that could not be read; "#none" and exit 3
# when neither tool is installed. SXM_THUMB_TOOLS overrides which tools
# are tried ("none" for none).
tools=${SXM_THUMB_TOOLS:-ffmpegthumbnailer ffmpeg}
tool=""
for t in $tools; do
    command -v "$t" >/dev/null 2>&1 && { tool=$t; break; }
done
[ -n "$tool" ] || { echo "#none"; exit 3; }

while [ $# -ge 2 ]; do
    src=$1 dest=$2
    shift 2
    if [ -s "$dest" ]; then
        echo "#thumb $dest"
        continue
    fi
    mkdir -p "$(dirname "$dest")" || continue
    tmp="$dest.part.jpg"
    if [ "$tool" = ffmpegthumbnailer ]; then
        ffmpegthumbnailer -i "$src" -o "$tmp" -s 480 -q 8 -t 10% >/dev/null 2>&1
    else
        ffmpeg -nostdin -y -loglevel error -ss 2 -i "$src" -frames:v 1 -vf scale=480:-2 "$tmp" >/dev/null 2>&1
    fi
    if [ $? -eq 0 ] && [ -s "$tmp" ]; then
        mv -f "$tmp" "$dest" && echo "#thumb $dest"
    else
        rm -f "$tmp"
        echo "#fail $src"
    fi
done
exit 0
