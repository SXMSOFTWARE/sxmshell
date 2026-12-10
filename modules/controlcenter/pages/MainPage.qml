import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.controlcenter.cards

// Fetch block, switches, levels, now playing, system, notifications.
// Theme and layout live in Settings (footer), not here.
ColumnLayout {
    spacing: Theme.spacing.lg

    HeaderCard {
        Layout.fillWidth: true
    }
    QuickToggles {
        Layout.fillWidth: true
    }
    SliderCard {
        Layout.fillWidth: true
    }
    MediaCard {
        Layout.fillWidth: true
        visible: Config.controlCenter.showMedia && active
    }
    PerformanceCard {
        Layout.fillWidth: true
        visible: Config.controlCenter.showPerformance
    }
    Hairline {
        Layout.fillWidth: true
        visible: Config.controlCenter.showNotifications
    }
    NotificationList {
        Layout.fillWidth: true
        visible: Config.controlCenter.showNotifications
    }
    Hairline {
        Layout.fillWidth: true
    }

    // Footer: settings, with its binding.
    Item {
        Layout.fillWidth: true
        implicitHeight: 28

        Row {
            id: settingsLink
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacing.sm
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                icon: "settings"
                size: 18
                color: settingsArea.containsMouse ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.t("Settings")
                color: settingsArea.containsMouse ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
            }
        }
        Keycap {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            keys: ["Super", ","]
        }
        MouseArea {
            id: settingsArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ShellState.openSettings("")
        }
    }
}
