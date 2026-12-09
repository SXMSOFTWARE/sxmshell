# Visual identity, cat mascot and Cat Island: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give SxMshell its own identity. The SxM cat logo becomes an animated, theme-coloured mascot. A new default layout, "Cat Island", gets a morphing island with cat ears. A layout system lets the current design live on as the "Islands" layout. The project ends with a promo-style preview video.

**Architecture:** The pure decision logic lives in `.pragma library` JS files that Node unit tests cover:

- cat geometry
- moment rules
- island state priority
- layout merge and validation

QML stays thin and uses that logic. Layouts are JSON definitions that `LayoutManager` reads. They decide which shells (top bar style, island, dock) load and which bar sections go where, while the content (sections, services, popups) is shared. The mascot is a QML `Shape` built from the path strings in `CatPaths.js`, and the same file generates the SVG logo.

**Tech Stack:** Quickshell ≥ 0.2, Qt 6.9 QML (QtQuick.Shapes, QtQuick.Effects), Node for unit tests, PySide6 + stub modules for previews, ffmpeg for the video.

**Spec:** `docs/superpowers/specs/2026-12-09-visual-identity-design.md`

## Global Constraints

- No custom shaders (no qsb step). Effects come only from Shape, clip, MultiEffect and animations.
- Ambient animations are sparse and short: blink every 8–20 s, about 180 ms.
  - Mascot animations stop while the mascot is not visible or a fullscreen app is focused.
  - With `theme.animationSpeed: 0` or `identity.intensity: "off"`, no mascot animation runs.
- Identity intensity is `off | subtle | full` (default `subtle`). Mascot placement is `dock | bar | island | none` (default `dock`).
- Layout ids are `catisland` (default) and `islands`. An unknown id falls back to `catisland` with a `console.warn`.
- Cat Island state priority: `osd > notification > media > idle`.
- The unread badge shows "+N", capped at "9+". The count resets when the control center opens.
- In Cat Island, notification popup cards are off by default (`notifications.popups: "auto"`). In Islands they stay as before.
- Never name a QML property `onX` next to a property `X`. Never use `short`/`long` as identifiers. Hide bar sections with `shown`, not `visible`.
- Every new file must load with zero QML warnings in `tests/preview/run.py`.
- Animation durations go through `Theme.duration(ms)`, which scales with `animationSpeed`. Hold or wait times (peek hold, OSD timeout, island notification time) go through `Theme.hold(ms)`. That function does NOT scale with `animationSpeed`, but both functions scale with the preview-only env var `SXM_TIME_SCALE` (default 1).
- Don't copy another shell's signature design. Cat Island's ears and drip details are SxM's own.

## Review Focus

1. **Notification burst** (10 notifications within 1 s): one peek plays, the badge updates to "9+", and no queue of 10 animations builds up. Test in Task 3 (`peekDecision` during an active peek returns `"update"`) and Task 6 (preview `--state burst`).
2. **`animationSpeed: 0`**: nothing animates, the peek cat never gets stuck on screen, and the island still switches state instantly. Durations become 0, but `Theme.hold` stays non-zero so timers don't spin. Test in Task 3 (`momentsEnabled`) and Task 8 (preview with `animationSpeed: 0` config, zero warnings, peek window hidden after hold).
3. **Switching layouts at runtime** with the control center open and notification history present: no QML errors, and history is kept. Test in Task 4 (preview `--state layoutswitch`).
4. **Bad layout input**: unknown id, sections that are not arrays, unknown section ids inside overrides. The code falls back to defaults and warns without breaking. Test in Task 4 unit tests.
5. **Long content in the island**: a 200-char media title or notification body with markup elides inside the island's max width (560 px) and never grows past it. Test in Task 5 (preview `--state island-notification` with long seed, asserts island width ≤ 560 via harness `--assert`).

---

### Task 1: Cat geometry and generated logo

**Files:**
- Create: `components/mascot/CatPaths.js`, `scripts/dev/gen-logo.js`, `assets/logo/sxm-cat.svg`, `assets/logo/sxm-cat-mono.svg`, `assets/logo/png/sxm-cat-{32,64,128,256,512}.png`, `scripts/dev/render-png.py`
- Test: `tests/unit.test.js` (append)

**Interfaces:**
- Produces, in `CatPaths.js` (`.pragma library`, viewBox 100×120):
  - `viewBox: {w:100, h:120}`
  - `parts: {head, earL, earR, eyeL, eyeR, nose, dripMain, dripSide, dripDot}`, each an SVG path string using only `M L C Q Z` absolute commands
  - `pupilL`, `pupilR`: `{cx, cy, rx, ry}` ellipses (white vertical slits)
  - `function bbox(path) -> {x0, y0, x1, y1}`
- Produces: `node scripts/dev/gen-logo.js` writes both SVGs. The full SVG has a white body, black eyes and white pupil slits. The mono SVG is a single `currentColor` silhouette with eye holes cut using fill-rule evenodd.

- [ ] Write the failing tests:
  - every path matches `/^[MLCQZ0-9.,\s-]+$/`
  - every `bbox` lies within the viewBox
  - `earL` tip y < `earR` tip y (left ear taller)
  - `eyeL` bbox area > `eyeR` area (left eye bigger)
  - `dripMain` bottom > `dripSide` bottom
- [ ] Run `node tests/unit.test.js` and confirm it fails because CatPaths.js is missing.
- [ ] Trace the paths from the reference `logo8x.png`, which the session scratchpad has. Its proportions are:
  - head about 85 wide, spanning y 30–95
  - ears rise to y≈3 (left) and y≈10 (right)
  - left eye about 30×24, centred (32, 62); right eye about 24×20, centred (66, 66)
  - long drip at x≈62 down to y≈118, short drip at x≈44 to y≈104, dot at (44, 112)
- [ ] Run the tests and confirm they pass. Then run gen-logo.js, render the PNGs with `render-png.py` (QSvgRenderer) and compare them visually with the reference.
- [ ] Commit: "Add vector SxM cat logo".

### Task 2: Mascot component

**Files:**
- Create: `components/mascot/Mascot.qml`, `tests/preview/states/mascot.qml` (gallery)
- Modify: `tests/preview/run.py` so that `--state <name>` loads `tests/preview/states/<name>.qml` when that file exists. Each state file is a component given `desktop` and the engine context, and exposes `function run()`. Move the existing inline states into this mechanism.
- Modify: `themes/Theme.qml` to add `function hold(ms)` and `timeScale` (from `Quickshell.env("SXM_TIME_SCALE")`, default 1). `duration(ms)` also multiplies by `timeScale`.

**Interfaces:**
- Consumes: `CatPaths.parts`, `pupilL/R`.
- Produces: `Mascot` (Item). Properties:
  - `size: real` (height; width = size·100/120)
  - `mood: string` (`idle|curious|sleepy|tired|happy|alert`)
  - `count: int` (0 = no badge)
  - `lookAt: point` (−1..1 each axis)
  - `dripping: bool`, `animated: bool`
  - `bodyColor` (default `Theme.colors.onSurface`), `eyeColor` (default `Theme.colors.surface`), `accentColor` (default `Theme.colors.accent`)
- Functions: `blink()`, `twitchEar(side: "left"|"right")`, `peekCount(n: int)` (pops the +N badge into the left eye), `drip()`.
- Mood visuals:
  - `sleepy`: eyelids closed, a floating "z"
  - `tired`: half lids, ears drooped 12°
  - `curious`: pupils scale 1.4
  - `happy`: eyes become ^ arcs
  - `alert`: ears up 6°, pupils narrow
- When `animated` is false, all transitions jump instantly and no idle timers run.

- [ ] Write the gallery state: a row of 6 mascots (one per mood) plus one with `count: 3` and one with `count: 12`. Its `run()` calls `blink()` and `drip()`.
- [ ] Run `xvfb-run -a python3 tests/preview/run.py --state mascot --out /tmp/m.png` and confirm it fails (no Mascot).
- [ ] Implement Mascot.qml:
  - Each part is a `ShapePath` with `PathSvg`.
  - Ears rotate around their base points.
  - Each eyelid is a rectangle clipped to the eye's shape. The clip is done with Shape + a clip `Item` mask: the lid is a filled `PathSvg` of the eye drawn in `bodyColor`, scaled vertically from the top.
  - The +N badge is text inside the left eye. It reads "9+" above 9.
- [ ] Run it again and confirm it passes with no warnings. Check the PNG by eye: the moods are distinguishable, and badge "9+" shows for 12.
- [ ] Commit: "Add animated Mascot component".

### Task 3: Moment rules, config keys and CatMoments service

**Files:**
- Create: `core/Moments.js`, `services/CatMoments.qml` (singleton). It is named CatMoments rather than the spec's `services/Mascot.qml` to avoid clashing with the `Mascot` component name.
- Modify: `config/Config.qml`. Add:
  - `identity { intensity: "subtle" }`
  - `mascot { enabled: true, placement: "dock", moments { blink, hover, notify, sleep, tired, loading: true; inkLauncher: true } }`
  - `layout { id: "catisland", overrides: {} (var) }`
  - `notifications.popups: "auto"` (`auto|on|off`)
- Modify: `services/Notifications.qml`. Add `unread: int`, increment it on each accepted notification and reset it when `ShellState.controlCenterOpen` becomes true. Add `signal arrived(var n, bool critical)`.
- Test: `tests/unit.test.js`

**Interfaces (Moments.js):**
- `badgeText(n: int) -> string`: `""` for 0, `"9+"` above 9.
- `momentsEnabled({intensity, speed, fullscreen, visible}) -> bool`
- `moodFor({dnd, batteryPct, charging, loading, hovered}) -> string`. Priority: dnd→sleepy, battery<15 && !charging→tired, loading→alert, hovered→curious, else idle.
- `peekDecision({enabled, dnd, critical, peeking}) -> "none"|"start"|"update"`. DND without critical gives none. While peeking, the answer is update.
- `nextBlinkDelay(rand: number) -> int`: in 8000..20000.
- `islandState({osd, notification, media}) -> "osd"|"notification"|"media"|"idle"`

**Interfaces (CatMoments singleton):**
- Read-only properties: `enabled`, `mood`, `unread`, `peeking: bool`.
- Signals: `peek(int count)`, `twitch()`, `blinkNow()`.
- Calls `Moments.*` with Notifications, Power, ShellState and Compositor (`activeToplevel?.fullscreen ?? false`).
- Peek hold is `Theme.hold(2200)`.

- [ ] Write failing tests for each function, covering the boundary values in the signatures above (0, 9, 10, battery 14/15, DND+critical, peeking).
- [ ] Run them and confirm they fail.
- [ ] Implement Moments.js, the config keys, the Notifications additions and CatMoments.
- [ ] Run `scripts/lint.sh` and confirm the unit tests pass and the default preview shows no warnings.
- [ ] Commit: "Add cat moment rules and config keys".

### Task 4: Layout system (Cat Island and Islands definitions)

**Files:**
- Create:
  - `layouts/catisland.json`, `layouts/islands.json`
  - `layouts/Layouts.js`
  - `core/LayoutManager.qml` (singleton). It sits in `core` so that bar/dock/island can import it without a new module.
- Modify:
  - `Main.qml`: the island SafeModule loads only when `LayoutManager.has("island")`.
  - `modules/bar/Bar.qml`: sections come from `LayoutManager.sections(side)`; style from `LayoutManager.current.shells.topbar.style` (`islands|split`).
  - `modules/notifications/NotificationPopups.qml`: shown when `LayoutManager.popupsEnabled`.
  - `config/Config.qml`: `bar.left/center/right` are removed. Old values in a user's file are ignored, and THEME_GUIDE says so.
- Test: `tests/unit.test.js`, `tests/preview/states/layoutswitch.qml`

**Interfaces:**
- Layout JSON fields:
  - `{ id, name, shells: { topbar: {enabled, style}, island: {enabled, ears}, dock: {enabled, mascot} }, bar: {left:[], center:[], right:[]}, notifications: {popups: bool} }`
  - `catisland.bar`: left `["workspaces","activewindow"]`, center `[]`, right `["tray","system","network","bluetooth","audio","battery","controlcenter"]`; topbar style `split`, popups false.
  - `islands.bar` = the current defaults (launcher, workspaces, activewindow | clock | the full right list); style `islands`, popups true.
- `Layouts.js`:
  - `merge(def, overrides) -> def` deep-merges objects; arrays replace.
  - `validate(def, knownSections: string[]) -> {def, warnings: string[]}` drops unknown section ids and replaces non-array sections with `[]`.
  - `resolve(id, defs: object) -> def` falls back to `defs.catisland`.
- LayoutManager:
  - `current: var`, `id: string`
  - `sections(side) -> list`, `has(shell) -> bool`, `popupsEnabled: bool` (`notifications.popups` "on"/"off" override the layout)
  - It loads the JSON files with FileView `text()`.

- [ ] Write the failing tests for merge, validate and resolve, including Review Focus #4 (unknown id, `"right": "audio"`, `["audio","nope"]`).
- [ ] Write the `layoutswitch` state: open the control center, wait 300 ms, set `Config.layout.id = "islands"`, wait, then switch back. The state passes when no warnings appear and `Notifications.history.length` stays unchanged (the state calls `console.warn` on mismatch).
- [ ] Run both and confirm they fail.
- [ ] Implement. With `islands`, the preview must look identical to the existing `assets/screenshots/desktop.jpg` (compare by eye).
- [ ] Run lint and every existing preview state, and confirm there are no warnings.
- [ ] Commit: "Add layout system with catisland and islands layouts".

### Task 5: OSD service and the Cat Island

**Files:**
- Create:
  - `services/Osd.qml` (singleton)
  - `modules/island/CatIsland.qml` (WlrLayershell, Top layer, anchored top, centred, exclusiveZone 0, mask = island shape bounds)
  - `modules/island/IslandModule.qml` (Variants over screens, primary only unless `dock.screens` is "all")
  - `modules/island/IslandShape.qml`
  - `modules/island/views/{IdleView,MediaView,NotificationView,OsdView}.qml`
- Test: preview states `island-idle`, `island-media`, `island-notification`, `island-osd`

**Interfaces:**
- `Osd`: `kind: "volume"|"brightness"|""`, `value: real` (0..1), `muted: bool`, `active: bool`. It turns on when `Audio` sink volume or mute changes, or when `Brightness.value` changes after startup, and turns off after `Theme.hold(1500)`.
- `IslandShape`:
  - `w, h, radius, ears: bool, color`
  - A Shape whose single path draws the rounded rect and two ear triangles rising 10 px from the top edge, at 28% and 72% of the width. The left ear is 1 px taller, an asymmetry nod to the logo.
  - It has a 1 px outlineVariant stroke.
- `CatIsland`:
  - `state = Moments.islandState({osd: Osd.active, notification: <latest popup within Theme.hold(4000)>, media: Media.player?.isPlaying})`.
  - Width and height animate with a spring (`SpringAnimation` spring 3.5, damping 0.32, scaled by speed; instant when `Theme.anim.enabled` is false).
  - Sizes:
    - idle: about 190×(bar height)
    - media: about 420×(bar height), expanding to 420×150 on click
    - notification: up to 560×96
    - osd: 300×(bar height)
  - Clicking idle toggles the control center. Clicking notification opens the control center on its notifications.
- Views fade/scale in with `Theme.anim.fast`, and text elides. The idle view shows the time in `Theme.font.title` and the date in small type.

- [ ] Write the 4 preview states. Each sets up the stub condition: Mpris playing, or the notification seed, or calling `Audio.sink.audio.volume = 0.4`. `island-notification` uses a 200-char body and calls `console.warn` if the island width is > 560.
- [ ] Run them and confirm they fail (no module).
- [ ] Implement Osd, the shape, the views and the window. The bar's `split` style leaves the centre empty.
- [ ] Run all 4 states with no warnings and check each PNG by eye.
- [ ] Commit: "Add Cat Island with idle/media/notification/OSD states".

### Task 6: Dock mascot, notification peek and the burst case

**Files:**
- Create: `modules/dock/DockMascot.qml`, `modules/mascot/MascotPeek.qml`, `modules/mascot/MascotModule.qml`
- Modify:
  - `modules/dock/Dock.qml`: use DockMascot instead of the `apps` DockButton when `Config.mascot.enabled && placement === "dock" && Config.dock.launcherButton`.
  - `modules/bar/sections/LauncherButton.qml`: show a small Mascot when placement is `bar`.
  - `modules/island/views/IdleView.qml`: show a 22 px Mascot left of the time when placement is `island`.
  - `services/Apps.qml`: add `launching: bool`, true for `Theme.hold(1200)` after `launch()`.
  - `services/CatMoments.qml`: add `loading` = `Network.scanning || Apps.launching`. On its rising edge every visible Mascot calls `drip()`.
  - `Main.qml`: add MascotModule.
- Test: preview states `peek`, `burst`

**Interfaces:**
- `DockMascot`:
  - Mascot at `iconSize`, with mood from `CatMoments.mood`.
  - On hover: `twitchEar`, and mood curious while hovered.
  - Click toggles the launcher.
  - On `CatMoments.twitch`, twitch the left ear. On `CatMoments.blinkNow`, blink.
  - It keeps the DockLabel "Applications" on hover.
- `MascotPeek`:
  - A WlrLayershell on the Overlay layer, exclusiveZone 0, on the focused screen, anchored to the corner given by `Config.notifications.position`.
  - It is 140×140 and visible only while `CatMoments.peeking`.
  - The cat slides in from off-screen, rotated 35° toward the screen's interior (−35° on the left side). It is 60% visible, holds for `Theme.hold(2200)`, then slides out. The badge shows `badgeText(unread)` through `peekCount`.

- [ ] Write the preview states:
  - `peek` fires one notification and grabs at 900 ms; the cat is visible with "+1" badge.
  - `burst` fires 10 notifications 50 ms apart, grabs at 900 ms and checks that one MascotPeek is visible with "9+". It calls `console.warn` if `CatMoments` started more than 1 peek, and checks the peek window is hidden after 4 s.
- [ ] Run them and confirm they fail.
- [ ] Implement.
- [ ] Run the states and every earlier state, and confirm there are no warnings.
- [ ] Commit: "Add dock mascot and notification peek".

### Task 7: Identity touches and cat icons

**Files:**
- Create:
  - `components/identity/DripEdge.qml`: a row of 3 drip silhouettes hanging from a popup's top edge, positions seeded per instance, colour `accent` at 0.85
  - `components/identity/DripLoader.qml`: a busy indicator where a drip grows and falls
  - `components/identity/InkReveal.qml`: a circular clip reveal from an origin point
  - `components/icons/CatIcons.js`, `components/icons/CatIcon.qml`
  - `scripts/dev/gen-icons.js`: writes `assets/icons/cat/<name>.svg`
- Modify (use sites):
  - launcher: InkReveal when intensity `full`; cat `no-results` icon; DripLoader while apps load
  - control center: DripEdge on the header card; cat icons for `lock`, `sleep`, `power`, `settings`; `empty` icon in NotificationList
  - bar Notifications section: `bell-cat`, `bell-cat-dot`, `bell-cat-zzz`
  - Network section, when offline: `offline`
  - Battery section, below 15%: `battery-low`
  - NetworkPage scanning: DripLoader
  - NotificationCard: DripEdge when intensity `full`
- Test: `tests/unit.test.js` (icon paths are valid and inside a 24×24 box); preview states `launcher-noresults`, `identity-full`, `identity-off`

**Interfaces:**
- `CatIcons.js`: `icons: {name: path}` for exactly these 16 names:
  - `launcher`, `bell-cat`, `bell-cat-dot`, `bell-cat-zzz`
  - `loading`, `empty`, `no-results`, `offline`
  - `battery-low`, `lock`, `sleep`, `power`
  - `settings`, `error`, `paw`, `cat-face`
- `CatIcon`: `name: string`, `size: real` (default `Theme.font.icon`-matching 22), `color`. It renders a Shape with `PathSvg`, and an unknown name renders nothing and warns once.
- Intensity gating:
  - DripEdge shows in `subtle` and `full` (on popups only in `full`, on the CC header in both).
  - InkReveal shows only in `full`.
  - Cat icons show in `subtle` and `full`; `off` falls back to the Material Symbols names already used.

- [ ] Write the failing icon unit tests and the 3 preview states.
- [ ] Run them and confirm they fail.
- [ ] Implement the components and icons (24×24, 2 px-stroke look drawn as filled outlines), then the use sites.
- [ ] Run all the states with no warnings and check the PNGs by eye. `identity-off` must show no drips or cat icons, only the static logo in the dock.
- [ ] Commit: "Add identity touches and cat icon set".

### Task 8: Layout and identity picker, idle check, docs

**Files:**
- Create: `modules/controlcenter/cards/LayoutCard.qml`, with two segmented rows: Layout (Cat Island / Islands) and Identity (Off / Subtle / Full).
- Modify:
  - `modules/controlcenter/pages/MainPage.qml`: add LayoutCard under ThemeCard.
  - `tests/preview/run.py`: add `--idle-frames N`, which counts `frameSwapped` for 3 s after the state settles and fails if the count is > N.
  - `scripts/lint.sh` and `.github/workflows/ci.yml`: run every state and the idle check.
  - `README.md`, `THEME_GUIDE.md`, `ARCHITECTURE.md`: document layouts, identity, mascot and moments config, and cat icons.
  - Replace `assets/screenshots/*` with new shots.

- [ ] Run the idle check on the default config with `--idle-frames 20`. Write it first and confirm it fails against an artificial constant animation, then remove that animation.
- [ ] Run a preview with the `animationSpeed: 0` config through the `peek` state and confirm there are no warnings and the peek is hidden after the hold (Review Focus #2).
- [ ] Implement LayoutCard and the docs. Run full lint.
- [ ] Commit: "Add layout/identity picker, idle check and docs".

### Task 9: Promo video

**Files:**
- Create: `tests/preview/promo/promo.py`, `tests/preview/promo/Timeline.qml`, `tests/preview/promo/TitleCard.qml`
- Output: `assets/promo/sxmshell-promo.mp4` (1920×1080, 30 fps, H.264, about 45–60 s, target < 15 MB)

**Interfaces:**
- `promo.py` reuses run.py's setup, factored into `tests/preview/harness.py` with `build_engine(config) -> (app, engine, desktop)`.
- It runs with `SXM_TIME_SCALE=4` (everything 4× slower) and grabs a frame every 133 ms real time, which is 30 fps of promo time. It pipes PNG frames to `ffmpeg -f image2pipe -r 30`.
- Before encoding, it measures the grab time. If a grab takes longer than 133 ms, it raises the scale until frames keep up.
- `Timeline.qml` is a list of `{at: ms, do: fn, caption: string}` steps in promo time:
  1. Title card: the logo draws in, blinks, and shows "SxMshell".
  2. Default desktop with Cat Island; the dock cat blinks.
  3. A notification arrives: the cat peeks with +1, the island shows the summary.
  4. Media plays and the island morphs to media.
  5. Volume change triggers the OSD.
  6. The launcher opens (identity full, ink reveal) and the user types "fire".
  7. The control center opens; LayoutCard switches to Islands and back.
  8. Theme presets cycle: Crimson → Ocean → Violet → light mode.
  9. DND is turned on and the cat sleeps.
  10. Outro card: "github.com/SXMSOFTWARE/sxmshell".
- Turkish captions appear in a lower-third TitleCard, e.g. "Bildirim gelince kedi köşeden bakar".

- [ ] Implement the harness refactor. Run all the preview states and confirm they still pass.
- [ ] Implement promo.py and the timeline. Render, then check 6 sampled frames by eye with `ffmpeg -ss`.
- [ ] Commit the video and scripts: "Add promo video". Push. Send the mp4 to the user.
