#!/bin/sh
# Starts or stops the live wallpaper player.
#   live-wallpaper.sh start PLAYER ARGS...   (stops the previous one first)
#   live-wallpaper.sh stop
# The player's pid and name go to $XDG_RUNTIME_DIR/sxmshell-live.pid; stop
# only signals that pid while it still runs that program, so a stale file
# never ends someone else's process.
# Exit: 0 ok, 2 usage, 3 the player is not installed.
pidfile=${XDG_RUNTIME_DIR:-/tmp}/sxmshell-live.pid

stop() {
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

case $1 in
stop)
    stop
    ;;
start)
    shift
    [ $# -gt 0 ] || { echo "usage: $0 start PLAYER ARGS..." >&2; exit 2; }
    command -v "$1" >/dev/null 2>&1 || { echo "$1 is not installed" >&2; exit 3; }
    stop
    setsid "$@" >/dev/null 2>&1 </dev/null &
    printf '%s\n%s\n' "$!" "$(basename "$1")" >"$pidfile"
    ;;
*)
    echo "usage: $0 start PLAYER ARGS... | stop" >&2
    exit 2
    ;;
esac
