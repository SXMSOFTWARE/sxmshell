# Installing SxMshell

SxMshell targets **Arch Linux + Hyprland** and requires **Quickshell 0.2 or newer**
(it uses `import qs.*` module paths, `Quickshell.Bluetooth`, `JsonAdapter` and
`ToplevelManager`). It needs Qt 6.9+, which Arch provides.

## Automatic install (recommended)

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/SXMSOFTWARE/sxmshell/main/scripts/bootstrap.sh)
```

`bootstrap.sh` clones (or updates) the repository into `~/.local/share/sxmshell`
and runs `scripts/install.sh`, which:

1. installs the packages below (building `paru-bin` first if you have no AUR helper),
   then asks separately about the optional extras (`ddcutil`, `cava`, `wf-recorder`,
   `hyprpicker`, `tesseract`, `imagemagick`, disk tools), so one that fails to
   install doesn't stop the rest,
2. enables NetworkManager, Bluetooth and power-profiles-daemon,
3. checks that Quickshell is 0.2 or newer and says so if it isn't,
4. links the shell to `~/.config/quickshell/sxmshell`,
5. backs up your Hyprland config and connects SxMshell to it:
   - **`hyprland.lua`** (Hyprland's Lua config): links `sxmshell.lua` into
     `~/.config/hypr/`, adds `require("sxmshell")` (plus media keys if you
     don't bind them yet), and comments out `hl.exec_cmd` lines for waybar,
     mako, dunst, swaync and hyprpanel and the example config's own binds on
     keys SxMshell uses (`SUPER+Q` terminal, `SUPER+V` float,
     `SUPER+SHIFT+S` special workspace). `sxmshell.lua` takes over its keys
     by itself, so binds you wrote yourself are left alone;
   - **`hyprland.conf`** (classic config): adds the SxMshell `source` line
     (plus media keys) and comments out the same programs' `exec-once` lines
     and the example config's own binds on the same keys (terminal, float,
     exit, workspaces 1–10, special workspace, scroll). Only those exact
     lines are touched: a bind you wrote yourself on a key SxMshell uses
     stays, and the installer lists it so you can decide,
6. copies the housekeeping helper to `/usr/lib/sxmshell/sxm-maint` with a polkit
   action, so Settings → System → Maintenance can remove orphans and clean the
   package cache from the shell's password box (asks every time; skipped with
   `--no-packages`),
7. adds the terminal cat to fish (`~/.config/fish/conf.d/sxmshell.fish`) and
   to an existing `~/.bashrc` / `~/.zshrc`, and makes `kitty.conf` include
   `sxmshell-theme.conf` (the theme's colours, written by the shell),
8. (re)starts the shell if you're already in Hyprland.

Every step is skipped when it is already done. Flags: `--yes`, `--dry-run`,
`--no-packages`, `--update`, `--uninstall` (restores the commented-out lines).

The manual steps follow, if you prefer doing it yourself.

## 1. Packages

To install by hand:

| Purpose | Arch packages |
|---|---|
| Shell framework | `quickshell` 0.2 or newer (from the official repos if available, otherwise the AUR: `quickshell` or `quickshell-git`) |
| Qt extras | `qt6-svg`, `qt6-imageformats`, `qt6-multimedia` |
| Python | `python` (the terminal cat, the sound check, the installer itself) |
| Audio | `pipewire`, `wireplumber` |
| Network | `networkmanager` (the `NetworkManager` service must be enabled) |
| Bluetooth | `bluez`, `bluez-utils` (enable `bluetooth.service`) |
| Battery / power profiles | `upower`, `power-profiles-daemon` |
| Brightness | `brightnessctl` |
| Night light | `hyprsunset` |
| Fonts | `inter-font`, `ttf-jetbrains-mono`, **`ttf-material-symbols-variable-git`** (AUR, provides all the icons) |
| Icons | `papirus-icon-theme` (or any freedesktop icon theme) |
| GPU (optional) | `nvidia-utils` provides `nvidia-smi`; AMD and Intel are read from sysfs |
| Pending updates | `pacman-contrib` (`checkupdates`); `paru` or `yay` for AUR updates |
| Weather | `curl` (the forecast comes from open-meteo once you set a place) |
| Wallpaper colors (optional) | `matugen` |
| Lock screen | nothing extra: SxMlock uses PAM through Quickshell |
| Screenshots | `grim`, `slurp`; `satty` or `swappy` to edit a capture (optional) |
| Wallpaper picker | `swww` (or a running `hyprpaper`); `matugen` to take colors from it |
| Live wallpapers (optional) | `mpvpaper` for videos; `linux-wallpaperengine` (AUR: `linux-wallpaperengine-git`) for Wallpaper Engine scenes and web items, which come from your Steam library (Wallpaper Engine is bought and its items subscribed to on Steam; the shell only reads the workshop folder) |
| Clipboard history | `cliphist`, `wl-clipboard` (the `wl-paste --watch` lines in `sxmshell.conf` feed it) |
| Music visualizer (optional) | `cava` |
| External monitor brightness (optional) | `ddcutil` (and the `i2c-dev` module, which the installer loads at boot) |
| Recording and colour picker (optional) | `wf-recorder`, `hyprpicker` |
| Text from the screen (optional) | `tesseract`, `tesseract-data-eng`, `tesseract-data-tur` |
| Dark/light by the wallpaper (optional) | `imagemagick` |
| Other disks (optional) | `udisks2`, `gvfs`, `ntfs-3g`, `exfatprogs` |

Everything except Quickshell and the fonts is optional: a missing service only
hides or disables the related feature.

```sh
sudo pacman -S --needed qt6-svg qt6-imageformats qt6-multimedia python pipewire wireplumber \
    pipewire-pulse networkmanager bluez bluez-utils upower power-profiles-daemon brightnessctl \
    playerctl hyprsunset inter-font ttf-jetbrains-mono papirus-icon-theme libnotify \
    pacman-contrib curl cliphist wl-clipboard grim slurp swww dconf gnome-themes-extra
sudo pacman -S --needed ddcutil cava wf-recorder hyprpicker imagemagick \
    tesseract tesseract-data-eng tesseract-data-tur        # optional extras
paru -S quickshell ttf-material-symbols-variable-git matugen     # or yay
sudo systemctl enable --now NetworkManager bluetooth power-profiles-daemon
```

## 2. Install the shell

Quickshell looks for named configs in `~/.config/quickshell/<name>/shell.qml`.

```sh
git clone https://github.com/SXMSOFTWARE/sxmshell.git ~/sxmshell
ln -sfn ~/sxmshell ~/.config/quickshell/sxmshell   # or: ./scripts/install.sh --no-packages
qs -c sxmshell                                     # try it (autostart uses scripts/start.sh: flatpak apps + icon theme)
```

With a symlink, `git pull` updates the shell and Quickshell hot-reloads it.

## 3. Hyprland

**Lua config (`hyprland.lua`):** link the module next to it and require it:

```sh
ln -s ~/.config/quickshell/sxmshell/assets/hyprland/sxmshell.lua ~/.config/hypr/sxmshell.lua
echo 'require("sxmshell")' >> ~/.config/hypr/hyprland.lua
```

Each part of `sxmshell.lua` is tried on its own; if your Hyprland names a
setting differently, the rest still loads and a notification lists what was
skipped. Shortcuts use Hyprland's global shortcuts when the Lua API offers
them, otherwise `qs -c sxmshell ipc call …`.
The shell also writes two files next to it, which `sxmshell.lua` loads:
`sxmshell-theme.lua` (window borders and corners in the theme's colours, and
blur when Settings → Appearance applies it) and `sxmshell-monitors.lua`
(Settings → Displays). It reloads Hyprland after writing one.

**Classic config:** add one line to `~/.config/hypr/hyprland.conf`:

```ini
source = ~/.config/quickshell/sxmshell/assets/hyprland/sxmshell.conf
```

That file starts the shell, binds `SUPER+SPACE` (launcher), `SUPER+A` (control
center), `SUPER+COMMA` (settings), `SUPER+L` (lock) and `SUPER+SHIFT+N` (Silent
mode), and enables blur on the shell's layers.
If you don't bind volume / brightness keys yourself, also add
`source = ~/.config/quickshell/sxmshell/assets/hyprland/sxmshell-media-keys.conf`. Remove any other bar (waybar) or notification daemon (mako,
dunst, swaync) from your `exec-once` lines, because only one notification server can run.

**Blur**: shell surfaces use the layer namespace `sxmshell-<module>` (bar, dock,
launcher, controlcenter, notifications). The included rules use the classic
`layerrule = blur, <namespace>` syntax. Newer Hyprland releases changed the rule
syntax; if they are rejected, translate them following the Hyprland wiki.

**Locking**: SxMlock locks with `ext-session-lock-v1`, so if the shell crashes the
session stays locked. The password is handed to PAM and never stored. It uses the
`login` service in `/etc/pam.d` by default, the same stack hyprlock uses, so faillock,
systemd-homed and fprintd work as they do at login. Another service can be set with
`session.pamConfig` (and `session.pamConfigDir`). If the compositor refuses the lock
(another locker already holds it), SxMlock does not pretend: it runs
`session.lockCommand` instead. Sleeping with "lock before sleep" waits until the
compositor confirms the lock. A shell reload keeps the session locked. For locking on
idle, either turn on Settings → System → **When idle** (lock, screens off and sleep,
no hypridle needed; then stop hypridle so both don't act), or point hypridle at the
shell:

```ini
# ~/.config/hypr/hypridle.conf
general {
    lock_cmd = qs -c sxmshell ipc call lock lock
    before_sleep_cmd = loginctl lock-session
}
```

To keep hyprlock instead, set `session.locker` to `"command"` (Settings, System).

## 4. Configure

`~/.config/sxmshell/config.json` is created on first launch. Edit it and save: changes
apply immediately. See [THEME_GUIDE.md](THEME_GUIDE.md) and `config/Config.qml`.

## Troubleshooting

- **Run in a terminal to see errors**: `qs -c sxmshell`. A module that fails to load
  logs `[sxmshell] module failed to load: ...` and the rest keeps running.
- **Icons show as words** ("wifi", "volume_up"): the Material Symbols font is missing.
  Install `ttf-material-symbols-variable-git`, then run `fc-cache -f`.
- **No notifications**: another daemon owns `org.freedesktop.Notifications`.
  Check with `busctl --user status org.freedesktop.Notifications`.
- **Wi-Fi tile says "Unavailable"**: NetworkManager isn't running, or `nmcli` is missing.
- **Wi-Fi does not connect**: the error under the list says why (a wrong
  password opens the password field again). To see what NetworkManager says:

  ```sh
  nmcli general status; nmcli radio; nmcli device
  nmcli device wifi connect "NETWORK" --ask      # the same connect, by hand
  journalctl -b -u NetworkManager --since -10min
  ```

  "Not authorized" means polkit refused: the session is not a local, active one.
- **Bluetooth shows no adapter or does not connect**:

  ```sh
  systemctl status bluetooth      # must be active: sudo systemctl enable --now bluetooth
  rfkill list bluetooth           # "Soft blocked: yes": rfkill unblock bluetooth
  bluetoothctl show               # Powered: yes
  bluetoothctl devices
  journalctl -b -u bluetooth --since -10min
  ```

  A device that shows a code when pairing (some keyboards, phones) cannot be
  paired from the shell yet: pair it once with `bluetoothctl` (`scan on`,
  `pair XX:XX:...`, `trust XX:XX:...`, `connect XX:XX:...`); after that the
  shell connects it. Quickshell's Bluetooth needs Quickshell 0.2 or newer
  (`qs --version`).
- **No brightness slider**: there is no backlight device (normal on desktops).
- **Night light says "hyprsunset missing"**: install `hyprsunset`.
- **Test a notification**: `notify-send -a Test "Hello" "From SxMshell"`.
- **The shell uses too much memory**: Settings → System → Performance and memory
  shows how much it uses; pick *Lowest* there, or press *Free memory*. To watch it
  over time: `scripts/dev/shell-mem.py 600 --csv mem.csv` (ten minutes).

## Uninstall

```sh
~/.local/share/sxmshell/scripts/install.sh --uninstall
rm -r ~/.config/sxmshell ~/.local/state/sxmshell   # settings and history (optional)
```

The uninstaller takes away what the installer added: the shell's link, its
lines in the Hyprland config, the commands in `~/.local/bin` that point into
the shell, hypridle's lock command (back to hyprlock), the login screen, the
housekeeping helper and the terminal and browser settings. It leaves
`/etc/modules-load.d/i2c-dev.conf` (other tools use i2c-dev too) and says so.

With the AUR package (`packaging/aur/sxmshell-git`): first
`sxmshell-setup --uninstall` (takes the Hyprland lines and the rest out for your
user), then `sudo pacman -R sxmshell-git`.
