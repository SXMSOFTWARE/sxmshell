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
        IdentityIcon {
            cat: "bell-cat"
            material: "notifications"
            size: 18
            color: Theme.colors.primary
        }
        StyledText {
            Layout.fillWidth: true
            text: "Notifications"
            font.weight: Font.DemiBold
        }
        StyledText {
            visible: Notifications.count > 0
            text: "Clear all"
            font.pixelSize: Theme.font.label
            font.weight: Font.DemiBold
            color: Theme.colors.primary

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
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
        size: 40
        color: Theme.alpha(Theme.colors.onSurfaceVariant, 0.55)
    }

    StyledText {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.spacing.sm
        visible: Notifications.count === 0
        horizontalAlignment: Text.AlignHCenter
        text: Notifications.dnd ? "Do not disturb is on" : "You're all caught up"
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
