pragma ComponentBehavior: Bound

import QtQuick
import qs.themes
import "../core/Cava.js" as C

// Audio levels as a row of bars. Whoever shows it holds cava
// (Cava.acquire/release); this only draws.
//   look: bars (from the bottom) | mirror (from the middle) | dots
// Bars are laid out on whole pixels (C.barLayout), so they stay sharp at any
// size; `maxBarWidth` keeps them slim on a wide widget, the room left over
// going into the gaps. Quiet bars and dots keep a small, fixed size instead
// of growing with the bar width.
Item {
    id: root

    property var levels: []
    property int count: 16
    property string look: "bars"
    property color tint: Theme.colors.onSurface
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

            x: box.x
            width: box.w
            height: root.height

            Rectangle {
                visible: root.look !== "dots"
                width: parent.width
                radius: Math.min(width / 2, Math.max(2, width * 0.3))
                height: Math.round(Math.max(slot.rest, slot.level * parent.height))
                y: root.look === "mirror" ? Math.round((parent.height - height) / 2) : parent.height - height
                color: root.tint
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
                color: root.tint
                opacity: 0.35 + 0.65 * slot.level
            }
        }
    }
}
