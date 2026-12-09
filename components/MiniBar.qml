import QtQuick
import qs.themes

// Thin horizontal progress bar (0..1).
Rectangle {
    id: root

    property real value: 0
    property color fill: Theme.colors.primary

    implicitHeight: 6
    radius: height / 2
    color: Theme.colors.surfaceContainerHighest

    Rectangle {
        width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, root.value)))
        height: parent.height
        radius: parent.radius
        color: root.fill
        visible: root.value > 0

        Behavior on width {
            NumberAnimation {
                duration: Theme.anim.slow
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }
    }
}
