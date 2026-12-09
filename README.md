<p align="center"><img src="assets/logo/png/sxm-cat-128.png" width="96" alt="SxM cat"></p>

# SxMshell

**A modular, themeable desktop shell for Hyprland, built with Quickshell (QML / Qt Quick).**

SxMshell is a complete desktop layer rather than a static rice: a panel, a dock, a
control center, an application launcher and a notification daemon that share one
theme engine and one configuration file, and are built to be extended. Its mascot,
the SxM graffiti cat, lives in the dock, peeks out when notifications arrive and
gives the default **Cat Island** layout its ears.

![Desktop](assets/screenshots/desktop.jpg)

| Cat Island states | Control center | Launcher (full identity) |
|---|---|---|
| ![](assets/screenshots/island.jpg) | ![](assets/screenshots/control-center.jpg) | ![](assets/screenshots/launcher.jpg) |

| Notification peek | Islands layout · Ocean Blue · light | Cat icons |
|---|---|---|
| ![](assets/screenshots/peek.jpg) | ![](assets/screenshots/ocean-light.jpg) | ![](assets/screenshots/icons.jpg) |

A short promo video rendered by the preview harness is in
[`assets/promo/sxmshell-promo.mp4`](assets/promo/sxmshell-promo.mp4).

<sub>Screenshots are rendered by the preview harness (`tests/preview`) with mock
system data, not captured on a live Hyprland session.</sub>

## Features

| Module | What it does |
|---|---|
| **SxMbar** | Floating "island" or full-width panel. Workspaces, active window, clock, CPU / RAM / swap / temperature, GPU (NVIDIA / AMD / Intel), system tray, network, Bluetooth, volume, battery, notifications, quick settings. Every section can be reordered or removed in `config.json`. |
| **SxMdock** | Pinned + running apps, focus / cycle windows, pin with right-click, hover labels, bottom / left / right, floating, auto-hide. |
| **SxMcenter** | Wi-Fi (scan, connect, forget), Bluetooth (pair, connect), output / input devices and volume, brightness, night light, dark mode, Do Not Disturb, power profiles, battery, live performance, media controls, notification history, lock / sleep / log out / restart / shut down (with confirmation), one-click theme switching. |
| **SxMlauncher** | Fuzzy search over installed apps, keyboard navigation, categories, favourites, recents, search history, list or grid layout, `>command` execution. |
| **SxMnotifications** | Full freedesktop notification server: popups with actions, history, Do Not Disturb, per-app mute, configurable position. |
| **Cat Island** | Default layout: a morphing island with cat ears at the top centre. Clock when idle, a player while music plays (click to expand), the newest notification, and volume / brightness levels (OSD). |
| **Layouts** | `catisland` and `islands` (classic floating islands with a centre clock), switchable live from the control center. Layouts are JSON files; any part can be overridden in `config.json`. More are coming (frame, classic, dock-centric, minimal). |
| **SxM cat** | Vector, theme-coloured mascot with moods: blinks, twitches an ear on notifications, peeks out of the corner with the unread count in its eye, sleeps on Do Not Disturb, looks tired on low battery, drips while loading. Every "moment" can be switched off; it never animates while a fullscreen app is focused. |
| **Identity** | `off` / `subtle` / `full`: cat icon set, paint drips on panels, ink-spill launcher opening (full). `off` gives a plain Material UI. |
| **Theme engine** | Material 3 colour roles generated from a few seed colours. 6 presets + custom, light / dark, radius, transparency, blur, shadow, animation speed. Contrast-checked by unit tests. |

Planned next: **SxMlock** (PAM + `WlSessionLock`), the **SxMwidgets** desktop widget
host and widget library (manifest format already defined), and a graphical settings app.
See [the roadmap](#roadmap).

## Quick start (Arch Linux + Hyprland)

On a fresh Arch install with Hyprland, as your normal user:

```sh
# Public repository: one command
bash <(curl -fsSL https://raw.githubusercontent.com/SXMSOFTWARE/sxmshell/main/scripts/bootstrap.sh)

# Private repository: sign in to GitHub once, then install
sudo pacman -S --needed git github-cli && gh auth login
gh repo clone SXMSOFTWARE/sxmshell ~/.local/share/sxmshell && ~/.local/share/sxmshell/scripts/bootstrap.sh
```

The installer installs the packages (and an AUR helper if you have none), links the
shell to `~/.config/quickshell/sxmshell`, adds it to `hyprland.conf` (with a backup)
and disables other bars or notification daemons. It is safe to run again. Then log in to
Hyprland: `SUPER + SPACE` opens the launcher and `SUPER + A` the control center.

```sh
~/.local/share/sxmshell/scripts/install.sh --update      # update
~/.local/share/sxmshell/scripts/install.sh --uninstall   # remove
```

Options: `--yes` (no questions), `--dry-run` (show what would happen), `--no-packages`.
Details: [INSTALL.md](INSTALL.md).

## Configuration

Everything lives in **`~/.config/sxmshell/config.json`**. It is created with all
defaults on first launch, reloaded live when you save it, and kept separate from the
code, so updates never overwrite it.

```jsonc
{
  "theme":    { "preset": "crimson", "mode": "dark", "radius": 18, "transparency": 0.12 },
  "layout":   { "id": "catisland",
                // optional: change any part of the layout definition (layouts/*.json)
                "overrides": { "bar": { "right": ["tray", "network", "audio", "battery", "controlcenter"] } } },
  "identity": { "intensity": "subtle" },          // off | subtle | full
  "mascot":   { "enabled": true, "placement": "dock",   // dock | bar | island | none
                "moments": { "blink": true, "notify": true, "sleep": true } },
  "bar":      { "position": "top", "floating": true },
  "dock":     { "position": "bottom", "autoHide": false, "iconSize": 44, "pinned": ["kitty", "firefox"] }
}
```

Bar section lists used to live in `bar.left/center/right`; they are now part of the
layout. Put your own lists in `layout.overrides.bar` instead.

The full reference is in [`config/Config.qml`](config/Config.qml). Theme options are covered in [THEME_GUIDE.md](THEME_GUIDE.md).

### Command line / keybinds

```sh
qs -c sxmshell ipc call launcher toggle
qs -c sxmshell ipc call controlcenter page network
qs -c sxmshell ipc call theme preset ocean
qs -c sxmshell ipc call theme toggleMode
qs -c sxmshell ipc call notifications toggleDnd
```

## Documentation

- [INSTALL.md](INSTALL.md): dependencies, setup, troubleshooting
- [ARCHITECTURE.md](ARCHITECTURE.md): how the code is organised and why
- [THEME_GUIDE.md](THEME_GUIDE.md): colour roles, presets, creating themes
- [WIDGET_DEVELOPMENT.md](WIDGET_DEVELOPMENT.md): bar sections, widgets, manifest format
- [CONTRIBUTING.md](CONTRIBUTING.md): workflow, code style, testing

## Roadmap

- [x] Theme engine, config system, bar, dock, control center, launcher, notifications
- [ ] SxMlock: lock screen (PAM, `WlSessionLock`)
- [x] Visual identity: SxM cat mascot, cat moments, Cat Island layout, cat icons
- [x] OSD for volume / brightness (in the Cat Island)
- [ ] More layouts: frame, classic, dock-centric, minimal
- [ ] SxMwidgets: desktop widget host, drag & drop placement, multiple instances
- [ ] Widget library: install / remove / update, permission prompts, community repository
- [ ] Graphical settings app
- [ ] Calendar popup, weather widget, clipboard history
- [ ] Additional compositor backends (niri, sway)

## Türkçe özet

SxMshell, Hyprland için Quickshell (QML) ile yazılmış modüler bir masaüstü kabuğudur.
Panel, dock, kontrol merkezi, uygulama başlatıcı ve bildirim sistemi aynı tema motorunu
ve aynı ayar dosyasını (`~/.config/sxmshell/config.json`) kullanır. Kurulum için
`./scripts/install.sh` çalıştırın, Hyprland ayarına yukarıdaki `source` satırını ekleyin
ve oturumu yeniden açın. `SUPER + SPACE` başlatıcıyı, `SUPER + A` kontrol merkezini açar.
Tema, kontrol merkezindeki renk dairelerinden anında değiştirilebilir.

Varsayılan yerleşim **Kedi Adası**dır: üst ortada kedi kulaklı, duruma göre şekil
değiştiren bir ada (saat, müzik, bildirim, ses/parlaklık). SxM kedisi dock'ta durur,
bildirim gelince köşeden bakar ve gözünde okunmamış sayısını gösterir. Yerleşim
(Kedi Adası / Adalar) ve kimlik yoğunluğu (Kapalı / Hafif / Tam) kontrol merkezinden
değiştirilebilir; her "kedi anı" `config.json` içindeki `mascot.moments` ile ayrı
ayrı kapatılabilir.
