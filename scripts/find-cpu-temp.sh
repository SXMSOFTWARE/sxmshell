#!/bin/sh
# Prints the path of the most relevant CPU temperature sensor, or nothing.
# Preference: k10temp/zenpower (AMD), coretemp (Intel), SoC sensors, ACPI.
for want in k10temp zenpower coretemp cpu_thermal soc_thermal acpitz; do
    for dir in /sys/class/hwmon/hwmon*; do
        [ -r "$dir/name" ] || continue
        if [ "$(cat "$dir/name")" = "$want" ] && [ -r "$dir/temp1_input" ]; then
            echo "$dir/temp1_input"
            exit 0
        fi
    done
done
# Fallback: thermal zones (e.g. ARM boards)
for zone in /sys/class/thermal/thermal_zone*; do
    if [ -r "$zone/temp" ]; then
        echo "$zone/temp"
        exit 0
    fi
done
exit 0
