import QtQuick
import qs.themes

// On/off switch. On: off-white track with a dark knob. Off: raised track
// with a hairline and a grey knob.
Rectangle {
    id: root

    property bool checked: false
    // What it switches, for screen readers.
    property string name: ""
    signal clicked

    activeFocusOnTab: visible && enabled
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.clicked();
            event.accepted = true;
        }
    }
    Accessible.role: Accessible.CheckBox
    Accessible.name: name
    Accessible.checked: checked
    Accessible.onToggleAction: root.clicked()
    Accessible.onPressAction: root.clicked()
    FocusRing {}

    implicitWidth: 36
    implicitHeight: 20
    radius: height / 2
    color: checked ? Theme.colors.onSurface : Theme.colors.surfaceContainerHighest
    border.width: checked ? 0 : 1
    border.color: Theme.hairline(0.12)

    Behavior on color {
        ColorAnimation {
            duration: Theme.anim.fast
        }
    }

    Rectangle {
        id: knob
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

    // Hover and press: a soft halo around the knob.
    Rectangle {
        width: 26
        height: 26
        radius: 13
        anchors.centerIn: knob
        color: Theme.colors.onSurface
        opacity: hit.pressed ? 0.14 : hit.containsMouse ? 0.08 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }
    }

    MouseArea {
        id: hit
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
