import QtQuick
import qs.themes

// SxM signature: the Hyprland binding for an action, as small keycaps.
//   Keycap { keys: ["Super", "A"] }
Row {
    id: root

    property var keys: []

    spacing: 2
    visible: keys.length > 0

    Repeater {
        model: root.keys

        Rectangle {
            required property string modelData

            implicitWidth: Math.max(18, label.implicitWidth + 10)
            implicitHeight: 18
            radius: Theme.shape.extraSmall
            color: Theme.colors.surfaceContainerHighest
            border.width: 1
            border.color: Theme.alpha(Theme.colors.onSurface, 0.08)

            // Bottom edge: the key's depth.
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 1
                height: 1
                color: Theme.alpha(Theme.colors.shadow, 0.35)
            }

            Text {
                id: label
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -1
                text: modelData
                color: Theme.colors.onSurfaceVariant
                font.family: Theme.font.mono
                font.pixelSize: 10
            }
        }
    }
}
