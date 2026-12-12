<p align="center"><img src="assets/logo/png/sxm-cat-128.png" width="96" alt="SxM cat"></p>

# SxMshell

**A modular, themeable desktop shell for Hyprland, built with Quickshell (QML / Qt Quick).**

SxMshell is a complete desktop layer rather than a static rice: a panel, a dock, a
control center, an application launcher and a notification daemon that share one
theme engine and one configuration file, and are built to be extended. Its mascot,
the SxM graffiti cat, lives in the dock, peeks out when notifications arrive and
gives the default **Cat Island** layout its ears.

![Desktop](assets/screenshots/desktop.jpg)

| Control center | Launcher | Calendar and weather |
|---|---|---|
| ![](assets/screenshots/control-center.jpg) | ![](assets/screenshots/launcher.jpg) | ![](assets/screenshots/calendar.jpg) |

| Settings (`Super + ,`) | Notification peek |
|---|---|
| ![](assets/screenshots/settings.jpg) | ![](assets/screenshots/peek.jpg) |

![SxMlock](assets/screenshots/lock.jpg)

A short promo video rendered by the preview harness is in
[`assets/promo/sxmshell-promo.mp4`](assets/promo/sxmshell-promo.mp4).

<sub>Screenshots are rendered by the preview harness (`tests/preview`) with mock
system data, not captured on a live Hyprland session.</sub>

## Features

| Module | What it does |
|---|---|
| **SxMbar** | Workspaces, active window, clock, cpu / mem / temperature, GPU, tray (grey icons by default), network, Bluetooth, volume, battery, notifications. Figures are set in a mono face; sections can be reordered per layout. |
| **SxMcenter** | Opens on a fetch block: the cat beside `user@host`, distro, kernel, package count, pending updates (click to upgrade) and uptime. Then Wi-Fi and Bluetooth, four quick chips (Silent, Night, Dark / Light, power profile), volume and brightness, media, a resource readout and the notification history. |
| **SxMlauncher** | Fuzzy search over installed apps, categories, favorites, recents, list or grid, `>command` to run a shell command, `=` calculator and unit conversion (`=10 km mi`, `=72 f c`, `=3 gb mb`), `:` emoji, `/` files (fd or find), `?` web search, `@` open windows, `#` Settings pages. Keycaps in the footer show the keys. |
| **SxMsettings** | `Super + ,`. Account (profile photo, name), appearance, layout, displays, dock and launcher, mascot, notifications, clock and weather, system, shortcuts and about. Changes apply live and are written to `config.json`. |
| **Profile** | Your photo in the control center and on the lock screen, the cat when there is none. A picture chosen in Settings is copied to `~/.face`, so SDDM shows it too. |
| **Clipboard history** | `Super + V`. Text and pictures from `cliphist`, filtered as you type; links, paths and color codes are marked, pictures show a thumbnail. Enter copies, Delete forgets, Ctrl+P pins a text: pins stay on top and survive *clear all* (kept in `~/.local/state/sxmshell/state.json`). |
| **Screenshots** | `Super + Shift + S` or `Print` freezes the screen: drag a region, then draw on it (pen, arrow, box, marker, text, six theme colors, Ctrl+Z). `Ctrl+C` puts the edited region on the clipboard, `Ctrl+S` saves it, `Enter` does both as Settings says. `Shift + Print` takes the whole focused screen; the region / window / screen bar with a delay is `qs -c sxmshell ipc call screenshot open`. grim + wl-clipboard. |
| **Wallpaper picker** | `Super + W`. The wallpaper folder as a grid; picking one sets it with swww, growing out of the thumbnail (hyprpaper works too). Arrows and Enter, `R` for a random one. Optionally the accent colors follow it (matugen). `Tab` switches to **Live**: videos from `~/Videos/Wallpapers` (mpvpaper) and Wallpaper Engine items straight from Steam's workshop folder (scenes and web items with linux-wallpaperengine, video items with mpvpaper). Play one item on every screen or a different one per screen; videos get thumbnails (ffmpegthumbnailer or ffmpeg), and a scene's preview sets the accent colors. Frame rate, sound and pausing apply at once; optionally the players stop on battery or in game mode and the item's still picture shows. A picture stops them, and they come back at login. With *A picture per workspace* (Settings → Appearance) each workspace can have its own picture, swapped on that screen as you switch. |
| **Workspace overview** | `Super + Tab`. Every workspace as a map of its windows (from `hyprctl`), app icons in place. Arrows and Enter, a number to jump, click a window to focus it. |
| **Displays** | Settings → Displays: resolution and refresh rate, scale (only values that give whole logical pixels), rotation, position, adaptive sync and on/off per screen, with a map of the arrangement. Apply tries it through `hyprctl keyword monitor` and goes back by itself after 15 s unless you keep it; Save writes `~/.config/hypr/sxmshell-monitors.conf` for `hyprland.conf` to source. |
| **SxMwidgets** | Desktop widgets under your windows: clock, system, now playing, weather, calendar, notes, battery and an audio visualizer (bars, mirrored or dots, fed by `cava`, which only runs while a visualizer is on screen) are built in. Each can be placed many times with its own settings and card style: card, glass (see-through, blurred by Hyprland) or bare, with an opacity (Settings → Widgets). The lock screen takes widgets too, in six spots around the clock, each with its own style; only built-in widgets go there, so no third-party code runs while the session is locked. Arrange mode (`ipc call widgets arrange`) drags and resizes them on an 8 px grid. Third-party widgets in `~/.local/share/sxmshell/widgets/` are listed with their permissions and never run until you allow that exact version. Settings → Widgets → Get widgets installs from a git repository (`https://…` or `owner/repo`): copied without running anything, then reviewed and allowed like any third-party widget; Update and Delete per widget. |
| **Audio visualizer** | While music plays, audio levels show in the bar (next to `media`, or first on the right) and beside the track in Cat Island; bars, mirrored or dots. Settings → Layout → Audio visualizer: off, while playing or always. Uses `cava`, which runs only while a visualizer shows. |
| **Processes** | `Ctrl + Shift + Esc`, or Processes in the control center: the busiest processes by CPU or by memory, read only while the page is open. Your own can be ended (a tap asks, a second tap sends a polite stop; one that stays can be forced); other users' are shown but left alone. |
| **Shortcut guide** | `Super + /` (or `Super + F1`, easier on a Turkish Q keyboard): every key the shell binds, grouped, with your own extra binds and the launcher's prefixes; type to filter, the gear opens Settings → Shortcuts. |
| **Per-app volume** | Control center → Sound: a slider and mute for each app that plays sound (PipeWire streams). |
| **Power menu** | `Super + Esc`. Lock, sleep, log out, restart, shut down, each on a letter. Log out, restart and shut down want the same key twice within 3 s. |
| **Privacy indicators** | While an app records the microphone, holds the camera or shares the screen, a mic / camera / screen icon shows in the bar in the accent color; the tooltip names the apps. Microphone and screen sharing come from PipeWire (level meters such as pavucontrol's are left out), the camera from PipeWire video streams and from who holds `/dev/video*` (looked at every 4 s, and only while such a device exists). |
| **Quiet hours** | Settings → Notifications: Silent every day between two times (also past midnight). Only the start and the end act, so what you change in between stays. |
| **Focus** | `Super + Shift + F` or the Focus chip: Silent for a set time (25 min by default, Settings → Notifications). The time left shows on the chip and in the island; when it runs out Silent goes back to how it was and a notice says so. Critical notifications still come through. |
| **Password box (polkit)** | When an app asks for administrator rights through polkit (pkexec, package managers, disk mounts), the shell's own box asks for the password and hands it straight to polkit; the field is emptied at once and nothing is kept. The shell is the session's polkit agent, so stop any other agent (polkit-gnome, hyprpolkitagent) in your autostart. Settings → System → Ask for the password lets cache cleaning and orphan removal use it too (pkexec); `sudo` itself still asks in the terminal, since a graphical askpass would pass the password through the shell. Needs a Quickshell with `Quickshell.Services.Polkit`; on an older one only this box is missing. When polkit offers several identities (you, root, members of `wheel`) you pick who authenticates; the action reads in words, and Details shows its id. |
| **SxMlock** | `Super + L`. `WlSessionLock` surfaces on every screen; the password goes to PAM and is never stored. Works with hypridle. |
| **Performance and memory** | Settings → System: a memory profile (Fast, Balanced, Lowest) decides which windows are built ahead and how soon closed ones are dropped; the page shows the shell's memory and can free it. While the screen is locked or off the shell's background work pauses, and on battery it samples less. |
| **When idle** | Settings → System: lock, turn the screens off and sleep after the minutes you pick, without hypridle. Stay awake, game mode and video players hold them off; sleeping can be kept to battery. |
| **Calendar** | Click the clock: a month grid with ISO week numbers, a dot on days with events, the picked day's events and the weather from open-meteo (fetched only after you set a place). Events come from `.ics` files in `~/.local/share/sxmshell/calendars`, khal / vdirsyncer folders and Evolution, read every 15 minutes (simple repeats included); an event in the next hour shows in the island. Settings → Clock → Events. |
| **SxMnotifications** | freedesktop notification server: popups with actions and inline reply (chat apps that offer it), history grouped by app, Silent mode, position, and a rule per app (Settings → Notifications → Apps): Normal, Silent (listed, no popup or sound), Important (shows even in Silent mode and quiet hours) or Hide. |
| **Updates** | Click the update count: every pending package with the part of the version that changes, AUR packages and reboot-only ones marked, and the Arch news posted since your last `pacman -Syu`. A manual-intervention post makes Upgrade ask twice. `checkupdates` plus `paru -Qua` / `yay -Qua`, checked hourly. Upgrading opens your terminal; the shell never sees your sudo password. |
| **Shell updates** | The shell updates itself from its git checkout: every few hours it looks for new commits on its branch, installs a clean fast-forward, reloads and tells you what changed. Never merges or throws your own changes away. Settings → About. |
| **SxMcellar** | `Super + Shift + W`. Windows programs with Wine, each in its own *cellar* (a Wine prefix with its own settings, registry and snapshots). Templates for music production (FL Studio: Windows 10, PulseAudio, sharp fonts, WineASIO when it's installed, scaling from your screen), everyday programs and games (DXVK, VKD3D, esync, fsync). Run or install a `.exe`; new programs are found and listed with their icons, and can be pinned, renamed, hidden, given arguments and environment, or added to the app launcher. Per program: open its folder, find its own registry keys and export them. A registry editor (browse, search, edit every value type, new and deleted keys, `.reg` import with a preview of what changes, and export). Windows version, DPI, sound driver, DLL overrides, drives, GameMode / MangoHud, winetricks components, extra Wine builds (Kron4ek, GE-Proton; checked against their checksums), snapshots taken by themselves before installs, imports and edits, with a diff and one-click restore, and whole-cellar backups. Adopt a prefix you already have. Needs `wine`; `winetricks`, `zenity` and `wineasio` (AUR) are optional. `sxm-cellar list` / `sxm-cellar run CELLAR PROGRAM` for scripts. |
| **Maintenance** | Settings → System: orphaned packages, the size of the package cache and what `paccache` would free, failed system and user units, `.pacnew` files. Each fix (`pacman -Rns`, `paccache -r`, `pacdiff`) opens in your terminal, where sudo asks. Checked only when you look. |
| **Language** | English and Turkish (Settings → Appearance → Language, or `locale.language` in `config.json`; `auto` follows `LANG`). Day and month names follow it too. A language is one file, `i18n/<code>.json`, mapping the English text to the translation; anything missing stays English. |
| **Layouts** | `catisland` (island with cat ears and the cat dock), `islands`, `minimal` (one strip, no dock), `classic` (full strip and a dock), `frame` (a thin rounded frame around the screen) and `dockcentric` (no top bar; status and clock live in the dock). JSON files, switchable live. With more than one screen each can have its own layout (Settings → Layout → Per screen, or `layout.screens` in `config.json`). Layouts without the island show volume and brightness in a small pill at the bottom centre. |
| **Theme** | Graphite surfaces with one accent. Seeds from a preset, a hex value, the wallpaper (matugen), pywal / wallust or a base16 scheme. Light / dark, radius, transparency, surface tint, motion (Off, Calm, Standard, Lively: every panel opens and closes the same way) and its speed. Material: solid, or glass (see-through panels with a thin rim and a light along the top edge, over Hyprland's blur; with Settings → Appearance → *Set Hyprland's blur* on, the shell also sets a glass blur with vibrancy and a little noise). Contrast is unit tested. Settings → Appearance → Theme files saves the look (colors, mode, material, shape, fonts; not the wallpaper) as one JSON file and opens one back, skipping values that do not check out, with Undo. |
| **SxM cat** | The mascot in the dock: blinks, peeks in with the unread count, sleeps in Silent mode, looks tired on low battery. Every moment can be switched off; it never animates over a fullscreen app. |
| **Terminal cat** | `sxm-cat` (linked to `~/.local/bin` by the installer) draws the cat in kitty or any truecolor terminal: it blinks, twitches an ear and glances around. `sxm-cat --spin` turns the logo in 3D, shaded in ASCII (you can see through the eye holes); `sxm-cat --once` prints one frame, e.g. as a shell greeting. The shape is the same vector the shell draws, and the colours follow the theme (the shell writes `~/.cache/sxmshell/palette.json`). Python 3, no dependencies. [Preview](assets/promo/sxm-cat.gif) It can react to your commands: sad ears and the exit code when one fails (not on Ctrl+C), a happy squint when a long one (30 s, `SXM_CAT_LONG`) finishes. Add `eval "$(sxm-cat --hook zsh)"` (or `bash`) to your shell rc, or `sxm-cat --hook fish | source` to `config.fish`; `SXM_CAT_REACT=0` pauses it. |

Writing your own widget: see [WIDGET_DEVELOPMENT.md](WIDGET_DEVELOPMENT.md). Third-party
widget code only runs after you approve it.

## Quick start (Arch Linux + Hyprland)

On a fresh Arch install with Hyprland, as your normal user:

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/SXMSOFTWARE/sxmshell/main/scripts/bootstrap.sh)
```

The installer installs the packages (and an AUR helper if you have none), checks the
Quickshell version, links the shell to `~/.config/quickshell/sxmshell`, adds it to
`hyprland.lua` or `hyprland.conf` (with a backup) and disables other bars or
notification daemons. Your own keybinds are kept; the installer lists any that share
a key with SxMshell. It is safe to run again. Then log in to
Hyprland:

| Keys | |
|---|---|
| `Super + Space` | launcher |
| `Super + A` | control center |
| `Ctrl + Shift + Esc` | processes |
| `Super + ,` | settings |
| `Super + L` | lock |
| `Super + Esc` | power menu |
| `Super + V` | clipboard history |
| `Super + W` | wallpaper picker |
| `Super + Tab`, `Super + O` | workspace overview |
| `Super + Q` | close the window |
| `Super + Enter` | terminal (kitty) |
| `Super + F` | fit the window to the screen (bar and gaps stay) |
| `Ctrl + Super + F` | real fullscreen |
| `Super + T` | floating window |
| `Super + M` | move the window to the other monitor |
| `Super + 1`…`0` | that workspace on this monitor, empty or not (`Shift`: send the window there) |
| `Super + Ctrl + ←/→`, `Super + scroll` | previous / next workspace; past the last one opens a new one |
| `Super + Shift + S` | screenshot editor (`Print` too; `Shift + Print`: whole screen) |
| `Super + N` | the first unused workspace |
| `Super + Shift + N` | Silent mode |
| `Super + Shift + W` | SxMcellar (Windows programs with Wine) |

```sh
~/.local/share/sxmshell/scripts/install.sh --update      # update
~/.local/share/sxmshell/scripts/install.sh --uninstall   # remove
```

Options: `--yes` (no questions), `--dry-run` (show what would happen), `--no-packages`.
Details: [INSTALL.md](INSTALL.md).

Something missing or not working? `sxmshell-doctor` (also Settings → About →
Health) checks what the shell needs, one line per check, and changes nothing.

## Requirements

| | Needed | For |
|---|---|---|
| Arch Linux (or a derivative) | yes | the installer uses pacman; the shell itself runs anywhere Quickshell does |
| Hyprland | yes | `hyprland.lua` and the classic `hyprland.conf` both work |
| Quickshell | yes | 0.2 or newer (`qs --version`) |
| Material Symbols font | strongly | icons; without it they show as words |
| NetworkManager, BlueZ, PipeWire | for those pages | Wi-Fi, Bluetooth, sound |
| swww, matugen, cliphist, grim, slurp, cava, brightnessctl, ddcutil | optional | each one turns its part on |
| wine (wine-gecko, wine-mono, winetricks, zenity, wineasio) | for SxMcellar | Windows programs such as FL Studio |

`sxmshell-doctor` tells you which of these this machine has.

## FAQ

- **How much memory does it use?** Settings → System → Performance and memory shows
  it. The *Lowest* profile and *Free memory* keep it small when idle.
- **Wi-Fi or Bluetooth does not connect.** The page says why. INSTALL.md →
  Troubleshooting has the commands that show what NetworkManager and BlueZ say.
- **My Hyprland keys clash with the shell's.** Yours are kept; the installer lists
  the ones that share a key. Settings → Shortcuts changes the shell's.
- **I broke `config.json` by hand.** The shell puts the last good copy back, keeps
  your file as `config.json.broken-<date>` and tells you.
- **How do I go back?** `scripts/install.sh --uninstall` takes away what the
  installer added; your settings stay in `~/.config/sxmshell`.

## Configuration

Everything lives in **`~/.config/sxmshell/config.json`**. It is created with all
defaults on first launch, reloaded live when you save it, and kept separate from the
code, so updates never overwrite it.

```jsonc
{
  "theme":    { "preset": "crimson", "mode": "dark", "radius": 12, "surfaceTint": 0.08 },
  "layout":   { "id": "catisland",
                // optional: change any part of the layout definition (layouts/*.json)
                "overrides": { "bar": { "right": ["tray", "network", "audio", "battery", "controlcenter"] } } },
  "identity": { "intensity": "subtle" },          // off | subtle | full
  "mascot":   { "enabled": true, "placement": "dock",   // dock | bar | island | none
                "moments": { "blink": true, "notify": true, "sleep": true } },
  "bar":      { "position": "top", "floating": true },
  "dock":     { "position": "bottom", "autoHide": false, "iconSize": 44, "pinned": ["kitty", "firefox"] },
  "weather":  { "location": "Istanbul", "units": "metric" },   // or "41.01, 28.97"
  "session":  { "locker": "sxmlock" }                          // or "command" + lockCommand
}
```

Bar section lists used to live in `bar.left/center/right`; they are now part of the
layout. Put your own lists in `layout.overrides.bar` instead.

Most of it is also in the settings window (`Super + ,`). The full reference is in [`config/Config.qml`](config/Config.qml). Theme options are covered in [THEME_GUIDE.md](THEME_GUIDE.md).

### Command line / keybinds

```sh
qs -c sxmshell ipc call launcher toggle
qs -c sxmshell ipc call controlcenter page network
qs -c sxmshell ipc call theme preset ocean
qs -c sxmshell ipc call theme toggleMode
qs -c sxmshell ipc call notifications toggleDnd
qs -c sxmshell ipc call widgets arrange              # move and resize desktop widgets
qs -c sxmshell ipc call focus start 50        # minutes; focus stop / focus toggle
qs -c sxmshell ipc call settings open appearance
qs -c sxmshell ipc call lock lock          # hypridle: lock_cmd = this
qs -c sxmshell ipc call clipboard toggle
qs -c sxmshell ipc call updates toggle
qs -c sxmshell ipc call screenshot capture region   # region | window | screen
qs -c sxmshell ipc call wallpaper set ~/Pictures/Wallpapers/dunes.jpg
```

## Documentation

- [INSTALL.md](INSTALL.md): dependencies, setup, troubleshooting
- [ARCHITECTURE.md](ARCHITECTURE.md): how the code is organized and why
- [THEME_GUIDE.md](THEME_GUIDE.md): color roles, presets, importing colors
- [WIDGET_DEVELOPMENT.md](WIDGET_DEVELOPMENT.md): bar sections, widgets, manifest format
- [CONTRIBUTING.md](CONTRIBUTING.md): workflow, code style, testing
- [SECURITY.md](SECURITY.md): reporting a security problem, safe updates and widgets

## Roadmap

- [x] Theme engine, config system, bar, dock, control center, launcher, notifications
- [x] Visual identity: SxM cat, cat moments, Cat Island layout, cat icons
- [x] OSD for volume / brightness (in the Cat Island)
- [x] SxMlock: lock screen (PAM, `WlSessionLock`)
- [x] Settings app
- [x] Layouts: minimal, classic, frame, dock-centric
- [x] Profile photo
- [x] Calendar popout and weather
- [x] Pending updates (pacman + AUR) in the control center
- [x] Colors from the wallpaper (matugen), pywal / wallust and base16
- [x] SxMwidgets: desktop widget host, placement, multiple instances
- [x] Widget approval: third-party widgets run only after you allow that version and its permissions
- [x] Install and update widgets from a Git repository
- [x] Clipboard history (`cliphist`)
- [x] Screenshots (grim + slurp)
- [x] Wallpaper picker (swww / hyprpaper, optional color sync)
- [x] Live wallpapers, lock screen widgets, Alt+Tab switcher, accessibility settings
- [ ] Tagged releases and CI that checks scripts, Python and Lua (0.2.x)
- [x] Less background work on an idle desktop; windows loaded only when opened; memory profiles
- [ ] Keyboard navigation and screen reader names in every panel
- [ ] AUR package
- [ ] Widget index: browse widgets without a URL
- [ ] Other compositors (niri, sway)

## License

SxMshell is free software under the [GNU General Public License v3.0](LICENSE):
you may use, change and share it, and anything you distribute that is built on it
must be shared under the same licence, with its source.

## Türkçe özet

SxMshell, Hyprland için Quickshell (QML) ile yazılmış modüler bir masaüstü kabuğudur.
Panel, dock, kontrol merkezi, uygulama başlatıcı ve bildirim sistemi aynı tema motorunu
ve aynı ayar dosyasını (`~/.config/sxmshell/config.json`) kullanır. Kurulum için
`./scripts/install.sh` çalıştırın, Hyprland ayarına yukarıdaki `source` satırını ekleyin
ve oturumu yeniden açın. `Super + Space` başlatıcıyı (`=` hesap ve birim dönüştürme, `:` emoji, `/` dosya, `?` web araması, `@` açık pencereler, `#` ayar sayfaları), `Super + A` kontrol merkezini,
`Super + ,` ayarları açar, `Super + L` ekranı kilitler (şifre doğrudan PAM'e gider, hiçbir
yerde saklanmaz), `Super + V` pano geçmişini (cliphist; metin ve resim) gösterir, `Super + Shift + S` ekran görüntüsü
alır (bölge, pencere veya ekran; kopyala, kaydet, düzenle), `Super + W` duvar kağıdı
seçicisini (swww; istenirse renkler duvar kağıdından alınır), `Super + Esc` güç menüsünü, `Super + Tab` çalışma alanı görünümünü açar, `Super + Shift + F` odak oturumu başlatır (belirli bir süre
bildirimler susar, süre bitince eski haline döner). Mikrofon, kamera ya da ekran paylaşımı
kullanılırken çubukta vurgu renginde bir simge belirir; üzerine gelince hangi uygulama olduğu yazar. Güncelleme sayısına tıklayınca paketler ve
son güncellemeden beri yayımlanan Arch haberleri görünür; elle müdahale isteyen bir haber
varsa yükseltme iki kez onay ister. Ayarlar → Sistem'de yetim paketler, paket önbelleği,
başarısız servisler ve .pacnew dosyaları için bakım bölümü vardır. Ayarlar → Ekranlar'da çözünürlük, ölçek, döndürme,
konum ve VRR ayarlanır; değişiklik 15 saniye içinde onaylanmazsa kendiliğinden geri alınır. Birden fazla ekranda her ekrana ayrı yerleşim verilebilir. Adası olmayan yerleşimlerde ses ve parlaklık ekranın altında küçük
bir göstergede belirir. Saate tıklayınca takvim (`.ics` dosyalarındaki etkinliklerle) ve hava durumu açılır. `Super + /` ya da `Super + F1` kısayol rehberini açar. Pano geçmişinde `Ctrl + P` bir metni sabitler. Bildirimler için uygulama başına kural (Normal, Sessiz, Önemli, Gizle) ve kontrol merkezinde uygulama başına ses ayarı vardır. Bir şey eksikse `sxmshell-doctor` komutu (ya da Ayarlar → Hakkında → Sağlık) kabuğun ihtiyaçlarını denetler; bozuk bir `config.json` üzerine yazılmaz, son sağlam kopya geri gelir. Renkler hazır bir
ön ayardan, duvar kağıdından (matugen), pywal'dan veya bir base16 şemasından alınabilir.

Masaüstü widget'ları (SxMwidgets) Ayarlar → Widget'lar'dan eklenir: saat, sistem, çalan müzik ve hava
durumu hazır gelir; üçüncü taraf widget'lar izinleri gösterilip o sürüme onay verilmeden çalışmaz.

Arayüz Türkçe kullanılabilir: Ayarlar → Görünüm → Dil (ya da `LANG` Türkçe ise otomatik).

Varsayılan yerleşim **Kedi Adası**dır: üst ortada kedi kulaklı, duruma göre şekil
değiştiren bir ada (saat, müzik, bildirim, ses/parlaklık). SxM kedisi dock'ta durur,
bildirim gelince köşeden bakar ve gözünde okunmamış sayısını gösterir. Yerleşim
(Kedi Adası / Adalar / Minimal / Klasik) ve kimlik yoğunluğu (Kapalı / Hafif / Tam)
ayarlar penceresinden değiştirilebilir; her "kedi anı" `config.json` içindeki `mascot.moments` ile ayrı
ayrı kapatılabilir.

SxMshell GNU Genel Kamu Lisansı sürüm 3 (GPL-3.0) ile lisanslanmıştır; ayrıntılar
[LICENSE](LICENSE) dosyasında.
