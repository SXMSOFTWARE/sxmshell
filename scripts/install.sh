#!/usr/bin/env bash
# SxMshell installer for Arch Linux.
#
#   ./scripts/install.sh            install dependencies + link the shell
#   ./scripts/install.sh --link     only link the shell (no packages)
#
# The shell is linked (not copied) to ~/.config/quickshell/sxmshell, so a
# `git pull` in this repository updates it. Your settings live separately in
# ~/.config/sxmshell/config.json and are never touched.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/sxmshell"

PACKAGES=(
    quickshell            # shell framework (>= 0.2)
    qt6-svg qt6-imageformats
    pipewire wireplumber  # audio
    networkmanager        # network (nmcli)
    bluez bluez-utils     # bluetooth
    upower power-profiles-daemon
    brightnessctl         # backlight
    hyprsunset            # night light
    inter-font ttf-jetbrains-mono
    papirus-icon-theme
    libnotify             # notify-send, for testing notifications
)
AUR_PACKAGES=(
    ttf-material-symbols-variable-git   # icon font
)

link_shell() {
    mkdir -p "$(dirname "$TARGET")"
    if [ -e "$TARGET" ] && [ ! -L "$TARGET" ]; then
        echo "!! $TARGET exists and is not a symlink; move it away first." >&2
        exit 1
    fi
    ln -sfn "$REPO" "$TARGET"
    echo "==> Linked $TARGET -> $REPO"
}

install_packages() {
    if ! command -v pacman >/dev/null; then
        echo "!! pacman not found: install the packages listed in INSTALL.md manually." >&2
        return
    fi
    echo "==> Installing packages with pacman"
    local available=()
    for p in "${PACKAGES[@]}"; do
        if pacman -Si "$p" >/dev/null 2>&1; then available+=("$p"); else AUR_PACKAGES+=("$p"); fi
    done
    sudo pacman -S --needed "${available[@]}"

    local helper=""
    for h in paru yay; do command -v "$h" >/dev/null && helper="$h" && break; done
    if [ -n "$helper" ]; then
        echo "==> Installing AUR packages with $helper"
        "$helper" -S --needed "${AUR_PACKAGES[@]}"
    else
        echo "!! No AUR helper found. Install these from the AUR: ${AUR_PACKAGES[*]}"
    fi

    sudo systemctl enable --now NetworkManager bluetooth power-profiles-daemon 2>/dev/null || true
}

case "${1:-}" in
    --link) link_shell ;;
    *) install_packages; link_shell ;;
esac

cat <<'MSG'

Done. Add this to ~/.config/hypr/hyprland.conf (see assets/hyprland/sxmshell.conf):

    source = ~/.config/quickshell/sxmshell/assets/hyprland/sxmshell.conf

then log out and back in, or run:  qs -c sxmshell
MSG
