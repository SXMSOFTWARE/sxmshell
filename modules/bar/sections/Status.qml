import QtQuick
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar

// Modes that change how the computer behaves, shown only while on: staying
// awake, game mode, a VPN, the active profile. A click opens the control
// center where they are switched.
BarButton {
    id: root

    objectName: "statusIcons"
    shown: Caffeine.active || GameMode.active || Vpn.connected || Profiles.active !== ""
    horizontalPadding: Theme.spacing.sm
    spacing: 6
    tooltip: [
        Caffeine.active ? I18n.t("Staying awake") : "",
        GameMode.active ? I18n.t("Game mode") : "",
        Vpn.connected ? I18n.t("VPN: %1", [Vpn.connectedName]) : "",
        Profiles.active !== "" ? I18n.t("Profile: %1", [Profiles.label(Profiles.active)]) : ""
    ].filter(s => s !== "").join("\n")

    onClicked: ShellState.toggleControlCenter("main")

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: Caffeine.active
        icon: "coffee"
        size: 16
        color: Theme.colors.onSurface
    }
    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: GameMode.active
        icon: "sports_esports"
        size: 16
        color: Theme.colors.accent
    }
    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: Vpn.connected
        icon: "vpn_lock"
        size: 16
        color: Theme.colors.success
    }
    Icon {
        anchors.verticalCenter: parent.verticalCenter
        visible: Profiles.active !== "" && !GameMode.active
        icon: Profiles.icon(Profiles.active)
        size: 16
        color: Theme.colors.onSurfaceVariant
    }
}
