import QtQuick
import qs.components
import qs.themes

// Built-in dock action (launcher button).
Item {
    id: root

    property int size: 44
    property bool vertical: false
    property string position: "bottom"
    property string iconName: "apps"
    property string label: ""
    property bool active: false

    signal clicked

    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: Theme.shape.medium
        color: root.active ? Theme.colors.primary : Theme.colors.primaryContainer
        scale: mouse.containsMouse ? 1.08 : 1

        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }
        Behavior on color {
            ColorAnimation {
                duration: Theme.anim.medium
            }
        }

        Icon {
            anchors.centerIn: parent
            icon: root.iconName
            size: root.size * 0.5
            filled: true
            color: root.active ? Theme.colors.onPrimary : Theme.colors.onPrimaryContainer
        }
    }

    DockLabel {
        target: root
        text: root.label
        shown: mouse.containsMouse
        position: root.position
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
