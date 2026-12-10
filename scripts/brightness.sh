#!/bin/sh
# Brightness of every monitor, for services/Brightness.qml (parsed by
# core/BrightnessParse.js): external monitors over DDC/CI with ddcutil,
# an internal panel through its backlight with brightnessctl.
echo "#detect"
if command -v ddcutil >/dev/null 2>&1; then
    detect="$(ddcutil detect --terse 2>/dev/null)"
    printf '%s\n' "$detect"
    for bus in $(printf '%s\n' "$detect" | sed -n 's|.*I2C bus:[[:space:]]*/dev/i2c-\([0-9]*\).*|\1|p'); do
        echo "#vcp $bus"
        ddcutil --bus "$bus" getvcp 10 --terse 2>/dev/null
    done
fi
echo "#backlight"
command -v brightnessctl >/dev/null 2>&1 && brightnessctl -m -c backlight 2>/dev/null
exit 0
