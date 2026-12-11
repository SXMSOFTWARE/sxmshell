#!/usr/bin/env bash
# SxMshell one-command installer (Arch Linux + Hyprland).
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/SXMSOFTWARE/sxmshell/main/scripts/bootstrap.sh)
#
# Gets (or updates) the repository in ~/.local/share/sxmshell, then runs
# scripts/install.sh with the same arguments (e.g. --yes, --dry-run).
set -euo pipefail

REPO="SXMSOFTWARE/sxmshell"
DEST="${SXMSHELL_DIR:-$HOME/.local/share/sxmshell}"

say() { printf '\033[1;31m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m!!\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -ne 0 ] || die "Run as your normal user, not root (sudo is used when needed)."
command -v pacman >/dev/null || die "This installer is for Arch Linux (pacman not found)."

if ! command -v git >/dev/null; then
    say "Installing git"
    sudo pacman -S --needed --noconfirm git
fi

if [ -d "$DEST/.git" ]; then
    say "Updating $DEST"
    git -C "$DEST" pull --ff-only
else
    say "Downloading SxMshell to $DEST"
    mkdir -p "$(dirname "$DEST")"
    GIT_TERMINAL_PROMPT=0 git clone --depth 1 "https://github.com/$REPO.git" "$DEST" ||
        die "Could not download https://github.com/$REPO; check the connection and run this again."
fi

exec "$DEST/scripts/install.sh" "$@"
