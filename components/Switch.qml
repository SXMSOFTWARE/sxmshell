import QtQuick
import qs.themes

// On/off switch. On: off-white track with a dark knob. Off: raised track
// with a hairline and a grey knob.
Rectangle {
    id: root

    property bool checked: false
    signal clicked

    implicitWidth: 36
    implicitHeight: 20
    radius: height / 2
    color: checked ? Theme.colors.onSurface : Theme.colors.surfaceContainerHighest
    border.width: checked ? 0 : 1
    border.color: Theme.alpha(Theme.colors.onSurface, 0.12)

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.fast
        }
    }

    Rectangle {
        width: 14
        height: 14
        radius: 7
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? Theme.colors.surface : Theme.colors.outline

        Behavior on x {
            NumberAnimation {
                duration: Theme.anim.fast
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
