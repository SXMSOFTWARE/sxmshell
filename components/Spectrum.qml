pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.themes
import "../core/Cava.js" as C

// Audio levels as a row of bars. Whoever shows it holds cava
// (Cava.acquire/release); this only draws.
//   look: bars (from the bottom) | mirror (from the middle) | dots
// Bars are laid out on whole pixels (C.barLayout), so they stay sharp at any
// size; `maxBarWidth` keeps them slim on a wide widget, the room left over
// going into the gaps. Quiet bars and dots keep a small, fixed size instead
// of growing with the bar width.
//
// Settings -> Layout -> Audio visualizer: `colors` (theme = the place's own
// tint, accent, gradient, rainbow) and `peaks` (a cap above each bar that
// waits a moment, then falls) apply to every visualizer.
Item {
    id: root

    property var levels: []
    property int count: 16
    property string look: "bars"
    property color tint: Theme.colors.onSurface
    property string colors: Config.visualizer.colors
    property bool peaks: Config.visualizer.peaks

    function barColor(i) {
        switch (colors) {
        case "accent":
            return Theme.colors.accent;
        case "gradient":
            return Theme.mix(Theme.colors.primary, Theme.colors.accent, C.gradientAt(i, count));
        case "rainbow":
            return Qt.hsla(C.barHue(colors, i, count), 0.72, Theme.dark ? 0.62 : 0.46, 1);
        default:
            return tint;
        }
    }
    // Fraction of a bar's width left between bars.
    property real gap: 0.3
    property real maxBarWidth: Infinity
    readonly property var shown: C.resample(levels, count)
    readonly property var layout: C.barLayout(width, count, gap, maxBarWidth)
    readonly property real barWidth: layout.length ? layout[0].w : 0

    implicitWidth: count * 6
    implicitHeight: 24

    Repeater {
        model: root.count

        Item {
            id: slot

            required property int index
            readonly property real level: Math.max(0, Math.min(1, root.shown[index] ?? 0))
            readonly property var box: root.layout[index] ?? ({ x: 0, w: 0 })
            // Quiet bars rest as a short line, not a square as wide as the bar.
            readonly property real rest: Math.min(width, 3)
            readonly property color color: root.barColor(index)
            // The peak cap: jumps up with the bar, waits, then falls.
            property real peak: 0
            onLevelChanged: {
                if (!root.peaks)
                    return;
                if (!Theme.anim.running) {
                    peakFall.stop();
                    peak = level;
                } else if (level >= peak) {
                    peakFall.stop();
                    peak = level;
                    peakFall.start();
                }
            }
            SequentialAnimation {
                id: peakFall
                PauseAnimation {
                    duration: 260
                }
                NumberAnimation {
                    target: slot
                    property: "peak"
                    to: 0
                    duration: 1000
                    // Speeds up as it falls.
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.anim.emphasizedAccel
                }
            }

            x: box.x
            width: box.w
            height: root.height

            Rectangle {
                visible: root.look !== "dots"
                width: parent.width
                radius: Math.min(width / 2, Math.max(2, width * 0.3))
                height: Math.round(Math.max(slot.rest, slot.level * parent.height))
                y: root.look === "mirror" ? Math.round((parent.height - height) / 2) : parent.height - height
                color: slot.color
                opacity: 0.35 + 0.65 * slot.level
                Behavior on height {
                    enabled: Theme.anim.enabled
                    NumberAnimation {
                        duration: 60
                    }
                }
            }
            Rectangle {
                visible: root.look === "dots"
                readonly property real d: Math.round(Math.min(parent.width, Math.max(4, Math.min(12, parent.height * 0.1))))
                width: d
                height: d
                radius: d / 2
                x: Math.round((parent.width - d) / 2)
                y: Math.round((parent.height - d) * (1 - slot.level))
                color: slot.color
                opacity: 0.35 + 0.65 * slot.level
            }
            // Peak caps: above the bar, or at both ends of a mirrored one.
            readonly property bool capped: root.peaks && root.look !== "dots" && peak > 0.04
            readonly property real capH: Math.max(1, Math.min(3, Math.round(height * 0.06)))
            readonly property real capTop: root.look === "mirror" ? (height - peak * height) / 2 : height - peak * height
            Rectangle {
                visible: slot.capped
                width: parent.width
                height: slot.capH
                radius: height / 2
                y: Math.round(Math.max(0, slot.capTop - height - 1))
                color: slot.color
                opacity: 0.9
            }
            Rectangle {
                visible: slot.capped && root.look === "mirror"
                width: parent.width
                height: slot.capH
                radius: height / 2
                y: Math.round(Math.min(slot.height - height, slot.height - slot.capTop + 1))
                color: slot.color
                opacity: 0.9
            }
        }
    }
}
