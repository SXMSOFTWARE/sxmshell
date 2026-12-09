import QtQuick
import QtQuick.Layouts
import qs.components
import qs.themes

// Row in a device / network list.
Rectangle {
    id: root

    property string icon
    property string title
    property string subtitle
    property bool active: false
    property bool busy: false
    property string trailingIcon: ""
    signal clicked
    signal trailingClicked

    implicitHeight: 56
    radius: Theme.shape.medium
    color: active ? Theme.colors.secondaryContainer : Theme.colors.surfaceContainer

    StateLayer {
        tint: root.active ? Theme.colors.onSecondaryContainer : Theme.colors.onSurface
        onClicked: root.clicked()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spacing.md
        anchors.rightMargin: Theme.spacing.xs
        spacing: Theme.spacing.md

        Icon {
            icon: root.icon
            size: 22
            filled: root.active
            color: root.active ? Theme.colors.onSecondaryContainer : Theme.colors.onSurfaceVariant
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: root.title
                font.weight: Font.Medium
                color: root.active ? Theme.colors.onSecondaryContainer : Theme.colors.onSurface
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.subtitle
                font.pixelSize: Theme.font.small
                color: root.active ? Theme.colors.onSecondaryContainer : Theme.colors.onSurfaceVariant
            }
        }

        Icon {
            visible: root.busy
            icon: "progress_activity"
            size: 20
            color: Theme.colors.primary
            RotationAnimation on rotation {
                running: root.busy
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
            }
        }

        IconButton {
            visible: root.trailingIcon !== "" && !root.busy
            icon: root.trailingIcon
            size: 34
            onClicked: root.trailingClicked()
        }
    }
}
