import QtQuick
import QtQuick.Controls
import qs.themes

// Material 3 style slider with an optional leading icon inside the track.
Slider {
    id: root

    property string icon: ""
    property bool iconClickable: false
    signal iconClicked

    from: 0
    to: 1
    implicitHeight: 40
    leftPadding: 0
    rightPadding: 0

    background: Rectangle {
        x: root.leftPadding
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: root.availableWidth
        height: root.height
        radius: height / 2
        color: Theme.colors.surfaceContainerHighest

        Rectangle {
            width: Math.max(parent.height, root.visualPosition * parent.width)
            height: parent.height
            radius: parent.radius
            color: Theme.colors.primary

            Behavior on width {
                enabled: !root.pressed
                NumberAnimation {
                    duration: Theme.anim.fast
                }
            }
        }
    }

    handle: Rectangle {
        x: root.leftPadding + Math.max(root.height / 2 - 2, root.visualPosition * root.availableWidth - width - 6)
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: 4
        height: root.height * 0.55
        radius: 2
        color: Theme.colors.onPrimary
        opacity: root.visualPosition > 0.08 ? 0.9 : 0
    }

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        x: 12
        icon: root.icon
        visible: root.icon !== ""
        size: 20
        filled: true
        color: root.visualPosition * root.availableWidth > 34 ? Theme.colors.onPrimary : Theme.colors.onSurfaceVariant

        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            enabled: root.iconClickable
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }
}
