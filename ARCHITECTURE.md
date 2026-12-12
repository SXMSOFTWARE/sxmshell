# Architecture

SxMshell is a Quickshell configuration organized like an application: small
single-purpose QML files, a clear dependency direction, and isolation between
modules so one failure never takes down the desktop.

```
shell.qml               entry point (ShellRoot) → Main
Main.qml                composition root: instantiates every module via SafeModule
config/   Config        ~/.config/sxmshell/config.json ⇄ JsonAdapter (live reload + write-back)
themes/   Theme         color roles, shape, spacing, typography, motion
          ColorUtils.js color engine (pure JS, unit-tested)
          Presets.js    seed palettes
          Import.js     matugen / pywal / base16 / swww / hyprpaper parsers
core/     ShellState    runtime UI state (which popup is open, locked)
          LayoutManager active layout (layouts/*.json + config overrides)
          Moments.js    pure rules: cat moods, peeks, badge, island state priority
          Arch.js       checkupdates / AUR output and system probe parsing
          Calendar.js   month grids and ISO weeks;  Weather.js  open-meteo parsing
          AppState      persistent history (~/.local/state/sxmshell/state.json)
          Registry      bar section id → file
          SafeModule    error-isolating module loader
          Ipc           IpcHandler + Hyprland GlobalShortcut targets
          Paths, Utils.js, CompositorSync
integrations/ Compositor   compositor abstraction (Hyprland backend today)
services/ SystemUsage, Gpu, Audio, Network, Power, Brightness, NightLight,
          Media, Notifications, Session, Apps, Time, Osd,
          SystemInfo (kernel, host, packages), Updates (pacman + AUR),
          Weather (open-meteo via curl), ThemeImport (matugen, pywal, base16),
          CatMoments  (turns events into cat moments: peek, twitch, blink)
          bluetooth/BluetoothStatus   (own module, see "Isolation")
components/  StyledText, Icon, IconButton, StateLayer, ToggleTile, ToggleChip,
             StyledSlider, Switch, Keycap, Hairline, Card, MiniBar, CircularGauge,
             Elevation, Tooltip, OverlayWindow, FocusRing, SearchBox,
             Choice, Dropdown, Field, NumberSlider, TextButton (shared controls;
             sizes and fonts only from Theme.size / Theme.font)
             mascot/   Mascot + CatPaths.js (the cat's vector geometry, also the logo)
             icons/    CatIcon, IdentityIcon, CatIcons.js (16-glyph cat icon set)
             identity/ DripEdge, DripLoader, InkReveal
layouts/  catisland, islands, minimal, classic (.json), Layouts.js (merge / validate)
modules/  bar/ dock/ controlcenter/ launcher/ notifications/   UI modules
          island/ (Cat Island)  mascot/ (notification peek)
          settings/ (SxMsettings: parts/ rows and sections + pages/)  calendar/  lock/ (SxMlock)
          widgets/                                             planned
plugins/  widget.schema.json   widget manifest format
scripts/  install, lint, hardware detection helpers
tests/    unit.test.js (Node), preview/ (PySide6 + stub Quickshell)
```

## Dependency direction

```
modules  →  components  →  themes  →  config
   │                         ▲
   └──────→  services  ──────┘
             integrations
```

- **Modules** (UI) may use everything below them, never each other directly.
  Cross-module communication goes through `ShellState` (e.g. the bar's
  launcher button sets `ShellState.launcherOpen`).
- **Services** expose system state as plain properties and functions, with no UI
  and no theme. They are singletons, so every consumer shares one data source and
  one poller.
- **Components** know the theme but not the system.
- **Config** knows nothing about anything else.

Imports use Quickshell's `qs.<path>` module system (`import qs.services`), so files
can move without fixing relative paths.

## Isolation and failure handling

A Linux desktop has to keep working on machines without Bluetooth, a battery, a
backlight, an NVIDIA GPU or even some Quickshell modules.

1. **Top-level modules** are created by `core/SafeModule.qml` with
   `Qt.createComponent`. A compile error in, say, the dock is logged and skipped.
   A module marked `lazy` is built the first time its `wanted` turns true and
   dropped `keepMs` (60 s) after it turns false; its window opens through
   `OverlayWindow.want`, so `onOpenChanged` still fires on the first open.
2. **Bar sections** are loaded by URL through `Loader`s (see `Registry`). A failing
   section collapses to zero width.
3. **Services with optional QML modules** live in their own QML module. QML
   compiles every type in an imported module, so one singleton that imports a
   missing module (e.g. `Quickshell.Bluetooth`) would break *every* file importing
   `qs.services`. That is why Bluetooth lives in `qs.services.bluetooth` and is only
   imported by Loader-loaded files.
4. **Long-running helpers** (`nmcli monitor`, `gdbus monitor`, `nvidia-smi
   -lms`) are watched by `core/KeepRunning.qml`: when one exits it is started
   again after 1 s, 2 s, 4 s ... up to `maxDelay`, and the wait goes back to
   1 s after a run of 30 s (`core/Backoff.js`).
5. **Hyprland reloads and hotplug**: `Compositor` turns `configreloaded` into
   `configReloaded()` and `monitoradded` / `monitorremoved` into one
   `monitorsChanged()` after things settle (1.5 s); what the shell sent to
   Hyprland is sent again, and screen lists are read again.
6. **Optional Wayland protocols**: `modules/idle/IdleActions.qml` uses
   `IdleMonitor` (ext-idle-notify) and is a lazy SafeModule, built only
   while Settings → System → When idle is on.
7. **Missing hardware** is reported by the service (`Power.hasBattery`,
   `Brightness.available`, `Gpu.available`, ...) and the UI hides itself.
8. **What failed is shown**: SafeModule reports a module that did not load
   to `services/Health.qml`, which Settings → About → Health lists together
   with `scripts/sxmshell-doctor.sh --plain` (one `level<TAB>check<TAB>detail`
   line per check, parsed by `core/Doctor.js`).
   Its Bug report button runs `scripts/sxm-report.py`, which puts those
   checks and the shell, SxMcellar, Hyprland and journal logs in one file
   with secrets and personal names masked, and copies it; nothing is sent.
9. **config.json** is checked as read (`core/ConfigCheck.js`). A broken file
   is copied to `config.json.broken-<time>` and replaced by `config.json.bak`
   (copied after every good read, 30 s after the last change), or, if there
   is none or it failed too, by the settings in use; nothing is written
   while that runs. `schema` says which layout wrote the file.
10. **Screens on trial**: Settings → Displays keeps the monitors file from
   before a change as `.revert` until Keep; `scripts/start.sh` puts it back
   when the shell stopped before that.

Sections hide with a `shown` property, not `visible`: an item's effective
visibility depends on its parents, so binding a parent to a child's `visible`
deadlocks at `false`.

## Performance

- **Event-driven first**: PipeWire, UPower, MPRIS, tray, Bluetooth, Hyprland and
  notifications are all signal-driven through Quickshell. The clock uses
  `SystemClock` at minute precision (seconds only if enabled).
- **Network** runs one long-lived `nmcli monitor` and refreshes (debounced) only
  when it reports a change; a 30 s timer refreshes signal strength while on Wi-Fi.
- **CPU / RAM / temperature**: one timer (default 2 s) reads `/proc` and `/sys` in
  process with `FileView`; no processes are spawned.
- **GPU**: NVIDIA uses a single streaming `nvidia-smi -lms` process instead of
  spawning one per sample; AMD / Intel read sysfs. Like `cava` and the process
  list (`scripts/sxm-top.py`), it runs only while something on screen holds it
  (`acquire()` / `release()`).
- **No idle polling** where an event exists: game mode follows Hyprland's
  `openwindow` / `closewindow`, VPNs follow `Network.nmEvent`, the phone follows
  `gdbus monitor` on KDE Connect; the camera scan runs only while `/dev/video*`
  exists. `python3 scripts/dev/idle-spawns.py` counts processes started per
  minute by a running shell, to catch new polling.
- **Config writes** are debounced (300 ms) and flushed on exit.
- Popups (launcher, control center) only exist while open (`OverlayWindow` unmaps
  after the close animation; the control center's pages are loaded on demand).

## Theme engine

`Theme.roles` is computed by `ColorUtils.generate(preset, overrides, dark)`: seed
colours become Material 3 roles (primary / onPrimary / containers / surfaces /
outlines ...). Tones are adjusted until text meets WCAG contrast targets, and
`tests/unit.test.js` asserts that for every preset in both modes.

`Theme.colors` is a plain JS object, not a `QtObject`: a QML property named
`onSurface` next to one named `surface` is parsed as a change handler and silently
reads as black.

## Compositor backends

`integrations/Compositor.qml` is the only file that talks to Hyprland. Windows come
from `ToplevelManager` (wlr-foreign-toplevel, compositor-neutral). Workspaces,
focused screen and logout are Hyprland-specific. To add a backend, branch on a
detection property (like `isHyprland`) and implement the same functions.

Everything the shell writes into Hyprland's config goes through
`Compositor.applyConfig(key, file, lua, batch, done)` (`core/HyprWrite.js`):
jobs that arrive within 80 ms are written together, a newer job with the same
key replaces a queued one, a Lua config reloads once and only when a file
changed, a classic config gets one `hyprctl --batch`, and a write never stops
the one still running.

## Layer-shell surfaces

| Namespace | Layer | Notes |
|---|---|---|
| `sxmshell-bar` | top | exclusive zone = bar height + gap |
| `sxmshell-dock` | top | input mask limited to the dock; exclusive unless auto-hide |
| `sxmshell-launcher` | overlay | full-screen, exclusive keyboard focus |
| `sxmshell-controlcenter` | overlay | full-screen, on-demand keyboard focus |
| `sxmshell-notifications` | overlay | only mapped while popups exist (layouts with popups) |
| `sxmshell-island` | top | ignores exclusive zones; input mask = the island |
| `sxmshell-mascot-peek` | overlay | only mapped while the cat peeks |

## Testing

- `node tests/unit.test.js`: color engine (contrast, ordering, overrides) and helpers.
- `python3 tests/preview/run.py`: loads the real shell against **stub Quickshell
  modules** (`tests/preview/stubs`) in PySide6, composites all layer windows on a
  fake desktop, saves a screenshot and fails on any QML warning. It catches compile
  errors, broken imports and binding errors without a Wayland session. It does
  not test real system integration; that needs a real Hyprland session.
- `tests/preview/states/*.qml`: named scenarios (`--state peek`, `burst`,
  `island-media`, `layoutswitch`, `speed0`, ...). Each can drive the stubs (send a
  notification, change the volume) and check results; a failed check is a QML
  warning, so it fails the run. `tests/preview/all-states.sh` runs them all.
- `--idle-frames N` counts frames drawn by a settled desktop over 3 s; the `idle`
  state with `configs/quiet.json` must stay under 20 (the cat adds no redraws).
- `SXM_TIME_SCALE=4` slows every animation and timer 4x (used to record the promo
  video: `tests/preview/promo/promo.py`).
- `scripts/lint.sh` runs all of the above.
