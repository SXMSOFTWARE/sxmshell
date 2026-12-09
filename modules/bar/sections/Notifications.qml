import QtQuick
import qs.core
import qs.components
import qs.components.icons
import qs.services
import qs.themes
import qs.modules.bar

// Bell with unread count; shows a "do not disturb" icon while DND is on.
BarButton {
    horizontalPadding: Theme.spacing.sm
    tooltip: Notifications.dnd ? "Do not disturb" : Notifications.count + " notification" + (Notifications.count === 1 ? "" : "s")

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Notifications.toggleDnd();
        else
            ShellState.toggleControlCenter("main");
    }

    Item {
        width: 20
        height: 20
        anchors.verticalCenter: parent.verticalCenter

        IdentityIcon {
            anchors.centerIn: parent
            cat: Notifications.dnd ? "bell-cat-zzz" : Notifications.count > 0 ? "bell-cat-dot" : "bell-cat"
            material: Notifications.dnd ? "notifications_off" : Notifications.count > 0 ? "notifications_unread" : "notifications"
            size: 19
            filled: true
            color: Notifications.dnd ? Theme.colors.onSurfaceVariant : Theme.colors.onSurface
        }

        Rectangle {
            visible: Notifications.count > 0 && !Notifications.dnd
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: -5
            anchors.topMargin: -4
            width: Math.max(14, badge.implicitWidth + 6)
            height: 14
            radius: 7
            color: Theme.colors.accent

            StyledText {
                id: badge
                anchors.centerIn: parent
                text: Notifications.count > 9 ? "9+" : Notifications.count
                font.pixelSize: 9
                font.weight: Font.Bold
                color: Theme.colors.onAccent
            }
        }
    }
}
