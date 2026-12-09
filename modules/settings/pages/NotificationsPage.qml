pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts

ColumnLayout {
    spacing: Theme.spacing.xl

    Section {
        title: "Behavior"

        SettingRow {
            label: "Silent mode"
            description: "Nothing pops up; the history still fills"
            Switch {
                checked: Notifications.dnd
                onClicked: Notifications.toggleDnd()
            }
        }
        SettingRow {
            label: "Popups"
            description: "Auto: the layout decides (Cat Island shows them in the island)"
            Choice {
                options: [{ id: "auto", label: "Auto" }, { id: "on", label: "On" }, { id: "off", label: "Off" }]
                value: Config.notifications.popups
                onPicked: id => Config.notifications.popups = id
            }
        }
        SettingRow {
            label: "Popup position"
            Choice {
                options: [{ id: "top-right", label: "Top right" }, { id: "top-center", label: "Top" }, { id: "bottom-right", label: "Bottom right" }]
                value: Config.notifications.position
                onPicked: id => Config.notifications.position = id
            }
        }
        SettingRow {
            label: "Time on screen"
            NumberSlider {
                from: 2000
                to: 15000
                stepSize: 500
                value: Config.notifications.timeout
                format: v => (v / 1000).toFixed(1) + "s"
                onMoved: Config.notifications.timeout = Math.round(value)
            }
        }
        SettingRow {
            label: "History"
            NumberSlider {
                from: 10
                to: 200
                stepSize: 10
                value: Config.notifications.maxHistory
                onMoved: Config.notifications.maxHistory = Math.round(value)
            }
        }
    }

    Section {
        title: "Muted apps"
        note: Config.notifications.mutedApps.length === 0 ? "No muted apps. Apps you mute from a notification appear here." : ""

        Repeater {
            model: Config.notifications.mutedApps
            SettingRow {
                id: muted
                required property string modelData
                label: modelData
                TextButton {
                    text: "Unmute"
                    onClicked: Notifications.toggleMuted(muted.modelData)
                }
            }
        }
    }
}
