pragma ComponentBehavior: Bound

import QtQuick

// Mask that grows like spilled ink from `origin` (progress 0 -> 1). Use it
// as a MultiEffect maskSource on the item being revealed:
//   card.layer.enabled: ink.progress < 1
//   card.layer.effect: MultiEffect { maskEnabled: true; maskSource: ink }
//   InkReveal { id: ink; anchors.fill: card; progress: open ? 1 : 0 }
Item {
    id: root

    property real progress: 1
    property point origin: Qt.point(width / 2, height)
    readonly property real reach: {
        const dx = Math.max(origin.x, width - origin.x);
        const dy = Math.max(origin.y, height - origin.y);
        return Math.sqrt(dx * dx + dy * dy) * 1.08;
    }

    visible: false
    layer.enabled: true

    // Main blot
    Rectangle {
        width: root.reach * 2 * root.progress
        height: width
        radius: width / 2
        x: root.origin.x - width / 2
        y: root.origin.y - height / 2
        color: "black"
    }

    // Satellite splashes ahead of the edge, so the rim looks like ink.
    Repeater {
        model: 7

        Rectangle {
            required property int index
            readonly property real angle: (index / 7) * Math.PI * 2 + 0.4
            readonly property real dist: root.reach * root.progress * (0.92 + 0.12 * ((index * 37) % 5) / 5)

            width: root.reach * 0.22 * Math.min(1, root.progress * 2) * (0.6 + ((index * 13) % 4) / 8)
            height: width
            radius: width / 2
            x: root.origin.x + Math.cos(angle) * dist - width / 2
            y: root.origin.y + Math.sin(angle) * dist - height / 2
            color: "black"
        }
    }
}
