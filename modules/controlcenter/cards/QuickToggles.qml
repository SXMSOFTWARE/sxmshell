import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes

// Settings with detail pages, then plain switches and tools.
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
            // Click: the next profile (none, game, work, presentation).
            onToggled: {
                const order = [""].concat(Profiles.list);
                const next = order[(order.indexOf(Profiles.active) + 1) % order.length];
                Profiles.set(next === "" ? Profiles.active : next);
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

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
            icon: "sports_esports"
            label: I18n.t("Game")
            tooltip: GameMode.gameRunning && !GameMode.manual ? I18n.t("Game mode: on while a game runs") : I18n.t("Game mode: performance, silent, no animations")
            active: GameMode.active
            onToggled: GameMode.toggle()
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: Recorder.recording ? "stop_circle" : "screen_record"
            label: Recorder.recording ? Recorder.time : I18n.t("Record")
            tooltip: Recorder.recording ? I18n.t("Stop recording") : I18n.t("Record a region of the screen")
            active: Recorder.recording
            onToggled: Recorder.toggle("region")
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "colorize"
            label: I18n.t("Colour")
            tooltip: I18n.t("Pick a colour from the screen")
            active: false
            onToggled: ColorPicker.pick()
        }
        ToggleChip {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            icon: "text_select_start"
            label: I18n.t("Text")
            tooltip: I18n.t("Copy text from the screen")
            active: false
            onToggled: Ocr.read()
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
            icon: Power.profileIcon
            label: Power.profileName === "Power saver" ? I18n.t("Saver") : Power.profileName === "Performance" ? I18n.t("Perf") : I18n.t("Balanced")
            tooltip: I18n.t("Power profile: %1 (click to cycle)", [Power.profileName])
            active: Power.profileName !== "Balanced"
            onToggled: Power.cycleProfile()
        }
    }
}
