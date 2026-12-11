import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes

// Settings with detail pages, then plain switches. Recording, colour and
// text tools are in the screenshot bar (Super+Shift+S) and on keys.
ColumnLayout {
    spacing: Theme.spacing.sm

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        ToggleTile {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: Network.type === "ethernet" ? "lan" : Network.wifiEnabled ? "wifi" : "wifi_off"
            title: Network.type === "ethernet" ? I18n.t("Ethernet") : I18n.t("Wi-Fi")
            subtitle: !Network.available ? I18n.t("Unavailable") : Network.connected ? Network.connection : Network.wifiEnabled ? I18n.t("Not connected") : I18n.t("Off")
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

    // VPN (the programs found on this computer) and the profile.
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        ToggleTile {
            objectName: "vpnTile"
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: Vpn.connected ? "vpn_lock" : "vpn_key"
            title: I18n.t("VPN")
            subtitle: Vpn.connected ? Vpn.connectedName : Vpn.any ? I18n.t("Not connected") : I18n.t("None found")
            active: Vpn.connected
            hasDetails: true
            onToggled: ShellState.controlCenterPage = "vpn"
            onDetailsRequested: ShellState.controlCenterPage = "vpn"
        }
        ToggleTile {
            objectName: "profileTile"
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: Profiles.icon(Profiles.active)
            title: I18n.t("Profile")
            subtitle: Profiles.label(Profiles.active)
            active: Profiles.active !== ""
            hasDetails: true
            onToggled: ShellState.controlCenterPage = "profile"
            onDetailsRequested: ShellState.controlCenterPage = "profile"
        }
    }

    // Timer / Pomodoro and the phone (KDE Connect).
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        ToggleTile {
            objectName: "timerTile"
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "timer"
            title: I18n.t("Timer")
            subtitle: Countdown.running ? Countdown.label + (Countdown.paused ? " · " + I18n.t("paused") : "") : I18n.t("%1 min", [Config.timer.lastMinutes])
            active: Countdown.running
            hasDetails: true
            onToggled: if (Countdown.running)
                Countdown.togglePause()
            else
                Countdown.start(Config.timer.lastMinutes * 60)
            onDetailsRequested: ShellState.controlCenterPage = "timer"
        }
        ToggleTile {
            objectName: "phoneTile"
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            visible: Config.phone.enabled
            icon: Phone.connected ? Phone.batteryIcon : "smartphone"
            title: Phone.device ? Phone.device.name : I18n.t("Phone")
            subtitle: Phone.connected ? (Phone.device.charge >= 0 ? Phone.device.charge + "%" : I18n.t("Connected")) : Phone.available ? I18n.t("Not connected") : I18n.t("Set up")
            active: Phone.connected
            hasDetails: true
            onToggled: ShellState.controlCenterPage = "phone"
            onDetailsRequested: ShellState.controlCenterPage = "phone"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "do_not_disturb_on"
            label: I18n.t("Silent")
            tooltip: I18n.t("Do not disturb")
            active: Notifications.dnd
            onToggled: Notifications.toggleDnd()
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "timer"
            label: Focus.active ? Focus.label : I18n.t("Focus")
            tooltip: Focus.active ? I18n.t("Focus: ends in %1 (click to end)", [Focus.label]) : I18n.t("Focus: Silent for %1 min", [Config.focus.minutes])
            active: Focus.active
            onToggled: Focus.toggle()
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "nightlight"
            label: NightLight.enabled ? Config.nightLight.temperature + "K" : I18n.t("Night")
            tooltip: NightLight.failed ? I18n.t("Night light: hyprsunset is not installed") : I18n.t("Night light")
            active: NightLight.enabled
            onToggled: NightLight.toggle()
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: Theme.dark ? "dark_mode" : "light_mode"
            label: Theme.dark ? I18n.t("Dark") : I18n.t("Light")
            tooltip: I18n.t("Color mode")
            active: Theme.dark
            onToggled: Config.theme.mode = Theme.dark ? "light" : "dark"
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "coffee"
            label: I18n.t("Awake")
            tooltip: Caffeine.reason === "fullscreen" ? I18n.t("Staying awake: a window is fullscreen") : I18n.t("Stay awake: no dimming, locking or sleep")
            active: Caffeine.active
            onToggled: Caffeine.toggle()
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: Power.profileIcon
            label: Power.profileName === "Power saver" ? I18n.t("Saver") : Power.profileName === "Performance" ? I18n.t("Perf") : I18n.t("Balanced")
            tooltip: I18n.t("Power profile: %1 (click to cycle)", [Power.profileName])
            active: Power.profileName !== "Balanced"
            onToggled: Power.cycleProfile()
        }
    }
}
