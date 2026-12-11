#!/bin/sh
# Phone link through KDE Connect (services/Phone.qml).
#   phone.sh list                 dev <id> <name> <paired> <reachable> <charge> <charging>
#   phone.sh ping|ring ID
#   phone.sh share ID FILE...
#   phone.sh text ID TEXT          send text (lands on the phone's clipboard)
#   phone.sh refresh               look for devices on the network
# Prints "nodaemon" when KDE Connect isn't installed or running.
cmd=$1
shift
command -v kdeconnect-cli >/dev/null || { echo nodaemon; exit 0; }
case $cmd in
    list)
        out=$(kdeconnect-cli -l 2>/dev/null) || { echo nodaemon; exit 0; }
        printf '%s\n' "$out" | sed -n 's/^- \(.*\): \([A-Za-z0-9_-]*\) (\(.*\))$/\2\t\1\t\3/p' | while IFS="$(printf '\t')" read -r id name state; do
            paired=0 reachable=0 charge=-1 charging=0
            case $state in *paired*) paired=1 ;; esac
            case $state in *reachable*) reachable=1 ;; esac
            if [ "$reachable" = 1 ] && command -v gdbus >/dev/null; then
                path=/modules/kdeconnect/devices/$id/battery
                c=$(gdbus call --session --dest org.kde.kdeconnect --object-path "$path" --method org.freedesktop.DBus.Properties.Get org.kde.kdeconnect.device.battery charge 2>/dev/null | tr -cd '0-9-')
                [ -n "$c" ] && charge=$c
                gdbus call --session --dest org.kde.kdeconnect --object-path "$path" --method org.freedesktop.DBus.Properties.Get org.kde.kdeconnect.device.battery isCharging 2>/dev/null | grep -q true && charging=1
            fi
            printf 'dev\t%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "$name" "$paired" "$reachable" "$charge" "$charging"
        done
        ;;
    ping) kdeconnect-cli -d "$1" --ping ;;
    ring) kdeconnect-cli -d "$1" --ring ;;
    share)
        id=$1
        shift
        for f in "$@"; do kdeconnect-cli -d "$id" --share "$f" || exit 1; done
        ;;
    text) kdeconnect-cli -d "$1" --share-text "$2" ;;
    refresh) kdeconnect-cli --refresh ;;
    *) echo "unknown command" >&2; exit 2 ;;
esac
