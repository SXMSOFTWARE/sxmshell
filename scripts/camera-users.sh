#!/bin/sh
# Names of your processes that hold a /dev/video* device open, one per line.
# Prints nothing when there is no camera.
set -- /dev/video*
[ -e "$1" ] || exit 0
find /proc/[0-9]*/fd -maxdepth 1 -lname '/dev/video*' 2>/dev/null |
    cut -d/ -f3 | sort -u |
    while read -r pid; do cat "/proc/$pid/comm" 2>/dev/null; done
