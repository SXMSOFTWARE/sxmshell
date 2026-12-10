#!/bin/sh
# Text from a part of the screen: pick it with slurp, read it with
# tesseract (Turkish and English when both are installed), copy it.
# Prints the text. Exit: 2 nothing picked, 3 a tool is missing,
# 4 reading failed, 5 no text found.
for t in grim slurp tesseract wl-copy; do
    command -v "$t" >/dev/null || { echo "$t is not installed" >&2; exit 3; }
done
geom=$(slurp) || exit 2

langs=$(tesseract --list-langs 2>/dev/null | tail -n +2)
has() { printf '%s\n' "$langs" | grep -qx "$1"; }
l=""
for x in tur eng; do
    has "$x" && l="${l:+$l+}$x"
done
[ -n "$l" ] || l=eng

text=$(grim -g "$geom" - | tesseract - - -l "$l" 2>/dev/null) || exit 4
[ -n "$(printf '%s' "$text" | tr -d '[:space:]')" ] || exit 5
printf '%s' "$text" | wl-copy
printf '%s\n' "$text"
