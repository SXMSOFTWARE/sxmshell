import QtQuick
import qs.themes

// Material state layer: hover / press overlay plus the mouse handling.
// Place inside any shape: StateLayer { onClicked: ... }
MouseArea {
    id: root

    property color tint: Theme.colors.onSurface
    property real radius: parent?.radius ?? 0
    property bool disabled: false

    anchors.fill: parent
    hoverEnabled: true
    enabled: !disabled
    cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.tint
        opacity: root.disabled ? 0 : root.pressed ? 0.14 : root.containsMouse ? 0.08 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }
    }
}
