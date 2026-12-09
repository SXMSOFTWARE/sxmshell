import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes

// Two settings with detail pages, then four plain switches.
ColumnLayout {
    spacing: Theme.spacing.sm

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        ToggleTile {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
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
            Layout.preferredWidth: 1
            source: "BluetoothTile.qml"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "do_not_disturb_on"
            label: "Silent"
            tooltip: "Do not disturb"
            active: Notifications.dnd
            onToggled: Notifications.toggleDnd()
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "timer"
            label: Focus.active ? Focus.label : "Focus"
            tooltip: Focus.active ? "Focus: ends in " + Focus.label + " (click to end)" : "Focus: Silent for " + Config.focus.minutes + " min"
            active: Focus.active
            onToggled: Focus.toggle()
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "nightlight"
            label: NightLight.enabled ? Config.nightLight.temperature + "K" : "Night"
            tooltip: NightLight.failed ? "Night light: hyprsunset is not installed" : "Night light"
            active: NightLight.enabled
            onToggled: NightLight.toggle()
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: Theme.dark ? "dark_mode" : "light_mode"
            label: Theme.dark ? "Dark" : "Light"
            tooltip: "Color mode"
            active: Theme.dark
            onToggled: Config.theme.mode = Theme.dark ? "light" : "dark"
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: Power.profileIcon
            label: Power.profileName === "Power saver" ? "Saver" : Power.profileName === "Performance" ? "Perf" : "Balanced"
            tooltip: "Power profile: " + Power.profileName + " (click to cycle)"
            active: Power.profileName !== "Balanced"
            onToggled: Power.cycleProfile()
        }
    }
}
