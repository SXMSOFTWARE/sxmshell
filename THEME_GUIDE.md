# Theme guide

Every color, radius, spacing value, font and animation in SxMshell comes from
`themes/Theme.qml`. Change the theme and the whole desktop follows instantly.

## Switching themes

- **Settings** (`Super + ,`) → Appearance: mode, accent, surface tint, radius, fonts,
  motion, and colors from the wallpaper, pywal or a base16 scheme.
- **Config** (`~/.config/sxmshell/config.json`):

```jsonc
"theme": {
  "preset": "crimson",        // crimson | ocean | emerald | violet | amber | graphite | custom
  "mode": "dark",             // dark | light
  "colors": {                 // optional hex overrides; "" = use the preset
    "primary": "", "secondary": "", "tertiary": "",
    "accent": "", "background": "", "surface": ""
  },
  "radius": 12,               // base corner radius (px): 4 / 6 / 8 / 12 / 16 scale
  "surfaceTint": 0.08,        // how much of the accent hue reaches panels; 0 = graphite
  "transparency": 0.12,       // 0 = opaque panels … 0.9 = almost invisible
  "blur": true, "blurSize": 8, "blurPasses": 3,
  "applyCompositorBlur": false,  // push blur values to Hyprland with hyprctl
  "shadow": 0.3,              // 0 disables shadows
  "animationSpeed": 1.0,      // 2 = twice as fast, 0 = no animations
  "motion": "standard",       // off | calm | standard | lively
  "fontFamily": "Inter", "monoFamily": "JetBrains Mono",
  "iconFamily": "Material Symbols Rounded", "fontScale": 1.0
}
```

- **CLI**: `qs -c sxmshell ipc call theme preset violet`, `... theme toggleMode`.

## Colors from elsewhere

| Source | How | What it reads |
|---|---|---|
| Wallpaper | Settings → Appearance → Wallpaper → Apply | `matugen image <file> --json hex`. With no path set, the wallpaper is found with `swww query` or `hyprctl hyprpaper listactive`. |
| pywal / wallust | Apply next to "pywal / wallust" | `~/.cache/wal/colors.json`: color1 is the accent, color5 and color6 the secondary and tertiary seeds. |
| base16 | A `.yaml` scheme path, then Apply | base08 is the accent, base0E and base0C the other seeds. Both flat and `palette:` schemes work. |

Imported seeds go into `theme.colors` with `preset: "custom"`, and `theme.source`
records where they came from. Surfaces stay graphite (scaled by `surfaceTint`), so an
imported palette changes the accent, not the whole desktop. Clicking a preset swatch
clears the import.

## Presets

| Id | Name | Primary seed |
|---|---|---|
| `crimson` | Crimson Red (default) | `#dc143c` with burgundy surfaces |
| `ocean` | Ocean Blue | `#1e88e5` |
| `emerald` | Emerald Green | `#10b981` |
| `violet` | Violet | `#8b5cf6` |
| `amber` | Amber | `#f59e0b` |
| `graphite` | Graphite | `#9aa4b2` |
| `custom` | Custom | Crimson seeds, overridden by `theme.colors` |

## Color roles

Use these from QML as `Theme.colors.<role>`; never write a hex colour in a component.

| Role | Use for |
|---|---|
| `primary` / `onPrimary` | Key actions, active toggles, filled buttons |
| `primaryContainer` / `onPrimaryContainer` | Active tiles, highlighted bar buttons |
| `secondary(Container)` / `on…` | Selected list rows, chips, action buttons |
| `tertiary(Container)` / `on…` | Contrasting accents (GPU gauge, media art) |
| `accent` / `onAccent` | The most vibrant colour, used sparingly: active workspace, badges, focus |
| `background`, `surface` | Base layers |
| `surfaceContainerLowest … Highest` | Cards and containers, from lowest to highest elevation |
| `onSurface`, `onSurfaceVariant` | Primary and secondary text / icons |
| `outline`, `outlineVariant` | Borders and dividers |
| `error(Container)`, `success`, `warning` | States |
| `inverseSurface` / `inverseOnSurface` | Tooltips, dock labels |
| `panel`, `popup` | Translucent backgrounds for bar / dock / popups (respect `transparency`) |

Other tokens:

```qml
Theme.shape.small / medium / large / extraLarge / full
Theme.spacing.xxs xs sm md lg xl xxl            // 2 4 8 12 16 24 32
Theme.font.family / mono / icon; tiny small label body large title headline display figure numeric hero clock
Theme.size.iconSm / iconMd / iconLg; controlSm / control / controlLg   // 16 20 24; 28 34 40 px
Theme.hairline(a)                               // border colour: onSurface at `a`, outlineVariant in high contrast
Theme.anim.fast / medium / slow                 // durations scaled by the motion profile and animationSpeed
Theme.anim.enter / exit                         // popups arriving / leaving (exit = 0.7 x enter)
Theme.anim.standard / emphasizedDecel / emphasizedAccel   // M3 bezier curves
Theme.anim.enterCurve / exitCurve               // emphasized, or a small spring with "lively"
Theme.anim.travel                               // how far a popup slides in (px)
Theme.anim.running                              // false while away / in game mode: stop endless animations
Theme.alpha(color, 0.5), Theme.mix(a, b, t)
```

## How colors are generated

`themes/ColorUtils.js` turns a preset's seeds into roles:

1. Each accent seed (primary, secondary, tertiary) produces a base, a container and
   readable "on" colours at fixed tones, which are then nudged until text reaches
   WCAG AA contrast (4.5:1).
2. Surfaces take the hue of the `neutral` seed at low saturation, so Crimson's
   surfaces are deep burgundy rather than grey, and step up in lightness for each
   container level (down in light mode).
3. `theme.colors.*` overrides replace the seeds; `background` / `surface` overrides
   are used verbatim.

`tests/unit.test.js` checks every preset in both modes for valid colours, text
contrast and surface ordering. Run `node tests/unit.test.js` after changing anything.

## Adding a preset

1. Add an entry to `themes/Presets.js`:

```js
sunset: {
    name: "Sunset",
    primary: "#ff6b35",   // main colour
    secondary: "#c98a6b", // calmer companion
    tertiary: "#7b61ff",  // contrast accent
    accent: "#ff8c42",    // most vibrant highlight
    neutral: "#3a1f14"    // hue of the surfaces
}
```

2. Add its id to `order`.
3. Run `node tests/unit.test.js`; it fails if any text would be hard to read.
4. Preview: `python3 tests/preview/run.py --config my.json --state controlcenter`
   with `{"theme": {"preset": "sunset"}}` in `my.json`.

## Writing themed components

```qml
import QtQuick
import qs.components
import qs.themes

Rectangle {
    radius: Theme.shape.large
    color: Theme.colors.surfaceContainer
    Behavior on color { ColorAnimation { duration: Theme.anim.medium } }

A panel or popup takes the shared motion instead of its own Behaviors:

    PopupMotion { id: motion; shown: root.open; from: "top" }
    opacity: motion.opacity
    scale: motion.scale
    transform: Translate { x: motion.x; y: motion.y }

`Collapse` animates a column's height, `Stagger` lets list rows come in one
after another, and `scale: layer.pressScale` with `Behavior on scale
{ PressMotion {} }` gives a button a press feedback. Hand-picked
`Easing.Out…`/`Easing.In…` curves are refused by the unit tests (the mascot
and identity animations aside).

    StyledText { text: "Hello"; color: Theme.colors.onSurface }   // StyledText already
    Icon { icon: "wifi"; filled: true; color: Theme.colors.primary } // uses theme fonts
}
```

Rules: no literal colours, sizes from `Theme.spacing` / `Theme.shape`, durations from
`Theme.anim` (so `animationSpeed: 0` disables them), and `StyledText` / `Icon`
instead of plain `Text`.

### Keyboard focus

Interactive components take Tab focus (`activeFocusOnTab`) and show
`FocusRing { control: root }` while focused; Space and Enter act like a
click. Give a new control an `Accessible.role` and `Accessible.name`.
Search fields use `SearchBox` (icon, hint, room for a count on the right).

## Identity: the SxM cat, drips and cat icons

On top of colours, SxMshell has a character layer. `identity.intensity` sets how
much of it you see:

| Value | What you get |
|---|---|
| `off` | Plain Material UI: Material Symbols everywhere, a static cat, no cat moments. |
| `subtle` (default) | Cat moments, cat icons at identity spots, paint drips on the control center. |
| `full` | Also drips on the launcher and notification cards, and the launcher spreads open like ink. |

The cat follows the theme: its body uses `onSurface`, its eyes `surface`, the unread
badge and drips `accent`. Change the theme and the cat changes with it.

### Mascot and moments

```jsonc
"mascot": {
  "enabled": true,
  "placement": "dock",       // dock (launcher button) | bar | island | none
  "moments": {
    "blink": true,           // every 8-20 s
    "hover": true,           // curious eyes, ear twitch
    "notify": true,          // peeks out of the corner with "+N" in its eye
    "sleep": true,           // sleeps while Do Not Disturb is on
    "tired": true,           // below 15 % battery
    "loading": true,         // drips during Wi-Fi scans and app launches
    "inkLauncher": true      // ink-spill launcher opening (full identity)
  }
}
```

Moments never run while a fullscreen app is focused, while
`theme.animationSpeed` is `0`, or with identity `off`.

### Cat icons

`components/icons/CatIcons.js` holds 16 glyphs (`cat-face`, `launcher`, `bell-cat`,
`bell-cat-dot`, `bell-cat-zzz`, `loading`, `empty`, `no-results`, `offline`,
`battery-low`, `lock`, `sleep`, `power`, `settings`, `error`, `paw`). Use them through
`IdentityIcon`, which falls back to a Material Symbol when identity is `off`:

```qml
IdentityIcon { cat: "bell-cat"; material: "notifications"; size: 20 }
```

SVG copies for other programs are in `assets/icons/cat/` (regenerate with
`node scripts/dev/gen-icons.js`). The logo is in `assets/logo/`
(`node scripts/dev/gen-logo.js`).

## Layouts

`layout.id` picks the overall layout:

| id | |
|---|---|
| `catisland` | default: island with cat ears, side strips, cat dock |
| `islands` | floating groups, clock in the middle, dock |
| `minimal` | one strip, no dock |
| `classic` | full-width strip and a dock |
| `frame` | strip on top and a thin frame around the screen with rounded inner corners (`shells.frame.thickness`, `shells.frame.radius`) |
| `dockcentric` | no top bar: `shells.dock.leading` / `trailing` put bar sections beside the apps; panels open from the bottom |

A layout is a JSON file in `layouts/` that says which shells exist (top bar style,
Cat Island, dock, frame) and which bar sections go where. Adjust it without copying the file:

```jsonc
"layout": {
  "id": "catisland",
  "overrides": {
    "bar": { "left": ["launcher", "workspaces"] },
    "shells": { "island": { "ears": false } }
    // e.g. with dockcentric: "shells": { "dock": { "trailing": ["audio", "clock"] } }
  }
}
```

Objects are merged and lists replace the original. Unknown section ids and bad
values are dropped with a warning in the log instead of breaking the bar.
