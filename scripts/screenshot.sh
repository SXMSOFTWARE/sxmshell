#!/bin/sh
# Capture for SxMshell. Prints the file on success.
#   screenshot.sh MODE TARGET FILE COPY EDITOR
#   MODE    region | window | screen
#   TARGET  window: slurp -r boxes ("x,y wxh title" lines); screen: output name
#   COPY    1 = put the image on the clipboard (wl-copy)
#   EDITOR  "" | satty | swappy: open the capture there before copying
# Exit: 0 ok, 2 cancelled, 3 grim/slurp missing, 4 capture failed.
mode=$1 target=$2 file=$3 copy=$4 editor=$5

command -v grim >/dev/null || { echo "grim is not installed" >&2; exit 3; }
case $mode in
region)
    command -v slurp >/dev/null || { echo "slurp is not installed" >&2; exit 3; }
    geom=$(slurp -d) || exit 2 ;;
window)
    command -v slurp >/dev/null || { echo "slurp is not installed" >&2; exit 3; }
    [ -n "$target" ] || { echo "no windows on screen" >&2; exit 4; }
    geom=$(printf '%s\n' "$target" | slurp -r) || exit 2 ;;
esac

mkdir -p -- "$(dirname -- "$file")" || exit 4
if [ "$mode" = screen ]; then
    if [ -n "$target" ]; then grim -o "$target" -- "$file"; else grim -- "$file"; fi
else
    grim -g "$geom" -- "$file"
fi || { echo "grim could not capture the screen" >&2; exit 4; }

case $editor in
satty) command -v satty >/dev/null && satty --filename "$file" --output-filename "$file" --early-exit ;;
swappy) command -v swappy >/dev/null && swappy -f "$file" -o "$file" ;;
esac

[ "$copy" = 1 ] && command -v wl-copy >/dev/null && wl-copy --type image/png < "$file"
echo "$file"
