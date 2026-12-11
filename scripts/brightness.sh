#!/bin/sh
# Brightness of every monitor, for services/Brightness.qml (parsed by
# core/BrightnessParse.js): external monitors over DDC/CI with ddcutil,
# an internal panel through its backlight with brightnessctl.
# "#ddcnote WHY" says why no external monitor could be reached, for
# Settings -> Displays: noddcutil, noi2c (i2c-dev not loaded), noperm.
echo "#detect"
if command -v ddcutil >/dev/null 2>&1; then
    err="$(mktemp)"
    detect="$(ddcutil detect --terse 2>"$err")"
    printf '%s\n' "$detect"
    for bus in $(printf '%s\n' "$detect" | sed -n 's|.*I2C bus:[[:space:]]*/dev/i2c-\([0-9]*\).*|\1|p'); do
        echo "#vcp $bus"
        ddcutil --bus "$bus" getvcp 10 --terse 2>/dev/null
    done
    if ! ls /dev/i2c-* >/dev/null 2>&1; then
        echo "#ddcnote noi2c"
    elif grep -qiE 'permission denied|EACCES|not accessible' "$err" ||
        { [ -z "$detect" ] && ! [ -r "$(ls /dev/i2c-* | head -n 1)" ]; }; then
        echo "#ddcnote noperm"
    fi
    rm -f "$err"
else
    echo "#ddcnote noddcutil"
fi
echo "#backlight"
command -v brightnessctl >/dev/null 2>&1 && brightnessctl -m -c backlight 2>/dev/null
exit 0
