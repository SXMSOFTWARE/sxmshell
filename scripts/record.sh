#!/bin/sh
# Screen recording with wf-recorder (services/Recorder.qml runs it and
# stops it with SIGINT, which wf-recorder takes as "finish the file").
#   record.sh MODE OUTPUT AUDIO FILE
#   MODE    region (pick with slurp) | screen (the output OUTPUT)
#   AUDIO   a PulseAudio/PipeWire source, e.g. the default sink's
#           ".monitor"; empty = no sound
# Exit: 2 region not picked, 3 a tool is missing.
mode=$1 output=$2 audio=$3 file=$4

command -v wf-recorder >/dev/null || { echo "wf-recorder is not installed" >&2; exit 3; }
mkdir -p "$(dirname "$file")"
set -- -f "$file"
if [ "$mode" = region ]; then
    command -v slurp >/dev/null || { echo "slurp is not installed" >&2; exit 3; }
    geom=$(slurp) || exit 2
    set -- "$@" -g "$geom"
elif [ -n "$output" ]; then
    set -- "$@" -o "$output"
fi
[ -n "$audio" ] && set -- "$@" "--audio=$audio"
exec wf-recorder "$@"
