# Widget development

There are two extension points today, and a third is being designed:

1. **Bar sections**: small items in SxMbar (available now).
2. **Control center cards / pages** (available now).
3. **Desktop widgets** (SxMwidgets): available; install from a URL is planned.

## 1. Bar sections

A section is one QML file in `modules/bar/sections/`, registered under an id in
`core/Registry.qml`, and placed by layouts (`layouts/*.json`) or by users through `layout.overrides.bar`.

```qml
// modules/bar/sections/Uptime.qml
import QtQuick
import qs.components
import qs.services
import qs.themes
import qs.modules.bar
import "../../../core/Utils.js" as Utils

BarButton {
    tooltip: "System uptime"
    shown: SystemUsage.uptime > 0          // hide with `shown`, never `visible`
    onClicked: console.log("clicked")

    Icon { icon: "timer"; size: 18; anchors.verticalCenter: parent.verticalCenter }
    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: Utils.formatDuration(SystemUsage.uptime)
        font.pixelSize: Theme.font.label
    }
}
```

```qml
// core/Registry.qml
"uptime": "Uptime.qml",
```

```jsonc
// config.json
"bar": { "right": ["uptime", "network", "audio", "controlcenter"] }
```

Contract:

- Root is a `BarButton` (clickable pill) or any `Item` with `implicitWidth`.
- Declare `property bool shown` to hide; the bar collapses hidden sections.
- Optional `property var barWindow`: set by the bar (needed for menus such as the tray's).
- Read data from **services**; don't spawn processes or poll inside a section.
- A section that fails to load is skipped and logged; it never breaks the bar.

## 2. Services

If a section needs new system data, add a service rather than putting logic in the UI:

```qml
// services/Disk.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property real used: 0     // 0..1
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: df.running = true }
    Process {
        id: df
        command: ["df", "--output=pcent", "/"]
        stdout: StdioCollector { onStreamFinished: root.used = Number(text.split("\n")[1].replace("%", "")) / 100 }
    }
}
```

Guidelines: prefer events (Quickshell services, long-running `monitor`-style
processes) over polling; when polling, read `/proc` / `/sys` with `FileView`
rather than spawning processes; pick intervals that match how fast the value
changes; expose `available` and degrade gracefully. If a service imports an
optional QML module, put it in its own subdirectory (see `services/bluetooth/`
and ARCHITECTURE.md → Isolation).

## 3. Desktop widgets (SxMwidgets)

A widget is a directory with a manifest and QML:

```
org.example.weather/
├── manifest.json
├── WeatherWidget.qml
└── assets/
```

Built-in widgets live in `modules/widgets/<name>/`; user-installed widgets will live in
`~/.local/share/sxmshell/widgets/<id>/`, outside the repository.

### Manifest

Validated against [`plugins/widget.schema.json`](plugins/widget.schema.json). Reference: [`modules/widgets/clock/manifest.json`](modules/widgets/clock/manifest.json).

```json
{
  "id": "org.example.weather",
  "name": "Weather",
  "version": "1.2.0",
  "kind": "native",
  "entry": "WeatherWidget.qml",
  "sxmshell": ">=0.1.0",
  "quickshell": ">=0.2.0",
  "dependencies": { "commands": ["curl"], "services": ["Time"] },
  "permissions": ["network"],
  "size": { "defaultWidth": 320, "defaultHeight": 180, "resizable": true },
  "settings": [
    { "key": "city", "label": "City", "type": "string", "default": "Istanbul" },
    { "key": "units", "type": "enum", "options": ["metric", "imperial"], "default": "metric" }
  ]
}
```

| Field | Meaning |
|---|---|
| `id` | Unique reverse-DNS id; also the install directory name |
| `version` | Semver of the widget, used for updates |
| `sxmshell`, `quickshell` | Compatible version ranges; incompatible widgets are not loaded |
| `dependencies` | Commands, QML modules and services checked before enabling |
| `permissions` | Capabilities the user must approve (`network`, `exec`, `filesystem-read`, ...) |
| `settings` | Per-instance options; the host builds the settings UI from them |
| `kind` | `native` today; `waybar` / `eww` reserved for future adapters |

### Widget QML contract

```qml
Item {
    property var settings     // values for this instance, from manifest defaults + user config
    property string instanceId // optional: set by the host, for Widgets.setSetting(instanceId, key, value)
    implicitWidth: 320
    implicitHeight: 180
    // Use Theme.* and services; no hard-coded colours.
}
```

### How the host works

- Instances live in `config.json → widgets.instances` (`{ id, widget, screen, x, y, width, height, style, opacity, settings }`),
  so the same widget can be placed many times with different settings. The settings form in
  Settings → Widgets is built from the manifest's `settings`; a setting with `"hidden": true`
  is kept but not shown (the notes widget stores its text that way).
- `"lockScreen": true` in a manifest lets a widget go on the lock screen (`widgets.lock` in
  `config.json`: `{ id, widget, slot, style, opacity, settings }`, slot one of top-left,
  top-right, left, right, bottom-left, bottom-right). This is honoured for built-in widgets
  only; a third-party widget never runs while the session is locked, approved or not. A
  widget that declares `property bool locked` is told it is on the lock screen.
- The host draws the card, not the widget: `style` is `card`, `glass` or `bare`, `opacity`
  0.2–1. Draw only the content and leave the background transparent.
- Each instance is its own `WlrLayer.Bottom` surface (under windows, above the wallpaper), so
  clicks anywhere else still reach the desktop, and its own `Loader`: a widget that fails only
  breaks its own card.
- Arrange mode (`qs -c sxmshell ipc call widgets arrange`, or Settings → Widgets → Arrange) adds a
  full-screen layer: drag to move, the corner to resize, × twice to remove; positions snap to 8 px
  and stay on screen. New widgets go to the first free spot from the right edge.
- The catalog comes from `scripts/widget-catalog.sh`, which only reads `manifest.json` files.
  Built-in widgets are in `modules/widgets/`; yours go in `~/.local/share/sxmshell/widgets/<id>/`.
- A manifest that does not validate (`core/Widgets.js → validate`) is listed with its errors and
  cannot be added.

### Approval

Built-in widgets load directly. A third-party widget's QML is not loaded at all until you open
**Review** in Settings → Widgets, see its id, authors, folder, entry file, dependencies and
permissions, and press **Allow this version** twice. The approval is stored as
`id@version:permissions#checksum` in `widgets.approvals`, where the checksum covers every file
in the widget's folder (`scripts/widget-catalog.sh`; `.sxm-source` aside). A new version, a
changed permission list or any changed file does not match it, so the widget stops loading and
asks again. **Take back** removes the approval. A widget may not contain symbolic links, and a
manifest line that starts with `#` is ignored.

QML cannot be sandboxed: an allowed widget runs inside the shell with the shell's rights. The
permissions are what the author declares, shown so you can judge; they are not enforced.

### Planned

- **Library**: install from a Git URL or a community index (a JSON list of manifests + download
  URLs), with update, remove and compatibility checks.
- **Adapters**: `kind: "waybar"` / `"eww"` would wrap existing custom modules (exec + JSON output)
  in a native frame.
