# Changelog

Dates are when a version was tagged. Everything here was checked with the
unit tests, the script tests and the preview harness (stub Quickshell
modules under Xvfb); see "Not yet tried on a real desktop" for what still
needs a run on Hyprland.

## Unreleased

### Added

- Window opacity (Settings → Appearance → Windows): the focused window
  and the others each get their own opacity, other windows can be dimmed,
  fullscreen windows stay opaque, and four presets (Opaque, Soft, Glassy,
  Focus) set them at once. Hyprland draws it with the theme; until changed
  it is left to the Hyprland config, and Windows programs (Wine, SxMcellar)
  stay opaque.
- More motion: three new window animations (Slide, Fade, Grow), how
  workspaces change (slide, up and down, fade, slide and fade), a window
  animation speed, and a popup style (Automatic, Slide, Grow, Fade) for
  panels, menus and popups.
- Visualizer look for every visualizer (Settings → Layout → Audio
  visualizer): theme, accent, gradient or rainbow colours, peak caps that
  wait and fall, and fast, smooth or silky smoothing.

- Bug report (Settings → About → Bug report): one button collects the
  shell's, SxMcellar's, Hyprland's and the user journal's logs, the
  sxmshell-doctor checks and the settings into one file, hides passwords,
  tokens, e-mail/IP/MAC addresses, Wi-Fi names, the user and computer
  names, and copies it. Nothing is uploaded. `scripts/sxm-report.py` does
  the same from a terminal.
- Shell updates install by themselves: when a clean fast-forward is
  waiting, it is pulled, the shell reloads and a notification lists what
  changed (Settings → About → Install by itself; looks every 3 hours by
  default, 1/3/12/24 to pick). A checkout whose branch tracks nothing
  follows the branch of the same name on origin.
- **SxMcellar** (`Super + Shift + W`): Windows programs with Wine, each in
  its own cellar (Wine prefix). Templates for music production (FL Studio,
  ASIO), everyday programs and games; installers find their new programs
  and pin the main one; per-program arguments, environment, launcher entry,
  its folder and its own registry keys. A registry editor with search, every
  value type and `.reg` import (with a preview) and export. Windows
  version, DPI, sound, DLL overrides, drives, GameMode / MangoHud,
  winetricks components, downloadable Wine builds (Kron4ek, GE-Proton,
  checksums checked), automatic snapshots with a diff and restore, and
  backups. `sxm-cellar` in `~/.local/bin` for scripts. Needs `wine`.
- SxMcellar diagnostics list the cellar's Image-Line registry keys by
  name and value count (never their contents), to see whether FL Studio's
  registration file or sign-in wrote anything. They also show each Wine
  window as X (XWayland) sees it, its frame extents and window state,
  beside Hyprland's place and size, to tell a size mismatch from a
  misplaced pointer. No `xwininfo` needed.
- SxMcellar on Hyprland: Wine draws its windows without asking for a
  window manager frame (`X11 Driver` → `Decorated` = `N`, set once per
  cellar unless you set it yourself). Hyprland draws no title bar, so Wine
  had kept the contents a title bar's height away from where clicks land.
- SxMcellar and Hyprland: FL Studio's main window is told it is
  fullscreen while it stays tiled (`fullscreen_state 0 2`). It asks to be
  fullscreen, and once turned down Wine stopped following where the window
  really was, so clicks landed off the pointer unless FL went fullscreen.
- SxMcellar: before FL Studio starts, PipeWire's own MIDI ports
  (`PipeWire-System`, `PipeWire-RT-Event`) are turned off in its MIDI input
  list. FL Studio turned them on, couldn't open them and said "the driver
  was not enabled" at every start. Real MIDI devices are left alone.
- SxMcellar: see-through windows (drag images, the splash) without black
  boxes on XWayland: a small shim (`scripts/cellar/noshape.c`, built once
  with the system C compiler) drops the cut-outs Wine makes in them. Empty
  and one-rectangle shapes still go through: that is how Wine hides a
  window, and dropping them showed a white panel. Settings → No black boxes
  on see-through windows.
- SxMcellar: sign-in links come back to the program. Link schemes a
  cellar's programs register (FL Studio's return from "Sign in and
  unlock") get a hidden launcher entry, so the browser hands them to the
  cellar instead of showing a "no app" page. A scheme a program registers
  while it runs is picked up within a minute. Settings → Open sign-in
  links here; listed in the diagnostics.
- SxMcellar: importing an FL Studio license file shows where FL Studio 20.9
  and later want it: Help → Unlock FL Studio → Unlock with file.
- SxMcellar: **Copy diagnostics** (the bug button on a cellar) puts the
  cellar's Wine windows (place, size, screen), the screens and their
  scale, the sound server, WineASIO and the last log's errors in one text
  on the clipboard and in `~/.cache/sxmshell/cellar/tani-<cellar>.txt`.
- SxMcellar: a **Window system** setting: X11 (through XWayland, the
  default) or Wine's own Wayland driver, marked experimental: with FL
  Studio on Hyprland it worked worse than X11.
- **An AUR package** (`packaging/aur/sxmshell-git`, not published yet): the
  shell in `/etc/xdg/quickshell/sxmshell`, the commands in `/usr/bin`, and
  `sxmshell-setup` for the per-user Hyprland lines.
- **Releases from a tag**: pushing a `v*` tag that matches `VERSION` runs
  the checks, builds a source archive with its checksum and opens a draft
  GitHub release with that version's CHANGELOG section. Nothing is published
  until a maintainer publishes the draft.
- **Requirements and FAQ** in the README; Wi-Fi and Bluetooth
  troubleshooting commands in INSTALL.md.
- **Shortcut guide**: `Super + /` or `Super + F1` (the slash needs Shift on
  a Turkish Q keyboard). Every bound key, grouped, your own extra binds and
  the launcher's prefixes, with a filter; the gear opens Settings →
  Shortcuts. Both keys can be changed like any other.
- **Launcher**: `=` converts units too (`=10 km mi`, `=72 f c`, `=1,5 saat
  dk`; length, weight, temperature, data, time), `@` lists open windows and
  goes to one, `#` finds a Settings page.
- **Notification rules per app** (Settings → Notifications → Apps):
  Normal, Silent (in the list, no popup, sound or unread count), Important
  (pops up even in Silent mode and quiet hours) or Hide (closed at once).
  The older muted list counts as Silent and moves over when you pick a rule.
- **Clipboard pins**: Ctrl+P (or the pin on a row) keeps a text at the top
  of the clipboard history; pins survive *clear all*.
- **Per-app volume** in the control center's Sound page.
- **Calendar events** from `.ics` files (`~/.local/share/sxmshell/
  calendars`, khal / vdirsyncer folders, Evolution): dots in the month, the
  picked day's list, and the next event within the hour in the island.
  Daily, weekly (with weekdays), monthly and yearly repeats, COUNT, UNTIL
  and skipped dates are understood; other rules show their first date only.
- **Health** (Settings → About): parts of the shell that did not load, and
  a system check (`sxmshell-doctor`, also linked into `~/.local/bin`) that
  lists missing programs, fonts, a second notification daemon or polkit
  agent, and a settings file that is not valid JSON. Problems first;
  nothing is changed.
- **Alt+Tab window switcher**: windows by last use with pictures (or app
  icons), opening on the previous one; Tab moves on, letting go of Alt
  goes there, Alt+Shift+Tab goes back, Q closes the picked window.
  Settings → Windows: which windows, pictures, workspace numbers.
- **Phone link** through KDE Connect: battery in the control center's
  Phone page, ring it, send files or the clipboard, ping. Settings → Phone.
- **Lyrics**: a `.lrc` next to the song, else lrclib.net (artist, title,
  album and length only; cached). The line being sung shows in the island
  and the media card. Settings → Music.
- **Timer and Pomodoro**: control center page and quick tile, `timer 10m`
  in the launcher, a ring next to the island's clock, a chime and a
  notification at the end; optional Do Not Disturb during work rounds.
  Settings → Clock.
- **Hot corners** and **touchpad gestures** (Settings → Windows); not while
  a window is fullscreen.
- **Window rules** (Settings → Windows): an app's windows open on a
  workspace (quietly), floating, pinned or see-through.
- **Accessibility** (Settings → Accessibility): magnifier (Super+= and
  Super+-), text size, high contrast, reduce motion (shell and windows).
- **Welcome screen** on the first start: language, look, layout, wallpaper
  and the keys to know. Settings → About opens it again.
- **Shell updates** from the git checkout (Settings → About): looks every
  12 hours, applies only a clean fast-forward.
- **Graphics driver card** (Settings → System; also a notification): says
  when the screens run on the firmware's fallback and why, e.g. kernel
  lockdown refusing an unsigned NVIDIA module, with the steps that keep
  lockdown on. The Displays page's "no driver" note links to it.

- **Default** in the wallpaper picker: SxMshell's own wallpaper (it also
  ends a live one).
- **Widget right-click menu.** Customize… opens the widget's settings in a
  panel beside it (changes show at once); also Style, Move and resize,
  Bring to front / Send to back, Duplicate, Also on the lock screen, and
  Remove behind a confirm.
- **Screen recording** (`wf-recorder`): a region or the focused screen,
  with the computer's sound if wanted, into `~/Videos/Recordings`. A red
  dot and the time in the bar; a click there, R in the screenshot bar or
  Super+Shift+R stops it.
- **Colour picker** (`hyprpicker`, Super+Shift+C): the hex goes to the
  clipboard; the last eight are kept as swatches in the screenshot bar.
- **Text from the screen** (`tesseract`, Turkish and English, Super+Shift+T):
  pick a region, its text is copied.
- **Keyboard layout in the bar** (TR / US…) with more than one layout; a
  click or Super+Alt+Space switches.
- **Stay awake** (Super+Shift+A): no dimming, lock or sleep; on by itself
  while a window is fullscreen.
- **Low battery**: a warning at 15 %, and at 5 % the computer sleeps (or
  hibernates) a minute later unless the charger goes in.
- **Settings search**: type in Settings to find any row on any page, in
  Turkish or English; picking one opens the page and lights the row up.
- **Focus sessions** can keep the bar quiet (workspaces, clock, recording
  and warnings only).
- **Profiles**: Game, Work and Presentation switch a few settings together
  and put them back when turned off.
- **VPN** in the control center: installed VPN programs are found and
  shown with their state (Mullvad, Proton VPN, NordVPN, Tailscale,
  Cloudflare WARP, ExpressVPN, Windscribe, PIA, IVPN), connected and
  disconnected from there; NetworkManager VPN and WireGuard connections
  too; VPN apps without a command line (Surfshark…) open from the list.
- **Game mode** (Super+Shift+G): performance power profile, Silent, no
  window animations, stays awake; on by itself while a game runs.
- **Snapshot before updating** with snapper or Timeshift (skipped when
  snap-pac already takes one).
- **Window animations**: Smooth, Snappy, Bouncy or Off for Hyprland
  (Settings → Appearance).
- **Dark/light by itself**: by sunrise and sunset at the weather location,
  or by how dark the wallpaper is.
- Bar sections `status` (stay awake, game mode, VPN, profile) and
  `keyboard`, added to the built-in layouts.
- **Shell sounds.** A short tick when the volume changes (one per run of
  changes, none while muted) and a bell once per login (a marker in
  `$XDG_RUNTIME_DIR` keeps shell restarts quiet). Both are original
  synthesized sounds (`assets/sounds/make.py`) played with `pw-play`, and
  both can be turned off in Settings → System → Sounds.
- **`sxm-sound-check`** for a silent speaker: starts PipeWire, WirePlumber
  and pipewire-pulse when they are down, turns on a sound card whose
  profile is off, offers the firmware packages when there is no real output
  (sof-firmware, alsa-firmware, alsa-ucm-conf), unmutes, moves an
  unplugged port to a plugged one, then plays a sound on each output and
  makes the one you hear the default. The installer links it into
  `~/.local/bin`; Settings → System → Sounds opens it in a terminal.
- **Hyprland Lua config.** Hyprland 0.57's `hyprland.lua` is supported: the
  installer links `sxmshell.lua` and adds `require("sxmshell")` instead of
  creating a `hyprland.conf` next to it, and the shell sends workspace,
  window and logout requests as Lua (`hl.dsp.focus({ workspace = 3 })`).
  Settings → Displays writes `sxmshell-monitors.lua` and blur goes into
  `sxmshell-theme.lua`, since a Lua config has no `hyprctl keyword`.
- **Hyprland in the shell's colours.** Window borders (a primary→accent
  gradient), inactive borders and corners follow the theme; Hyprland's own
  logo and anime wallpapers are off. kitty takes the theme's colours too.
  Both can be turned off in Settings → Appearance.
- **Default wallpaper.** At the first login the shell sets its own picture
  (`assets/wallpapers/sxm-default.jpg`); later logins bring back the last
  picture you set.
- **Window keys.** `Super+Q` closes the window, `Super+O` opens the
  overview, `Super+Enter` a terminal, `Super+F` fullscreen, `Super+T`
  floating. The installer comments out the example config's binds on
  those keys.
- **Terminal cat everywhere.** `sxm-cat --greet` prints a small cat; the
  installer adds it and the command reactions to fish (`conf.d`), and to
  an existing `~/.bashrc` / `~/.zshrc`.
- **Displays.** Drag screens on the map to arrange them (they snap against
  each other); pick the primary screen (0x0, workspace 1, X11 primary,
  where shell windows go when no screen has focus).

- **Wallpaper drawn by the shell.** The shell paints the wallpaper on each
  screen's background layer, so no swww/awww daemon is needed (swww and
  hyprpaper stay available in Settings → Appearance; `awww` is accepted).
- **Right-click menus.** The desktop has its own menu (wallpaper, terminal,
  widgets, displays, settings, lock), and tray apps' menus open in the
  shell's look with checks and submenus instead of the toolkit's.
- **Notification center.** The bar's bell opens it (now in every layout);
  resting the pointer on the clock or the idle island opens it without a
  click. Time, do not disturb, and the history grouped by app.
- **Screenshot editor.** `Super+Shift+S` and `Print` freeze the screen:
  drag a region, draw with pen, arrow, box, marker or text, `Ctrl+Z` to
  undo. `Ctrl+C` puts the edited region on the clipboard, `Ctrl+S` saves
  it. `Shift+Print` takes the whole screen.
- **Overview.** Drag windows onto another workspace (or the + tile);
  workspaces show their number big and faint. `Super+N` opens the first
  unused workspace, up to 10.
- **Terminal greeting.** The 3D cat turns once and stops face-on, with
  system info beside it (OS, kernel, uptime, WM, shell, terminal, CPU,
  memory, packages). kitty opens fish when fish is installed.
- **GTK apps in the theme.** Thunar and other GTK apps follow dark/light
  mode and take the accent (gtk.css imports `sxmshell-colors.css`).
- **Disks.** Settings → Disks lists the other drives, mounts them with
  udisks (the password box asks when needed) and can mount them at login.
  The installer adds udisks2, gvfs, ntfs-3g and exfatprogs.

- **Shortcuts in Settings.** Settings → Shortcuts lists every shell key:
  change one by pressing the new keys, turn it off, or add your own (run a
  command, go to or move to a workspace). They are written to
  `sxmshell-binds.lua` (or sent with `hyprctl --batch` for a classic
  config). `Super+M` moves the window to the other monitor and `Super+L`
  locks; the installer comments out the example config's `Super+M` exit.
  Right Ctrl works as AltGr (`lv3:switch`), so `@` is Right Ctrl+Q on a
  Turkish keyboard; it can be turned off.
- **SxMlock everywhere.** `loginctl lock-session` (and anything else that
  asks logind) locks with SxMlock, hypridle's `lock_cmd` is switched from
  hyprlock to SxMlock, and Settings → System can start the session locked.
- **Login screen.** With SDDM the installer adds an SxMshell theme in the
  shell's colours (clock, avatar, password, session and power buttons). It
  needs sudo and asks first; uninstall takes it away.
- **Widget panel.** In arrange mode "Add widget" opens a side panel instead
  of Settings: drag a widget onto the desktop (or click for a free spot),
  review and allow third-party ones, import from a repository. Settings →
  Widgets shows the built-ins as one "SxMshell Defaults" row.
- **Brightness per monitor** in Settings → Displays: external monitors over
  DDC/CI (ddcutil; the installer adds it and loads `i2c-dev`), the laptop
  panel through its backlight.
- **Cursor.** Bibata Modern, black on a dark theme and white on a light
  one (the installer adds it); another installed cursor theme and the size
  can be picked in Settings → Appearance. Applied to Hyprland, GTK and
  X11 apps.
- **Clock menu.** Resting on the bar's clock opens the time with seconds,
  the calendar and the weather (it used to open the notification center).
- **Workspace keys.** `Super+1`…`0` show that workspace on this monitor,
  empty or not (`Shift` sends the window there); `Super+Ctrl+←/→` and
  `Super+scroll` go to the previous / next one and open a new one past the
  last. `Super+N` and the overview's "+" have no workspace limit.
- **`Super+F` fits the window to the screen** (bar and gaps stay);
  `Ctrl+Super+F` is real fullscreen.
- **Middle-click scrolling** in Firefox and Zen (also as flatpaks): the
  installer sets `general.autoScroll` in each profile's `user.js`.

- **Processes** in the control center (`Ctrl+Shift+Esc`, or Processes
  under the system figures): the busiest processes by CPU or by memory,
  read only while the page is open. Your own processes can be ended: the
  first tap asks, the second sends a polite stop, and one still running a
  few seconds later can be forced. The pid is checked against its start
  time first, so a reused pid is never hit.
- **Quiet hours** (Settings → Notifications): Silent every day between
  two times, also past midnight. Only the start and the end act, so
  turning Silent off by hand in the night sticks, and Silent that was on
  before the start stays on after the end.
- **When idle** (Settings → System), instead of hypridle: lock, turn the
  screens off (back on with any input) and sleep after the minutes set
  there. Stay awake, game mode and video players hold them off; sleeping
  can be limited to battery. The page says when hypridle runs too.
- **Bluetooth batteries**: the level of headphones, mice and controllers
  in the bar's tooltip, the control center tile and the Bluetooth page; a
  device at 20% or less shows its level next to the bar icon, and a
  notification comes at 20% and at 10% (Settings → Notifications).
- Live wallpaper: **still picture in game mode** (Settings → Appearance,
  on by default), so the graphics card is the game's.
- Privacy indicator: a camera used through PipeWire (browsers, portals)
  now counts too.
- **Settings backups** (Settings → About → Settings backups): a copy of
  `config.json` once a day, the last 10, in `~/.config/sxmshell/backups`,
  plus **Back up now**. **Restore** (pressed twice) puts a copy back and
  copies the settings in use first, so a restore can be undone the same
  way.
- **Undo changes** in the Settings window: once a setting changed since
  the window opened, a button next to the page title (or Ctrl+Z) puts
  everything back as it was when it opened. Pressed twice, so a stray
  click undoes nothing.
- **SxM Cat widget**: the SxM cat as a desktop pet (Widgets → add → SxM
  Cat). It breathes, blinks and twitches an ear now and then, watches the
  pointer, purrs and hops when you click it (a meow every few clicks, or
  how many notifications wait), naps at night and on Do Not Disturb, gets
  tired on a low battery and bobs its head while music plays. Settings:
  a name, speech bubbles, the unread count in its eye, sleeping at night,
  accent color. It starts without a card (widget manifests can now ask
  for a starting style), and every move stops when animations are off or
  in game mode.
- **Reset page** in the Settings window: when anything on the page differs
  from the shell's defaults, a button next to the title puts the page's
  settings back (pressed twice; Undo changes takes it back). Your own
  things are never part of it: pinned apps, favourites, window rules,
  gestures, shortcuts, wallpapers, widgets and the phone you paired. The
  defaults come from `config/defaults.json`, written from `Config.qml` by
  `scripts/dev/config-defaults.py` (a test fails when it is out of date).

### Fixed

- Visualizers no longer stay at their last height when a song stops at
  once: a frame from cava that holds still for half a second, cava
  stopping, or no frames while nothing plays lets the bars fall to rest,
  and cava starts again if it stays stuck while sound plays.
- SxMcellar shows Windows programs the same machine at every start: Wine
  no longer lists the network adapters Docker, virtual machines and VPNs
  add and remove (an LD_PRELOAD shim, scripts/cellar/netshim.c), and
  drive C: keeps one serial number. FL Studio's unlock can fall back to
  its trial when these change. Wine's background is started again once,
  when nothing is open, if it began before the shim. Off with "Same
  machine at every start" in the cellar's settings.
- FL Studio's dropdown menus show again: the Hyprland rule that sent every
  untitled FL Studio window to SxMcellar's hidden workspace also caught
  the menus, and is gone. The big untitled panels (the white window) are
  put away instead the moment they open, from Hyprland's event socket,
  rather than after a few seconds; one that gets a title is brought back.
  The watcher also waits half a minute through FL Studio starting itself
  again after an unlock, and notes registration changes while it runs.
- SxMcellar's diagnostics, its logs and the bug report no longer show the
  token of a browser sign-in: a program's own link (FL Studio's
  `flstudio:` sign-in) is written with its scheme only, web links lose
  their query, and token=, code= and similar values are hidden. Link logs
  written before are cleaned on the next diagnostics, link or run.
- The unlock trail in the diagnostics also counts Image-Line's files in
  the cellar's user and program data (names and sizes only) and notes when
  a sign-in link arrives and whether FL Studio was open; the link scheme
  lines show the command that opens the link.
- SxMcellar no longer stops a program that is still closing when it is
  started again: a run that had a window and lost it is given up to a
  minute to finish (FL Studio writes its settings, folders and unlock on
  the way out), and is stopped only if it hangs. FL Studio's starts and
  quits also leave a line in the diagnostics with the number of its
  registration and settings values, short fingerprints of them and of what
  Wine shows of the machine (network adapters, drive letters, machine id),
  never the values themselves, so a report shows whether an unlock was lost
  or thrown away.
- Visualizers that stayed flat while sound played: cava now listens to the
  default output's monitor through pipewire-pulse first and PipeWire's own
  capture second, switches when sound plays but no levels come in, starts
  again if it stops, and follows a new default output (headphones, HDMI).
- The phone link sees a connected phone with today's KDE Connect, whose
  device lines end in "via <address>" after the state; a phone that
  KDE Connect lists as available shows even if its line cannot be read, a
  chosen phone that is offline gives way to the one that is connected, and
  a device list in progress is no longer cut off by the next D-Bus signal.
- The phone link shows a connected phone as connected on a Turkish (or any
  non-English) desktop: kdeconnect-cli translates the device state, so the
  shell now asks it for English and also trusts its list of available
  devices.
- The phone link starts KDE Connect's service with the shell (Hyprland runs
  no XDG autostart, so nothing else did) and says why no phone shows up:
  the service is off, port 1716 is held by another program, a VPN carries
  the connection, or a firewall is on, with the command that opens ports
  1714-1764 to copy (the shell never runs it). With nothing in the way it
  gives this computer's address to add on the phone. `sxmshell-doctor`
  checks the same. Settings → Phone → Start KDE Connect with the shell.
- SxMcellar: FL Studio's big empty white window (its hidden application
  window, which closes FL when closed) is moved to a special workspace a
  moment after it appears, while the program runs (Hyprland; Settings →
  Hide empty windows, on by default). Not yet tried on a real desktop.
- **SxMcellar: lsass.exe and Microsoft Edge Update showed as running
  programs**, and as they never quit, a component install waited for them
  forever. Windows services and updaters are background now: not counted
  as running, and stopped before winetricks runs.
- Windows programs (Wine, SxMcellar) open and close without Hyprland's
  animations, shadow and blur (`sxmshell.lua` / `sxmshell.conf`): FL
  Studio's fades and drag images left dark edges and ghosts. They stay
  tiled: floating, Wine sized FL Studio over the bar and the dock, and
  clicks still landed beside the pointer.
- SxMcellar: **clicks landed off the pointer in FL Studio**, further the
  more its window was resized (tiled or fitted to the screen). Hyprland
  does not always tell an X window the place and size it gave it, so Wine
  kept drawing for the size it had asked for. While a program runs, its
  windows' real place and size are now sent to Wine (as a window manager
  should) once they stay put; menus are left to Wine. Settings → Keep
  windows in step, on by default; what was sent is in the diagnostics.
  Not yet tried on a real desktop.
- SxMcellar: Edge WebView2 is told it runs on Windows 7 (only
  `msedgewebview2.exe`, set once when it is installed), for FL Studio's
  empty white panel window. Not yet tried on a real desktop.
- SxMcellar: Edge WebView2 (FL Studio's FL Cloud and sound panels) starts
  with `--no-sandbox --disable-gpu`, which under Wine otherwise left an
  empty white window. A cellar's own
  `WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS` still wins.

- Widgets: **Arrange** works again when Show widgets is off: it turns them
  on and opens arrange mode (before, the editor stayed away and the button
  seemed to do nothing). The Presentation profile now hides the widgets
  for as long as it runs without switching Show widgets off, so a restart
  during a presentation can no longer leave them off for good.
- Cat Island while music plays: the clock stays in sight beside the
  levels, a click opens the player (now with the clock) instead of the
  play button sitting under the pointer, and the island keeps between the
  bar's side groups instead of lying over them.
- **SxMcellar: FL Studio stopped at "ValueError: embedded null byte".**
  Its Start menu shortcut carries a stray NUL character in a string, and
  a NUL in an argument stops Python from starting a program. Shortcuts,
  registry strings, arguments and the environment are now read up to the
  first NUL, the way Windows reads them, and an unexpected error names the
  line it came from.
- SxMcellar: Windows components (tahoma, corefonts…) no longer hang.
  winetricks waits for every Wine program in the prefix, so a running or
  hung program kept it going forever: the Components page now says what
  runs and offers Stop, installs go one at a time, the sidebar shows what
  winetricks is doing (downloading, unpacking, its installer) and has a
  Stop button. A registry snapshot is taken before each one.
- SxMcellar: registry edits show at once while a program runs. Wine keeps
  them in memory and writes its file up to 30 seconds later, so the editor
  showed the old value; it now reads them as Wine has them.
- SxMcellar: starting a program whose earlier run still hangs without a
  window (FL Studio allows one copy, so the new start went to the hung one
  and nothing opened) stops the old one first.
- SxMcellar: "Running" in the cellar list follows what runs now, and a
  Wine window is recognised by its class too, not only by its process id.
- **SxMcellar: FL Studio started but never showed a window.** Cellars were
  made with Wine's browser engine (Gecko) and .NET (Mono) turned off, so
  programs with an embedded page stopped at an error while their process
  kept running. Both are on now (Settings → Browser engine and .NET), and
  an older cellar gets them once, at its next run. A program that runs
  without a window for 20 seconds is marked "no window", and its log says
  why.
- **`install.sh --update` on a branch with no upstream** (one switched to
  from `FETCH_HEAD`) stopped at `git pull`. It now tracks `origin/<branch>`
  when origin has that branch, or skips the pull and finishes the update.
- **Connecting to Wi-Fi.** A click on a network while the page was still
  scanning (it scans as it opens) was silently dropped, and the scan then
  cleared the "connecting" state. Every nmcli action now waits its turn in
  one queue. A network that asks for a password (a new one, or a saved one
  whose password changed) opens the password field with an error that says
  so; a new password for a saved network goes into that profile instead of
  making a second one; when nmcli leaves a profile without a security type
  (a NetworkManager bug), it is made again by hand and tried once more.
  Errors are in plain words, and a refused scan is no longer shown as one.
- **Connecting to Bluetooth devices.** Pairing a new device stopped at
  "paired": nothing connected it and it was not trusted, so it never came
  back by itself. Now a paired device is trusted and connected; a device
  that does not pair (it wants a code) or does not connect says so, with
  what to do. Turning Bluetooth on when rfkill blocks it unblocks it first,
  turning it on from the Bluetooth page starts looking for devices, and
  with no adapter the page says to check the bluetooth service.
  `sxmshell-doctor` checks NetworkManager, the bluetooth service and rfkill.
- **A broken `config.json`** (a typo while editing it by hand) is no longer
  overwritten by the next change: it is kept as
  `config.json.broken-<date>`, the last good copy (`config.json.bak`,
  taken after every good read) comes back, and a notification says so.
  Nothing is written while it is being put right. The file now carries a
  `schema` number, so an older SxMshell leaves a newer file's settings
  alone.
- **Screens on trial** (Settings → Displays, Lua config): the file from
  before the change waits as `.revert` until you press Keep; if the shell
  stops or the computer restarts first, the next start puts it back, so a
  mode the screen cannot show never sticks.
- **One popup at a time** however it is opened (a key, IPC, a module):
  opening one closes the other.

- **The wallpaper was gone after a restart** with a live wallpaper: the
  player was only started if the settings and the screens were already
  there when the service came up, and the shell's picture was hidden as
  soon as a live wallpaper was chosen, so nothing showed. It now starts
  once both are there (and when the setting changes later), and the
  picture (the item's still) stays drawn under the player.
- **Settings → Displays when the graphics driver did not load** (after a
  kernel or driver update the only screen is "Unknown-1" at 1024x768):
  the page says so and applies or saves nothing, so the real screens'
  settings in `sxmshell-monitors.lua` are not overwritten.
- **Recording never asked for the area**: `slurp`, run by the shell, did
  not show. The shell now draws its own picker (drag an area, click for the
  whole screen, Esc cancels) and passes the area to `record.sh` (`area`
  mode).
- **No right-click menu on a live wallpaper**: the player lies above the
  shell's background and took the clicks. A see-through window above the
  wallpapers (below the desktop widgets) catches the right-click, whatever
  draws the wallpaper.

- **The wallpaper picker missed the pictures and videos folders when they
  have other names** (Resimler, Videolar…): they are read from
  `~/.config/user-dirs.dirs` and listed beside the chosen folders.
  Recordings and screenshots also go there by default
  (Videolar/Recordings, Resimler/Screenshots).
- **Wallpaper Engine subscriptions were only looked for in one Steam
  folder.** Every Steam library is searched now: native, `~/.steam`,
  Flatpak Steam and the other libraries in `libraryfolders.vdf`.
- **The music player in the island stayed open** after a click expanded
  it: it now folds back half a second after the pointer leaves.
- **Recording said nothing until it ran**, so a key that seemed to do
  nothing could not be told from a cancelled pick. The key now says at
  once "Pick the area to record" (Esc cancels), and a cancelled pick says
  so. `record.sh` runs through `sh` like the other scripts.
- **Recording a region with an odd width or height never started**: the
  H.264 encoder refuses odd sizes, so the region is rounded down to even.
  What `wf-recorder` says now goes to `~/.cache/sxmshell/record.log`, and
  a failed recording says why (it used to say "saved" after 2 seconds).
- **Settings → Shortcuts → New shortcut**: the controls did not fit beside
  the label and covered it. They are on their own line now; the empty key
  box says "Pick keys" (not "Off", which looked disabled), and Add says
  what is missing instead of doing nothing.
- **Game mode was always on**, so profiles seemed not to switch (and
  notifications stayed silent, animations off): the game check's
  `pgrep -f` found its own command line. The patterns are bracketed now
  (`[s]teamapps/common/`); `tests/tools_test.py` runs the real check.
- **Screen recording showed "recording" while the region was still being
  picked and did not stop on click.** `record.sh` now says `#recording`
  once `wf-recorder` runs, and stop sends SIGINT to `wf-recorder` itself
  (a shell's background child ignores it). With two screens the screen to
  record is picked by click; a sound device `wf-recorder` cannot open no
  longer ends the recording (it goes on without sound, and says so).
- **Fewer buttons in the control center**: one row (Silent, Focus, Night,
  Dark, Awake, power). Recording, colour and text stay in the screenshot
  bar (Super+Shift+S) and on their keys. Profile opens a page to pick
  None, Game, Work or Presentation.
- The dock stayed on the first screen after another one was made primary.
- On a real desktop every part of the shell failed with "module
  qs.components is not installed": Quickshell only builds modules for
  folders reached through `import qs.…` lines, and the shell's parts are
  loaded by URL. `ScanRoots.qml` imports them all; `tests/qs_scan_test.py`
  mirrors Quickshell's scanner.
- Most apps showed a magenta "missing" icon: Quickshell reads its icon
  theme only from `QS_ICON_THEME`. `scripts/start.sh` (used by the
  autostart and the installer) sets it to your icon theme, or Papirus-Dark.
  An app with no icon gets its first letter on a tile.
- Flatpak apps (Zen…) were missing from the launcher when the session did
  not list flatpak's folders; `start.sh` adds them to `XDG_DATA_DIRS`.
- Settings and the other popups followed focus to another monitor; they
  stay where they opened. The settings sidebar has rounded corners.
- Widget edit mode blurred the whole screen, widgets included.
- Overview: "+" adds a workspace and keeps the overview open; 5 workspaces
  by default (an untouched 6 becomes 5); a dragged window moves with one
  Hyprland call by address, so the wrong window no longer moves.
- After an upgrade the same packages stayed listed: the list is checked
  again when the upgrade terminal closes (and the "press a key" pause now
  works).
- Disks: a btrfs system disk mounted at subvolumes (`/var/log`…) was
  listed as a data disk. "Open" is "Aç" in Turkish.
- Dropdowns in Settings open over the page instead of stretching the row.
- Right-click menus closed late and then vanished; they now close on the
  press with a short fade, and a right click elsewhere moves the menu there.
- Notification center: do not disturb is an icon button in the header.
- A panel opened by hover closed after a moment even with the pointer on
  it; it now stays until the pointer moves away.
- A right-click menu moved to another right click comes in with its
  animation instead of jumping there.
- The installer commented out every `$mainMod` bind on a key SxMshell
  uses, including ones you wrote yourself. It now touches only the exact
  binds of Hyprland's example config and lists your own instead.
- CI failed on every preview state: two PNG fixtures (the profile photo and
  a clipboard picture) were never committed because `.gitignore` drops
  `*.png`.
- `bootstrap.sh` and the docs described the repository as private.
- INSTALL.md named a `--link` option that does not exist.
- A live wallpaper stop or switch that came right after a start could
  miss the new player and leave it running, because the player had not
  replaced the launching shell yet. `live-wallpaper.sh` now waits for it.
- **Settings: buttons line up.** Buttons, fields, switches and labels side
  by side in a row now sit on one centre line (a plain row hung the
  smaller ones from the top). Buttons and messages that sat loose against
  a card's edge (Zoom out completely, Check again, Find my phone, Add a
  gesture, Add a rule, the update log, the disk messages) are padded like
  the rows. Gesture and window-rule lines start on the labels' edge, their
  dropdowns keep their width and the Floating / Pinned chips sit on one
  line with them. When a row's buttons leave its label no room (long
  Turkish words), they move under the label. A unit test keeps the pages
  to these rules.
- **SxM identity drips look like paint.** With the identity on Full, the red
  drips were straight bars with a ball on the end and every notification in
  the list had its own, over the titles. Now each drip pools along the edge,
  narrows and ends in a teardrop with a wet shine, runs down when the panel
  opens and now and then swells a little (both follow the motion settings);
  they are shorter, so they hang in the panel's top padding. Notifications
  drip only as popups, with smaller drips. The loading drip (Wi-Fi, apps
  starting) uses the same shape.
- **Visualizer widget stays sharp when resized.** Making it bigger stretched
  its bars, quiet bars turned into big squares and dots grew huge. Now a
  wider widget gets more bars of the same size (new setting **Bars follow
  the size**, on by default; turn it off to set the number yourself), bars
  sit on whole pixels so their edges stay crisp, and quiet bars and dots
  keep a small size. The bar and Cat Island visualizers get the sharper
  drawing too.

### Changed

- **`install.sh --uninstall` takes away everything it added**: also the
  commands in `~/.local/bin` that point into the shell (another command of
  the same name stays) and hypridle's lock command (back to hyprlock). It
  leaves `/etc/modules-load.d/i2c-dev.conf` and says so.
- **Writes into Hyprland go through one queue** (`Compositor.applyConfig`):
  theme, keys and window extras that change together are written at once
  and Hyprland reloads once, only when a file really changed (a classic
  config gets one `hyprctl --batch`). A write never cuts off the one
  before it.
- `scripts/install.sh --update` (and the shell's own update) links new
  commands in `~/.local/bin`; `--links` does only that.

- **Helpers start again by themselves** when they stop: NetworkManager's
  event monitor, the phone's D-Bus monitor and `nvidia-smi`, waiting 1 s,
  2 s, 4 s ... (at most a minute or five) and back to 1 s after a run of
  30 s, so a restarted service or a crashed tool no longer leaves a
  section frozen until the next login.
- **Hyprland reloads and screens plugged in or out**: after `hyprctl
  reload` the shortcuts, gestures, window rules and the shell's look are
  sent to Hyprland again (classic `hyprland.conf`), and after a screen
  comes or goes the brightness controls and Settings → Displays read the
  screens again.
- **Maintenance fixes ask for a fixed step, not a root shell**: with the
  shell's password box, removing orphans and cleaning the cache run
  `scripts/sxm-maint.sh orphans|cache` through pkexec. The installer puts
  a root-owned copy in `/usr/lib/sxmshell` with its own polkit action, so
  the password box says what it is for.
- **Shell updates never ask and run no hooks**: the update check and the
  fast-forward run with git and ssh prompts off and the checkout's hooks
  switched off.
- **Settings → Displays says why** an external monitor's brightness can't
  be set: ddcutil missing, the `i2c-dev` module not loaded, or no access
  to `/dev/i2c-*`.
- **Wallpapers take full paths only** (`~/…` and `file://` are turned
  into one): a picture name can no longer reach swww, hyprpaper or
  ImageMagick as an option.
- **Less work while idle**: game mode follows Hyprland's window events
  instead of looking every 5 s; VPNs follow NetworkManager's events
  (a slow look every 2 minutes, every 5 s only while the page is open);
  the phone follows KDE Connect over D-Bus; the camera is only looked for
  while a `/dev/video*` device exists; the GPU is sampled only while the
  bar shows it or the control center is open; the desktop visualizer runs
  `cava` only while music plays. `scripts/dev/idle-spawns.py` counts what
  a running shell starts per minute.
- **Faster start**: Settings, the calendar, clipboard history, the
  wallpaper picker, updates, the overview and the welcome screen are built
  the first time they open and dropped a minute after they close.
- **Shell motion** (Settings → Appearance → Motion and character): Off,
  Calm, Standard (default) or Lively. Every panel and popup (control
  center, launcher, calendar, notification center, power menu, clipboard,
  wallpaper picker) now comes and goes the same way: it slides a little
  from where it opens and decelerates in, and leaves quicker, accelerating
  away; Lively adds a small spring. Reduce motion turns it off, and on
  battery (with Save power on) it stays calm.
- Buttons, chips and tiles give a little when pressed; notifications slide
  out when closed or when they time out, and a group in the history folds
  open and shut smoothly; launcher and clipboard rows come in one after
  another; the workspace line stretches as it moves to the next workspace.
- Endless animations (the busy spinner, the recording dot, the drip
  loader) stop while the screen is locked or off and in game mode.
- **One visual system**: sizes of buttons and icons and every font size
  come from the theme (three button sizes, three icon sizes, a named type
  scale), borders follow High contrast everywhere, and the settings parts
  (choice, dropdown, field, number slider, text button) and the new search
  box are shared components used by Settings, the clipboard and Welcome.
- **Keyboard and screen readers**: buttons, chips, tiles, switches and
  choices take Tab focus with a visible ring, answer Space and Enter
  (choices also the arrow keys), and carry names and roles for screen
  readers; switches light up on hover like the other controls.
- The lock screen date and the calendar's month and weekday names follow
  the shell's language.
- **Font check**: Welcome and Settings → About say when the Material
  Symbols or Inter fonts are missing (icons would show as words) and which
  package brings them.
- The identity's Subtle level draws a thin drip line along the top of the
  control center, launcher, calendar and notification center (Full keeps
  the bold drips); the glass edge light now also shows on the Cat Island,
  the power menu and the Alt+Tab switcher.
- A unit test fails when a string in the shell has no Turkish entry.
- **Memory profile** (Settings → System → Performance and memory): Fast
  keeps the control center, launcher and the rarer windows built; Balanced
  (default) builds the control center and launcher ahead but drops closed
  windows after a minute; Lowest builds everything only when it opens and
  drops it 10 s after it closes. How long closed windows stay can also be
  set by hand. The page shows how much memory the shell uses (PSS, from
  `/proc`) and Free memory drops every closed window at once.
- **Rests while you are away**: with the screen locked or the screens off
  (Settings → System → Pause while away, on by default) the system figures,
  GPU sampling, the audio visualizer, the cat's blinking and the weather
  stop, and a live wallpaper pauses while the screens are off.
- **Battery saver** (on by default, laptops only): on battery the system
  figures and GPU are sampled half as often and shadows are lighter.
- Cover art and notification pictures are decoded at the size they are
  shown, not at full size.
- `scripts/dev/shell-mem.py` samples the running shell's memory (RSS and
  PSS) and prints the lowest, average and highest, optionally to a CSV.
- Settings are written to `config.json` once per burst of changes
  (300 ms) instead of on every change, e.g. while dragging a slider.
- SxMshell is licensed under the GNU GPL v3.0 (`LICENSE`); until now the
  repository had no licence.
- Installer: `python` and `cava` are installed; ddcutil, cava, recording,
  OCR, ImageMagick and disk tools are optional extras, asked about and
  installed on their own so one failure doesn't stop the rest; Quickshell
  older than 0.2 is named after the install.
- The version lives in `VERSION`; a test checks it against
  `services/Widgets.qml` and CHANGELOG.md. CONTRIBUTING.md describes a
  release.
- `scripts/lint.sh` runs shellcheck and every Python test (`--quick` skips
  the QML checks). CI runs it with shellcheck and Lua required, plus the
  SDDM theme test; it has read-only permissions and cancels a superseded
  run.
- The terminal greeting's cat keeps turning until the first command (fish),
  beside fuller system info: host, display, GPU, theme, icons, font, swap,
  disk, locale, flatpak packages and the terminal's colours.

## 0.2.0 (2026-12-10)

### Added

- **Password box (polkit).** The shell is the session's polkit agent: one
  box for pkexec, package managers, disk mounts and system settings. The
  typed password goes straight to polkit and the field is emptied at once.
  You can pick who authenticates when polkit offers several identities;
  well-known actions read in words and Details shows the action id.
  Settings → System → "Ask for the password" sends Maintenance's commands
  through it instead of a terminal.
- **More widgets and card styles.** Calendar, notes, battery and an audio
  visualizer (cava, which runs only while one is on screen); card, glass
  and bare styles with an opacity per widget.
- **Install widgets from a repository.** Settings → Widgets → Get widgets
  takes `https://…` or `owner/repo`: a shallow clone with no hooks or
  submodules, one widget or a collection, built-in names reserved. Nothing
  runs until you review and allow it; Update and Delete per widget.
- **Lock screen widgets.** Built-in widgets only, in six slots, each with
  its own style and settings (the same form as on the desktop).
- **Glass material.** See-through panels with a rim and a top light;
  optionally sets Hyprland's blur to match.
- **Audio visualizer in the bar and Cat Island.** Off, while playing or
  always (Settings → Layout); next to the track in the island.
- **Live wallpapers.** Videos (mpvpaper) and Wallpaper Engine items from
  Steam's workshop folder (scenes and web items with linux-wallpaperengine).
  One item on every screen or a different one per screen, video
  thumbnails, colours from the item's preview, settings that apply at
  once, and an optional still picture on battery.
- **A picture per workspace.** Each workspace can have its own wallpaper,
  swapped on that screen as you switch.
- **Theme files.** Save the look (colours, mode, material, shape, fonts;
  not the wallpaper) as one JSON file and open one back, with Undo.
- **Terminal cat.** `sxm-cat` draws the mascot in the terminal (idle or a
  3D spin) in the shell's colours, and can react to your commands: sad
  ears on a failure, a happy squint after a long one
  (`eval "$(sxm-cat --hook zsh)"`, also bash and fish).

### Changed

- The live wallpaper player is remembered even when it fails to start; the
  error shows in the picker and it is tried again at the next login.
- `scripts/wallpaper.sh` takes the screens to set as a fourth argument.

## 0.1.0

The first public shape of SxMshell: the cat mascot and Cat Island layout,
the quieter "unslopped" look, SxMsettings, SxMlock, calendar and weather,
colours from the wallpaper and other tools, frame and dock-centric
layouts, profile photo, clipboard history, screenshots, the wallpaper
picker, notifications with groups and inline reply, power menu, update
list with Arch news, maintenance, launcher prefixes, workspace overview,
display settings, the standalone OSD, focus sessions, privacy indicators,
per-screen layouts, the Turkish interface and SxMwidgets.

## Not yet tried on a real desktop

- SxMcellar's backend was tested against Wine 9 in a container (prefixes,
  programs, launcher entries, drives, registry, snapshots) and its window in
  the preview harness; an FL Studio install, WineASIO, zenity's file chooser
  and the window on Hyprland still need a run on a real desktop.
- linux-wallpaperengine's options (`--screen-root`, `--bg`, `--fps`,
  `--silent`, `--no-fullscreen-pause`) were written from its documentation.
- The polkit box needs a Quickshell built with `Quickshell.Services.Polkit`.
- mpvpaper, cava, ffmpegthumbnailer and Hyprland's blur were exercised with
  stand-ins only.
- With a Lua config, moving a window from the overview focuses it and then
  runs `hl.dsp.window.move({ workspace = N })`; Hyprland's Lua API has no
  documented way to move another window silently, so the view may follow.
- The SDDM theme was checked with PySide6 stand-ins for SDDM's objects,
  logind lock signals with canned `gdbus monitor` lines, and ddcutil with
  canned output.
- Tray menus are read with `QsMenuOpener`; menus that only build their
  entries when shown (some Electron apps) may come up empty the first time.
- Touchpad gestures and window rules use `hl.gesture` and `hl.window_rule`
  in the Lua config and `gesture` / `windowrulev2` in a classic one; the
  Lua names were not checked against Hyprland's wiki. When they are missing
  the shell's single "skipped" notification says so and nothing else breaks.
- Alt+Tab pictures need Hyprland's toplevel export; without it the switcher
  shows app icons. Letting go of Alt relies on a release bind (`ALT + ALT_L`).
- KDE Connect was exercised with canned `kdeconnect-cli` output.
- Calendar events were read from hand-written `.ics` text; files exported by
  Google, Nextcloud or Thunderbird may carry repeat rules the shell only
  shows once (BYMONTHDAY, BYSETPOS). Times with a TZID are read as local
  time.
- The per-app mixer was tried with stand-in PipeWire stream nodes; the real
  `application.name` property is what names a row.
