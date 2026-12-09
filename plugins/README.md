# plugins/

Reserved for the SxM widget library (see [WIDGET_DEVELOPMENT.md](../WIDGET_DEVELOPMENT.md)).

- `widget.schema.json`: JSON Schema for widget `manifest.json` files.
- Installed third-party widgets will live in `~/.local/share/sxmshell/widgets/<id>/`,
  never inside this repository, so updates cannot overwrite them.

Third-party widget code is **never** executed without explicit user approval of
the permissions listed in its manifest.
