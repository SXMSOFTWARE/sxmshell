# SxMwidgets

Desktop widget host and the built-in widgets.

- `WidgetHost.qml`: one `WidgetWindow` (layer surface) per instance, plus `WidgetEditor` in arrange mode.
- Built-in widgets: `clock/`, `system/`, `media/`, `weather/`, `calendar/`, `notes/`, `battery/`, `visualizer/`, `cat/` (each a `manifest.json` + QML). The visualizer reads `services/Cava.qml`, which runs `cava` only while a visualizer holds it. The cat (`cat/`) is the SxM mascot as a desktop pet; its moods are in `core/CatPet.js`.
- Logic (manifest checks, approval keys, placement): `core/Widgets.js`; state: `services/Widgets.qml`.
- Manifest format: [`plugins/widget.schema.json`](../../plugins/widget.schema.json).
- Writing one: [WIDGET_DEVELOPMENT.md](../../WIDGET_DEVELOPMENT.md).
