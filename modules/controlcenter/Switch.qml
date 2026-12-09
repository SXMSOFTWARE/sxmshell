import QtQuick
import qs.components
import qs.themes

// Material 3 switch.
Rectangle {
    id: root

    property bool checked: false
    signal clicked

    implicitWidth: 52
    implicitHeight: 32
    radius: height / 2
    color: checked ? Theme.colors.primary : Theme.colors.surfaceContainerHighest
    border.width: checked ? 0 : 2
    border.color: Theme.colors.outline

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.medium
        }
    }

    Rectangle {
        readonly property int d: root.checked ? 24 : 16
        width: d
        height: d
        radius: d / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - d - 4 : 8
        color: root.checked ? Theme.colors.onPrimary : Theme.colors.outline

        Behavior on x {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.emphasizedDecel
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
