# Architecture

SxMshell is a Quickshell configuration organised like an application: small
single-purpose QML files, a clear dependency direction, and isolation between
modules so one failure never takes down the desktop.

```
shell.qml               entry point (ShellRoot) → Main
Main.qml                composition root: instantiates every module via SafeModule
config/   Config        ~/.config/sxmshell/config.json ⇄ JsonAdapter (live reload + write-back)
themes/   Theme         colour roles, shape, spacing, typography, motion
          ColorUtils.js colour engine (pure JS, unit-tested)
          Presets.js    seed palettes
core/     ShellState    runtime UI state (which popup is open)
          AppState      persistent history (~/.local/state/sxmshell/state.json)
          Registry      bar section id → file
          SafeModule    error-isolating module loader
          Ipc           IpcHandler + Hyprland GlobalShortcut targets
          Paths, Utils.js, CompositorSync
integrations/ Compositor   compositor abstraction (Hyprland backend today)
services/ SystemUsage, Gpu, Audio, Network, Power, Brightness, NightLight,
          Media, Notifications, Session, Apps, Time
          bluetooth/BluetoothStatus   (own module, see "Isolation")
components/  StyledText, Icon, IconButton, StateLayer, ToggleTile, StyledSlider,
             Card, MiniBar, CircularGauge, Elevation, Tooltip, OverlayWindow
modules/  bar/ dock/ controlcenter/ launcher/ notifications/   UI modules
          widgets/ lock/                                       planned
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
2. **Bar sections** are loaded by URL through `Loader`s (see `Registry`). A failing
   section collapses to zero width.
3. **Services with optional QML modules** live in their own QML module. QML
   compiles every type in an imported module, so one singleton that imports a
   missing module (e.g. `Quickshell.Bluetooth`) would break *every* file importing
   `qs.services`. That is why Bluetooth lives in `qs.services.bluetooth` and is only
   imported by Loader-loaded files.
4. **Missing hardware** is reported by the service (`Power.hasBattery`,
   `Brightness.available`, `Gpu.available`, ...) and the UI hides itself.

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
  spawning one per sample; AMD / Intel read sysfs.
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

## Layer-shell surfaces

| Namespace | Layer | Notes |
|---|---|---|
| `sxmshell-bar` | top | exclusive zone = bar height + gap |
| `sxmshell-dock` | top | input mask limited to the dock; exclusive unless auto-hide |
| `sxmshell-launcher` | overlay | full-screen, exclusive keyboard focus |
| `sxmshell-controlcenter` | overlay | full-screen, on-demand keyboard focus |
| `sxmshell-notifications` | overlay | only mapped while popups exist |

## Testing

- `node tests/unit.test.js`: colour engine (contrast, ordering, overrides) and helpers.
- `python3 tests/preview/run.py`: loads the real shell against **stub Quickshell
  modules** (`tests/preview/stubs`) in PySide6, composites all layer windows on a
  fake desktop, saves a screenshot and fails on any QML warning. It catches compile
  errors, broken imports and binding errors without a Wayland session. It does
  not test real system integration; that needs a real Hyprland session.
- `scripts/lint.sh` runs both.
