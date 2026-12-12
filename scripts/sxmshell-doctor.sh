#!/usr/bin/env bash
# sxmshell doctor: looks over what SxMshell needs and prints one line per
# check, "ok|warn|fail<TAB>check<TAB>detail". Reads only; changes nothing.
#   sxmshell-doctor            the lines, then a summary
#   sxmshell-doctor --plain    the lines only (Settings -> About reads these)
# Exit code: 0 all fine, 1 a warning, 2 something missing that breaks a part.
set -u

PLAIN=0
[ "${1:-}" = "--plain" ] && PLAIN=1

CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}
worst=0
line() {
    printf '%s\t%s\t%s\n' "$1" "$2" "$3"
    case $1 in
        warn) [ "$worst" -lt 1 ] && worst=1 ;;
        fail) worst=2 ;;
    esac
}
have() { command -v "$1" >/dev/null 2>&1; }

# Required: the shell does not run without these.
for c in qs hyprctl; do
    if have "$c"; then line ok "$c" "$(command -v "$c")"; else line fail "$c" "not installed"; fi
done
if have qs; then
    v=$(qs --version 2>/dev/null | head -n1)
    line ok "quickshell version" "${v:-unknown}"
fi

# The session.
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    line ok "Hyprland session" "running"
else
    line warn "Hyprland session" "HYPRLAND_INSTANCE_SIGNATURE is not set (run this inside Hyprland)"
fi
if [ -f "$CONFIG_HOME/hypr/hyprland.lua" ]; then
    if grep -qs "sxmshell" "$CONFIG_HOME/hypr/hyprland.lua"; then
        line ok "Hyprland config" "hyprland.lua loads sxmshell.lua"
    else
        line warn "Hyprland config" "hyprland.lua does not mention sxmshell (see INSTALL.md)"
    fi
elif [ -f "$CONFIG_HOME/hypr/hyprland.conf" ]; then
    if grep -qs "sxmshell" "$CONFIG_HOME/hypr/hyprland.conf"; then
        line ok "Hyprland config" "hyprland.conf sources sxmshell.conf"
    else
        line warn "Hyprland config" "hyprland.conf does not source sxmshell.conf (see INSTALL.md)"
    fi
else
    line warn "Hyprland config" "no hyprland.lua or hyprland.conf in $CONFIG_HOME/hypr"
fi

# The settings file.
cfg="$CONFIG_HOME/sxmshell/config.json"
if [ ! -e "$cfg" ]; then
    line ok "config.json" "not written yet (defaults)"
elif have python3; then
    if err=$(python3 -c 'import json,sys; json.load(open(sys.argv[1], encoding="utf-8"))' "$cfg" 2>&1); then
        line ok "config.json" "valid"
    else
        line fail "config.json" "not valid JSON: ${err##*: }"
    fi
fi

# Only one notification server and one polkit agent can run.
others=""
for p in mako dunst swaync; do
    pgrep -x "$p" >/dev/null 2>&1 && others="$others $p"
done
if [ -n "$others" ]; then
    line warn "notification daemon" "also running:$others (the shell's notifications stay empty)"
else
    line ok "notification daemon" "no other daemon"
fi
agents=""
for p in polkit-gnome-authentication-agent-1 hyprpolkitagent polkit-kde-authentication-agent-1 lxpolkit; do
    pgrep -f "$p" >/dev/null 2>&1 && agents="$agents ${p%%-authentication*}"
done
if [ -n "$agents" ]; then
    line warn "polkit agent" "also running:$agents (the shell's password box is not used)"
else
    line ok "polkit agent" "no other agent"
fi

# Fonts.
if have fc-list; then
    if fc-list : family 2>/dev/null | grep -qi "material symbols"; then
        line ok "icon font" "Material Symbols"
    else
        line warn "icon font" "Material Symbols missing: icons show as words (ttf-material-symbols-variable-git)"
    fi
fi

# Optional parts: what is missing only turns that part off.
opt() {
    local cmd=$1 part=$2 pkg=$3
    if have "$cmd"; then line ok "$cmd" "$part"; else line warn "$cmd" "$part off ($pkg)"; fi
}
opt wl-copy "clipboard" "pacman -S wl-clipboard"
opt cliphist "clipboard history" "pacman -S cliphist"
opt grim "screenshots" "pacman -S grim"
opt slurp "region screenshots" "pacman -S slurp"
opt swww "wallpaper" "pacman -S swww"
opt matugen "wallpaper colours" "AUR: matugen"
opt cava "audio visualizer" "pacman -S cava"
opt fd "launcher file search (find works too)" "pacman -S fd"
opt brightnessctl "screen brightness" "pacman -S brightnessctl"
opt playerctl "media keys" "pacman -S playerctl"

# Wi-Fi: the Wi-Fi page talks to NetworkManager through nmcli.
if have nmcli; then
    if [ "$(nmcli -t -f RUNNING general 2>/dev/null)" = "running" ]; then
        line ok "NetworkManager" "running"
    else
        line warn "NetworkManager" "not running: the Wi-Fi page cannot connect (sudo systemctl enable --now NetworkManager)"
    fi
else
    line warn "nmcli" "Wi-Fi page off (pacman -S networkmanager)"
fi

# Bluetooth: BlueZ must run, and rfkill must not block the adapter.
if have bluetoothctl; then
    if have systemctl && ! systemctl is-active --quiet bluetooth 2>/dev/null; then
        line warn "bluetooth service" "not running: no adapter shows up (sudo systemctl enable --now bluetooth)"
    else
        line ok "bluetooth service" "running"
    fi
    if have rfkill; then
        rf=$(rfkill list bluetooth 2>/dev/null)
        if printf '%s\n' "$rf" | grep -q "Hard blocked: yes"; then
            line warn "bluetooth rfkill" "hard blocked: a hardware switch or the firmware turned it off"
        elif printf '%s\n' "$rf" | grep -q "Soft blocked: yes"; then
            line warn "bluetooth rfkill" "soft blocked: turning Bluetooth on in the shell unblocks it (or: rfkill unblock bluetooth)"
        fi
    fi
else
    line warn "bluetoothctl" "Bluetooth off (pacman -S bluez bluez-utils)"
fi

# Phone link: kdeconnectd must run and hold UDP 1716, and a firewall that is
# on must let 1714-1764 through (phone.sh check reads all of this).
phone_sh="$(dirname "$(readlink -f "$0")")/phone.sh"
if have kdeconnect-cli && [ -r "$phone_sh" ]; then
    pc=$(sh "$phone_sh" check 2>/dev/null)
    pv() { printf '%s\n' "$pc" | awk -F '\t' -v k="$1" '$1 == "check" && $2 == k { print $3; exit }'; }
    if [ "$(pv daemon)" = 1 ]; then
        line ok "kdeconnectd" "running"
        udp=$(pv udp)
        case $udp in
            kdeconnectd | "") ;;
            none | "?") line warn "kdeconnect port" "UDP 1716 is not KDE Connect's: phones cannot find this computer (restart kdeconnectd)" ;;
            *) line warn "kdeconnect port" "UDP 1716 is held by $udp: close it, then restart kdeconnectd" ;;
        esac
    else
        line warn "kdeconnectd" "not running: the phone link is off (the shell starts it; or run /usr/lib/kdeconnectd)"
    fi
    # A firewall only matters while no phone gets through.
    fw=$(pv firewall)
    [ -n "$(kdeconnect-cli -a --id-only 2>/dev/null)" ] && fw=none
    case $fw in
        none | "") ;;
        ufw) line warn "firewall" "ufw is on: KDE Connect needs 1714-1764 (sudo ufw allow 1714:1764/udp && sudo ufw allow 1714:1764/tcp)" ;;
        firewalld) line warn "firewall" "firewalld is on without KDE Connect (sudo firewall-cmd --permanent --add-service=kdeconnect && sudo firewall-cmd --reload)" ;;
        *) line warn "firewall" "$fw is on: KDE Connect needs TCP and UDP 1714-1764 open" ;;
    esac
fi

# External monitors' brightness (DDC) needs the i2c-dev module.
if have ddcutil; then
    if [ -e /dev/i2c-0 ] || ls /dev/i2c-* >/dev/null 2>&1; then
        line ok "ddcutil" "i2c devices present"
    else
        line warn "ddcutil" "no /dev/i2c-*: load i2c-dev (sudo modprobe i2c-dev)"
    fi
fi

# Links the installer makes.
for l in sxm-cat sxmshell-doctor; do
    # shellcheck disable=SC2088 # a label, not a path
    if [ -e "$HOME/.local/bin/$l" ]; then line ok "~/.local/bin/$l" "linked"; else line warn "~/.local/bin/$l" "missing (scripts/install.sh links it)"; fi
done

if [ "$PLAIN" = 0 ]; then
    case $worst in
        0) echo "All good." ;;
        1) echo "Works, with warnings above." ;;
        2) echo "Something the shell needs is missing (fail lines above)." ;;
    esac
fi
exit "$worst"
