# Widget development

There are two extension points today, and a third is being designed:

1. **Bar sections**: small items in SxMbar (available now).
2. **Control center cards / pages** (available now).
3. **Desktop widgets** (SxMwidgets): manifest format defined, host in progress.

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

## 3. Desktop widgets (SxMwidgets, in progress)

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
    implicitWidth: 320
    implicitHeight: 180
    // Use Theme.* and services; no hard-coded colours.
}
```

### Planned host behaviour

- Instances stored in `config.json → widgets.instances` (`{ id, widget, x, y, width, height, settings }`),
  so the same widget can be placed many times with different settings.
- Rendered on a `WlrLayer.Bottom` surface per screen; edit mode allows drag & drop
  and resizing.
- Each instance is loaded through its own `Loader`, so one broken widget can't
  affect the others.
- **Security**: built-in widgets load directly. A third-party widget is never
  executed until the user has reviewed its manifest and approved its permissions;
  approval is pinned to the widget version and asked again when it changes.
- **Library**: install from a Git URL or a community index (a JSON list of
  manifests + download URLs), with update, remove and compatibility checks.
- **Adapters**: `kind: "waybar"` / `"eww"` would wrap existing custom modules
  (exec + JSON output) in a native frame.
