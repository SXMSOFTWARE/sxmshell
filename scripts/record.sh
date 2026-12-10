#!/bin/sh
# Screen recording with wf-recorder (services/Recorder.qml runs it).
#   record.sh MODE OUTPUT AUDIO FILE
#   MODE    area (OUTPUT is "X,Y WxH", picked by the shell) |
#           region (picked with slurp) | screen (OUTPUT, or picked with
#           slurp -o when empty: wf-recorder would otherwise ask on stdin)
#   AUDIO   a source to record, e.g. the default output's ".monitor";
#           empty = no sound
# Prints "#recording" when wf-recorder runs (the shell's clock starts
# there), "#noaudio" when it had to record without sound.
# SIGINT to wf-recorder finishes the file. Exit: 2 nothing picked, 3 a tool is
# missing, else wf-recorder's.
mode=$1 output=$2 audio=$3 file=$4

command -v wf-recorder >/dev/null || { echo "wf-recorder is not installed" >&2; exit 3; }
if [ "$mode" = region ] || { [ "$mode" = screen ] && [ -z "$output" ]; }; then
    command -v slurp >/dev/null || { echo "slurp is not installed" >&2; exit 3; }
fi
mkdir -p "$(dirname "$file")"
# What wf-recorder says goes to a log (the last lines also to stderr when
# it fails): ~/.cache/sxmshell/record.log
log=${XDG_CACHE_HOME:-$HOME/.cache}/sxmshell/record.log
mkdir -p "$(dirname "$log")"
: >"$log"

if [ "$mode" = region ] || [ "$mode" = area ]; then
    if [ "$mode" = area ]; then
        geom=$output
    else
        geom=$(slurp) || exit 2
    fi
    # "X,Y WxH": the H.264 encoder needs an even width and height.
    pos=${geom% *} size=${geom#* }
    w=${size%x*} h=${size#*x}
    w=$((w / 2 * 2)) h=$((h / 2 * 2))
    [ "$w" -ge 2 ] && [ "$h" -ge 2 ] || exit 2
    set -- -g "$pos ${w}x$h"
else
    [ -n "$output" ] || output=$(slurp -o -f %o) || exit 2
    set -- -o "$output"
fi

# wf-recorder with more than one audio backend takes PulseAudio names
# ("….monitor") only from the pulse one.
backend=""
if [ -n "$audio" ] && wf-recorder --help 2>&1 | grep -q -- --audio-backend; then
    backend="--audio-backend=pulse"
fi

# In the foreground, so SIGINT reaches it: the shell stops a recording
# with pkill -INT -P <this script> wf-recorder, which finishes the file.
record() {
    echo "#recording"
    echo "wf-recorder -f $file $*" >>"$log"
    wf-recorder -f "$file" "$@" </dev/null 2>>"$log"
    rc=$?
    echo "exit $rc" >>"$log"
    [ "$rc" -eq 0 ] || grep -v '^wf-recorder \|^exit ' "$log" | tail -n 3 >&2
    return "$rc"
}

if [ -n "$audio" ]; then
    started=$(date +%s)
    # shellcheck disable=SC2086 # $backend is one word or nothing
    record "$@" $backend "--audio=$audio" && exit 0
    code=$?
    # Failed at once: most likely the sound; record without it.
    if [ $(($(date +%s) - started)) -lt 3 ]; then
        echo "#noaudio"
        rm -f "$file"
        record "$@"
        exit $?
    fi
    exit "$code"
fi
record "$@"
