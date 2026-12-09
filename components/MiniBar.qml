import QtQuick
import qs.themes

// Thin horizontal meter (0..1). Neutral unless it means something.
Rectangle {
    id: root

    property real value: 0
    property color fill: Theme.colors.onSurfaceVariant

    implicitHeight: 2
    radius: 1
    color: Theme.alpha(Theme.colors.onSurface, 0.10)

    Rectangle {
        width: parent.width * Math.max(0, Math.min(1, root.value))
        height: parent.height
        radius: parent.radius
        color: root.fill
        visible: root.value > 0

        Behavior on width {
            NumberAnimation {
                duration: Theme.anim.slow
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }
    }
}
