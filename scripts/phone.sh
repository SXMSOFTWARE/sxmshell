#!/bin/sh
# Phone link through KDE Connect (services/Phone.qml).
#   phone.sh list                 dev <id> <name> <paired> <reachable> <charge> <charging>
#   phone.sh ping|ring ID
#   phone.sh share ID FILE...
#   phone.sh text ID TEXT          send text (lands on the phone's clipboard)
#   phone.sh refresh               look for devices on the network
#   phone.sh check                 why no phone shows up: check <key> <value> lines
#   phone.sh start                 start kdeconnectd if it isn't running
#   phone.sh restart               stop this user's kdeconnectd, then start it
# Prints "nodaemon" when KDE Connect isn't installed or running.
cmd=$1
shift

# Hyprland runs no XDG autostart, so kdeconnectd starts only when something
# asks for it on D-Bus, and that start can fail without a display in the
# D-Bus environment. The shell starts it from its own session instead.
start_daemon() {
    command -v kdeconnect-cli >/dev/null || { echo missing; return; }
    pgrep -x kdeconnectd >/dev/null && { echo running; return; }
    for d in ${SXM_KDECONNECTD:-/usr/lib/kdeconnectd /usr/libexec/kdeconnectd /usr/lib/x86_64-linux-gnu/libexec/kdeconnectd /usr/lib64/libexec/kdeconnectd}; do
        if [ -x "$d" ]; then
            setsid -f "$d" </dev/null >/dev/null 2>&1
            echo started
            return
        fi
    done
    if command -v kdeconnectd >/dev/null; then
        setsid -f kdeconnectd </dev/null >/dev/null 2>&1
        echo started
        return
    fi
    # Last try: D-Bus starts it on the first call.
    kdeconnect-cli --refresh >/dev/null 2>&1
    echo asked
}

# A firewall that is on. ufw's service runs even when ufw is disabled, so its
# own setting decides; firewalld says itself whether KDE Connect is allowed.
firewall() {
    ufw_conf=${SXM_UFW_CONF:-/etc/ufw/ufw.conf}
    if [ -r "$ufw_conf" ] && grep -q '^ENABLED=yes' "$ufw_conf" && systemctl is-active --quiet ufw 2>/dev/null; then
        echo ufw
        return
    fi
    if systemctl is-active --quiet firewalld 2>/dev/null; then
        if firewall-cmd --query-service=kdeconnect >/dev/null 2>&1; then echo none; else echo firewalld; fi
        return
    fi
    for s in nftables iptables; do
        systemctl is-active --quiet "$s" 2>/dev/null && { echo "$s"; return; }
    done
    echo none
}

say() { printf 'check\t%s\t%s\n' "$1" "$2"; }
check() {
    if ! command -v kdeconnect-cli >/dev/null; then
        say cli 0
        return
    fi
    say cli 1
    if pgrep -x kdeconnectd >/dev/null; then say daemon 1; else say daemon 0; fi
    # The phone finds the computer through UDP 1716. Who holds it: kdeconnectd,
    # another program (GSConnect, a second KDE Connect), nobody, or "?" when
    # ss can't name the owner (another user's process).
    if command -v ss >/dev/null; then
        u=$(ss -H -lnup 'sport = :1716' 2>/dev/null | head -n 1)
        if [ -z "$u" ]; then
            say udp none
        else
            owner=$(printf '%s\n' "$u" | sed -n 's/.*users:(("\([^"]*\)".*/\1/p')
            say udp "${owner:-?}"
        fi
    fi
    say firewall "$(firewall)"
    # The address and the interface the default route leaves by: what to type
    # on the phone, and whether a VPN takes the broadcasts away from the LAN.
    if command -v ip >/dev/null; then
        r=$(ip -4 route get 1.1.1.1 2>/dev/null | head -n 1)
        say address "$(printf '%s\n' "$r" | sed -n 's/.* src \([0-9.]*\).*/\1/p')"
        say iface "$(printf '%s\n' "$r" | sed -n 's/.* dev \([^ ]*\).*/\1/p')"
    fi
}

case $cmd in
    check) check; exit 0 ;;
    start) start_daemon; exit 0 ;;
    restart)
        pkill -x -u "$(id -u)" kdeconnectd 2>/dev/null
        i=0
        while pgrep -x -u "$(id -u)" kdeconnectd >/dev/null && [ $i -lt 20 ]; do
            sleep 0.1
            i=$((i + 1))
        done
        start_daemon
        exit 0
        ;;
esac

command -v kdeconnect-cli >/dev/null || { echo nodaemon; exit 0; }
case $cmd in
    list)
        # A line reads "- Name: id (paired and reachable) via 192.168.1.5";
        # newer kdeconnect-cli adds the "via" part after the brackets. The
        # state is translated ("(eşleşmiş ve erişilebilir)" in Turkish), so
        # ask for English and also trust -a, whose ids are paired and
        # reachable devices in any language.
        out=$(LANGUAGE=en_US:en kdeconnect-cli -l 2>/dev/null) || { echo nodaemon; exit 0; }
        # A phone that -a lists but whose -l line did not read still shows.
        tab=$(printf '\t')
        avail_names=$(kdeconnect-cli -a --id-name-only 2>/dev/null)
        avail=" $(printf '%s\n' "$avail_names" | cut -d' ' -f1 | tr -s '[:space:]' ' ') "
        rows=$(printf '%s\n' "$out" | sed -n 's/^- \(.*\): \([A-Za-z0-9_-]*\) (\([^)]*\)).*$/\2\t\1\t\3/p')
        extra=$(printf '%s\n' "$avail_names" | while read -r aid aname; do
            [ -n "$aid" ] || continue
            case "$tab$(printf '%s\n' "$rows" | cut -f1 | tr '\n' "$tab")" in *"$tab$aid$tab"*) continue ;; esac
            printf '%s\t%s\tpaired and reachable\n' "$aid" "${aname:-$aid}"
        done)
        printf '%s\n%s\n' "$rows" "$extra" | while IFS="$(printf '\t')" read -r id name state; do
            [ -n "$id" ] || continue
            paired=0 reachable=0 charge=-1 charging=0
            case $state in *paired*) paired=1 ;; esac
            case $state in *reachable*) reachable=1 ;; esac
            case $avail in *" $id "*) paired=1 reachable=1 ;; esac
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
