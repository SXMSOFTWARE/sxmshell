# Contributing to SxMshell

Thanks for helping! SxMshell aims to be a long-lived, community-driven shell, so
consistency matters more than speed.

By contributing you agree that your work is released under the project's
licence, the [GNU GPL v3.0](LICENSE).

## Getting started

```sh
git clone https://github.com/SXMSOFTWARE/sxmshell.git && cd sxmshell
ln -sfn "$PWD" ~/.config/quickshell/sxmshell
qs -c sxmshell          # Quickshell hot-reloads on save
```

No Hyprland machine at hand? The preview harness runs the real QML against stub
Quickshell modules on any Linux / macOS / Windows box with Python:

```sh
pip install PySide6
python3 tests/preview/run.py --out preview.png --state controlcenter
```

## Workflow

- Branch from `main`: `feat/<topic>`, `fix/<topic>`, `docs/<topic>`. Experimental
  features stay on their branch until they are stable.
- Keep the shell runnable at every commit. Run `./scripts/lint.sh` before pushing:
  shellcheck, the Node and Python tests, the QML smoke test and the idle check,
  the same steps CI runs. It must report **no QML warnings**. Without PySide6,
  `./scripts/lint.sh --quick` runs everything but the QML checks. It needs
  `shellcheck` and `lua` (`sudo pacman -S shellcheck lua`) to cover every test;
  CI fails when either is missing.
- One logical change per PR; include a screenshot for visual changes (the preview
  harness is fine).
- Don't change an existing module's public properties or signals without updating
  every consumer (`grep -r` them) and the docs.

## Code style

- **QML**: 4-space indent, one component per file, `id: root` for the root object,
  `pragma ComponentBehavior: Bound` and `required property` in files with
  delegates. Format with `qmlformat` when in doubt.
- **No hard-coded colours, sizes or durations**: use `Theme.*` (see THEME_GUIDE.md).
- **No logic in UI**: system access belongs in `services/`, compositor access in
  `integrations/Compositor.qml`.
- **Graceful degradation**: every feature must work, or hide itself cleanly, on
  machines without the hardware or daemon it needs.
- **Performance**: no polling below 1 s without a reason; prefer events; never spawn
  a process per frame or per sample when a long-running one would do.
- Avoid property names starting with `on` + capital letter next to a matching
  property (QML treats them as handlers), and JS reserved words (`short`, `long`, ...)
  as identifiers. The preview harness catches both.
- Comments explain *why*, not *what*.

## Adding things

- **Bar section / service / widget**: see WIDGET_DEVELOPMENT.md.
- **Theme preset**: see THEME_GUIDE.md; the unit tests check contrast.
- **New preview stubs**: if you use a new Quickshell API, mirror it in
  `tests/preview/stubs/` so the smoke test keeps covering your code.

## Releases

The version lives in `VERSION`. To release:

1. Move the `## Unreleased` notes in CHANGELOG.md under `## x.y.z (date)`.
2. Write the same `x.y.z` in `VERSION` and in `services/Widgets.qml` (third-party
   widgets check it). `tests/version_test.py` fails if the three disagree.
3. Merge to `main`, then tag that commit `vx.y.z` (`git tag -a vx.y.z -m x.y.z`).

## Commit messages

Short imperative subject (`bar: add uptime section`), optional body with the
reason for the change.

## Reporting bugs

Run `qs -c sxmshell` in a terminal and include its output, your Quickshell version
(`qs --version`), Hyprland version and the relevant part of `config.json`.
