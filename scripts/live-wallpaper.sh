#!/bin/sh
# Starts or stops the live wallpaper players.
#   live-wallpaper.sh start PLAYER ARGS...   (stops the previous one first)
#   live-wallpaper.sh play SLOT PLAYER ARGS... [:: SLOT PLAYER ARGS...]...
#       stops every player, then starts one per slot (a slot is a screen
#       name, several joined by +, or "all")
#   live-wallpaper.sh stop                   (every player)
# Each player's pid and name go to $XDG_RUNTIME_DIR/sxmshell-live[-SLOT].pid;
# stop only signals that pid while it still runs that program, so a stale
# file never ends someone else's process.
# Exit: 0 ok, 2 usage, 3 a player is not installed (the others still start).
dir=${XDG_RUNTIME_DIR:-/tmp}

stop_one() {
    pidfile=$1
    [ -r "$pidfile" ] || return 0
    pid=$(sed -n 1p "$pidfile")
    name=$(sed -n 2p "$pidfile")
    rm -f "$pidfile"
    case $pid in '' | *[!0-9]*) return 0 ;; esac
    comm=$(cat "/proc/$pid/comm" 2>/dev/null) || return 0
    [ "$comm" = "$(printf '%.15s' "$name")" ] || [ "$comm" = setsid ] || return 0
    kill "$pid" 2>/dev/null
    i=0
    while kill -0 "$pid" 2>/dev/null && [ "$(cut -d' ' -f3 "/proc/$pid/stat" 2>/dev/null)" != Z ] && [ "$i" -lt 40 ]; do
        sleep 0.05
        i=$((i + 1))
    done
    [ "$i" -ge 40 ] && kill -9 "$pid" 2>/dev/null
    return 0
}

stop_all() {
    for f in "$dir"/sxmshell-live.pid "$dir"/sxmshell-live-*.pid; do
        [ -e "$f" ] && stop_one "$f"
    done
    return 0
}

# launch PIDFILE PLAYER ARGS...
launch() {
    pidfile=$1
    shift
    command -v "$1" >/dev/null 2>&1 || { echo "$1 is not installed" >&2; return 3; }
    setsid "$@" >/dev/null 2>&1 </dev/null &
    lpid=$!
    printf '%s\n%s\n' "$lpid" "$(basename "$1")" >"$pidfile" || return 3
    # Until the child execs it still carries this shell's name, and stop_one
    # would take it for a stranger. Wait (up to a second) so a stop or play
    # that comes right after this one always finds the player.
    me=$(cat "/proc/$$/comm" 2>/dev/null) || return 0
    tries=0
    while [ "$tries" -lt 20 ] && [ "$(cat "/proc/$lpid/comm" 2>/dev/null)" = "$me" ]; do
        sleep 0.05
        tries=$((tries + 1))
    done
    return 0
}

slot_ok() {
    case $1 in '' | *[!A-Za-z0-9_+.-]* | .*) return 1 ;; esac
}

case $1 in
stop)
    stop_all
    ;;
start)
    shift
    [ $# -gt 0 ] || { echo "usage: $0 start PLAYER ARGS..." >&2; exit 2; }
    command -v "$1" >/dev/null 2>&1 || { echo "$1 is not installed" >&2; exit 3; }
    stop_all
    launch "$dir/sxmshell-live.pid" "$@"
    ;;
play)
    shift
    # Check every slot name before stopping anything.
    expect=slot
    for a; do
        if [ "$expect" = slot ]; then
            slot_ok "$a" || { echo "bad slot name: $a" >&2; exit 2; }
            expect=player
        elif [ "$expect" = player ]; then
            expect=args
        elif [ "$a" = "::" ]; then
            expect=slot
        fi
    done
    [ "$expect" = args ] || { echo "usage: $0 play SLOT PLAYER ARGS... [:: ...]" >&2; exit 2; }
    stop_all
    status=0
    while [ $# -gt 0 ]; do
        # shellcheck disable=SC2034 # read inside the eval below
        slot=$1
        shift
        # Collect this job's words up to "::" (re-set "$@" as the rest).
        n=0
        for a; do
            [ "$a" = "::" ] && break
            n=$((n + 1))
        done
        job=""
        i=0
        while [ "$i" -lt "$n" ]; do
            job="$job \"\${$((i + 1))}\""
            i=$((i + 1))
        done
        eval "launch \"\$dir/sxmshell-live-\$slot.pid\" $job" || status=3
        shift "$n"
        [ $# -gt 0 ] && shift
    done
    exit "$status"
    ;;
*)
    echo "usage: $0 start PLAYER ARGS... | play SLOT PLAYER ARGS... | stop" >&2
    exit 2
    ;;
esac
