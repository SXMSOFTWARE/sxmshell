pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.core
import qs.services
import qs.themes
import qs.modules.settings.parts

// The phone link (KDE Connect).
ColumnLayout {
    spacing: Theme.spacing.xl

    Component.onCompleted: {
        Phone.refresh();
        Phone.check();
    }

    Section {
        title: I18n.t("Phone")
        note: I18n.t("Through KDE Connect: install it here (sudo pacman -S kdeconnect) and KDE Connect on the phone, then pair them on the same Wi-Fi. The phone's notifications show up in the shell, and the control center rings it, sends it files and the clipboard.")

        SettingRow {
            label: I18n.t("Phone link")
            description: Phone.problem === "nodaemon" || !Phone.available ? I18n.t("KDE Connect is not running") : Phone.problem === "firewall" ? I18n.t("No phone connected: the firewall may block it (details in the control center)") : Phone.problem === "vpn" ? I18n.t("No phone connected: a VPN carries this computer's connection") : Phone.connected ? I18n.t("Connected to %1", [Phone.device.name]) : I18n.t("No phone connected")
            Switch {
                objectName: "phoneEnabled"
                checked: Config.phone.enabled
                onClicked: Config.phone.enabled = !Config.phone.enabled
            }
        }
        SettingRow {
            visible: Config.phone.enabled
            label: I18n.t("Start KDE Connect with the shell")
            description: I18n.t("Hyprland starts no background apps by itself, so the shell starts KDE Connect's service.")
            Switch {
                objectName: "phoneStartDaemon"
                checked: Config.phone.startDaemon
                onClicked: {
                    Config.phone.startDaemon = !Config.phone.startDaemon;
                    if (Config.phone.startDaemon)
                        Phone.startDaemon();
                }
            }
        }
        SettingRow {
            visible: Config.phone.enabled && Phone.devices.length > 1
            label: I18n.t("Phone shown")
            Dropdown {
                mono: false
                options: [""].concat(Phone.devices.map(d => d.id))
                value: Config.phone.device
                label: v => v === "" ? I18n.t("The first one connected") : (Phone.devices.find(d => d.id === v)?.name ?? v)
                onPicked: v => Config.phone.device = v
            }
        }
        SettingRow {
            visible: Config.phone.enabled
            label: I18n.t("Check every")
            NumberSlider {
                from: 10
                to: 300
                stepSize: 10
                value: Config.phone.intervalSeconds
                format: v => Math.round(v) + " s"
                onMoved: Config.phone.intervalSeconds = Math.round(value)
            }
        }
        RowLayout {
            visible: Config.phone.enabled && Phone.connected
            spacing: Theme.spacing.sm
            TextButton {
                text: I18n.t("Find my phone")
                icon: "ring_volume"
                onClicked: Phone.ring()
            }
            TextButton {
                text: I18n.t("Send files")
                icon: "upload_file"
                onClicked: Phone.pickAndSend()
            }
        }
    }
}
