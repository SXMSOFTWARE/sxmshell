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
    tooltip: Notifications.dnd ? I18n.t("Do not disturb") : (Notifications.count === 1 ? I18n.t("1 notification") : I18n.t("%1 notifications", [Notifications.count]))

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
            size: 18
            color: Notifications.dnd ? Theme.colors.onSurfaceVariant : Theme.colors.onSurface
        }

        Rectangle {
            // Unread: a small accent dot, no count pill.
            visible: Notifications.count > 0 && !Notifications.dnd
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: -1
            anchors.topMargin: 1
            width: 6
            height: 6
            radius: 3
            color: Theme.colors.accent
        }
    }
}
