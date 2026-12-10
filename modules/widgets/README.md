# SxMwidgets

Desktop widget host and the built-in widgets.

- `WidgetHost.qml`: one `WidgetWindow` (layer surface) per instance, plus `WidgetEditor` in arrange mode.
- Built-in widgets: `clock/`, `system/`, `media/`, `weather/` (each a `manifest.json` + QML).
- Logic (manifest checks, approval keys, placement): `core/Widgets.js`; state: `services/Widgets.qml`.
- Manifest format: [`plugins/widget.schema.json`](../../plugins/widget.schema.json).
- Writing one: [WIDGET_DEVELOPMENT.md](../../WIDGET_DEVELOPMENT.md).
