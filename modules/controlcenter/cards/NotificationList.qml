pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.components.icons
import qs.services
import qs.themes
import qs.modules.notifications

// Notification history with clear-all.
ColumnLayout {
    spacing: Theme.spacing.sm

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm
        StyledText {
            text: "Notifications"
            font.weight: Font.Medium
        }
        Text {
            Layout.fillWidth: true
            visible: Notifications.count > 0
            text: Notifications.count
            color: Theme.colors.outline
            font.family: Theme.font.mono
            font.pixelSize: 12
        }
        Item {
            Layout.fillWidth: true
            visible: Notifications.count === 0
        }
        StyledText {
            visible: Notifications.count > 0
            text: "Clear"
            font.pixelSize: Theme.font.label
            color: clearArea.containsMouse ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant

            MouseArea {
                id: clearArea
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifications.clearAll()
            }
        }
    }

    IdentityIcon {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Theme.spacing.md
        visible: Notifications.count === 0
        cat: Notifications.dnd ? "bell-cat-zzz" : "empty"
        material: Notifications.dnd ? "notifications_off" : "notifications_none"
        size: 32
        color: Theme.colors.outline
    }

    StyledText {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.spacing.sm
        visible: Notifications.count === 0
        horizontalAlignment: Text.AlignHCenter
        text: Notifications.dnd ? "Silent mode is on" : "No notifications"
        color: Theme.colors.onSurfaceVariant
    }

    Repeater {
        model: Notifications.history.slice(0, 20)

        NotificationCard {
            required property var modelData
            Layout.fillWidth: true
            notification: modelData
            compact: true
        }
    }
}
