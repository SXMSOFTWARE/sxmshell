#!/usr/bin/env bash
# SxMshell installer for Arch Linux + Hyprland.
#
#   scripts/install.sh               install everything (asks before package installs)
#   scripts/install.sh --yes         no questions
#   scripts/install.sh --dry-run     print what would be done, change nothing
#   scripts/install.sh --no-packages only link the shell and configure Hyprland
#   scripts/install.sh --update      git pull, the commands again, restart the shell
#   scripts/install.sh --links       only the commands in ~/.local/bin
#   scripts/install.sh --uninstall   remove the links, the Hyprland lines and the rest it set up
#
# Safe to run again: every step checks whether it is already done. Your
# settings (~/.config/sxmshell) are never touched, and the Hyprland config
# (hyprland.lua, or the classic hyprland.conf) is backed up before it is changed.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET="$CONFIG_HOME/quickshell/sxmshell"
HYPR_DIR="$CONFIG_HOME/hypr"
HYPR_CONF="${HYPR_CONF:-$HYPR_DIR/hyprland.conf}"
HYPR_LUA="${HYPR_LUA:-$HYPR_DIR/hyprland.lua}"
SOURCE_LINE="source = $TARGET/assets/hyprland/sxmshell.conf"
KEYS_LINE="source = $TARGET/assets/hyprland/sxmshell-media-keys.conf"
MARK="# sxmshell"
LUA_MARK="-- sxmshell"
LUA_REQUIRE='require("sxmshell")'
LUA_KEYS='require("sxmshell-media-keys")'
LUA_OFF="-- disabled by sxmshell: "
# Binds of Hyprland's example config on keys SxMshell uses. Only these exact
# lines are commented out; a bind you wrote yourself on the same keys stays
# and the installer names it (see warn_own_binds). A Lua config needs even
# less: sxmshell.lua unbinds every key it binds before binding it.
LUA_CLASH='^hl\.bind\(mainMod \.\. " \+ Q",[[:space:]]*hl\.dsp\.exec_cmd\(terminal\)\)|^hl\.bind\(mainMod \.\. " \+ V",[[:space:]]*hl\.dsp\.window\.float\(\{ action = "toggle" \}\)\)|^hl\.bind\(mainMod \.\. " \+ SHIFT \+ S",[[:space:]]*hl\.dsp\.window\.move\(\{ workspace = "special:magic" \}\)\)'
_B='^bind[[:space:]]*=[[:space:]]*\$mainMod'
_S='[[:space:]]*'
_E='[[:space:]]*(#.*)?$'
CONF_CLASH="$_B,${_S}Q,${_S}exec,$_S\\\$terminal$_E"
CONF_CLASH+="|$_B,${_S}V,${_S}togglefloating,$_E"
CONF_CLASH+="|$_B,${_S}M,${_S}exit,$_E"
CONF_CLASH+="|$_B,${_S}M,${_S}exec,.*hyprctl dispatch exit$_E"
CONF_CLASH+="|$_B,${_S}([0-9]),${_S}workspace,${_S}(10|[1-9])$_E"
CONF_CLASH+="|$_B SHIFT,${_S}([0-9]),${_S}movetoworkspace,${_S}(10|[1-9])$_E"
CONF_CLASH+="|$_B SHIFT,${_S}S,${_S}movetoworkspace,${_S}special:magic$_E"
CONF_CLASH+="|$_B,${_S}mouse_down,${_S}workspace,${_S}e\\+1$_E"
CONF_CLASH+="|$_B,${_S}mouse_up,${_S}workspace,${_S}e-1$_E"
# Keys SxMshell binds (assets/hyprland/sxmshell.conf), to point out a user's
# own bind that will now fire together with the shell's.
CONF_OWN="^bind[a-z]*$_S=$_S(\\\$mainMod|SUPER),$_S(Q|O|F|T|N|M|L|V|W|A|SPACE|COMMA|ESCAPE|TAB|RETURN|Return|EQUAL|MINUS|[0-9]|mouse_down|mouse_up),"
CONF_OWN+="|^bind[a-z]*$_S=$_S(\\\$mainMod|SUPER) SHIFT,$_S(S|N|F|R|C|T|A|G|[0-9]),"

YES=0 DRY=0 PACKAGES=1 MODE=install
for arg in "$@"; do
    case "$arg" in
        -y | --yes) YES=1 ;;
        --dry-run) DRY=1 ;;
        --no-packages) PACKAGES=0 ;;
        --update) MODE=update ;;
        --links) MODE=links ;;
        --uninstall) MODE=uninstall ;;
        -h | --help) sed -n '2,15p' "$0"; exit 0 ;;
        *) echo "unknown option: $arg" >&2; exit 2 ;;
    esac
done

PACMAN_PKGS=(
    hyprland                       # no-op if already installed
    qt6-svg qt6-imageformats qt6-multimedia
    python                         # terminal cat, sound check, this installer
    pipewire wireplumber pipewire-pulse
    networkmanager
    bluez bluez-utils
    upower power-profiles-daemon
    brightnessctl playerctl
    hyprsunset
    inter-font ttf-jetbrains-mono papirus-icon-theme
    libnotify
    pacman-contrib curl            # checkupdates for the update count; weather
    cliphist wl-clipboard          # clipboard history (Super+V)
    grim slurp                     # screenshots (Super+Shift+S)
    swww                           # wallpaper picker (Super+W)
    dconf gnome-themes-extra       # GTK apps in dark mode (gsettings, Adwaita-dark)
)
# Extras: each one only adds a feature, and the shell hides it when missing.
OPTIONAL_PKGS=(
    ddcutil                        # external monitor brightness (Settings -> Displays)
    cava                           # music visualizer (bar, island, widget)
    wf-recorder hyprpicker         # screen recording, colour picker
    tesseract tesseract-data-eng tesseract-data-tur  # text from the screen
    imagemagick                    # dark/light by the wallpaper
    udisks2 gvfs ntfs-3g exfatprogs  # other disks: Thunar and Settings -> Disks
)
AUR_PKGS=(ttf-material-symbols-variable-git matugen bibata-cursor-theme-bin)
# Installed from the official repos when available, otherwise from the AUR.
MAYBE_AUR=(quickshell)
# The oldest Quickshell with everything the shell imports (see INSTALL.md).
QS_MIN=0.2.0
SERVICES=(NetworkManager bluetooth power-profiles-daemon)
CONFLICTS='waybar|mako|dunst|swaync|hyprpanel|swaync-client'

say() { printf '\033[1;31m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31m!!\033[0m %s\n' "$*" >&2; exit 1; }
run() {
    if [ "$DRY" = 1 ]; then printf '   [dry-run] %s\n' "$*"; else "$@"; fi
}
confirm() {
    [ "$YES" = 1 ] && return 0
    [ "$DRY" = 1 ] && return 0
    local reply
    read -r -p "$1 [Y/n] " reply </dev/tty || return 1
    [[ -z "$reply" || "$reply" =~ ^[YyEe] ]]
}

preflight() {
    [ "$(id -u)" -ne 0 ] || die "Run as your normal user, not root."
    command -v pacman >/dev/null || die "pacman not found: this installer targets Arch Linux."
}

aur_helper() {
    for h in paru yay; do
        command -v "$h" >/dev/null && { echo "$h"; return; }
    done
}

install_packages() {
    local repo=() aur=("${AUR_PKGS[@]}") p
    for p in "${MAYBE_AUR[@]}"; do
        if pacman -Si "$p" >/dev/null 2>&1; then repo+=("$p"); else aur+=("$p"); fi
    done
    repo+=("${PACMAN_PKGS[@]}")

    say "Packages: ${repo[*]}"
    say "AUR packages: ${aur[*]}"
    say "Optional extras: ${OPTIONAL_PKGS[*]}"
    confirm "Install these packages?" || { warn "Skipping packages."; return; }

    run sudo pacman -S --needed --noconfirm "${repo[@]}" base-devel git
    # The extras on their own, so one of them that can't be installed
    # (a conflict, a mirror without it) doesn't stop the rest.
    if confirm "Install the optional extras too?"; then
        run sudo pacman -S --needed --noconfirm "${OPTIONAL_PKGS[@]}" ||
            warn "Some optional extras were not installed; the shell hides what they add."
    fi

    local helper
    helper="$(aur_helper || true)"
    if [ -z "$helper" ]; then
        say "No AUR helper found: building paru-bin"
        local tmp
        tmp="$(mktemp -d)"
        run git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
        if [ "$DRY" = 1 ]; then
            printf '   [dry-run] (cd %s && makepkg -si --noconfirm)\n' "$tmp/paru-bin"
        else
            (cd "$tmp/paru-bin" && makepkg -si --noconfirm)
        fi
        rm -rf "$tmp"
        helper=paru
    fi
    run "$helper" -S --needed --noconfirm "${aur[@]}"

    local s
    for s in "${SERVICES[@]}"; do
        run sudo systemctl enable --now "$s.service" || warn "Could not enable $s"
    done
    run fc-cache -f
    # ddcutil reaches monitors over I2C: load i2c-dev now and at every boot.
    if [ ! -f /etc/modules-load.d/i2c-dev.conf ]; then
        run sudo sh -c 'echo i2c-dev > /etc/modules-load.d/i2c-dev.conf' || warn "Could not set up i2c-dev"
        run sudo modprobe i2c-dev || true
    fi
}

# "1.2.3" >= "1.2"? Plain numbers only, compared part by part.
version_at_least() {
    local IFS=. i have want
    read -r -a have <<<"$1"
    read -r -a want <<<"$2"
    for ((i = 0; i < ${#want[@]}; i++)); do
        [ "${have[i]:-0}" -gt "${want[i]}" ] && return 0
        [ "${have[i]:-0}" -lt "${want[i]}" ] && return 1
    done
    return 0
}

check_quickshell() {
    if ! command -v qs >/dev/null; then
        warn "Quickshell (qs) is not installed: install quickshell $QS_MIN or newer, then run this again."
        return
    fi
    local v
    v="$(qs --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1 || true)"
    if [ -z "$v" ]; then
        warn "Could not read the Quickshell version; SxMshell needs $QS_MIN or newer."
    elif version_at_least "$v" "$QS_MIN"; then
        say "Quickshell $v"
    else
        warn "Quickshell $v is too old: SxMshell needs $QS_MIN or newer (update quickshell, or install quickshell-git)."
    fi
}

link_shell() {
    run mkdir -p "$(dirname "$TARGET")"
    if [ -e "$TARGET" ] && [ ! -L "$TARGET" ]; then
        local backup
        backup="$TARGET.backup-$(date +%Y%m%d%H%M%S)"
        warn "$TARGET is a real directory; moving it to $backup"
        run mv "$TARGET" "$backup"
    fi
    run ln -sfn "$REPO" "$TARGET"
    say "Linked $TARGET -> $REPO"
    link_bins
}

# The commands in ~/.local/bin. Also after an update (--update, and the
# shell's own update from Settings -> About), so a new command is there.
link_bins() {
    # The terminal cat: sxm-cat, sxm-cat --spin.
    run mkdir -p "$HOME/.local/bin"
    run ln -sfn "$REPO/scripts/sxm-cat.py" "$HOME/.local/bin/sxm-cat"
    # Speaker silent? sxm-sound-check finds out and fixes it.
    run ln -sfn "$REPO/scripts/sxm-sound-check.py" "$HOME/.local/bin/sxm-sound-check"
    # Something off? sxmshell-doctor checks what the shell needs.
    run ln -sfn "$REPO/scripts/sxmshell-doctor.sh" "$HOME/.local/bin/sxmshell-doctor"
    # SxMcellar's backend, for scripts: sxm-cellar list, sxm-cellar run CELLAR PROGRAM.
    run ln -sfn "$REPO/scripts/sxm-cellar.py" "$HOME/.local/bin/sxm-cellar"
    say "Linked ~/.local/bin/sxm-cat, sxm-sound-check, sxmshell-doctor and sxm-cellar"
}

# Uninstall: only the links that point into this checkout; a command of the
# same name that is not ours stays.
unlink_bins() {
    local n l
    for n in sxm-cat sxm-sound-check sxmshell-doctor sxm-cellar; do
        l="$HOME/.local/bin/$n"
        [ -L "$l" ] || continue
        case "$(readlink "$l")" in
            "$REPO"/*|"$TARGET"/*) run rm "$l" ;;
        esac
    done
}

# --update: pull this checkout. A branch switched to from FETCH_HEAD has no
# upstream yet; when origin has a branch of the same name it becomes the
# upstream (so the shell's own updates work too), otherwise the pull is
# skipped and the rest of the update still runs.
update_checkout() {
    if ! git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        say "Not a git checkout: $REPO, skipping git pull"
        return 0
    fi
    if git -C "$REPO" rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
        run git -C "$REPO" pull --ff-only
        return
    fi
    local branch
    branch=$(git -C "$REPO" symbolic-ref --quiet --short HEAD) || {
        say "Detached HEAD, skipping git pull"
        return 0
    }
    if git -C "$REPO" ls-remote --exit-code --heads origin "$branch" >/dev/null 2>&1; then
        run git -C "$REPO" fetch origin "$branch"
        run git -C "$REPO" branch --set-upstream-to="origin/$branch" "$branch"
        run git -C "$REPO" pull --ff-only
    else
        say "$branch has no branch on origin, skipping git pull"
    fi
}

backup_hypr() {
    local f="${1:-$HYPR_CONF}"
    run cp "$f" "$f.sxmshell-backup-$(date +%Y%m%d%H%M%S)"
}

# Hyprland with a Lua config: hyprland.lua is what it reads.
uses_lua() {
    [ -f "$HYPR_LUA" ] || { [ ! -f "$HYPR_CONF" ] && [ -f /usr/share/hypr/hyprland.lua ]; }
}

configure_hyprland_lua() {
    if [ ! -f "$HYPR_LUA" ]; then
        say "No hyprland.lua yet: starting from Hyprland's example config"
        run mkdir -p "$HYPR_DIR"
        run cp /usr/share/hypr/hyprland.lua "$HYPR_LUA"
    fi
    [ "$DRY" = 1 ] && [ ! -f "$HYPR_LUA" ] && { say "(dry-run) would add: $LUA_REQUIRE"; return; }

    # require("x") loads ~/.config/hypr/x.lua: link the shell's modules there.
    run ln -sfn "$TARGET/assets/hyprland/sxmshell.lua" "$HYPR_DIR/sxmshell.lua"

    local changed=0 add=() off
    grep -qxF -e "$LUA_REQUIRE" "$HYPR_LUA" || add+=("$LUA_REQUIRE")
    # Media keys only if the user's config doesn't bind them already.
    if ! grep -qE '^[^-]*XF86AudioRaiseVolume' "$HYPR_LUA" && ! grep -qxF -e "$LUA_KEYS" "$HYPR_LUA"; then
        run ln -sfn "$TARGET/assets/hyprland/sxmshell-media-keys.lua" "$HYPR_DIR/sxmshell-media-keys.lua"
        add+=("$LUA_KEYS")
    fi
    if [ "${#add[@]}" -gt 0 ]; then
        backup_hypr "$HYPR_LUA"; changed=1
        if [ "$DRY" = 1 ]; then
            say "(dry-run) would append: ${add[*]}"
        else
            [ -z "$(tail -c1 "$HYPR_LUA")" ] || echo >>"$HYPR_LUA"
            grep -qxF -e "$LUA_MARK" "$HYPR_LUA" || printf '%s\n' "$LUA_MARK" >>"$HYPR_LUA"
            printf '%s\n' "${add[@]}" >>"$HYPR_LUA"
        fi
    fi

    # Only one bar / notification daemon can run, and two example binds
    # would fire together with SxMshell's: comment them out.
    off="^[[:space:]]*hl\.exec_cmd\(.*\b($CONFLICTS)\b|$LUA_CLASH"
    if grep -qE "$off" "$HYPR_LUA"; then
        [ "$changed" = 1 ] || backup_hypr "$HYPR_LUA"
        changed=1
        grep -nE "$off" "$HYPR_LUA" | sed 's/^/   disabling: /'
        if [ "$DRY" = 0 ]; then
            sed -i -E "/$off/s/^/$LUA_OFF/" "$HYPR_LUA"
        fi
    fi
    if [ "$changed" = 1 ]; then
        say "Updated $HYPR_LUA (backup saved next to it)"
    else
        say "hyprland.lua already set up"
    fi
}

unconfigure_hyprland_lua() {
    [ -f "$HYPR_LUA" ] || return 0
    backup_hypr "$HYPR_LUA"
    if [ "$DRY" = 0 ]; then
        sed -i -E "/^$LUA_MARK\$/d; /^require\(\"sxmshell(-media-keys)?\"\)\$/d; s/^$LUA_OFF//" "$HYPR_LUA"
    fi
    local m
    for m in sxmshell sxmshell-media-keys; do
        [ -L "$HYPR_DIR/$m.lua" ] && run rm "$HYPR_DIR/$m.lua"
    done
    say "Removed SxMshell lines from $HYPR_LUA"
}

# A bind of the user's own on a key SxMshell uses stays as it is; say so,
# because both binds now run on that key.
warn_own_binds() {
    local f="$1" n text
    [ -f "$f" ] || return 0
    while IFS=: read -r n text; do
        [[ "$text" =~ $CONF_CLASH ]] && continue
        warn "Kept line $n of $(basename "$f"): SxMshell binds this key too, so both run: $text"
    done < <(grep -nE "$CONF_OWN" "$f" || true)
}

configure_hyprland() {
    if uses_lua; then
        configure_hyprland_lua
        return
    fi
    if [ ! -f "$HYPR_CONF" ]; then
        say "No hyprland.conf yet: starting from Hyprland's example config"
        run mkdir -p "$(dirname "$HYPR_CONF")"
        if [ -f /usr/share/hypr/hyprland.conf ]; then
            run cp /usr/share/hypr/hyprland.conf "$HYPR_CONF"
        else
            run touch "$HYPR_CONF"
        fi
    fi
    [ "$DRY" = 1 ] && [ ! -f "$HYPR_CONF" ] && { say "(dry-run) would add: $SOURCE_LINE"; return; }

    local changed=0
    if ! grep -qF "$SOURCE_LINE" "$HYPR_CONF"; then
        backup_hypr; changed=1
        if [ "$DRY" = 1 ]; then
            say "(dry-run) would append: $SOURCE_LINE"
        else
            # Make sure we start on a fresh line, then add marker + source.
            [ -z "$(tail -c1 "$HYPR_CONF")" ] || echo >>"$HYPR_CONF"
            printf '%s\n%s\n' "$MARK" "$SOURCE_LINE" >>"$HYPR_CONF"
        fi
    fi

    # Media keys only if the user's config doesn't bind them already.
    if ! grep -qE '^[^#]*XF86AudioRaiseVolume' "$HYPR_CONF" && ! grep -qF "$KEYS_LINE" "$HYPR_CONF"; then
        [ "$changed" = 1 ] || backup_hypr
        changed=1
        if [ "$DRY" = 1 ]; then
            say "(dry-run) would append: $KEYS_LINE"
        else
            printf '%s\n' "$KEYS_LINE" >>"$HYPR_CONF"
        fi
    fi

    # Only one bar / notification daemon can run, and the example config's
    # binds on SxMshell's keys would fire too: comment them out.
    local off="^[[:space:]]*exec(-once)?[[:space:]]*=.*\b($CONFLICTS)\b|$CONF_CLASH"
    if grep -qE "$off" "$HYPR_CONF"; then
        [ "$changed" = 1 ] || backup_hypr
        changed=1
        grep -nE "$off" "$HYPR_CONF" | sed 's/^/   disabling: /'
        if [ "$DRY" = 0 ]; then
            sed -i -E "/$off/s/^/# disabled by sxmshell: /" "$HYPR_CONF"
        fi
    fi
    warn_own_binds "$HYPR_CONF"
    if [ "$changed" = 1 ]; then
        say "Updated $HYPR_CONF (backup saved next to it)"
    else
        say "hyprland.conf already set up"
    fi
}

# hypridle: a lock_cmd that starts hyprlock showed hyprlock's screen on idle
# and before sleep; point it at SxMlock. (Not `loginctl lock-session`:
# hypridle runs lock_cmd on logind's Lock signal, so that would loop.)
HYPRIDLE_CONF="$HYPR_DIR/hypridle.conf"
setup_hypridle() {
    [ -f "$HYPRIDLE_CONF" ] || return 0
    grep -qE '^[[:space:]]*lock_cmd[[:space:]]*=.*hyprlock' "$HYPRIDLE_CONF" || return 0
    if [ "$DRY" = 1 ]; then
        say "(dry-run) would point hypridle's lock_cmd at SxMlock"
        return
    fi
    backup_hypr "$HYPRIDLE_CONF"
    sed -i -E 's|^([[:space:]]*)lock_cmd[[:space:]]*=.*hyprlock.*$|\1lock_cmd = qs -c sxmshell ipc call lock lock  # sxmshell (was hyprlock)|' "$HYPRIDLE_CONF"
    say "hypridle now locks with SxMlock (backup saved next to it)"
}

# Uninstall: hypridle locks with hyprlock again.
unsetup_hypridle() {
    [ -f "$HYPRIDLE_CONF" ] || return 0
    grep -q '# sxmshell (was hyprlock)' "$HYPRIDLE_CONF" || return 0
    if [ "$DRY" = 1 ]; then
        say "(dry-run) would point hypridle's lock_cmd back at hyprlock"
        return
    fi
    sed -i -E 's|^([[:space:]]*)lock_cmd[[:space:]]*=.*# sxmshell \(was hyprlock\)$|\1lock_cmd = pidof hyprlock \|\| hyprlock|' "$HYPRIDLE_CONF"
    say "hypridle locks with hyprlock again"
}

# The login screen: with SDDM, the SxMshell theme (assets/sddm/sxmshell),
# looking like SxMlock, in the shell's colours, on the default wallpaper.
# SDDM reads files only it can see, so they are copied as root.
SDDM_THEMES="${SDDM_THEMES:-/usr/share/sddm/themes}"
SDDM_CONFD="${SDDM_CONFD:-/etc/sddm.conf.d}"
SDDM_CONF_FILE="zz-sxmshell.conf"
SUDO="${SXM_SUDO-sudo}"
PALETTE="${XDG_CACHE_HOME:-$HOME/.cache}/sxmshell/palette.json"

# Housekeeping helper (scripts/sxm-maint.sh): Settings -> System ->
# Maintenance runs it through pkexec, and its polkit action names the step
# in the password box. A root-owned copy, so the user can't change what
# runs as root; every run still asks for the password.
MAINT_DIR="${SXM_MAINT_DIR:-/usr/lib/sxmshell}"
POLKIT_ACTIONS="${SXM_POLKIT_ACTIONS:-/usr/share/polkit-1/actions}"
MAINT_POLICY="org.sxmshell.maintenance.policy"

setup_maint_helper() {
    if cmp -s "$REPO/scripts/sxm-maint.sh" "$MAINT_DIR/sxm-maint" &&
        cmp -s "$REPO/assets/polkit/$MAINT_POLICY" "$POLKIT_ACTIONS/$MAINT_POLICY"; then
        return 0
    fi
    if ! run $SUDO install -Dm755 "$REPO/scripts/sxm-maint.sh" "$MAINT_DIR/sxm-maint" ||
        ! run $SUDO install -Dm644 "$REPO/assets/polkit/$MAINT_POLICY" "$POLKIT_ACTIONS/$MAINT_POLICY"; then
        warn "Could not install the housekeeping helper; Maintenance fixes still work through a terminal"
        return 0
    fi
    say "Housekeeping helper: $MAINT_DIR/sxm-maint (asks for the password every time)"
}

unsetup_maint_helper() {
    [ -e "$MAINT_DIR/sxm-maint" ] || [ -e "$POLKIT_ACTIONS/$MAINT_POLICY" ] || return 0
    run $SUDO rm -f "$MAINT_DIR/sxm-maint" "$POLKIT_ACTIONS/$MAINT_POLICY"
    run $SUDO rmdir "$MAINT_DIR" 2>/dev/null || true
}

sddm_active() {
    [ "${SXM_FORCE_SDDM:-}" = 1 ] && return 0
    command -v systemctl >/dev/null && systemctl is-enabled --quiet sddm 2>/dev/null
}

# theme.conf with the colours of the shell's palette, when it has one.
login_theme_conf() {
    python3 - "$REPO/assets/sddm/sxmshell/theme.conf" "$PALETTE" <<'PY'
import json, re, sys
conf = open(sys.argv[1]).read()
try:
    pal = json.load(open(sys.argv[2]))
except (OSError, ValueError):
    pal = {}
for key in ("bg", "fg", "dim", "accent"):
    v = pal.get(key, "")
    if re.fullmatch(r"#[0-9a-fA-F]{6}", v or ""):
        conf = re.sub(r"(?m)^%s=.*$" % key, "%s=%s" % (key, v), conf)
sys.stdout.write(conf)
PY
}

setup_login_screen() {
    if ! sddm_active; then
        say "Login screen: SDDM is not in use, skipped (SxMlock still locks the session)"
        return
    fi
    confirm "Use the SxMshell look for the SDDM login screen (needs sudo)?" || return
    if [ "$DRY" = 1 ]; then
        say "(dry-run) would copy the SDDM theme to $SDDM_THEMES/sxmshell"
        return
    fi
    local tmp
    tmp="$(mktemp -d)"
    cp "$REPO/assets/sddm/sxmshell/Main.qml" "$REPO/assets/sddm/sxmshell/metadata.desktop" "$tmp/"
    cp "$REPO/assets/wallpapers/sxm-default.jpg" "$tmp/background.jpg"
    login_theme_conf >"$tmp/theme.conf"
    $SUDO mkdir -p "$SDDM_THEMES/sxmshell" "$SDDM_CONFD"
    $SUDO cp "$tmp"/* "$SDDM_THEMES/sxmshell/"
    printf '# Written by SxMshell (scripts/install.sh); delete it for the previous theme.\n[Theme]\nCurrent=sxmshell\n' >"$tmp/$SDDM_CONF_FILE"
    $SUDO cp "$tmp/$SDDM_CONF_FILE" "$SDDM_CONFD/$SDDM_CONF_FILE"
    rm -rf "$tmp"
    if grep -qsE '^[[:space:]]*Current[[:space:]]*=' /etc/sddm.conf; then
        warn "/etc/sddm.conf names its own theme and wins over $SDDM_CONFD: remove its Current= line for the SxMshell login screen"
    fi
    say "SDDM login screen: SxMshell (shows at the next login)"
}

unsetup_login_screen() {
    [ -f "$SDDM_CONFD/$SDDM_CONF_FILE" ] || return 0
    run $SUDO rm -f "$SDDM_CONFD/$SDDM_CONF_FILE"
    run $SUDO rm -rf "$SDDM_THEMES/sxmshell"
}

# The terminal: the SxM cat greets new terminals and reacts to commands
# (fish conf.d, or a marked block in an existing ~/.bashrc / ~/.zshrc), and
# kitty includes the theme colours the shell writes.
RC_BEGIN="# >>> sxmshell >>>"
RC_END="# <<< sxmshell <<<"
FISH_SNIPPET="$CONFIG_HOME/fish/conf.d/sxmshell.fish"
KITTY_CONF="$CONFIG_HOME/kitty/kitty.conf"
KITTY_THEME="$CONFIG_HOME/kitty/sxmshell-theme.conf"
KITTY_LINE="include sxmshell-theme.conf"

rc_block() {
    cat <<RC
$RC_BEGIN
# The SxM cat in new terminals and after commands (scripts/install.sh).
case ":\$PATH:" in *":\$HOME/.local/bin:"*) ;; *) PATH="\$HOME/.local/bin:\$PATH" ;; esac
if [[ \$- == *i* ]] && command -v sxm-cat >/dev/null; then
    sxm-cat --greet
    eval "\$(sxm-cat --hook $1)"
fi
$RC_END
RC
}

setup_terminal() {
    if [ "$DRY" = 1 ]; then
        say "(dry-run) would add the terminal cat to fish/bash/zsh and the theme to kitty"
        return
    fi
    mkdir -p "$(dirname "$FISH_SNIPPET")"
    cat >"$FISH_SNIPPET" <<'FISH'
# SxMshell: the cat in new terminals and after commands.
# Written by scripts/install.sh; delete this file to turn it off.
if status is-interactive
    fish_add_path -g $HOME/.local/bin
    set -g fish_greeting
    if command -q sxm-cat
        # --live: the cat keeps turning until the first command.
        sxm-cat --greet --live
        sxm-cat --hook fish | source
    end
end
FISH
    local rc sh
    for sh in bash zsh; do
        rc="$HOME/.${sh}rc"
        [ -f "$rc" ] || continue
        grep -qxF -e "$RC_BEGIN" "$rc" && continue
        [ -z "$(tail -c1 "$rc")" ] || echo >>"$rc"
        rc_block "$sh" >>"$rc"
    done
    say "Terminal cat added (fish, and bash/zsh if you use them)"

    if command -v kitty >/dev/null || [ -d "$(dirname "$KITTY_CONF")" ]; then
        mkdir -p "$(dirname "$KITTY_CONF")"
        [ -f "$KITTY_THEME" ] || printf '# Written by SxMshell from its theme.\n' >"$KITTY_THEME"
        if ! grep -qxF -e "$KITTY_LINE" "$KITTY_CONF" 2>/dev/null; then
            [ ! -s "$KITTY_CONF" ] || [ -z "$(tail -c1 "$KITTY_CONF")" ] || echo >>"$KITTY_CONF"
            printf '%s\n%s\n' "$MARK" "$KITTY_LINE" >>"$KITTY_CONF"
        fi
        say "kitty follows the shell theme"
        # kitty opens the login shell (often bash); with fish installed it
        # opens fish, unless kitty.conf already names a shell.
        local fish
        fish=$(command -v fish 2>/dev/null || true)
        if [ -n "$fish" ] && ! grep -qE '^[[:space:]]*shell[[:space:]]' "$KITTY_CONF"; then
            printf '%s\nshell %s\n' "$MARK" "$fish" >>"$KITTY_CONF"
            say "kitty opens fish ($fish). To make fish your login shell too: chsh -s $fish"
        fi
    fi
}

unsetup_terminal() {
    [ "$DRY" = 1 ] && return
    rm -f "$FISH_SNIPPET"
    local rc
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [ -f "$rc" ] && sed -i "\|^$RC_BEGIN\$|,\|^$RC_END\$|d" "$rc"
    done
    if [ -f "$KITTY_CONF" ]; then
        # Our "shell …fish" line follows a "# sxmshell" mark.
        sed -i "\|^$MARK\$|{N; s|^$MARK\nshell [^\n]*/fish\$|$MARK|}" "$KITTY_CONF"
        sed -i "\|^$MARK\$|d; \|^$KITTY_LINE\$|d" "$KITTY_CONF"
    fi
    rm -f "$KITTY_THEME"
    # GTK: the colours the shell wrote and gtk.css's import of them.
    local v
    for v in gtk-3.0 gtk-4.0; do
        rm -f "$CONFIG_HOME/$v/sxmshell-colors.css"
        [ -f "$CONFIG_HOME/$v/gtk.css" ] && sed -i '/^@import url("sxmshell-colors.css");$/d' "$CONFIG_HOME/$v/gtk.css"
    done
    return 0
}

# Firefox and Zen (also as flatpaks): the middle button scrolls pages
# (general.autoScroll is off by default on Linux). One line in each
# profile's user.js, marked so uninstall takes only that line away.
AUTOSCROLL_LINE='user_pref("general.autoScroll", true); // sxmshell'
browser_profiles() {
    local base d
    for base in "$HOME/.mozilla/firefox" "$HOME/.zen" \
        "$HOME/.var/app/org.mozilla.firefox/.mozilla/firefox" \
        "$HOME/.var/app/app.zen_browser.zen/.zen" \
        "$HOME/.var/app/io.github.zen_browser.zen/.zen"; do
        [ -d "$base" ] || continue
        for d in "$base"/*/; do
            [ -f "$d/prefs.js" ] && printf '%s\n' "${d%/}"
        done
    done
    return 0
}

setup_browser_scroll() {
    [ "$DRY" = 1 ] && return
    local p
    while IFS= read -r p; do
        grep -qF "$AUTOSCROLL_LINE" "$p/user.js" 2>/dev/null && continue
        printf '%s\n' "$AUTOSCROLL_LINE" >>"$p/user.js"
        say "Middle-click scrolling on in ${p/#$HOME/~}"
    done < <(browser_profiles)
}

unsetup_browser_scroll() {
    [ "$DRY" = 1 ] && return
    local p
    while IFS= read -r p; do
        [ -f "$p/user.js" ] || continue
        grep -vF "$AUTOSCROLL_LINE" "$p/user.js" >"$p/user.js.sxm" || true
        if [ -s "$p/user.js.sxm" ]; then mv "$p/user.js.sxm" "$p/user.js"; else rm -f "$p/user.js.sxm" "$p/user.js"; fi
    done < <(browser_profiles)
}

unconfigure_hyprland() {
    unconfigure_hyprland_lua
    [ -f "$HYPR_CONF" ] || return 0
    backup_hypr
    if [ "$DRY" = 0 ]; then
        sed -i -E "\|^$MARK\$|d; \|^source = .*/quickshell/sxmshell/assets/hyprland/|d; s/^# disabled by sxmshell: //" "$HYPR_CONF"
    fi
    say "Removed SxMshell lines from $HYPR_CONF"
}

restart_shell() {
    if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        say "Log in to Hyprland and SxMshell starts automatically."
        return
    fi
    command -v qs >/dev/null || { warn "qs not found; is quickshell installed?"; return; }
    run hyprctl reload >/dev/null || true
    run pkill -f "qs -c sxmshell" || true
    if [ "$DRY" = 1 ]; then
        printf '   [dry-run] setsid -f %s\n' "$TARGET/scripts/start.sh"
    else
        setsid -f "$TARGET/scripts/start.sh" >/dev/null 2>&1
    fi
    say "SxMshell started. SUPER+SPACE: launcher, SUPER+A: control center."
}

preflight
case "$MODE" in
    install)
        [ "$PACKAGES" = 1 ] && install_packages
        check_quickshell
        link_shell
        configure_hyprland
        setup_hypridle
        # Root, like the packages: skipped with --no-packages.
        if [ "$PACKAGES" = 1 ] || [ "${SXM_FORCE_MAINT:-}" = 1 ]; then
            setup_maint_helper
        fi
        setup_login_screen
        setup_terminal
        setup_browser_scroll
        restart_shell
        ;;
    update)
        update_checkout
        link_bins
        restart_shell
        ;;
    links)
        link_bins
        ;;
    uninstall)
        run pkill -f "qs -c sxmshell" || true
        unconfigure_hyprland
        unsetup_login_screen
        unsetup_maint_helper
        unsetup_terminal
        unsetup_browser_scroll
        unsetup_hypridle
        unlink_bins
        [ -L "$TARGET" ] && run rm "$TARGET"
        if [ -f /etc/modules-load.d/i2c-dev.conf ]; then
            say "Left /etc/modules-load.d/i2c-dev.conf (other tools use i2c-dev too); remove it with sudo if you like."
        fi
        say "Uninstalled. Settings kept in $CONFIG_HOME/sxmshell (delete it to reset)."
        ;;
esac
