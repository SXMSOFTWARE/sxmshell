pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config
import "ColorUtils.js" as ColorUtils
import "Presets.js" as Presets
import "Material.js" as Material
import "../core/Motion.js" as Motion

// The single source of visual truth. Components read colours, shape,
// spacing, typography and motion from here; nothing hard-codes them.
//
//   Theme.colors.primary     Theme.shape.large     Theme.spacing.md
//   Theme.font.body          Theme.anim.medium     Theme.alpha(c, 0.5)
Singleton {
    id: root

    readonly property bool dark: Config.theme.mode !== "light"
    readonly property string presetId: Config.theme.preset
    readonly property var preset: Presets.get(presetId)
    readonly property var presets: Presets.list()

    readonly property var overrides: ({
            primary: Config.theme.colors.primary,
            secondary: Config.theme.colors.secondary,
            tertiary: Config.theme.colors.tertiary,
            accent: Config.theme.colors.accent,
            background: Config.theme.colors.background,
            surface: Config.theme.colors.surface
        })

    // Settings -> Accessibility.
    readonly property bool highContrast: Config.accessibility.highContrast
    readonly property bool reduceMotion: Config.accessibility.reduceMotion
    // Settings -> System -> Save power on battery: lighter shadows and
    // calmer motion while unplugged.
    readonly property bool saving: Config.performance.batterySaver && UPower.onBattery && (UPower.displayDevice?.isLaptopBattery ?? false)

    readonly property var roles: contrast(ColorUtils.generate(preset, overrides, dark, Config.theme.surfaceTint))

    // High contrast: secondary text and outlines as strong as the text.
    function contrast(r) {
        if (!highContrast)
            return r;
        return Object.assign({}, r, {
            onSurfaceVariant: r.onSurface,
            outline: r.onSurface,
            outlineVariant: String(Qt.tint(r.surface, alpha(r.onSurface, 0.55)))
        });
    }

    // Solid or glass: panel and popup opacity, rim and top light.
    readonly property var material: Material.surfaces(Config.theme.material, Config.theme.transparency)
    readonly property bool glass: material.glass
    // 0..1 opacity used by panels and popups.
    readonly property real panelOpacity: highContrast ? 1 : material.panel

    // Colour roles (Material 3 names: primary, onPrimary, surfaceContainer, ...).
    // A plain JS object on purpose: as QtObject properties, names like
    // `onSurface` would be parsed as change handlers of `surface`.
    readonly property var colors: Object.assign({}, roles, {
            // Translucent backgrounds for layer-shell surfaces.
            panel: alpha(roles.surface, panelOpacity),
            popup: alpha(roles.surfaceContainerLow, highContrast ? 1 : material.popup)
        })

    readonly property QtObject shape: QtObject {
        // With the default 12: keycaps 4, small buttons 6, controls 8,
        // cards 12, panels 16.
        readonly property real base: Math.max(0, Config.theme.radius)
        readonly property real extraSmall: Math.round(base / 3)
        readonly property real small: Math.round(base / 2)
        readonly property real medium: Math.round(base * 2 / 3)
        readonly property real large: base
        readonly property real extraLarge: Math.round(base * 4 / 3)
        readonly property real full: 9999
    }

    readonly property QtObject spacing: QtObject {
        readonly property int xxs: 2
        readonly property int xs: 4
        readonly property int sm: 8
        readonly property int md: 12
        readonly property int lg: 16
        readonly property int xl: 24
        readonly property int xxl: 32
    }

    // Sizes of controls and icons: three button sizes, three icon sizes.
    readonly property QtObject size: QtObject {
        readonly property int iconSm: 16
        readonly property int iconMd: 20
        readonly property int iconLg: 24
        readonly property int controlSm: 28
        readonly property int control: 34
        readonly property int controlLg: 40
    }

    readonly property QtObject font: QtObject {
        readonly property string family: Config.theme.fontFamily
        readonly property string mono: Config.theme.monoFamily
        readonly property string icon: Config.theme.iconFamily
        readonly property real scale: Math.max(0.6, Config.theme.fontScale)
        readonly property int tiny: Math.round(10 * scale)
        readonly property int small: Math.round(11 * scale)
        readonly property int label: Math.round(12 * scale)
        readonly property int body: Math.round(13 * scale)
        readonly property int title: Math.round(15 * scale)
        readonly property int large: Math.round(16 * scale)
        readonly property int headline: Math.round(20 * scale)
        // Figures set large: the calendar's weather, the clock in the
        // notification center and calendar, a countdown.
        readonly property int figure: Math.round(28 * scale)
        readonly property int numeric: Math.round(34 * scale)
        readonly property int display: Math.round(44 * scale)
        readonly property int hero: Math.round(56 * scale)
        // The lock screen's clock.
        readonly property int clock: Math.round(112 * scale)
    }

    // Endless animations (spinners, recording dot, visualizer) stop while
    // this is true; Main.qml sets it from Performance / game mode.
    property bool paused: false

    readonly property QtObject anim: QtObject {
        // off | calm | standard | lively, after reduce motion and battery.
        readonly property string motion: Motion.effective(Config.theme.motion, root.reduceMotion, root.saving)
        readonly property real speed: Motion.speed(motion, Config.theme.animationSpeed)
        readonly property bool enabled: speed > 0
        // Endless animations run only while this is true.
        readonly property bool running: enabled && !root.paused
        readonly property int fast: root.duration(120)
        readonly property int medium: root.duration(240)
        readonly property int slow: root.duration(420)
        // Popups and panels: arriving, and (quicker) leaving.
        readonly property int enter: root.duration(320)
        readonly property int exit: Motion.exitMs(enter)
        // How far a popup slides in, in pixels.
        readonly property real travel: Motion.travel(motion, 18)
        // auto | slide | zoom | fade (Settings -> Appearance -> Popup style).
        readonly property string popupStyle: Config.theme.popupStyle
        // One ease-out curve for small things that move or resize.
        readonly property var curve: [0.22, 1, 0.36, 1, 1, 1]
        readonly property var standard: Motion.CURVES.standard
        readonly property var emphasizedDecel: Motion.CURVES.emphasizedDecel
        readonly property var emphasizedAccel: Motion.CURVES.emphasizedAccel
        readonly property var enterCurve: Motion.enterCurve(motion)
        readonly property var exitCurve: Motion.exitCurve(motion)
    }

    readonly property QtObject elevation: QtObject {
        readonly property real intensity: Math.max(0, Math.min(1, Config.theme.shadow)) * (root.saving ? 0.5 : 1)
        readonly property color color: root.alpha("#000000", 0.55 * intensity)
        readonly property real blur: 0.8
    }

    // Preview/recording only: SXM_TIME_SCALE=4 makes every animation AND
    // every hold/timeout 4x slower (used to record the promo video).
    readonly property real timeScale: {
        const v = parseFloat(Quickshell.env("SXM_TIME_SCALE") || "1");
        return v > 0 ? v : 1;
    }

    // Animation length: scales with the motion profile and
    // theme.animationSpeed (0 = no animation).
    function duration(ms) {
        return Motion.ms(ms, anim.motion, Config.theme.animationSpeed, timeScale);
    }

    // How long something stays on screen (peek, OSD, island notification).
    // Not affected by animationSpeed, so timers never collapse to 0.
    function hold(ms) {
        return Math.round(ms * timeScale);
    }

    // Borders and dividers: the text colour at a low alpha, or the outline
    // in high contrast so edges stay visible.
    function hairline(a) {
        return highContrast ? colors.outlineVariant : alpha(colors.onSurface, a);
    }

    function alpha(c, a) {
        const col = Qt.color(c);
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    function mix(a, b, t) {
        return Qt.tint(a, alpha(b, t));
    }
}
