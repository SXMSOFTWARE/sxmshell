pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config
import "ColorUtils.js" as ColorUtils
import "Presets.js" as Presets
import "Material.js" as Material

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

    readonly property QtObject font: QtObject {
        readonly property string family: Config.theme.fontFamily
        readonly property string mono: Config.theme.monoFamily
        readonly property string icon: Config.theme.iconFamily
        readonly property real scale: Math.max(0.6, Config.theme.fontScale)
        readonly property int small: Math.round(11 * scale)
        readonly property int label: Math.round(12 * scale)
        readonly property int body: Math.round(13 * scale)
        readonly property int title: Math.round(15 * scale)
        readonly property int headline: Math.round(20 * scale)
        readonly property int display: Math.round(44 * scale)
    }

    readonly property QtObject anim: QtObject {
        readonly property real speed: root.reduceMotion ? 0 : Math.max(0, Config.theme.animationSpeed)
        readonly property bool enabled: speed > 0
        readonly property int fast: root.duration(120)
        readonly property int medium: root.duration(240)
        readonly property int slow: root.duration(420)
        // One ease-out curve for everything that moves (cubic-bezier
        // control points); `exit` only for things leaving the screen.
        readonly property var curve: [0.22, 1, 0.36, 1, 1, 1]
        readonly property var standard: curve
        readonly property var emphasizedDecel: curve
        readonly property var emphasizedAccel: [0.4, 0, 1, 1, 1, 1]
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

    // Animation length: scales with theme.animationSpeed (0 = no animation).
    function duration(ms) {
        const s = reduceMotion ? 0 : Math.max(0, Config.theme.animationSpeed);
        return s <= 0 ? 0 : Math.round(ms * timeScale / s);
    }

    // How long something stays on screen (peek, OSD, island notification).
    // Not affected by animationSpeed, so timers never collapse to 0.
    function hold(ms) {
        return Math.round(ms * timeScale);
    }

    function alpha(c, a) {
        const col = Qt.color(c);
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    function mix(a, b, t) {
        return Qt.tint(a, alpha(b, t));
    }
}
