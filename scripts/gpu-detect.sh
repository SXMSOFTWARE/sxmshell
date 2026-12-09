#!/bin/sh
# Detects the primary GPU and prints key=value lines for services/Gpu.qml:
#   vendor=nvidia|amd|intel|none
#   busy=<sysfs usage file>  temp=<hwmon temp file>
#   vram_used=<file> vram_total=<file>
if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1; then
    echo "vendor=nvidia"
    exit 0
fi

for card in /sys/class/drm/card[0-9]; do
    dev="$card/device"
    [ -r "$dev/vendor" ] || continue
    vendor=$(cat "$dev/vendor")
    hwmon_temp=""
    for h in "$dev"/hwmon/hwmon*; do
        [ -r "$h/temp1_input" ] && hwmon_temp="$h/temp1_input" && break
    done
    case "$vendor" in
        0x1002)
            echo "vendor=amd"
            [ -r "$dev/gpu_busy_percent" ] && echo "busy=$dev/gpu_busy_percent"
            [ -n "$hwmon_temp" ] && echo "temp=$hwmon_temp"
            [ -r "$dev/mem_info_vram_used" ] && echo "vram_used=$dev/mem_info_vram_used"
            [ -r "$dev/mem_info_vram_total" ] && echo "vram_total=$dev/mem_info_vram_total"
            exit 0
            ;;
        0x8086)
            echo "vendor=intel"
            [ -n "$hwmon_temp" ] && echo "temp=$hwmon_temp"
            exit 0
            ;;
    esac
done
echo "vendor=none"
