import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes

GridLayout {
    columns: 2
    columnSpacing: Theme.spacing.sm
    rowSpacing: Theme.spacing.sm

    ToggleTile {
        Layout.fillWidth: true
        icon: Network.type === "ethernet" ? "lan" : Network.wifiEnabled ? "wifi" : "wifi_off"
        title: Network.type === "ethernet" ? "Ethernet" : "Wi-Fi"
        subtitle: !Network.available ? "Unavailable" : Network.connected ? Network.connection : Network.wifiEnabled ? "Not connected" : "Off"
        active: Network.connected || Network.wifiEnabled
        unavailable: !Network.available
        hasDetails: true
        onToggled: Network.setWifiEnabled(!Network.wifiEnabled)
        onDetailsRequested: ShellState.controlCenterPage = "network"
    }

    // Loaded by URL: hidden gracefully when Quickshell.Bluetooth is missing.
    Loader {
        Layout.fillWidth: true
        source: "BluetoothTile.qml"
    }

    ToggleTile {
        Layout.fillWidth: true
        icon: Notifications.dnd ? "do_not_disturb_on" : "do_not_disturb_off"
        title: "Do not disturb"
        subtitle: Notifications.dnd ? "On" : "Off"
        active: Notifications.dnd
        onToggled: Notifications.toggleDnd()
    }

    ToggleTile {
        Layout.fillWidth: true
        icon: "nightlight"
        title: "Night light"
        subtitle: NightLight.failed ? "hyprsunset missing" : NightLight.enabled ? Config.nightLight.temperature + " K" : "Off"
        active: NightLight.enabled
        onToggled: NightLight.toggle()
    }

    ToggleTile {
        Layout.fillWidth: true
        icon: Theme.dark ? "dark_mode" : "light_mode"
        title: "Dark mode"
        subtitle: Theme.dark ? "On" : "Off"
        active: Theme.dark
        onToggled: Config.theme.mode = Theme.dark ? "light" : "dark"
    }

    ToggleTile {
        Layout.fillWidth: true
        icon: Power.profileIcon
        title: "Power profile"
        subtitle: Power.profileName
        active: Power.profileName !== "Balanced"
        onToggled: Power.cycleProfile()
    }
}
