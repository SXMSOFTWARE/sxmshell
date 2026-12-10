pragma ComponentBehavior: Bound

import QtQuick
import qs.themes
import "../core/Cava.js" as C

// Audio levels as a row of bars. Whoever shows it holds cava
// (Cava.acquire/release); this only draws.
//   look: bars (from the bottom) | mirror (from the middle) | dots
Row {
    id: root

    property var levels: []
    property int count: 16
    property string look: "bars"
    property color tint: Theme.colors.onSurface
    // Fraction of a bar's width left between bars.
    property real gap: 0.3
    readonly property var shown: C.resample(levels, count)
    readonly property real barWidth: (width - spacing * (count - 1)) / count

    spacing: Math.max(1, Math.round(width / count * gap))

    Repeater {
        model: root.count

        Item {
            id: slot

            required property int index
            readonly property real level: root.shown[index] ?? 0

            width: root.barWidth
            height: root.height

            Rectangle {
                visible: root.look !== "dots"
                width: parent.width
                radius: Math.min(width / 2, 3)
                height: Math.max(width, slot.level * parent.height)
                anchors.bottom: root.look === "mirror" ? undefined : parent.bottom
                anchors.verticalCenter: root.look === "mirror" ? parent.verticalCenter : undefined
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
                width: parent.width
                height: width
                radius: width / 2
                y: (parent.height - height) * (1 - slot.level)
                color: root.tint
                opacity: 0.35 + 0.65 * slot.level
            }
        }
    }
}
